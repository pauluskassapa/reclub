import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../alex_registration/registration_page.dart';
import '../../../defrigo_manage_event/models/managed_event.dart';
import '../../../defrigo_manage_event/pages/manage_event_page.dart';
import '../../../defrigo_manage_event/services/community_service.dart';
import '../../../defrigo_manage_event/services/event_service.dart';
import '../../models/club.dart';
import '../detail_community_chat.dart';
import 'club_activities_section.dart';
import 'header.dart';
import 'join_botton.dart';
import 'proflie.dart';
import 'stats_row.dart';

class ClubDetailPage extends StatefulWidget {
  const ClubDetailPage({
    super.key,
    required this.club,
  });

  final Club club;
  factory ClubDetailPage.fromClubName(String clubName, {Key? key}) {
    return ClubDetailPage(
      key: key,
      club: Club.findByName(clubName),
    );
  }

  @override
  State<ClubDetailPage> createState() => _ClubDetailPageState();
}

class _ClubDetailPageState extends State<ClubDetailPage> {
  static final Set<String> _localJoinedClubKeys = <String>{};
  static final Set<String> _localBookmarkedClubKeys = <String>{};

  bool _isBookmarked = false;
  bool _isMember = false;
  bool _isClubManager = false;
  bool _isLoadingClubData = false;
  String? _resolvedCommunityId;
  int? _remoteMemberCount;
  List<ManagedEvent> _clubEvents = const [];

  String get _clubStorageKey =>
      (widget.club.communityId ?? widget.club.name).trim().toLowerCase();

  @override
  void initState() {
    super.initState();
    _resolvedCommunityId = widget.club.communityId;
    _isMember = _localJoinedClubKeys.contains(_clubStorageKey);
    _isBookmarked = _localBookmarkedClubKeys.contains(_clubStorageKey);
    _loadClubData();
  }

  String? _currentUserIdOrNull() {
    try {
      return Supabase.instance.client.auth.currentUser?.id;
    } catch (_) {
      return null;
    }
  }

  /// Mengecek apakah waktu selesai kegiatan sudah melewati waktu saat ini dalam O(1).
  bool _isEventExpired(ManagedEvent event) {
    final endsAt = DateTime(
      event.dateTime.year,
      event.dateTime.month,
      event.dateTime.day,
      event.endHour,
      event.endMinute,
    );
    return endsAt.isBefore(DateTime.now());
  }

  Future<void> _loadClubData() async {
    if (!mounted) return;
    setState(() => _isLoadingClubData = true);

    try {
      var communityId = _resolvedCommunityId;
      if (communityId == null) {
        final communities = await CommunityService.instance.fetchCommunities();
        final normalizedName = widget.club.name.trim().toLowerCase();
        for (final community in communities) {
          if (community.name.trim().toLowerCase() == normalizedName) {
            communityId = community.id;
            break;
          }
        }
      }

      if (communityId == null) {
        if (!mounted) return;
        setState(() => _isLoadingClubData = false);
        return;
      }

      final results = await Future.wait([
        CommunityService.instance.fetchMembers(communityId),
        EventService.instance.fetchEvents(),
      ]);

      final members = results[0] as List<Map<String, dynamic>>;
      final allEvents = results[1] as List<ManagedEvent>;
      final clubOnlyEvents = allEvents
          .where(
            (event) =>
                event.isCommunityEvent &&
                event.communityId == communityId &&
                !_isEventExpired(event),
          )
          .toList(growable: false);

      final userId = _currentUserIdOrNull();
      var isMember = _isMember;
      var isManager = false;
      if (userId != null) {
        isMember = false;
        for (final member in members) {
          if (member['user_id']?.toString() == userId) {
            isMember = true;
            final role = (member['role'] ?? '').toString().toLowerCase();
            if (role == 'owner' || role == 'admin') {
              isManager = true;
            }
            break;
          }
        }
      }

      if (!mounted) return;
      setState(() {
        _resolvedCommunityId = communityId;
        _remoteMemberCount = members.length;
        _isMember = isMember;
        _isClubManager = isManager;
        _clubEvents = clubOnlyEvents;
        _isLoadingClubData = false;
      });
      if (userId != null) {
        if (isMember) {
          _localJoinedClubKeys.add(_clubStorageKey);
        } else {
          _localJoinedClubKeys.remove(_clubStorageKey);
        }
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingClubData = false);
    }
  }

