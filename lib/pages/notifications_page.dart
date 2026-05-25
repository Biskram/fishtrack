import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../models/app_notification.dart';
import '../services/app_shell_actions.dart';
import '../services/app_state.dart';
import '../services/backend_api.dart';
import '../ui/app_theme.dart';
import '../widgets/app_heart_button.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final BackendApi _api = BackendApi.shared;
  final List<AppNotification> _items = [];
  Map<String, String>? _cursor;
  bool _loading = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _loadMore();
    // Mark as read on open (simple UX).
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _api.markNotificationsRead(all: true);
      if (!mounted) return;
      await AppStateScope.of(context).refreshNotifications();
    });
  }

  Future<void> _loadMore() async {
    if (_loading || _done) return;
    setState(() => _loading = true);
    try {
      final page = await _api.getNotifications(cursor: _cursor, limit: 30);
      if (!mounted) return;
      setState(() {
        _items.addAll(page.items);
        _cursor = page.nextCursor;
        _done = page.nextCursor == null;
      });
    } catch (_) {
      // ignore
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    final unreadCount = _items.where((n) => n.unread).length;
    return Scaffold(
      backgroundColor: chrome.pageBackground,
      appBar: AppBar(
        title: const Text('Powiadomienia'),
      ),
      body: _items.isEmpty && _loading
          ? const Center(child: CircularProgressIndicator())
          : NotificationListener<ScrollNotification>(
              onNotification: (n) {
                if (n.metrics.pixels > n.metrics.maxScrollExtent - 300) {
                  _loadMore();
                }
                return false;
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  _NotificationsHeroCard(
                    unreadCount: unreadCount,
                    totalCount: _items.length,
                    loading: _loading,
                    onRefresh: () async {
                      setState(() {
                        _items.clear();
                        _cursor = null;
                        _done = false;
                      });
                      await _loadMore();
                    },
                  ),
                  const SizedBox(height: 16),
                  if (_items.isEmpty)
                    Padding(
                      padding: EdgeInsets.only(top: 60),
                      child: const _NotificationsEmptyState(),
                    )
                  else ..._buildGrouped(context),
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.only(top: 16),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  if (!_loading && !_done && _items.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Center(
                        child: TextButton.icon(
                          onPressed: _loadMore,
                          icon: const Icon(LucideIcons.chevronsDown, size: 16),
                          label: Text(
                            'Pokaż starsze',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.68),
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ),
                      ),
                    ),
                ]
                    .animate(interval: 50.ms)
                    .fadeIn(duration: 180.ms, curve: Curves.easeOutCubic)
                    .slideY(begin: 0.02, end: 0, curve: Curves.easeOutCubic),
              ),
            ),
    );
  }

  List<Widget> _buildGrouped(BuildContext context) {
    final now = DateTime.now();
    final byDay = <DateTime, List<AppNotification>>{};

    for (final n in _items) {
      final d = DateTime(n.createdAt.year, n.createdAt.month, n.createdAt.day);
      (byDay[d] ??= []).add(n);
    }

    final days = byDay.keys.toList()
      ..sort((a, b) => b.compareTo(a));

    String dayLabel(DateTime d) {
      final today = DateTime(now.year, now.month, now.day);
      final yesterday = today.subtract(const Duration(days: 1));
      if (d == today) return 'DZISIAJ';
      if (d == yesterday) return 'WCZORAJ';
      return '${d.day}.${d.month.toString().padLeft(2, '0')}.${d.year}';
    }

    final out = <Widget>[];
    for (final d in days) {
      out.add(
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 10),
          child: _DayHeader(
            label: dayLabel(d),
            count: byDay[d]!.length,
          ),
        ),
      );
      out.addAll(
        byDay[d]!.map(
          (n) => _NotificationTile(
            n,
            totalInDay: byDay[d]!.length,
          ),
        ),
      );
    }
    return out;
  }
}

class _NotificationsHeroCard extends StatelessWidget {
  final int unreadCount;
  final int totalCount;
  final bool loading;
  final Future<void> Function() onRefresh;

