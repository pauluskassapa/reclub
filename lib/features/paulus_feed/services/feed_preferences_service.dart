import 'package:shared_preferences/shared_preferences.dart';

class FeedPreferenceState {
  const FeedPreferenceState({required this.likedIds, required this.savedIds});

  final Set<String> likedIds;
  final Set<String> savedIds;
}

class FeedPreferencesService {
  const FeedPreferencesService();

  static const _likedKey = 'feed_liked_ids';
  static const _savedKey = 'feed_saved_ids';

  Future<FeedPreferenceState> load() async {
    final preferences = await SharedPreferences.getInstance();
    return FeedPreferenceState(
      likedIds: Set<String>.from(
        preferences.getStringList(_likedKey) ?? const [],
      ),
      savedIds: Set<String>.from(
        preferences.getStringList(_savedKey) ?? const [],
      ),
    );
  }

  Future<void> save({
    required Set<String> likedIds,
    required Set<String> savedIds,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    await Future.wait([
      preferences.setStringList(_likedKey, likedIds.toList(growable: false)),
      preferences.setStringList(_savedKey, savedIds.toList(growable: false)),
    ]);
  }
}
