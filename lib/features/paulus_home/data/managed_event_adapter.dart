import '../../defrigo_manage_event/models/managed_event.dart';
import '../../daniel_detail/services/supabase_community_service.dart';
import '../models/activity.dart';
import 'nearby_locations.dart';

List<Activity> managedEventsToActivities(List<ManagedEvent> events) {
  return events.map(_toActivity).toList(growable: false);
}

Activity _toActivity(ManagedEvent event) {
  final normalizedLocation = event.location.toLowerCase();
  NearbyLocation? knownLocation;
  for (final location in nearbyLocations) {
    if (normalizedLocation.contains(location.name.toLowerCase())) {
      knownLocation = location;
      break;
    }
  }

  final startsAt = DateTime(
    event.dateTime.year,
    event.dateTime.month,
    event.dateTime.day,
    event.startHour,
  );
  final endsAt = DateTime(
    event.dateTime.year,
    event.dateTime.month,
    event.dateTime.day,
    event.endHour,
  );
  const weekdays = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];
  final startHour = startsAt.hour.toString().padLeft(2, '0');
  final endHour = endsAt.hour.toString().padLeft(2, '0');

  return Activity(
    id: event.id,
    title: event.name,
    category: event.category,
    location: event.location,
    schedule: '${weekdays[startsAt.weekday - 1]}, $startHour.00–$endHour.00',
    imagePath: _imageForCategory(event.category),
    imageUrl: _eventImageUrl(event.imagePath),
    timeGroup: startsAt.weekday >= DateTime.saturday
        ? ActivityTimeGroup.weekend
        : ActivityTimeGroup.weekday,
    participants: event.currentParticipants,
    capacity: event.capacity,
    description: event.description,
    hostUserId: event.hostUserId,
    communityId: event.communityId,
    eventType: event.isCommunityEvent
        ? ActivityEventType.community
        : ActivityEventType.public,
    fee: event.price.round(),
    startsAt: startsAt,
    endsAt: endsAt,
    latitude: event.latitude ?? knownLocation?.latitude,
    longitude: event.longitude ?? knownLocation?.longitude,
  );
}

String? _eventImageUrl(String? imagePath) {
  if (imagePath == null || imagePath.isEmpty) return null;
  if (imagePath.startsWith('http://') || imagePath.startsWith('https://')) {
    return imagePath;
  }
  return '${SupabaseCommunityService.supabaseUrl}/storage/v1/object/public/event-images/${Uri.encodeFull(imagePath)}';
}

String _imageForCategory(String category) {
  return switch (category.toLowerCase()) {
    'sepak bola' || 'futsal' => 'assets/images/futsal.jpg',
    'basket' => 'assets/images/basket.jpg',
    'badminton' => 'assets/images/badminton.jpg',
    'lari' => 'assets/images/running.jpg',
    'voli' => 'assets/images/volleyball.jpg',
    'tenis' => 'assets/images/tennis.jpg',
    'sepeda' => 'assets/images/cycling.jpg',
    'renang' => 'assets/images/swimming.jpg',
    'yoga' => 'assets/images/yoga.jpg',
    'pingpong' => 'assets/images/pingpong.jpg',
    _ => 'assets/images/home_hero.jpg',
  };
}