  const _NotificationsHeroCard({
    required this.unreadCount,
    required this.totalCount,
    required this.loading,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: chrome.primaryGradient,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
        boxShadow: [
          BoxShadow(
            color: chrome.favoriteSpotShadow.withValues(alpha: 0.24),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  LucideIcons.bellRing,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Twoje centrum aktywności',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                  ),
                ),
              ),
              _HeroRefreshButton(
                loading: loading,
                onTap: onRefresh,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            unreadCount == 0
                ? 'Wszystko przeczytane'
                : 'Nowe: $unreadCount',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 24,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            totalCount == 0
                ? 'Gdy pojawia sie aktywnosc, zobaczysz ja tutaj.'
                : 'Lacznie powiadomien: $totalCount',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.84),
              fontWeight: FontWeight.w600,
              fontSize: 12.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  final AppNotification n;
  final int totalInDay;

  const _NotificationTile(this.n, {required this.totalInDay});

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    final isLike = n.type == 'LIKE';
    final isComment = n.type == 'COMMENT';
    final title = isLike
        ? '${n.actorUsername} polubił(a) Twoje zdjęcie'
        : isComment
            ? '${n.actorUsername} skomentował(a)'
            : 'Powiadomienie';
    final fish = n.post?.fish;
    final spot = n.post?.spotName;
    final extraLine = [
      if (fish != null && fish.isNotEmpty) fish,
      if (spot != null && spot.isNotEmpty) spot,
    ].join(' • ');

    final time = _timeAgo(n.createdAt);

    Widget leading() {
      if (isLike) {
        return const AppHeartButton(
          liked: true,
          size: 22,
          animateOnLike: false,
        );
      }
      if (isComment) {
        return Icon(LucideIcons.messageCircle, color: chrome.primaryAccent);
      }
      return Icon(LucideIcons.info, color: chrome.primaryAccent);
    }

    final bg = n.unread
        ? chrome.cardBackground
        : chrome.cardBackgroundAlt.withValues(alpha: 0.84);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: n.postId == null
            ? null
            : () {
                AppShellActions.openFeed?.call(postId: n.postId);
                Navigator.of(context).pop();
              },
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: n.unread
                  ? Colors.white.withValues(alpha: 0.12)
                  : chrome.cardBorder,
            ),
            boxShadow: [
              BoxShadow(
                color: chrome.favoriteSpotShadow.withValues(
                  alpha: n.unread ? 0.22 : 0.14,
                ),
                blurRadius: n.unread ? 16 : 10,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: chrome.primaryGradient,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.14),
                      ),
                    ),
                    child: Center(child: leading()),
                  ),
                  if (n.unread)
                    Positioned(
                      right: -2,
                      top: -2,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          color: Color(0xFF7AA4FF),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 14.5,
                      ),
                    ),
                    if (extraLine.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        extraLine,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Text(
                          time,
                          style: TextStyle(
                            color: chrome.primaryAccentStrong,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                        if (n.unread) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.08),
                              ),
                            ),
                            child: const Text(
                              'Nowe',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 10.5,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              if ((n.post?.photoUrl ?? '').isNotEmpty) ...[
                const SizedBox(width: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.network(
                    n.post!.photoUrl,
                    width: totalInDay > 4 ? 50 : 58,
                    height: totalInDay > 4 ? 50 : 58,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 58,
                      height: 58,
                      color: chrome.cardBackgroundAlt,
                      child: Icon(
                        LucideIcons.imageOff,
                        color: chrome.mutedText,
                        size: 18,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'przed chwilą';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min temu';
    if (diff.inHours < 24) return '${diff.inHours} godz. temu';
    return '${diff.inDays} dni temu';
  }
}

class _HeroRefreshButton extends StatelessWidget {
  final bool loading;
  final Future<void> Function() onTap;

  const _HeroRefreshButton({
    required this.loading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: loading ? null : onTap,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
          ),
          child: Center(
            child: loading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(
                    LucideIcons.refreshCw,
                    color: Colors.white,
                    size: 18,
                  ),
          ),
        ),
      ),
    );
  }
}

class _NotificationsEmptyState extends StatelessWidget {
  const _NotificationsEmptyState();

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: chrome.cardBackground,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: chrome.cardBorder),
      ),
      child: Column(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              gradient: chrome.primaryGradient,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              LucideIcons.bellOff,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Na razie cisza',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Kiedy ktos zareaguje na Twoje wpisy albo pojawi sie nowa aktywnosc, zobaczysz to tutaj.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.72),
              fontWeight: FontWeight.w600,
              fontSize: 12.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _DayHeader extends StatelessWidget {
  final String label;
  final int count;

  const _DayHeader({
    required this.label,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    return Row(
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.58),
            fontWeight: FontWeight.w900,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: chrome.subtleSurface.withValues(alpha: 0.74),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: chrome.subtleSurfaceBorder),
          ),
          child: Text(
            '$count',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.82),
              fontWeight: FontWeight.w800,
              fontSize: 11,
            ),
          ),
        ),
      ],
    );
  }
}
