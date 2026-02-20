import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:share_plus/share_plus.dart';

import '../models/feed_post.dart';
import '../services/api_service.dart';
import '../services/app_state.dart';
import '../services/location_service.dart';
import '../utils/app_config.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';
import '../widgets/post_tile.dart';
import '../widgets/app_toast.dart';
import '../widgets/app_gradient_button.dart';
import 'spot_community_page.dart';
import 'fish_post_info_page.dart';

class CommunityPage extends StatefulWidget {
  const CommunityPage({super.key});

  @override
  State<CommunityPage> createState() => CommunityPageState();
}

enum FeedScope { popular, local }

class CommunityPageState extends State<CommunityPage> {
  final ApiService _api = ApiService();
  final LocationService _location = const LocationService();
  final PageController _pageController = PageController();

  FeedScope _scope = FeedScope.popular;
  List<FeedPost> _popularRaw = const [];
  List<FeedPost> _local = const [];
  Map<String, String>? _cursorPopular;
  Map<String, String>? _cursorLocal;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;
  final Map<String, int> _extraLikes = {};
  (double, double)? _localCenter;
  (double, double)? _userPos;
  String? _pendingJumpPostId;
  int? _pendingJumpIndex;

  @override
  void initState() {
    super.initState();
    unawaited(_loadInitial());
  }

  List<FeedPost> _popularVisible() {
    final minLikes = AppConfig.feedPopularMinLikes;
    final items =
        _popularRaw.where((p) {
          final likes = p.likes + (_extraLikes[p.id] ?? 0);
          return likes >= minLikes;
        }).toList(growable: false);
    return items;
  }

