import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/managed_community.dart';

class CommunityService {
  CommunityService._();

  static final CommunityService instance = CommunityService._();

  final SupabaseClient _client = Supabase.instance.client;

  String get _userId {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception(
        'Silakan login terlebih dahulu untuk mengelola komunitas.',
      );
    }

    return user.id;
  }

  Future<List<ManagedCommunity>> fetchCommunities() async {
    final response = await _client
        .from('communities')
        .select()
        .order('created_at', ascending: false);

    return (response as List)
        .map(
          (item) => ManagedCommunity.fromMap(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList();
  }

  Future<List<ManagedCommunity>> fetchMyCommunities() async {
    final response = await _client
        .from('community_members')
        .select('communities(*)')
        .eq('user_id', _userId);

    final communities = <ManagedCommunity>[];

    for (final item in response as List) {
      final data = item['communities'];

      if (data != null) {
        communities.add(
          ManagedCommunity.fromMap(
            Map<String, dynamic>.from(data),
          ),
        );
      }
    }

    return communities;
  }

  Future<ManagedCommunity> createCommunity({
    required String name,
    required String category,
    required String description,
    required String location,
    String? imagePath,
    double? latitude,
    double? longitude,
  }) async {
    final userId = _userId;

    final communityResponse = await _client
        .from('communities')
        .insert({
          'name': name.trim(),
          'category': category.trim(),
          'description': description.trim(),
          'location': location.trim(),
          'image_path': imagePath,
          'latitude': latitude,
          'longitude': longitude,
          'created_by': userId,
        })
        .select()
        .single();

    final community = ManagedCommunity.fromMap(
      Map<String, dynamic>.from(communityResponse),
    );

    try {
      await _client.from('community_members').insert({
        'community_id': community.id,
        'user_id': userId,
        'role': 'owner',
      });
    } catch (error) {
      throw Exception(
        'Komunitas berhasil dibuat, tetapi pendaftaran pemilik '
        'keanggotaan gagal. Periksa kebijakan database community_members. '
        'Detail: $error',
      );
    }

    return community;
  }

  Future<void> joinCommunity(String communityId) async {
    final userId = _userId;

    final existing = await _client
        .from('community_members')
        .select('user_id')
        .eq('community_id', communityId)
        .eq('user_id', userId)
        .maybeSingle();

    if (existing != null) {
      throw Exception('Anda sudah menjadi anggota komunitas ini.');
    }

    await _client.from('community_members').insert({
      'community_id': communityId,
      'user_id': userId,
      'role': 'member',
    });
  }

  Future<void> leaveCommunity(String communityId) async {
    final userId = _userId;

    final membership = await _client
        .from('community_members')
        .select('role')
        .eq('community_id', communityId)
        .eq('user_id', userId)
        .maybeSingle();

    if (membership == null) {
      throw Exception('Anda bukan anggota komunitas ini.');
    }

    final role = membership['role']?.toString();

    if (role == 'owner') {
      throw Exception(
        'Pemilik komunitas tidak dapat keluar dari komunitasnya sendiri.',
      );
    }

    if (role != 'member' && role != 'admin') {
      throw Exception('Peran anggota tidak dikenali.');
    }

    await _client
        .from('community_members')
        .delete()
        .eq('community_id', communityId)
        .eq('user_id', userId);
  }

  Future<List<Map<String, dynamic>>> fetchMembers(
    String communityId,
  ) async {
    final response = await _client
        .from('community_members')
        .select()
        .eq('community_id', communityId)
        .order('joined_at');

    return (response as List)
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Future<void> updateMemberRole({
    required String communityId,
    required String userId,
    required String role,
  }) async {
    final currentUserId = _userId;

    if (role != 'admin' && role != 'member') {
      throw Exception('Peran yang dipilih tidak valid.');
    }

    final currentMembership = await _client
        .from('community_members')
        .select('role')
        .eq('community_id', communityId)
        .eq('user_id', currentUserId)
        .maybeSingle();

    if (currentMembership == null) {
      throw Exception('Anda bukan anggota komunitas ini.');
    }

    final currentRole = currentMembership['role']?.toString();

    if (currentRole != 'owner' && currentRole != 'admin') {
      throw Exception(
        'Hanya pemilik atau admin yang dapat mengatur anggota.',
      );
    }

    final targetMembership = await _client
        .from('community_members')
        .select('role')
        .eq('community_id', communityId)
        .eq('user_id', userId)
        .maybeSingle();

    if (targetMembership == null) {
      throw Exception('Anggota tidak ditemukan.');
    }

    final targetRole = targetMembership['role']?.toString();

    if (targetRole == 'owner') {
      throw Exception('Peran pemilik tidak dapat diubah.');
    }

    if (currentRole == 'admin' && targetRole != 'member') {
      throw Exception('Admin hanya dapat mengatur anggota biasa.');
    }

    await _client
        .from('community_members')
        .update({'role': role})
        .eq('community_id', communityId)
        .eq('user_id', userId);
  }

  Future<List<ManagedCommunity>> fetchMyManagedCommunities() async {
    final response = await _client
        .from('community_members')
        .select('communities(*)')
        .eq('user_id', _userId)
        .inFilter('role', ['owner', 'admin']);

    final communities = <ManagedCommunity>[];

    for (final item in response as List) {
      final data = item['communities'];

      if (data != null) {
        communities.add(
          ManagedCommunity.fromMap(
            Map<String, dynamic>.from(data),
          ),
        );
      }
    }

    return communities;
  }
}