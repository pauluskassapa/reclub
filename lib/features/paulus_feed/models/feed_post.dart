class FeedPost {
  const FeedPost({
    required this.id,
    required this.club,
    required this.initials,
    required this.category,
    required this.title,
    required this.message,
    required this.imagePath,
    this.imageUrl,
    required this.likes,
  });

  final String id;
  final String club;
  final String initials;
  final String category;
  final String title;
  final String message;
  final String imagePath;
  final String? imageUrl;
  final int likes;

  factory FeedPost.fromJson(Map<String, dynamic> json) {
    String text(String key, [String fallback = '']) =>
        json[key]?.toString().trim().isNotEmpty == true
        ? json[key].toString().trim()
        : fallback;
    int number(String key) {
      final value = json[key];
      if (value is num) return value.toInt();
      return int.tryParse(value?.toString() ?? '') ?? 0;
    }

    return FeedPost(
      id: text('id', 'feed-${DateTime.now().microsecondsSinceEpoch}'),
      club: text('club', 'Komunitas RECLUB'),
      initials: text('initials', 'RC'),
      category: text('category', 'Olahraga'),
      title: text('title', 'Kabar komunitas'),
      message: text('message'),
      imagePath: text('image_path', 'assets/images/home_hero.jpg'),
      imageUrl: text('image_url').isEmpty ? null : text('image_url'),
      likes: number('likes'),
    );
  }
}