  Future<void> _loadInitial() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final pos = await _location.getCurrentLocation();
      final minLikes = AppConfig.feedPopularMinLikes;
      final raw = <FeedPost>[];
      Map<String, String>? cursor;
      var rounds = 0;
      while (rounds < 5) {
        final resp = await _api.getFeedPage(
          scope: 'national',
          cursor: cursor,
        );
        raw.addAll(resp.items);
        cursor = resp.nextCursor;
        final popularCount = raw.where((p) => p.likes >= minLikes).length;
        rounds++;
        if (popularCount >= 12) break;
        if (cursor == null) break;
      }
      if (!mounted) return;
      setState(() {
        _userPos = pos == null ? null : (pos.$1, pos.$2);
        _popularRaw = raw;
        _cursorPopular = cursor;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Nie udało się pobrać społeczności.';
      });
    }
  }

  Future<void> _loadLocal() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final pos = await _location.getCurrentLocation();
      final (lat, lng) = pos ?? (52.2297, 21.0122);
      _localCenter = (lat, lng);
      _userPos = (lat, lng);
      final resp = await _api.getFeedPage(
        scope: 'local',
        lat: lat,
        lng: lng,
        radiusKm: 50,
      );
      if (!mounted) return;
      setState(() {
        _local = resp.items;
        _cursorLocal = resp.nextCursor;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Nie udało się pobrać lokalnej społeczności.';
      });
    }
  }

  void _setScope(FeedScope scope, {int? jumpToIndex}) {
    if (_scope == scope) {
      if (jumpToIndex != null) _safeJumpToPage(jumpToIndex);
      return;
    }
    setState(() => _scope = scope);
    if (scope == FeedScope.popular) {
      if (_popularRaw.isEmpty) unawaited(_loadInitial());
    } else {
      if (_local.isEmpty) unawaited(_loadLocal());
    }
    _safeJumpToPage(jumpToIndex ?? 0);
  }

  void _safeJumpToPage(int index) {
    if (index < 0) return;
    if (_pageController.hasClients) {
      _pageController.jumpToPage(index);
    } else {
      _pendingJumpIndex = index;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final next = _pendingJumpIndex;
        if (next == null) return;
        if (!_pageController.hasClients) return;
        _pageController.jumpToPage(next);
        _pendingJumpIndex = null;
      });
    }
  }

  void jumpToPost(String id) {
    _pendingJumpPostId = id;
    final idxPopular = _popularVisible().indexWhere((p) => p.id == id);
    if (idxPopular >= 0) {
      _setScope(FeedScope.popular, jumpToIndex: idxPopular);
      return;
    }
    final idxLoc = _local.indexWhere((p) => p.id == id);
    if (idxLoc >= 0) {
      _setScope(FeedScope.local, jumpToIndex: idxLoc);
      return;
    }
    _setScope(FeedScope.popular);
  }

  Future<void> _like(FeedPost post) async {
    final app = AppStateScope.of(context);
    final wasLiked = app.isPostLiked(post.id);

    app.toggleLikeLocal(post);
    setState(() {
      if (!wasLiked) {
        _extraLikes.update(post.id, (v) => v + 1, ifAbsent: () => 1);
      } else {
        _extraLikes.update(
          post.id,
          (v) => (v - 1).clamp(0, 1 << 30),
          ifAbsent: () => 0,
        );
      }
    });

    try {
      await _api.toggleLike(postId: post.id, like: !wasLiked);
    } catch (_) {}
  }

  Future<void> _openComments(FeedPost post) async {
    final controller = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      showDragHandle: true,
      builder: (context) {
        return _CommentsSheet(
          api: _api,
          postId: post.id,
          controller: controller,
        );
      },
    );
    controller.dispose();
  }

  void _openSpotCommunity(FeedPost post) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SpotCommunityPage(
          spotId: post.spotId,
          spotName: post.spotName,
          hydroFeatureId: post.hydroFeatureId,
        ),
      ),
    );
  }

  void _openFishInfo(FeedPost post) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FishPostInfoPage(
          post: post,
          onOpenSpot: () {
            Navigator.of(context).pop();
            _openSpotCommunity(post);
          },
        ),
      ),
    );
  }

  Future<void> _report(FeedPost post) async {
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Zgłosić post?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Powód (opcjonalnie):'),
              const SizedBox(height: 10),
              TextField(
                controller: reason,
                maxLength: 200,
                decoration: const InputDecoration(
                  hintText: 'np. spam, nieprawdziwe zdjęcie…',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Anuluj'),
            ),
            AppGradientButton(
              onPressed: () => Navigator.of(context).pop(true),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: const Text('Zgłoś'),
            ),
          ],
        );
      },
    );

    if (!mounted) return;
    if (ok == true) {
      try {
        await _api.reportPost(
          postId: post.id,
          reason: reason.text.trim().isEmpty ? null : reason.text.trim(),
        );
      } catch (_) {}
      if (!mounted) return;
      showAppToast(
        context,
        icon: AppToastIcon.success,
        message: 'Zgłoszenie wysłane.',
      );
    }
    reason.dispose();
  }

  Future<void> _share(FeedPost post) async {
    final text = 'Złowiono ${post.fish} w ${post.spotName} 🎣 #FishTrack';
    await Share.share(text);
  }

  Future<void> _maybeLoadMore() async {
    if (_loadingMore) return;
    if (_scope == FeedScope.popular) {
      final cursor = _cursorPopular;
      if (cursor == null) return;
      if (!mounted) return;
      setState(() => _loadingMore = true);
      try {
        final resp = await _api.getFeedPage(scope: 'national', cursor: cursor);
        if (!mounted) return;
        setState(() {
          _cursorPopular = resp.nextCursor;
          _popularRaw = [..._popularRaw, ...resp.items];
          _loadingMore = false;
        });
      } catch (_) {
        if (!mounted) return;
        setState(() => _loadingMore = false);
      }
    } else {
      final cursor = _cursorLocal;
      if (cursor == null) return;
      if (!mounted) return;
      setState(() => _loadingMore = true);
      try {
        final center = _localCenter ?? (52.2297, 21.0122);
        final resp = await _api.getFeedPage(
          scope: 'local',
          lat: center.$1,
          lng: center.$2,
          radiusKm: 50,
          cursor: cursor,
        );
        if (!mounted) return;
        setState(() {
          _cursorLocal = resp.nextCursor;
          _local = [..._local, ...resp.items];
          _loadingMore = false;
        });
      } catch (_) {
        if (!mounted) return;
        setState(() => _loadingMore = false);
      }
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final baseVisible = _scope == FeedScope.popular ? _popularVisible() : _local;
    final userPos = _userPos;

    if (_error != null && baseVisible.isEmpty) {
      return Stack(
        children: [
          Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _error!,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  AppGradientButton(
                    onPressed:
                        _scope == FeedScope.local ? _loadLocal : _loadInitial,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.refresh, size: 18),
                        SizedBox(width: 10),
                        Text('Spróbuj ponownie'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          _FeedScopeToggle(scope: _scope, onScopeSelected: _setScope),
        ],
      );
    }

    if (_loading && baseVisible.isEmpty) {
      return Stack(
        children: [
          const Center(child: CircularProgressIndicator()),
          _FeedScopeToggle(scope: _scope, onScopeSelected: _setScope),
        ],
      );
    }

    final app = AppStateScope.of(context);
    final userPosts = switch (_scope) {
      FeedScope.local => app.userPosts
          .where((p) {
            final center = _localCenter ?? (52.2297, 21.0122);
            final d = haversineKm(
              lat1: center.$1,
              lng1: center.$2,
              lat2: p.lat,
              lng2: p.lng,
            );
            return d <= 50;
          })
          .toList(growable: false),
      FeedScope.popular => app.userPosts
          .where(
            (p) =>
                (p.likes + (_extraLikes[p.id] ?? 0)) >=
                AppConfig.feedPopularMinLikes,
          )
          .toList(growable: false),
    };

    final combined = <FeedPost>[];
    final seen = <String>{};
    for (final p in [...userPosts, ...baseVisible]) {
      if (seen.add(p.id)) combined.add(p);
    }
    final visible = combined;

    final pendingId = _pendingJumpPostId;
    if (pendingId != null) {
      final index = visible.indexWhere((p) => p.id == pendingId);
      if (index >= 0) {
        _pendingJumpPostId = null;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _safeJumpToPage(index);
        });
      }
    }

    final pendingIndex = _pendingJumpIndex;
    if (pendingIndex != null) {
      final lastIndex = visible.isEmpty ? 0 : (visible.length - 1);
      final clamped = pendingIndex.clamp(0, lastIndex);
      _pendingJumpIndex = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _safeJumpToPage(clamped);
      });
    }

    if (visible.isEmpty) {
      return Stack(
        children: [
          const Center(
            child: Text(
              'Brak postów w tej społeczności.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          _FeedScopeToggle(scope: _scope, onScopeSelected: _setScope),
        ],
      );
    }

    return Stack(
      children: [
        PageView.builder(
          controller: _pageController,
          scrollDirection: Axis.vertical,
          itemCount: visible.length,
          itemBuilder: (context, index) {
            final post = visible[index];
            final likes = post.likes + (_extraLikes[post.id] ?? 0);
            if (index == visible.length - 1) {
              _maybeLoadMore();
            }
            return PostTile(
              key: ValueKey('reel_post_${post.id}'),
              post: post,
              mode: PostTileMode.reels,
              likesOverride: likes,
              userPos: userPos,
              liked: app.isPostLiked(post.id),
              onLike: () => _like(post),
              onComment: () => _openComments(post),
              onReport: () => _report(post),
              onShare: () => _share(post),
              onOpenSpot: () => _openSpotCommunity(post),
              onOpenFishInfo: () => _openFishInfo(post),
            );
          },
        ),
        _FeedScopeToggle(scope: _scope, onScopeSelected: _setScope),
        if (_loadingMore)
          const Positioned(
            right: 12,
            bottom: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
      ],
    );
  }
}

class _FeedScopeToggle extends StatelessWidget {
  final FeedScope scope;
  final void Function(FeedScope) onScopeSelected;

  const _FeedScopeToggle({required this.scope, required this.onScopeSelected});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.35),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _ScopePill(
                      label: 'Popularne',
                      active: scope == FeedScope.popular,
                      onTap: () => onScopeSelected(FeedScope.popular),
                    ),
                    _ScopePill(
                      label: '50 km',
                      active: scope == FeedScope.local,
                      onTap: () => onScopeSelected(FeedScope.local),
                    ),
                  ],
                ),
              ),
            ),
          ).animate().fadeIn(duration: 180.ms).slideY(begin: -0.08, end: 0),
        ),
      ),
    );
  }
}

