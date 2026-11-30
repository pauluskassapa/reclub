class ManagedCommunity {
  const ManagedCommunity({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.location,
    required this.createdBy,
    this.imagePath,
    this.latitude,
    this.longitude,
  });

  final String id;
  final String name;
  final String category;
  final String description;
  final String location;
  final String createdBy;
  final String? imagePath;
  final double? latitude;
  final double? longitude;

  factory ManagedCommunity.fromMap(Map<String, dynamic> map) {
    return ManagedCommunity(
      id: map['id'].toString(),
      name: map['name'] ?? '',
      category: map['category'] ?? '',
      description: map['description'] ?? '',
      location: map['location'] ?? '',
      createdBy: map['created_by'] ?? '',
      imagePath: map['image_path'],
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
    );
  }
}
