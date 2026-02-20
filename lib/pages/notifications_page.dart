import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../models/app_notification.dart';
import '../services/app_shell_actions.dart';
import '../services/app_state.dart';
import '../services/backend_api.dart';
import '../utils/constants.dart';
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Powiadomienia'),
        actions: [
          IconButton(
            tooltip: 'Odśwież',
            icon: const Icon(Icons.refresh),
            onPressed: () async {
              setState(() {
                _items.clear();
                _cursor = null;
                _done = false;
              });
              await _loadMore();
            },
          ),
        ],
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
                  if (_items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 60),
                      child: Center(
                        child: Text(
                          'Brak powiadomień.',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ),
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
                        child: TextButton(
                          onPressed: _loadMore,
                          child: Text(
                            'WCZYTAJ STARSZE',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.50),
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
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
          padding: const EdgeInsets.only(top: 14, bottom: 10),
          child: Text(
            dayLabel(d),
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.55),
              fontWeight: FontWeight.w900,
              letterSpacing: 1.1,
            ),
          ),
        ),
      );
      out.addAll(byDay[d]!.map((n) => _NotificationTile(n)));
    }
    return out;
  }
}

class _NotificationTile extends StatelessWidget {
  final AppNotification n;
  const _NotificationTile(this.n);

  @override
  Widget build(BuildContext context) {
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
        return const Icon(Icons.chat_bubble_rounded, color: AppColors.primary);
      }
      return const Icon(Icons.info_outline, color: AppColors.primary);
    }

    final bg = Color.lerp(AppColors.surface2, Colors.black, 0.35)!;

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
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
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
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.06),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.10),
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
                          color: AppColors.primary,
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
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    if (extraLine.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        extraLine,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      time,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if ((n.post?.photoUrl ?? '').isNotEmpty) ...[
                const SizedBox(width: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.network(
                    n.post!.photoUrl,
                    width: 54,
                    height: 54,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 54,
                      height: 54,
                      color: Colors.white.withValues(alpha: 0.06),
                      child: const Icon(
                        Icons.image_not_supported_outlined,
                        color: AppColors.textSecondary,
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
