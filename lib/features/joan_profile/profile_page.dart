import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../auth/auth_page.dart';
import '../auth/auth_service.dart';
import '../daniel_detail/services/supabase_participant_service.dart';
import 'models/profile_activity.dart';
import 'widgets/activity_history_card.dart';
import 'widgets/profile_edit_dialog.dart';
import 'widgets/profile_edit_menu.dart';
import 'widgets/profile_info_card.dart';
import 'widgets/profile_tabs.dart';

class JoanProfilePage extends StatefulWidget {
  const JoanProfilePage({
    super.key,
    this.initialName = 'Joan Pratama',
    this.initialBio = 'Pecinta olahraga dan kenalan baru',
    this.authActions,
    this.isGuest = false,
  });

  final String initialName;
  final String initialBio;
  final AccountAuthActions? authActions;
  final bool isGuest;

  @override
  State<JoanProfilePage> createState() => _JoanProfilePageState();
}

class _JoanProfilePageState extends State<JoanProfilePage> {
  late String _name;
  late String _bio;
  int _selectedTab = 0;
  List<ProfileActivity> _activities = const [];
  bool _isLoadingActivities = true;

  @override
  void initState() {
    super.initState();
    _name = widget.initialName;
    _bio = widget.initialBio;
    _loadActivities();
  }

  Future<void> _loadActivities() async {
    List<Map<String, dynamic>> rows = const [];
    try {
      rows = await SupabaseParticipantService.instance.fetchUserActivities();
    } catch (_) {
      // Guest previews and widget contexts may not have Supabase initialized.
    }
    if (!mounted) return;
    setState(() {
      _activities = rows.map(_profileActivityFromRow).toList(growable: false);
      _isLoadingActivities = false;
    });
  }

  ProfileActivity _profileActivityFromRow(Map<String, dynamic> row) {
    final sport = row['category']?.toString().trim();
    final date =
        DateTime.tryParse(row['activity_date']?.toString() ?? '') ??
        DateTime.tryParse(row['created_at']?.toString() ?? '') ??
        DateTime.now();
    final normalizedSport = (sport == null || sport.isEmpty)
        ? 'Olahraga'
        : sport;
    return ProfileActivity(
      title: row['activity_title']?.toString() ?? 'Kegiatan',
      location:
          (row['activity_location']?.toString().trim().isNotEmpty ?? false)
          ? row['activity_location'].toString()
          : 'Lokasi belum tersedia',
      date: date,
      sport: normalizedSport,
      icon: _sportIcon(normalizedSport),
    );
  }

  IconData _sportIcon(String sport) {
    final normalized = sport.toLowerCase();
    if (normalized.contains('basket')) return Icons.sports_basketball_rounded;
    if (normalized.contains('badminton') || normalized.contains('tenis')) {
      return Icons.sports_tennis_rounded;
    }
    if (normalized.contains('renang')) return Icons.pool_rounded;
    if (normalized.contains('sepeda')) return Icons.directions_bike_rounded;
    return Icons.sports_soccer_rounded;
  }

  int get _upcomingActivityCount =>
      _activities.where((activity) => activity.isUpcoming).length;

  int get _completedActivityCount =>
      _activities.where((activity) => !activity.isUpcoming).length;

  int get _sportCount =>
      _activities.map((activity) => activity.sport).toSet().length;

  Future<void> _editProfile() async {
    final result = await showDialog<(String, String)>(
      context: context,
      builder: (_) => ProfileEditDialog(name: _name, bio: _bio),
    );
    if (result != null && result.$1.isNotEmpty && mounted) {
      if (widget.authActions != null) {
        try {
          await widget.authActions!.updateProfile(
            username: result.$1,
            bio: result.$2,
          );
        } on AuthException catch (error) {
          if (mounted) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(error.message)));
          }
          return;
        } catch (_) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Profil gagal disimpan. Coba lagi.'),
              ),
            );
          }
          return;
        }
      }
      setState(() {
        _name = result.$1;
        _bio = result.$2;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final showingUpcoming = _selectedTab == 0;
    final activities = showingUpcoming
        ? _activities.where((activity) => activity.isUpcoming).toList()
        : _activities.where((activity) => !activity.isUpcoming).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text(
          'Profil Saya',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          if (widget.isGuest)
            TextButton(onPressed: _openAuth, child: const Text('Masuk'))
          else
            IconButton(
              tooltip: 'Keluar akun',
              onPressed: _signOut,
              icon: const Icon(Icons.logout_rounded),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          ProfileInfoCard(
            name: _name,
            bio: _bio,
            upcomingCount: _upcomingActivityCount,
            completedCount: _completedActivityCount,
            sportCount: _sportCount,
          ),
          const SizedBox(height: 16),
          if (widget.isGuest)
            OutlinedButton.icon(
              onPressed: _openAuth,
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: const Text('Masuk atau daftar untuk mengedit profil'),
            )
          else
            ProfileEditMenu(onEdit: _editProfile),
          const SizedBox(height: 26),
          ProfileTabs(
            selectedIndex: _selectedTab,
            onSelected: (index) => setState(() => _selectedTab = index),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              showingUpcoming
                  ? 'Kegiatan mendatang'
                  : 'Kegiatan yang sudah diikuti',
              style: const TextStyle(
                color: AppColors.text,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          if (_isLoadingActivities)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (activities.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Column(
                children: [
                  Icon(
                    Icons.event_note_rounded,
                    size: 40,
                    color: AppColors.mutedText,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Belum ada riwayat kegiatan.',
                    style: TextStyle(color: AppColors.mutedText),
                  ),
                ],
              ),
            )
          else
            for (final activity in activities)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: ActivityHistoryCard(activity: activity),
              ),
        ],
      ),
    );
  }

  Future<void> _signOut() async {
    final shouldSignOut = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari RECLUB?'),
        content: const Text('Kamu perlu masuk lagi untuk membuka akun.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (shouldSignOut != true || !mounted) return;

    try {
      await (widget.authActions ?? const SupabaseAccountAuth()).signOut();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const AuthPage()),
        (_) => false,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Gagal keluar. Coba lagi.')));
    }
  }

  void _openAuth() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const AuthPage()),
      (_) => false,
    );
  }
}
