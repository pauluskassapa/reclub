import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../widgets/detail_participant_list.dart';
import 'supabase_community_service.dart';

/// Service untuk menyimpan dan mengambil daftar peserta kegiatan ("Ikut Kegiatan")
/// ke tabel `activity_participants` di Supabase PostgreSQL REST API.
class SupabaseParticipantService {
  SupabaseParticipantService._();

  static final SupabaseParticipantService instance =
      SupabaseParticipantService._();

  static const String _tableName = 'activity_participants';

  /// Cache lokal per kegiatan agar tetap responsif saat offline
  /// atau jika tabel belum dibuat di Supabase.
  final Map<String, List<FutsalParticipant>> _localByActivity = {};
  final Map<String, List<Map<String, dynamic>>> _localActivitiesByUser = {};

  bool _isCloudConnected = false;
  bool get isCloudConnected => _isCloudConnected;

  String get _baseUrl => SupabaseCommunityService.supabaseUrl;
  String get _apiKey => SupabaseCommunityService.supabasePublishableKey;

  Map<String, String> get _headers => {
    'apikey': _apiKey,
    'Authorization':
        'Bearer ${Supabase.instance.client.auth.currentSession?.accessToken ?? _apiKey}',
    'Content-Type': 'application/json; charset=UTF-8',
    'Prefer': 'return=representation',
  };

  /// Mengambil daftar peserta dari Supabase lalu menggabungkannya dengan
  /// peserta bawaan (seed) tanpa duplikasi nama.
  Future<List<FutsalParticipant>> fetchParticipants({
    required String activityTitle,
    required List<FutsalParticipant> seedParticipants,
  }) async {
    final fallback = _localByActivity.putIfAbsent(
      activityTitle,
      () => List<FutsalParticipant>.from(seedParticipants),
    );

    try {
      final encodedTitle = Uri.encodeQueryComponent(activityTitle);
      final uri = Uri.parse(
        '$_baseUrl/rest/v1/$_tableName'
        '?activity_title=eq.$encodedTitle'
        '&order=created_at.asc',
      );

      final response = await http
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        _isCloudConnected = true;
        final List<dynamic> decoded =
            jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;

        final cloudParticipants = decoded
            .whereType<Map<String, dynamic>>()
            .map(
              (json) => FutsalParticipant(
                name: (json['participant_name'] ?? 'Peserta').toString(),
                position: (json['position'] ?? 'Peserta').toString(),
                isHost: json['is_host'] == true,
              ),
            )
            .toList();

        final merged = _mergeParticipants(seedParticipants, cloudParticipants);
        _localByActivity[activityTitle] = merged;
        return List<FutsalParticipant>.from(merged);
      }
    } catch (_) {
      _isCloudConnected = false;
    }

