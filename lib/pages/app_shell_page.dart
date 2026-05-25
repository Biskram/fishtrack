import 'package:flutter/material.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../services/app_state.dart';
import '../services/app_shell_actions.dart';
import '../ui/app_theme.dart';
import 'catch_page.dart';
import 'community_page.dart';
import 'history_hub_page.dart';
import 'home_page.dart';
import 'map_page.dart';
import 'profile_page.dart';
import 'notifications_page.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/app_toast.dart';

class AppShellScope extends InheritedWidget {
  final void Function({String? postId}) openFeed;
  final void Function({
    String? waterName,
    double? lat,
    double? lng,
    bool searchMode,
  })
  openMap;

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
      openMap:
          ({
            String? waterName,
            double? lat,
            double? lng,
            bool searchMode = false,
          }) => AppShellActions.openMap?.call(
            waterName: waterName,
            lat: lat,
            lng: lng,
            searchMode: searchMode,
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
  bool _shellTopBarVisible = true;
  final GlobalKey<CommunityPageState> _communityKey =
      GlobalKey<CommunityPageState>();
  final GlobalKey<MapPageState> _mapKey = GlobalKey<MapPageState>();

  static const _titles = <String>[
    'FishTrack',
    'Dodaj rybę',
    'Historia',
    'Społeczność',
  ];

  late final List<Widget?> _tabs;
  late final List<Widget Function()> _tabBuilders;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex.clamp(0, 3);
    _tabs = List<Widget?>.filled(4, null);
    _tabBuilders = <Widget Function()>[
      () => const HomePage(),
      () => const CatchPage(),
      () => const HistoryHubPage(),
      () => CommunityPage(key: _communityKey),
    ];
    _ensureTabBuilt(_index);

    AppShellActions.openFeed = openFeed;
    AppShellActions.openMap = openMap;
    AppShellActions.openHome = openHome;
    AppShellActions.openProfile = _openProfile;
    AppShellActions.openNotifications = () async {
      final app = AppStateScope.of(context);
      await _openNotifications();
      if (!mounted) return;
      await app.refreshNotifications();
    };
    AppShellActions.overlayContext = context;
    AppShellActions.setShellTopBarVisible = (visible) {
      if (!mounted) return;
      if (_shellTopBarVisible == visible) return;
      setState(() => _shellTopBarVisible = visible);
    };
    AppShellActions.showCatchSavedOverlay =
        ({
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
    if (AppShellActions.openProfile == _openProfile) {
      AppShellActions.openProfile = null;
    }
    AppShellActions.openNotifications = null;
    AppShellActions.setShellTopBarVisible = null;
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

  void openMap({
    String? waterName,
    double? lat,
    double? lng,
    bool searchMode = false,
  }) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => MapPage(key: _mapKey)));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (searchMode) {
        _mapKey.currentState?.openSearchMode();
        return;
      }
      if (waterName == null || lat == null || lng == null) return;
      _mapKey.currentState?.focusOnWater(name: waterName, lat: lat, lng: lng);
    });
  }

  void openHome() {
    _ensureTabBuilt(0);
    setState(() {
      _index = 0;
      _shellTopBarVisible = true;
    });
  }

  void _setIndex(int value) {
    setState(() {
      _ensureTabBuilt(value);
      _index = value;
      _shellTopBarVisible = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final chrome = context.chrome;
    if (!state.ready) {
      return const Scaffold(
        body: SafeArea(child: Center(child: CircularProgressIndicator())),
      );
    }

    final active = false;

    final showShellAppBar = _index != 0 && (_index != 2 || _shellTopBarVisible);

    return AppShellScope(
      openFeed: openFeed,
      openMap: openMap,
      child: Scaffold(
        backgroundColor: chrome.shellBackground,
        body: SafeArea(
          child: Column(
            children: [
              if (_index != 0)
                AnimatedSize(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: showShellAppBar
                      ? Padding(
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                          child: AnimatedOpacity(
                            duration: const Duration(milliseconds: 180),
                            curve: Curves.easeOutCubic,
                            opacity: showShellAppBar ? 1 : 0,
                            child: _ShellTopBar(
                              title: _titles[_index],
                              unreadNotifications: state.unreadNotifications,
                              chrome: chrome,
                              onOpenNotifications: () async {
                                final app = AppStateScope.of(context);
                                await _openNotifications();
                                if (!mounted) return;
                                await app.refreshNotifications();
                              },
                              onOpenProfile: _openProfile,
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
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
          onTap: _setIndex,
          items: [
            const AppBottomNavItem(
              icon: LucideIcons.house,
              activeIcon: LucideIcons.house,
              label: 'Home',
            ),
            AppBottomNavItem(
              icon: LucideIcons.circlePlus,
              activeIcon: LucideIcons.circlePlus,
              label: 'Dodaj',
              showDot: active,
            ),
            const AppBottomNavItem(
              icon: LucideIcons.scrollText,
              activeIcon: LucideIcons.scrollText,
              label: 'Historia',
            ),
            const AppBottomNavItem(
              icon: LucideIcons.users,
              activeIcon: LucideIcons.users,
              label: 'Społeczność',
            ),
          ],
        ),
      ),
    );
  }
}

class _ShellTopBar extends StatelessWidget {
  final String title;
  final int unreadNotifications;
  final AppChromeTheme chrome;
  final Future<void> Function() onOpenNotifications;
  final VoidCallback onOpenProfile;

  const _ShellTopBar({
    required this.title,
    required this.unreadNotifications,
    required this.chrome,
    required this.onOpenNotifications,
    required this.onOpenProfile,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
      decoration: BoxDecoration(
        color: chrome.appBarBackground,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: chrome.appBarBorder),
        boxShadow: [
          BoxShadow(
            color: chrome.favoriteSpotShadow.withValues(alpha: 0.22),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          _ShellTopIconButton(
            icon: LucideIcons.bell,
            badge: unreadNotifications > 0
                ? (unreadNotifications > 99 ? '99+' : '$unreadNotifications')
                : null,
            chrome: chrome,
            onTap: () {
              onOpenNotifications();
            },
          ),
          const SizedBox(width: 6),
          _ShellTopIconButton(
            icon: LucideIcons.user,
            chrome: chrome,
            onTap: onOpenProfile,
          ),
        ],
      ),
    );
  }
}

class _ShellTopIconButton extends StatelessWidget {
  final IconData icon;
  final String? badge;
  final AppChromeTheme chrome;
  final VoidCallback onTap;

  const _ShellTopIconButton({
    required this.icon,
    required this.chrome,
    required this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          gradient: chrome.primaryGradient,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
          boxShadow: [
            BoxShadow(
              color: chrome.favoriteSpotShadow.withValues(alpha: 0.32),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 20),
            if (badge != null)
              Positioned(
                top: -4,
                right: -4,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1.5,
                  ),
                  decoration: BoxDecoration(
                    gradient: chrome.primaryGradient,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: chrome.appBarBackground,
                      width: 2,
                    ),
                  ),
                  child: Text(
                    badge!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