  Future<void> _toggleMembership() async {
    final communityId = _resolvedCommunityId;
    final userId = _currentUserIdOrNull();
    final targetJoin = !_isMember;

    if (!targetJoin) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Keluar dari Klub?'),
          content: Text(
            'Apakah kamu yakin ingin membatalkan keanggotaan di ${widget.club.name}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red.shade600,
              ),
              child: const Text('Keluar'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    if (targetJoin) {
      _localJoinedClubKeys.add(_clubStorageKey);
    } else {
      _localJoinedClubKeys.remove(_clubStorageKey);
    }

    setState(() {
      _isMember = targetJoin;
      if (_remoteMemberCount != null) {
        _remoteMemberCount =
            (_remoteMemberCount! + (targetJoin ? 1 : -1)).clamp(0, 999999);
      }
    });

    if (communityId != null && userId != null) {
      try {
        if (targetJoin) {
          await CommunityService.instance.joinCommunity(communityId);
        } else {
          await CommunityService.instance.leaveCommunity(communityId);
        }
      } catch (_) {
        if (targetJoin) {
          _localJoinedClubKeys.remove(_clubStorageKey);
        } else {
          _localJoinedClubKeys.add(_clubStorageKey);
        }
        if (!mounted) return;
        setState(() {
          _isMember = !targetJoin;
          if (_remoteMemberCount != null) {
            _remoteMemberCount =
                (_remoteMemberCount! + (targetJoin ? -1 : 1)).clamp(0, 999999);
          }
        });
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text(
                'Gagal memperbarui keanggotaan klub. Coba lagi nanti.',
              ),
              behavior: SnackBarBehavior.floating,
            ),
          );
        return;
      }
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            _isMember
                ? 'Selamat datang! Kamu resmi bergabung di ${widget.club.name}.'
                : 'Keanggotaan di ${widget.club.name} telah dibatalkan.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _openCreateClubActivity() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ManageEventPage(
          onEventsChanged: (events) {
            final communityId = _resolvedCommunityId;
            if (communityId == null || !mounted) return;
            final filtered = events
                .where(
                  (event) =>
                      event.isCommunityEvent &&
                      event.communityId == communityId &&
                      !_isEventExpired(event),
                )
                .toList(growable: false);
            setState(() => _clubEvents = filtered);
          },
        ),
      ),
    );
    if (mounted) {
      await _loadClubData();
    }
  }

  Future<void> _handleJoinClubActivity(ManagedEvent event) async {
    if (_isEventExpired(event)) {
      setState(() {
        _clubEvents = _clubEvents
            .where((item) => item.id != event.id && !_isEventExpired(item))
            .toList(growable: false);
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Waktu kegiatan ini sudah berakhir.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }

    if (!_isMember) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Gabung ke ${widget.club.name} dulu untuk ikut kegiatan khusus klub.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RegistrationPage(
          event: event,
          hostName: widget.club.name,
          isClubMember: true,
        ),
      ),
    );
    if (mounted) {
      await _loadClubData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final club = widget.club;
    final currentMembers =
        _remoteMemberCount ?? (club.memberCount + (_isMember ? 1 : 0));
    final bool canCreateActivity = _isClubManager;

    return Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: ClubJoinBottomBar(
        clubName: club.name,
        isMember: _isMember,
        accentColor: club.accentColor,
        sportIcon: club.sportIcon,
        onToggleMembership: _toggleMembership,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            ClubBannerHeader(
              club: club,
              isBookmarked: _isBookmarked,
              onBackTap: () {
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                }
              },
              onBookmarkTap: () {
                setState(() {
                  _isBookmarked = !_isBookmarked;
                  if (_isBookmarked) {
                    _localBookmarkedClubKeys.add(_clubStorageKey);
                  } else {
                    _localBookmarkedClubKeys.remove(_clubStorageKey);
                  }
                });
              },
            ),
            ClubStatsRow(
              memberCount: currentMembers,
              rating: club.rating,
              weeklySessions: club.weeklySessions,
              accentColor: club.accentColor,
            ),
            ClubProfileSection(club: club),
            ClubActivitiesSection(
              clubName: club.name,
              events: _clubEvents
                  .where((event) => !_isEventExpired(event))
                  .toList(growable: false),
              isLoading: _isLoadingClubData,
              isMember: _isMember,
              canCreateActivity: canCreateActivity,
              onCreateActivity: _openCreateClubActivity,
              onJoinActivity: _handleJoinClubActivity,
            ),
            const SizedBox(height: 6),
            DetailCommunityChatCard(
              activityTitle: 'Klub: ${club.name}',
              clubName: club.name,
              currentUserRole: _isMember ? 'Anggota Klub' : 'Pengunjung',
              isJoined: _isMember,
            ),
          ],
        ),
      ),
    );
  }
}