    return List<FutsalParticipant>.from(fallback);
  }

  /// Menyimpan peserta baru yang klik "Ikut Kegiatan" ke Supabase.
  /// Mengembalikan `true` jika berhasil tersimpan di Supabase cloud.
  Future<bool> joinActivity({
    required String activityTitle,
    required String category,
    required String participantName,
    required String position,
    String activityLocation = '',
    DateTime? activityDate,
  }) async {
    final user = Supabase.instance.client.auth.currentUser;
    final participant = FutsalParticipant(
      name: participantName,
      position: position,
    );

    final localList = _localByActivity.putIfAbsent(activityTitle, () => []);
    final existingIndex = localList.indexWhere(
      (p) => p.name.toLowerCase() == participantName.toLowerCase(),
    );
    if (existingIndex >= 0) {
      localList[existingIndex] = participant;
    } else {
      localList.add(participant);
    }
    _cacheUserActivity(
      user: user,
      participantName: participantName,
      activityTitle: activityTitle,
      category: category,
      location: activityLocation,
      date: activityDate,
    );

    try {
      final upsertHeaders = {
        ..._headers,
        'Prefer': 'resolution=merge-duplicates,return=representation',
      };
      final payload = <String, dynamic>{
        'activity_title': activityTitle,
        'category': category,
        'participant_name': participantName,
        'position': position,
        'is_host': false,
        if (user != null) 'user_id': user.id,
      };
      final extendedPayload = {
        ...payload,
        'activity_location': activityLocation,
        if (activityDate != null)
          'activity_date':
              '${activityDate.year}-${activityDate.month.toString().padLeft(2, '0')}-${activityDate.day.toString().padLeft(2, '0')}',
      };
      final legacyPayload = <String, dynamic>{
        'activity_title': activityTitle,
        'category': category,
        'participant_name': participantName,
        'position': position,
        'is_host': false,
      };

      final userConflictUri = Uri.parse(
        '$_baseUrl/rest/v1/$_tableName?on_conflict=activity_title,user_id',
      );
      final nameConflictUri = Uri.parse(
        '$_baseUrl/rest/v1/$_tableName?on_conflict=activity_title,participant_name',
      );
      final baseUri = Uri.parse('$_baseUrl/rest/v1/$_tableName');

      var response = await http
          .post(
            user != null ? userConflictUri : nameConflictUri,
            headers: upsertHeaders,
            body: jsonEncode(extendedPayload),
          )
          .timeout(const Duration(seconds: 8));

      // Fallback 1: tabel belum punya kolom activity_location / activity_date.
      if (response.statusCode == 400 &&
          _hasMissingActivityDetails(response.body)) {
        response = await http
            .post(
              user != null ? userConflictUri : nameConflictUri,
              headers: upsertHeaders,
              body: jsonEncode(payload),
            )
            .timeout(const Duration(seconds: 8));
      }

      // Fallback 2: tabel lama (belum ada user_id atau belum ada unique(activity_title, user_id)).
      if (!_isSuccess(response) &&
          (_hasMissingUserId(response.body) ||
              _hasConflictConstraintError(response.body) ||
              response.statusCode == 409)) {
        response = await http
            .post(
              nameConflictUri,
              headers: upsertHeaders,
              body: jsonEncode(legacyPayload),
            )
            .timeout(const Duration(seconds: 8));
      }

      // Fallback 3: tidak ada unique constraint yang cocok untuk on_conflict -> insert biasa.
      if (!_isSuccess(response) && _hasConflictConstraintError(response.body)) {
        response = await http
            .post(baseUri, headers: _headers, body: jsonEncode(legacyPayload))
            .timeout(const Duration(seconds: 8));
      }

      // Fallback 4: baris sudah ada (409 duplicate key) -> update posisi peserta yang sudah ada.
      if (response.statusCode == 409) {
        final encodedTitle = Uri.encodeQueryComponent(activityTitle);
        final encodedName = Uri.encodeQueryComponent(participantName);
        final patchUri = Uri.parse(
          '$_baseUrl/rest/v1/$_tableName'
          '?activity_title=eq.$encodedTitle'
          '&participant_name=eq.$encodedName',
        );
        response = await http
            .patch(
              patchUri,
              headers: _headers,
              body: jsonEncode({'position': position}),
            )
            .timeout(const Duration(seconds: 8));
      }

      if (_isSuccess(response)) {
        _isCloudConnected = true;
        return true;
      }
      debugPrint(
        '[SupabaseParticipantService.joinActivity] failed '
        '(${response.statusCode}): ${response.body}',
      );
    } catch (error) {
      _isCloudConnected = false;
      debugPrint('[SupabaseParticipantService.joinActivity] exception: $error');
    }

    return false;
  }

  /// Mengambil pendaftaran cloud milik pengguna yang sedang masuk.
  Future<List<Map<String, dynamic>>> fetchUserActivities() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return const [];
      final localActivities = _localActivitiesByUser[user.id] ?? const [];

      var uri = Uri.parse(
        '$_baseUrl/rest/v1/$_tableName?select=activity_title,category,activity_location,activity_date,created_at'
        '&user_id=eq.${Uri.encodeQueryComponent(user.id)}'
        '&order=activity_date.desc,created_at.desc',
      );
      var response = await http
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 8));
      if (response.statusCode == 400 &&
          _hasMissingActivityDetails(response.body)) {
        uri = Uri.parse(
          '$_baseUrl/rest/v1/$_tableName?select=activity_title,category,created_at'
          '&user_id=eq.${Uri.encodeQueryComponent(user.id)}'
          '&order=created_at.desc',
        );
        response = await http
            .get(uri, headers: _headers)
            .timeout(const Duration(seconds: 8));
      }
      if (response.statusCode == 400 && _hasMissingUserId(response.body)) {
        return List<Map<String, dynamic>>.from(localActivities);
      }
      if (response.statusCode != 200) {
        return List<Map<String, dynamic>>.from(localActivities);
      }

      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! List) {
        return List<Map<String, dynamic>>.from(localActivities);
      }
      final cloudActivities = decoded.whereType<Map<String, dynamic>>().toList(
        growable: false,
      );
      return _mergeActivities(cloudActivities, localActivities);
    } catch (_) {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return const [];
      return List<Map<String, dynamic>>.from(
        _localActivitiesByUser[user.id] ?? const [],
      );
    }
  }

  /// Menghapus peserta dari kegiatan saat klik "Batal Ikut" di Supabase.
  /// Mengembalikan `true` jika berhasil terhapus di Supabase cloud.
  Future<bool> leaveActivity({
    required String activityTitle,
    required String participantName,
  }) async {
    final localList = _localByActivity[activityTitle];
    localList?.removeWhere(
      (p) => p.name.toLowerCase() == participantName.toLowerCase(),
    );

    String? currentUserId;
    try {
      currentUserId = Supabase.instance.client.auth.currentUser?.id;
    } catch (_) {
      currentUserId = null;
    }
    if (currentUserId != null) {
      _localActivitiesByUser[currentUserId]?.removeWhere(
        (item) =>
            (item['activity_title'] as String? ?? '').toLowerCase() ==
            activityTitle.toLowerCase(),
      );
    }

    try {
      final encodedTitle = Uri.encodeQueryComponent(activityTitle);
      final encodedName = Uri.encodeQueryComponent(participantName);
      final userId = currentUserId;

      http.Response? response;
      var deletedAny = false;

      if (userId != null) {
        final byUserUri = Uri.parse(
          '$_baseUrl/rest/v1/$_tableName'
          '?activity_title=eq.$encodedTitle'
          '&user_id=eq.${Uri.encodeQueryComponent(userId)}',
        );
        response = await http
            .delete(byUserUri, headers: _headers)
            .timeout(const Duration(seconds: 8));
        deletedAny = _deletedAnyRows(response);
      }

      // Fallback untuk baris lama (user_id NULL atau kolom user_id belum ada di tabel).
      if (!deletedAny) {
        final byNameUri = Uri.parse(
          '$_baseUrl/rest/v1/$_tableName'
          '?activity_title=eq.$encodedTitle'
          '&participant_name=eq.$encodedName',
        );
        response = await http
            .delete(byNameUri, headers: _headers)
            .timeout(const Duration(seconds: 8));
      }

      if (response != null &&
          (response.statusCode == 200 || response.statusCode == 204)) {
        _isCloudConnected = true;
        return true;
      }
      debugPrint(
        '[SupabaseParticipantService.leaveActivity] failed '
        '(${response?.statusCode}): ${response?.body}',
      );
    } catch (error) {
      _isCloudConnected = false;
      debugPrint('[SupabaseParticipantService.leaveActivity] exception: $error');
    }

    return false;
  }

  List<FutsalParticipant> _mergeParticipants(
    List<FutsalParticipant> seed,
    List<FutsalParticipant> cloud,
  ) {
    final merged = List<FutsalParticipant>.from(seed);
    for (final player in cloud) {
      final index = merged.indexWhere(
        (existing) => existing.name.toLowerCase() == player.name.toLowerCase(),
      );
      if (index >= 0) {
        merged[index] = player;
      } else {
        merged.add(player);
      }
    }
    return merged;
  }

  void _cacheUserActivity({
    required User? user,
    required String participantName,
    required String activityTitle,
    required String category,
    required String location,
    required DateTime? date,
  }) {
    final ownerKey = user?.id ?? participantName.trim().toLowerCase();
    final activities = _localActivitiesByUser.putIfAbsent(ownerKey, () => []);
    final activity = <String, dynamic>{
      'activity_title': activityTitle,
      'category': category,
      'activity_location': location,
      'activity_date': (date ?? DateTime.now()).toIso8601String(),
      'created_at': DateTime.now().toIso8601String(),
    };
    final index = activities.indexWhere(
      (item) => item['activity_title'] == activityTitle,
    );
    if (index >= 0) {
      activities[index] = activity;
    } else {
      activities.add(activity);
    }
  }

  List<Map<String, dynamic>> _mergeActivities(
    List<Map<String, dynamic>> cloudActivities,
    List<Map<String, dynamic>> localActivities,
  ) {
    final activities = <String, Map<String, dynamic>>{
      for (final activity in cloudActivities)
        activity['activity_title']?.toString() ?? '': activity,
    };
    for (final activity in localActivities) {
      activities[activity['activity_title']?.toString() ?? ''] = activity;
    }
    return activities.values.toList(growable: false);
  }

  bool _hasMissingActivityDetails(String body) =>
      body.contains('activity_location') || body.contains('activity_date');

  bool _hasMissingUserId(String body) => body.contains('user_id');

  bool _hasConflictConstraintError(String body) =>
      body.contains('42P10') ||
      body.toLowerCase().contains('on conflict') ||
      body.toLowerCase().contains('unique or exclusion constraint');

  bool _deletedAnyRows(http.Response response) {
    if (response.statusCode != 200) return false;
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      return decoded is List && decoded.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  bool _isSuccess(http.Response response) =>
      response.statusCode == 200 || response.statusCode == 201;
}
