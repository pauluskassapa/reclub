enum ActivityTimeGroup { weekday, weekend }

class Activity {
  const Activity({
    required this.title,
    required this.category,
    required this.location,
    required this.schedule,
    required this.imagePath,
    required this.timeGroup,
    required this.participants,
    required this.capacity,
    this.id,
    this.description = '',
    this.hostName = 'Komunitas RECLUB',
    this.hostUserId,
    this.communityId,
    this.eventType = ActivityEventType.public,
    this.fee = 0,
    this.startsAt,
    this.endsAt,
    this.latitude,
    this.longitude,
    this.imageUrl,
  });

  final String title;
  final String category;
  final String location;
  final String schedule;
  final String imagePath;
  final ActivityTimeGroup timeGroup;
  final int participants;
  final int capacity;
  final String? id;
  final String description;
  final String hostName;
  final String? hostUserId;
  final String? communityId;
  final ActivityEventType eventType;
  final int fee;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final double? latitude;
  final double? longitude;
  final String? imageUrl;
}

enum ActivityEventType { public, community }
