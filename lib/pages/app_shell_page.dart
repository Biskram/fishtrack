import 'package:flutter/material.dart';

import '../utils/constants.dart';
import '../services/app_state.dart';
import '../services/app_shell_actions.dart';
import 'catch_page.dart';
import 'community_page.dart';
import 'history_hub_page.dart';
import 'home_page.dart';
import 'map_page.dart';
import 'profile_page.dart';
import 'notifications_page.dart';
import 'friends_page.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/app_toast.dart';

class AppShellScope extends InheritedWidget {
  final void Function({String? postId}) openFeed;
  final void Function({String? waterName, double? lat, double? lng}) openMap;

  const AppShellScope({
    required this.openFeed,
    required this.openMap,
    required super.child,
    super.key,
  });

  static AppShellScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppShellScope>();
    if (scope != null) return scope;
    // Routes pushed above `AppShellPage` are not descendants of this scope.
    // Fall back to global actions to avoid crashing in edge cases.
    return AppShellScope(
      openFeed: ({String? postId}) =>
          AppShellActions.openFeed?.call(postId: postId),
      openMap: ({String? waterName, double? lat, double? lng}) =>
          AppShellActions.openMap?.call(
            waterName: waterName,
            lat: lat,
            lng: lng,
          ),
      child: const SizedBox.shrink(),
    );
  }

  @override
  bool updateShouldNotify(AppShellScope oldWidget) => false;
}

class AppShellPage extends StatefulWidget {
  final int initialIndex;

  const AppShellPage({super.key, this.initialIndex = 0});

  @override
  State<AppShellPage> createState() => _AppShellPageState();
}

class _AppShellPageState extends State<AppShellPage> {
  int _index = 0;
  final GlobalKey<CommunityPageState> _communityKey =
      GlobalKey<CommunityPageState>();
  final GlobalKey<MapPageState> _mapKey = GlobalKey<MapPageState>();

  static const _titles = <String>[
    'FishTrack',
    'Dodaj rybę',
    'Historia',
    'Społeczność',
    'Znajomi',
  ];

  late final List<Widget?> _tabs;
  late final List<Widget Function()> _tabBuilders;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex.clamp(0, 4);
    _tabs = List<Widget?>.filled(5, null);
    _tabBuilders = <Widget Function()>[
      () => const HomePage(),
      () => const CatchPage(),
      () => const HistoryHubPage(),
      () => CommunityPage(key: _communityKey),
      () => const FriendsPage(),
    ];
    _ensureTabBuilt(_index);

    AppShellActions.openFeed = openFeed;
    AppShellActions.openMap = openMap;
    AppShellActions.openHome = openHome;
    AppShellActions.overlayContext = context;
    AppShellActions.showCatchSavedOverlay = ({
      required String title,
      required String message,
      required String asset,
      Duration duration = const Duration(seconds: 5),
    }) {
      return showCenterOverlay(
        context,
        title: title,
        message: message,
        asset: asset,
        duration: duration,
        showCloseButton: false,
      );
    };
  }

  @override
  void dispose() {
    if (AppShellActions.openFeed == openFeed) AppShellActions.openFeed = null;
    if (AppShellActions.openMap == openMap) AppShellActions.openMap = null;
    if (AppShellActions.openHome == openHome) AppShellActions.openHome = null;
    if (AppShellActions.overlayContext == context) {
      AppShellActions.overlayContext = null;
    }
    AppShellActions.showCatchSavedOverlay = null;
    super.dispose();
  }

  void _ensureTabBuilt(int index) {
    _tabs[index] ??= _tabBuilders[index]();
  }

  void _openProfile() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const ProfilePage()));
  }

  Future<void> _openNotifications() {
    return Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const NotificationsPage()));
  }

  void openFeed({String? postId}) {
    _ensureTabBuilt(3);
    setState(() => _index = 3);
    if (postId == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _communityKey.currentState?.jumpToPost(postId);
    });
  }

  void openMap({String? waterName, double? lat, double? lng}) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => MapPage(key: _mapKey)));
    if (waterName == null || lat == null || lng == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _mapKey.currentState?.focusOnWater(name: waterName, lat: lat, lng: lng);
    });
  }

  void openHome() {
    _ensureTabBuilt(0);
    setState(() => _index = 0);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    if (!state.ready) {
      return const Scaffold(
        body: SafeArea(child: Center(child: CircularProgressIndicator())),
      );
    }

    final active = false;

    return AppShellScope(
      openFeed: openFeed,
      openMap: openMap,
      child: Scaffold(
        appBar: AppBar(
          title: Text(_titles[_index]),
          actions: [
            IconButton(
              tooltip: 'Powiadomienia',
              icon: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Icon(Icons.notifications_none),
                  if (state.unreadNotifications > 0)
                    Positioned(
                      right: -2,
                      top: -2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.redAccent,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: AppColors.background,
                            width: 2,
                          ),
                        ),
                        child: Text(
                          state.unreadNotifications > 99
                              ? '99+'
                              : '${state.unreadNotifications}',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              onPressed: () async {
                final app = AppStateScope.of(context);
                await _openNotifications();
                if (!mounted) return;
                await app.refreshNotifications();
              },
            ),
            IconButton(
              tooltip: 'Profil',
              icon: const Icon(Icons.person_outline),
              onPressed: _openProfile,
            ),
            const SizedBox(width: 4),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              if (!state.backendOnline)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444).withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFFEF4444).withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.cloud_off, color: Color(0xFFEF4444)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            state.initError ?? 'Backend offline',
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Expanded(
                child: IndexedStack(
                  index: _index,
                  children: List.generate(
                    _tabs.length,
                    (i) => _tabs[i] ?? const SizedBox.shrink(),
                  ),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: AppBottomNav(
          currentIndex: _index,
          onTap: (value) {
            setState(() {
              _ensureTabBuilt(value);
              _index = value;
            });
          },
          items: [
            const AppBottomNavItem(
              icon: Icons.home_outlined,
              activeIcon: Icons.home,
              label: 'Home',
            ),
            AppBottomNavItem(
              icon: Icons.add_circle_outline,
              activeIcon: Icons.add_circle,
              label: 'Dodaj',
              showDot: active,
            ),
            const AppBottomNavItem(
              icon: Icons.library_books_outlined,
              activeIcon: Icons.library_books,
              label: 'Historia',
            ),
            const AppBottomNavItem(
              icon: Icons.people_outline,
              activeIcon: Icons.people,
              label: 'Społeczność',
            ),
            const AppBottomNavItem(
              icon: Icons.group_outlined,
              activeIcon: Icons.group,
              label: 'Znajomi',
            ),
          ],
        ),
      ),
    );
  }
}