class _ScopePill extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _ScopePill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: active ? Colors.white.withValues(alpha: 0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          border: active
              ? Border.all(color: Colors.white.withValues(alpha: 0.2))
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : const Color(0xFF94A3B8),
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }
}

class _CommentsSheet extends StatefulWidget {
  final ApiService api;
  final String postId;
  final TextEditingController controller;

  const _CommentsSheet({
    required this.api,
    required this.postId,
    required this.controller,
  });

  @override
  State<_CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<_CommentsSheet> {
  late Future<List<Map<String, dynamic>>> _future;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _future = widget.api.getComments(postId: widget.postId);
  }

  Future<void> _send() async {
    final text = widget.controller.text.trim();
    if (text.isEmpty) return;
    setState(() => _sending = true);
    try {
      await widget.api.addComment(postId: widget.postId, text: text);
      if (!mounted) return;
      widget.controller.clear();
      setState(() {
        _future = widget.api.getComments(postId: widget.postId);
      });
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Komentarze', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: widget.controller,
                    decoration: InputDecoration(
                      hintText: 'Napisz komentarz…',
                      filled: true,
                      fillColor: AppColors.surface2,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AppColors.divider,
                          width: 1,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AppColors.divider,
                          width: 1,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                AppGradientButton(
                  onPressed: _sending ? null : _send,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: _sending
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Wyślij'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Flexible(
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: _future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return const Text(
                      'Nie udało się pobrać komentarzy.',
                      style: TextStyle(color: AppColors.textSecondary),
                    );
                  }
                  final comments =
                      snapshot.data ?? const <Map<String, dynamic>>[];
                  if (comments.isEmpty) {
                    return const Text(
                      'Brak komentarzy.',
                      style: TextStyle(color: AppColors.textSecondary),
                    );
                  }
                  return ListView.separated(
                    shrinkWrap: true,
                    itemCount: comments.length,
                    separatorBuilder: (_, __) => const Divider(),
                    itemBuilder: (context, i) {
                      final c = comments[i];
                      final username =
                          (c['username'] as String?) ?? 'Użytkownik';
                      final text = (c['text'] as String?) ?? '';
                      return Text(
                        '• $username: $text',
                        style: const TextStyle(color: AppColors.textSecondary),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
