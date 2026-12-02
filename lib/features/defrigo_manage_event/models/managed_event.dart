class ManagedEvent {
  const ManagedEvent({
    required this.id,
    required this.name,
    required this.description,
    required this.dateTime,
    required this.startHour,
    required this.endHour,
    this.startMinute = 0,
    this.endMinute = 0,
    required this.location,
    required this.category,
    required this.capacity,
    required this.currentParticipants,
    required this.price,
    required this.eventType,
    required this.hostUserId,
    this.communityId,
    this.imagePath,
    this.latitude,
    this.longitude,
  });

  final String id;
  final String name;
  final String description;
  final DateTime dateTime;
  final int startHour;
  final int startMinute;
  final int endHour;
  final int endMinute;
  final String location;
  final String category;
  final int capacity;
  final int currentParticipants;
  final double price;
  final String eventType;
  final String hostUserId;
  final String? communityId;
  final String? imagePath;
  final double? latitude;
  final double? longitude;

  bool get isCommunityEvent => eventType == 'community';

  factory ManagedEvent.fromMap(Map<String, dynamic> map) {
    final parsedDate = DateTime.parse(
      map['event_date'].toString(),
    );

    return ManagedEvent(
      id: map['id'].toString(),
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      dateTime: DateTime( parsedDate.year, parsedDate.month, parsedDate.day),
      startHour: (map['start_hour'] as num).toInt(),
      startMinute: (map['start_minute'] as num?)?.toInt() ?? 0,
      endHour: (map['end_hour'] as num).toInt(),
      endMinute: (map['end_minute'] as num?)?.toInt() ?? 0,
      location: map['location'] ?? '',
      category: map['category'] ?? '',
      capacity: (map['capacity'] as num).toInt(),
      currentParticipants: (map['current_participants'] as num).toInt(),
      price: (map['price'] as num).toDouble(),
      eventType: map['event_type'] ?? 'public',
      hostUserId: map['host_user_id'] ?? '',
      communityId: map['community_id'],
      imagePath: map['image_path'],
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'category': category,
      'event_type': eventType,
      'community_id': communityId,
      'event_date': '${dateTime.year}-' '${dateTime.month.toString().padLeft(2, '0')}-' '${dateTime.day.toString().padLeft(2, '0')}',
      'start_hour': startHour,
      'start_minute': startMinute,
      'end_hour': endHour,
      'end_minute': endMinute,
      'location': location,
      'latitude': latitude,
      'longitude': longitude,
      'image_path': imagePath,
      'capacity': capacity,
      'price': price,
      'host_user_id': hostUserId,
    };
  }
}