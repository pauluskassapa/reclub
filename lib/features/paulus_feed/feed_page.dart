import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'models/feed_post.dart';
import 'services/feed_service.dart';
import 'services/feed_preferences_service.dart';
import 'widgets/feed_post_card.dart';
import 'widgets/create_feed_page.dart';

class FeedPage extends StatefulWidget {
  const FeedPage({super.key, this.service = const FeedService()});

  final FeedService service;

  @override
  State<FeedPage> createState() => _FeedPageState();
}

class _FeedPageState extends State<FeedPage> {
  List<FeedPost> _posts = [];
  bool _loading = true;
  bool _failed = false;
  bool _savedOnly = false;
  final Set<String> _likedIds = {};
  final Set<String> _savedIds = {};
  final FeedPreferencesService _preferences = const FeedPreferencesService();

  @override
  void initState() {
    super.initState();
    _loadPosts();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    try {
      final state = await _preferences.load();
      if (!mounted) return;
      setState(() {
        _likedIds
          ..clear()
          ..addAll(state.likedIds);
        _savedIds
          ..clear()
          ..addAll(state.savedIds);
      });
    } catch (_) {}
  }

  Future<void> _savePreferences() async {
    try {
      await _preferences.save(likedIds: _likedIds, savedIds: _savedIds);
    } catch (_) {}
  }

  Future<void> _loadPosts() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final posts = await widget.service.fetchPosts();
      if (!mounted) return;
      setState(() {
        _posts = posts;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _failed = true;
        _loading = false;
      });
    }
  }

  Future<void> _createPost() async {
    final sent = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CreateFeedPage(service: widget.service),
      ),
    );
    if (!mounted || sent != true) return;
    await _loadPosts();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Postingan terkirim. Feed sudah diperbarui dan menunggu persetujuan pengelola.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visiblePosts = _posts
        .where((post) => !_savedOnly || _savedIds.contains(post.id))
        .toList();
    return RefreshIndicator(
      onRefresh: () async {
        if (!_loading) await _loadPosts();
      },
      child: ListView(
        key: const PageStorageKey('feed'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        children: [
          const Text(
            'Feed',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: AppColors.text,
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _createPost,
              icon: const Icon(Icons.edit_square),
              label: const Text('Buat postingan'),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Kabar dari komunitas olahraga',
            style: TextStyle(color: AppColors.mutedText),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Semua'),
                selected: !_savedOnly,
                onSelected: (_) => setState(() => _savedOnly = false),
              ),
              ChoiceChip(
                label: Text('Tersimpan (${_savedIds.length})'),
                selected: _savedOnly,
                onSelected: (_) => setState(() => _savedOnly = true),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_savedOnly &&
              visiblePosts.isEmpty &&
              !_loading &&
              !_failed &&
              _posts.isNotEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Belum ada postingan tersimpan. Ketuk ikon simpan pada postingan.',
              ),
            ),
          if (_loading) const LinearProgressIndicator(),
          if (_failed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Column(
                children: [
                  const Icon(
                    Icons.cloud_off_outlined,
                    color: AppColors.mutedText,
                  ),
                  const SizedBox(height: 8),
                  const Text('Feed belum bisa dimuat. Coba lagi sebentar.'),
                  TextButton(
                    onPressed: _loadPosts,
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            ),
          if (!_loading && !_failed && _posts.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Text(
                'Belum ada kabar komunitas. Tarik ke bawah untuk memperbarui.',
                textAlign: TextAlign.center,
              ),
            ),
          ...visiblePosts.map(
            (post) => FeedPostCard(
              key: ValueKey(post.id),
              club: post.club,
              initials: post.initials,
              category: post.category,
              title: post.title,
              message: post.message,
              imagePath: post.imagePath,
              imageUrl: post.imageUrl,
              likes: post.likes,
              liked: _likedIds.contains(post.id),
              saved: _savedIds.contains(post.id),
              onLike: () {
                setState(() {
                  if (!_likedIds.remove(post.id)) _likedIds.add(post.id);
                });
                _savePreferences();
              },
              onSave: () {
                setState(() {
                  if (!_savedIds.remove(post.id)) _savedIds.add(post.id);
                });
                _savePreferences();
              },
            ),
          ),
        ],
      ),
    );
  }
}
