import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../defrigo_manage_event/models/managed_community.dart';
import '../defrigo_manage_event/models/managed_event.dart';
import '../defrigo_manage_event/pages/manage_community_page.dart';
import '../defrigo_manage_event/pages/manage_event_page.dart';
import '../defrigo_manage_event/services/community_service.dart';
import '../alex_registration/registration_page.dart';
import 'data/managed_event_adapter.dart';
import 'data/nearby_locations.dart';
import 'models/activity.dart';
import 'services/device_location_service.dart';
import 'services/managed_event_service.dart';
import '../auth/auth_service.dart';
import '../paulus_feed/feed_page.dart';
import 'widgets/activity_location_filter.dart';
import 'widgets/activity_time_filter.dart';
import 'widgets/featured_section.dart';
import 'widgets/home_bottom_navigation.dart';
import 'widgets/home_header.dart';
import 'widgets/home_promo_card.dart';
import 'widgets/home_search_bar.dart';
import 'widgets/popular_clubs_section.dart';
import 'widgets/sport_shortcut_section.dart';
import '../joan_profile/profile_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    this.userName = 'Teman',
    this.userBio = '',
    this.isGuest = false,
    this.userId,
  });

  final String userName;
  final String userBio;
  final bool isGuest;
  final String? userId;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final ScrollController _homeScroll = ScrollController();
  final GlobalKey _searchKey = GlobalKey();
  final GlobalKey _activitiesKey = GlobalKey();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  int _selectedTab = 0;
  String _searchQuery = '';
  String _selectedCategory = 'Semua';
  ActivityTimeGroup? _selectedTime;
  String? _selectedLocation;
  double _radiusKm = 20;
  NearbyLocation? _deviceLocation;
  bool _isLocating = false;
  List<ManagedEvent> _managedEvents = const [];
  List<Activity> _remoteActivities = const [];
  List<ManagedCommunity> _remoteCommunities = const [];

  @override
  void initState() {
    super.initState();
    _loadRemoteActivities();
    _loadRemoteCommunities();
  }

  @override
  void dispose() {
    _homeScroll.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: HomeBottomNavigation(
        onDestinationSelected: _onDestinationSelected,
        selectedIndex: _selectedTab,
        onSearchPressed: _selectedTab == 0
            ? _showHomeSearch
            : _showSearchUnavailable,
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _selectedTab,
          children: [
            RefreshIndicator(
              onRefresh: _refreshHome,
              child: SingleChildScrollView(
                key: const PageStorageKey('home'),
                controller: _homeScroll,
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  children: [
                    HomeHeader(
                      userName: widget.userName,
                      onNotificationsTap: _showNotifications,
                    ),
                    HomePromoCard(onDiscoverTap: _showHomeSearch),
                    HomeSearchBar(
                      key: _searchKey,
                      controller: _searchController,
                      focusNode: _searchFocusNode,
                      onChanged: (value) {
                        setState(() {
                          _searchQuery = value;
                        });
                      },
                      onClear: () {
                        setState(() {
                          _searchQuery = '';
                        });
                      },
                    ),
                    SportShortcutSection(
                      selectedCategory: _selectedCategory,
                      onCategorySelected: (category) {
                        setState(() => _selectedCategory = category);
                      },
                    ),
                    ActivityTimeFilter(
                      selectedTime: _selectedTime,
                      onTimeSelected: (time) {
                        setState(() {
                          _selectedTime = time;
                        });
                      },
                    ),
                    ActivityLocationFilter(
                      selectedLocation: _selectedLocation,
                      radiusKm: _radiusKm,
                      isUsingDeviceLocation: _deviceLocation != null,
                      deviceLocation: _deviceLocation,
                      isLocating: _isLocating,
                      onUseDeviceLocation: _useDeviceLocation,
                      onClearDeviceLocation: _clearDeviceLocation,
                      onLocationSelected: (location) {
                        setState(() {
                          _selectedLocation = location;
                          _deviceLocation = null;
                        });
                      },
                      onRadiusChanged: (radius) {
                        setState(() => _radiusKm = radius);
                      },
                    ),
                    FeaturedSection(
                      key: _activitiesKey,
                      searchQuery: _searchQuery,
                      selectedCategory: _selectedCategory,
                      selectedTime: _selectedTime,
                      selectedLocation: _selectedLocation,
                      radiusKm: _radiusKm,
                      onClearFilters: _clearHomeFilters,
                      additionalActivities: _additionalActivities,
                      onCreateActivity: _openManageEvents,
                      onJoinActivity: _openRegistration,
                      currentUserId: widget.userId,
                      deviceLocation: _deviceLocation,
                    ),
                    PopularClubsSection(
                      onSportSelected: _showSportActivities,
                      onCreateClub: _showCreateClubHandoff,
                      searchQuery: _searchQuery,
                      selectedCategory: _selectedCategory,
                      selectedLocation: _selectedLocation,
                      radiusKm: _radiusKm,
                      onClearFilters: _clearHomeFilters,
                      deviceLocation: _deviceLocation,
                      communities: _remoteCommunities,
                    ),
                  ],
                ),
              ),
            ),
            const FeedPage(),
          ],
        ),
      ),
    );
  }

  void _showHomeSearch() {
    setState(() => _selectedTab = 0);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final target = _searchKey.currentContext;
      if (target != null) {
        Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 300),
        );
      }
      _searchFocusNode.requestFocus();
    });
  }

  void _showSearchUnavailable() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Pencarian kegiatan tersedia di Beranda.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _onDestinationSelected(int index) {
    if (index == 0 || index == 1) {
      FocusScope.of(context).unfocus();
      setState(() => _selectedTab = index);
      return;
    }

    if (index == 2) {
      showModalBottomSheet<void>(
        context: context,
        builder: (_) => const SafeArea(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.forum_outlined, size: 40),
                SizedBox(height: 12),
                Text('Belum ada percakapan'),
                SizedBox(height: 6),
                Text(
                  'Gabung kegiatan atau klub untuk mulai berdiskusi.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => JoanProfilePage(
          initialName: widget.userName,
          initialBio: widget.userBio,
          isGuest: widget.isGuest,
          authActions: widget.isGuest ? null : const SupabaseAccountAuth(),
        ),
      ),
    );
  }

  void _showNotifications() {
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => const SafeArea(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.notifications_none, size: 40),
              SizedBox(height: 12),
              Text('Belum ada notifikasi'),
            ],
          ),
        ),
      ),
    );
  }

  void _showSportActivities(String category) {
    _clearHomeFilters();
    setState(() => _selectedCategory = category);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _activitiesKey.currentContext;
      if (mounted && target != null) {
        Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 300),
        );
      }
    });
  }

  void _clearHomeFilters() {
    setState(() {
      _searchQuery = '';
      _searchController.clear();
      _selectedCategory = 'Semua';
      _selectedTime = null;
      _selectedLocation = null;
      _deviceLocation = null;
      _radiusKm = 20;
    });
  }

  void _clearDeviceLocation() {
    setState(() => _deviceLocation = null);
  }

  Future<void> _useDeviceLocation() async {
    setState(() => _isLocating = true);
    try {
      final location = await const DeviceLocationService().getCurrentLocation();
      if (!mounted) return;
      setState(() {
        _deviceLocation = location;
        _selectedLocation = null;
      });
    } on DeviceLocationException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  Future<void> _showCreateClubHandoff() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ManageCommunityPage()),
    );
    if (mounted) await _refreshHome();
  }

  Future<void> _openManageEvents() {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ManageEventPage(
          initialEvents: _managedEvents,
          onEventsChanged: _onEventsChanged,
        ),
      ),
    );
  }

  void _onEventsChanged(List<ManagedEvent> events) {
    setState(() => _managedEvents = List.unmodifiable(events));
  }

  List<Activity> get _additionalActivities {
    final activities = [
      ...managedEventsToActivities(
        _managedEvents.where((event) => !event.isCommunityEvent).toList(),
      ),
      ..._remoteActivities,
    ];
    final uniqueActivities = <String, Activity>{};
    for (final activity in activities) {
      final key =
          activity.id ??
          '${activity.title}|${activity.location}|${activity.startsAt?.toIso8601String() ?? activity.schedule}';
      uniqueActivities.putIfAbsent(key, () => activity);
    }
    return uniqueActivities.values.toList(growable: false);
  }

  Future<void> _loadRemoteActivities() async {
    final activities = await const ManagedEventService().fetchActivities();
    if (!mounted) return;
    setState(() => _remoteActivities = activities);
  }

  Future<void> _loadRemoteCommunities() async {
    try {
      final communities = await CommunityService.instance.fetchCommunities();
      if (!mounted) return;
      setState(() => _remoteCommunities = communities);
    } catch (_) {
      // Klub bawaan tetap tersedia jika data komunitas belum dapat dimuat.
    }
  }

  Future<void> _refreshHome() async {
    await Future.wait([_loadRemoteActivities(), _loadRemoteCommunities()]);
  }

  Future<void> _openRegistration(Activity activity) async {
    final startsAt = activity.startsAt ?? DateTime.now();
    final endsAt = activity.endsAt ?? startsAt.add(const Duration(hours: 2));
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RegistrationPage(
          event: ManagedEvent(
            id: activity.id ?? 'home-${activity.title.hashCode}',
            name: activity.title,
            description: activity.description,
            dateTime: DateTime(startsAt.year, startsAt.month, startsAt.day),
            startHour: startsAt.hour,
            endHour: endsAt.hour,
            location: activity.location,
            category: activity.category,
            capacity: activity.capacity,
            currentParticipants: activity.participants,
            price: activity.fee.toDouble(),
            eventType: activity.eventType.name,
            hostUserId: activity.hostUserId ?? '',
            communityId: activity.communityId,
            latitude: activity.latitude,
            longitude: activity.longitude,
          ),
          hostName: activity.hostName,
        ),
      ),
    );
    if (mounted) await _refreshHome();
  }
}
