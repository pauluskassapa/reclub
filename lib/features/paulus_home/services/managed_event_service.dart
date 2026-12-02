import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../daniel_detail/services/supabase_community_service.dart';
import '../data/nearby_locations.dart';
import '../models/activity.dart';

class ManagedEventService {
  const ManagedEventService();

  Future<List<Activity>> fetchActivities() async {
    try {
      final response = await http
          .get(
            Uri.parse(
              '${SupabaseCommunityService.supabaseUrl}/rest/v1/events?select=*&event_type=eq.public',
            ),
            headers: {
              'apikey': SupabaseCommunityService.supabasePublishableKey,
              'Authorization':
                  'Bearer ${SupabaseCommunityService.supabasePublishableKey}',
            },
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode != 200) return const [];

      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! List) return const [];

      return decoded
          .whereType<Map<String, dynamic>>()
          .map(ActivityRemoteMapper.fromJson)
          .whereType<Activity>()
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }
}

class ActivityRemoteMapper {
  const ActivityRemoteMapper._();

  static Activity? fromJson(Map<String, dynamic> json) {
    final title = _text(json, ['name', 'event_name', 'title']);
    if (title.isEmpty) return null;

    final category = _text(json, ['category', 'sport', 'sport_type']);
    final location = _text(json, ['location', 'venue', 'address']);
    final eventDate = _date(json, ['event_date', 'date']);
    final startHour = _optionalNumber(json, ['start_hour']);
    final endHour = _optionalNumber(json, ['end_hour']);
    final startsAt =
        _date(json, ['starts_at', 'start_at', 'date_time']) ??
        _atHour(eventDate, startHour);
    final endsAt =
        _date(json, ['ends_at', 'end_at', 'end_date_time']) ??
        _atHour(eventDate, endHour);
    final eventType = _text(json, ['event_type', 'type']).toLowerCase();

    final fallbackLocation = _locationCoordinates(location);
    return Activity(
      id: _text(json, ['id']).isEmpty ? null : _text(json, ['id']),
      title: title,
      description: _text(json, ['description', 'details']),
      category: category.isEmpty ? 'Olahraga' : category,
      location: location.isEmpty ? 'Lokasi menyusul' : location,
      schedule: _schedule(startsAt, endsAt),
      imagePath: _imageForCategory(category),
      imageUrl: _eventImageUrl(_text(json, ['image_url', 'image_path'])),
      timeGroup:
          startsAt?.weekday == DateTime.saturday ||
              startsAt?.weekday == DateTime.sunday
          ? ActivityTimeGroup.weekend
          : ActivityTimeGroup.weekday,
      participants: _number(json, ['participants', 'participant_count']),
      capacity: _number(json, ['capacity', 'max_participants']),
      hostName:
          _text(json, ['host_name', 'creator_name', 'organizer_name']).isEmpty
          ? 'Komunitas RECLUB'
          : _text(json, ['host_name', 'creator_name', 'organizer_name']),
      hostUserId: _nullableText(json, ['host_user_id']),
      communityId: _nullableText(json, ['community_id']),
      eventType: eventType == 'community'
          ? ActivityEventType.community
          : ActivityEventType.public,
      fee: _number(json, ['fee', 'price', 'registration_fee']),
      startsAt: startsAt,
      endsAt: endsAt,
      latitude:
          _decimal(json, ['latitude', 'lat']) ?? fallbackLocation?.latitude,
      longitude:
          _decimal(json, ['longitude', 'lng', 'long']) ??
          fallbackLocation?.longitude,
    );
  }

  static String _text(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key]?.toString().trim() ?? '';
      if (value.isNotEmpty) return value;
    }
    return '';
  }

  static String? _nullableText(Map<String, dynamic> json, List<String> keys) {
    final value = _text(json, keys);
    return value.isEmpty ? null : value;
  }

  static int _number(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value is num) return value.round();
      final parsed = int.tryParse(value?.toString() ?? '');
      if (parsed != null) return parsed;
    }
    return 0;
  }

  static int? _optionalNumber(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value is num) return value.toInt();
      final parsed = int.tryParse(value?.toString() ?? '');
      if (parsed != null) return parsed;
    }
    return null;
  }

  static DateTime? _atHour(DateTime? date, int? hour) {
    if (date == null || hour == null) return null;
    return DateTime(date.year, date.month, date.day, hour);
  }

  static double? _decimal(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value is num) return value.toDouble();
      final parsed = double.tryParse(value?.toString() ?? '');
      if (parsed != null) return parsed;
    }
    return null;
  }

  static DateTime? _date(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final parsed = DateTime.tryParse(json[key]?.toString() ?? '');
      if (parsed != null) return parsed.toLocal();
    }
    return null;
  }

  static String _schedule(DateTime? startsAt, DateTime? endsAt) {
    if (startsAt == null) return 'Jadwal menyusul';
    const weekdays = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    final start =
        '${startsAt.hour.toString().padLeft(2, '0')}.${startsAt.minute.toString().padLeft(2, '0')}';
    final end = endsAt == null
        ? ''
        : '–${endsAt.hour.toString().padLeft(2, '0')}.${endsAt.minute.toString().padLeft(2, '0')}';
    return '${weekdays[startsAt.weekday - 1]}, $start$end';
  }

  static String _imageForCategory(String category) {
    return switch (category.toLowerCase()) {
      'sepak bola' || 'futsal' => 'assets/images/futsal.jpg',
      'basket' => 'assets/images/basket.jpg',
      'badminton' => 'assets/images/badminton.jpg',
      'lari' => 'assets/images/running.jpg',
      'voli' || 'volleyball' => 'assets/images/volleyball.jpg',
      'tenis' => 'assets/images/tennis.jpg',
      'sepeda' => 'assets/images/cycling.jpg',
      'renang' => 'assets/images/swimming.jpg',
      'yoga' => 'assets/images/yoga.jpg',
      'pingpong' => 'assets/images/pingpong.jpg',
      _ => 'assets/images/home_hero.jpg',
    };
  }

  static String? _eventImageUrl(String imagePath) {
    if (imagePath.isEmpty) return null;
    if (imagePath.startsWith('http://') || imagePath.startsWith('https://')) {
      return imagePath;
    }
    return '${SupabaseCommunityService.supabaseUrl}/storage/v1/object/public/event-images/${Uri.encodeFull(imagePath)}';
  }

  static NearbyLocation? _locationCoordinates(String location) {
    final normalized = location.toLowerCase();
    for (final item in nearbyLocations) {
      if (normalized.contains(item.name.toLowerCase())) return item;
    }
    if (normalized.contains('senayan') ||
        normalized.contains('gelora bung karno')) {
      return nearbyLocations.last;
    }
    if (normalized.contains('jakarta')) return nearbyLocations.first;
    return null;
  }
}
