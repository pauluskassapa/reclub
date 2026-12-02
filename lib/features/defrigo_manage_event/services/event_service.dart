import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/managed_event.dart';

class EventService {
  EventService._();

  static final EventService instance = EventService._();

  final SupabaseClient _client = Supabase.instance.client;

  static const String _tableName = 'events';
  static const String _bucketName = 'event-images';

  String get _userId {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception(
        'Silakan login terlebih dahulu untuk mengelola kegiatan.',
      );
    }

    return user.id;
  }

  Future<List<ManagedEvent>> fetchEvents() async {
    final response = await _client
        .from(_tableName)
        .select()
        .order('event_date')
        .order('start_hour')
        .order('start_minute');

    return (response as List)
        .map(
          (item) => ManagedEvent.fromMap(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList();
  }

  Future<List<ManagedEvent>> fetchMyEvents() async {
    final response = await _client
        .from(_tableName)
        .select()
        .eq('host_user_id', _userId)
        .order('created_at', ascending: false);

    return (response as List)
        .map(
          (item) => ManagedEvent.fromMap(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList();
  }

  Future<String> uploadEventImage(XFile image) async {
    final userId = _userId;
    final Uint8List bytes = await image.readAsBytes();

    final extension = image.name.contains('.')
        ? image.name.split('.').last.toLowerCase()
        : 'jpg';

    final filePath = '$userId/${DateTime.now().millisecondsSinceEpoch}.$extension';

    await _client.storage.from(_bucketName).uploadBinary(
          filePath,
          bytes,
          fileOptions: FileOptions(
            upsert: true,
            contentType: image.mimeType ?? 'image/jpeg',
          ),
        );

    return filePath;
  }

  String getPublicImageUrl(String? imagePath) {
    if (imagePath == null || imagePath.isEmpty) {
      return '';
    }

    return _client.storage
        .from(_bucketName)
        .getPublicUrl(imagePath);
  }

  Future<ManagedEvent> createEvent({
    required String name,
    required String description,
    required String category,
    required DateTime date,
    required int startHour,
    required int startMinute,
    required int endHour,
    required int endMinute,
    required String location,
    required int capacity,
    required double price,
    required String eventType,
    String? communityId,
    String? imagePath,
    double? latitude,
    double? longitude,
  }) async {
    final userId = _userId;

    final startTime = startHour * 60 + startMinute;
    final endTime = endHour * 60 + endMinute;

    if (endTime <= startTime) {
      throw Exception('Jam selesai harus lebih besar dari jam mulai.');
    }

    if (capacity < 1) {
      throw Exception('Kapasitas minimal 1 orang.');
    }

    if (price < 0) {
      throw Exception('Harga tidak boleh negatif.');
    }

    if (eventType == 'community' && communityId == null) {
      throw Exception('Pilih komunitas terlebih dahulu.');
    }

    final payload = {
      'name': name.trim(),
      'description': description.trim(),
      'category': category,
      'event_type': eventType,
      'community_id': communityId,
      'event_date': '${date.year}-' '${date.month.toString().padLeft(2, '0')}-' '${date.day.toString().padLeft(2, '0')}',
      'start_hour': startHour,
      'start_minute': startMinute,
      'end_hour': endHour,
      'end_minute': endMinute,
      'location': location.trim(),
      'latitude': latitude,
      'longitude': longitude,
      'image_path': imagePath,
      'capacity': capacity,
      'price': price,
      'host_user_id': userId,
    };

    final response = await _client
        .from(_tableName)
        .insert(payload)
        .select()
        .single();

    return ManagedEvent.fromMap(response);
  }

  Future<void> updateEvent({
    required String eventId,
    required Map<String, dynamic> changes,
  }) async {
    await _client
        .from(_tableName)
        .update(changes)
        .eq('id', eventId)
        .eq('host_user_id', _userId);
  }

  Future<void> deleteEvent(String eventId) async {
    await _client
        .from(_tableName)
        .delete()
        .eq('id', eventId)
        .eq('host_user_id', _userId);
  }
}