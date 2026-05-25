import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../models/feed_post.dart';
import '../utils/constants.dart';
import '../utils/image_providers.dart';
import '../utils/helpers.dart';
import 'app_heart_button.dart';

enum PostTileMode { list, reels }

class PostTile extends StatelessWidget {
  final FeedPost post;
  final PostTileMode mode;
  final int? likesOverride;
  final (double, double)? userPos;
  final bool liked;
  final VoidCallback? onLike;
  final VoidCallback? onReport;
  final VoidCallback? onShare;
  final VoidCallback? onOpenSpot;
  final VoidCallback? onOpenFishInfo;

  const PostTile({
    super.key,
    required this.post,
    this.mode = PostTileMode.list,
    this.likesOverride,
    this.userPos,
    this.liked = false,
    this.onLike,
    this.onReport,
    this.onShare,
    this.onOpenSpot,
    this.onOpenFishInfo,
  });

  @override
  Widget build(BuildContext context) {
    return switch (mode) {
      PostTileMode.list => _ListPostTile(
        post: post,
        likes: likesOverride ?? post.likes,
        liked: liked,
        userPos: userPos,
        onLike: onLike,
        onReport: onReport,
        onShare: onShare,
        onOpenSpot: onOpenSpot,
      ),
      PostTileMode.reels => _ReelsPostTile(
        post: post,
        likes: likesOverride ?? post.likes,
        liked: liked,
        userPos: userPos,
        onLike: onLike,
        onReport: onReport,
        onShare: onShare,
        onOpenSpot: onOpenSpot,
        onOpenFishInfo: onOpenFishInfo,
      ),
    };
  }
}

class _ListPostTile extends StatelessWidget {
  final FeedPost post;
  final int likes;
  final bool liked;
  final (double, double)? userPos;
  final VoidCallback? onLike;
  final VoidCallback? onReport;
  final VoidCallback? onShare;
  final VoidCallback? onOpenSpot;

  const _ListPostTile({
    required this.post,
    required this.likes,
    required this.liked,
    required this.userPos,
    this.onLike,
    this.onReport,
    this.onShare,
    this.onOpenSpot,
  });

  @override
  Widget build(BuildContext context) {
    final d = userPos == null
        ? null
        : haversineKm(
            lat1: userPos!.$1,
            lng1: userPos!.$2,
            lat2: post.lat,
            lng2: post.lng,
          );
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              AspectRatio(
                aspectRatio: 16 / 10,
                child: Image(
                  image: appThumbnailProvider(post.imageUrl, maxWidth: 1000),
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: AppColors.surface2,
                    alignment: Alignment.center,
                    child: const Text(
                      'Brak zdjęcia',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 10,
                top: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    post.fish,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  post.timeLabel,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      post.user,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                    const Text(
                      ' • ',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: onOpenSpot,
                        child: Text(
                          d == null
                              ? post.spotName
                              : '${post.spotName} • ${d.toStringAsFixed(1)} km',
                          style: TextStyle(
                            color: AppColors.primary.withValues(alpha: 0.9),
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  post.region,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _InlineAction(
                      iconWidget: AppHeartButton(
                        liked: liked,
                        size: 22,
                        animateOnLike: false,
                      ),
                      label: '$likes',
                      onTap: onLike,
                    ),
                    const SizedBox(width: 14),
                    _SpotInlineAction(
                      icon: LucideIcons.mapPinned,
                      label: 'Sprawdź miejscówkę',
                      onTap: onOpenSpot,
                    ),
                    const SizedBox(width: 14),
                    _InlineAction(
                      icon: Icons.share_outlined,
                      label: 'Udostępnij',
                      onTap: onShare,
                    ),
                    const SizedBox(width: 14),
                    _InlineAction(
                      icon: Icons.flag_outlined,
                      label: 'Zgłoś',
                      onTap: onReport,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineAction extends StatelessWidget {
  final IconData icon;
  final Widget? iconWidget;
  final String label;
  final VoidCallback? onTap;

  const _InlineAction({
    this.icon = Icons.circle,
    this.iconWidget,
    required this.label,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            iconWidget ?? Icon(icon, size: 18, color: AppColors.textPrimary),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SpotInlineAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _SpotInlineAction({
    required this.icon,
    required this.label,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.22)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: AppColors.primary),
            const SizedBox(width: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 11.5,
                height: 1.05,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReelsPostTile extends StatelessWidget {
  final FeedPost post;
  final int likes;
  final bool liked;
  final (double, double)? userPos;
  final VoidCallback? onLike;
  final VoidCallback? onReport;
  final VoidCallback? onShare;
  final VoidCallback? onOpenSpot;
  final VoidCallback? onOpenFishInfo;

  const _ReelsPostTile({
    required this.post,
    required this.likes,
    required this.liked,
    required this.userPos,
    this.onLike,
    this.onReport,
    this.onShare,
    this.onOpenSpot,
    this.onOpenFishInfo,
  });

  @override
  Widget build(BuildContext context) {
    return _ReelsPostTileBody(
      post: post,
      likes: likes,
      liked: liked,
      userPos: userPos,
      onLike: onLike,
      onReport: onReport,
      onShare: onShare,
      onOpenSpot: onOpenSpot,
      onOpenFishInfo: onOpenFishInfo,
    );
  }
}

class _ReelsPostTileBody extends StatefulWidget {
  final FeedPost post;
  final int likes;
  final bool liked;
  final (double, double)? userPos;
  final VoidCallback? onLike;
  final VoidCallback? onReport;
  final VoidCallback? onShare;
  final VoidCallback? onOpenSpot;
  final VoidCallback? onOpenFishInfo;

  const _ReelsPostTileBody({
    required this.post,
    required this.likes,
    required this.liked,
    required this.userPos,
    this.onLike,
    this.onReport,
    this.onShare,
    this.onOpenSpot,
    this.onOpenFishInfo,
  });

  @override
  State<_ReelsPostTileBody> createState() => _ReelsPostTileBodyState();
}

class _ReelsPostTileBodyState extends State<_ReelsPostTileBody>
    with SingleTickerProviderStateMixin {
  final GlobalKey _stackKey = GlobalKey();
  final GlobalKey _likeButtonKey = GlobalKey();
  Offset? _lastTapPosition;

  late final AnimationController _heartCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );

  bool _heartVisible = false;
  Offset _heartStart = Offset.zero;
  Offset _heartEnd = Offset.zero;

  @override
  void initState() {
    super.initState();
    _heartCtrl.addStatusListener((status) {
      if (!mounted) return;
      if (status == AnimationStatus.completed) {
        setState(() => _heartVisible = false);
      }
    });
  }

  @override
  void dispose() {
    _heartCtrl.dispose();
    super.dispose();
  }

  void _triggerHeart({Offset? startOverride}) {
    if (!mounted) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final stackBox =
          _stackKey.currentContext?.findRenderObject() as RenderBox?;
      final likeBox =
          _likeButtonKey.currentContext?.findRenderObject() as RenderBox?;
      if (stackBox == null || likeBox == null) return;

      final stackTopLeftGlobal = stackBox.localToGlobal(Offset.zero);
      final likeCenterGlobal = likeBox.localToGlobal(
        likeBox.size.center(Offset.zero),
      );
      final likeCenterLocal = likeCenterGlobal - stackTopLeftGlobal;
      final start = startOverride ?? stackBox.size.center(Offset.zero);

      setState(() {
        _heartStart = start;
        _heartEnd = likeCenterLocal;
        _heartVisible = true;
      });
      _heartCtrl.forward(from: 0);
    });
  }

  Future<void> _openMoreMenu() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF0B1121),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.info_outline, color: Colors.white),
                title: const Text(
                  'Info ryba',
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  widget.onOpenFishInfo?.call();
                },
              ),
              ListTile(
                leading: const Icon(Icons.place_outlined, color: Colors.white),
                title: const Text(
                  'Info miejscówka',
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  widget.onOpenSpot?.call();
                },
              ),
              ListTile(
                leading: const Icon(Icons.share_outlined, color: Colors.white),
                title: const Text(
                  'Udostępnij',
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  widget.onShare?.call();
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final likes = widget.likes;
    final d = widget.userPos == null
        ? null
        : haversineKm(
            lat1: widget.userPos!.$1,
            lng1: widget.userPos!.$2,
            lat2: post.lat,
            lng2: post.lng,
          );
    return GestureDetector(
      onDoubleTapDown: (d) => _lastTapPosition = d.localPosition,
      onDoubleTap: () {
        widget.onLike?.call();
        _triggerHeart(startOverride: _lastTapPosition);
      },
      child: Stack(
        key: _stackKey,
        fit: StackFit.expand,
        children: [
          Image(
            image: appImageProvider(post.imageUrl),
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              color: AppColors.surface2,
              alignment: Alignment.center,
              child: const Text(
                'Brak zdjęcia',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
          ),
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  Color(0x660B1121),
                  Color(0x220B1121),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          if (_heartVisible)
            AnimatedBuilder(
              animation: _heartCtrl,
              builder: (context, _) {
                const baseSize = 190.0;
                final t = Curves.easeInOutCubic.transform(_heartCtrl.value);
                final pos = Offset.lerp(_heartStart, _heartEnd, t) ?? _heartEnd;

                final scale = TweenSequence<double>([
                  TweenSequenceItem(
                    tween: Tween(begin: 0.65, end: 1.05).chain(
                      CurveTween(curve: Curves.easeOutBack),
                    ),
                    weight: 35,
                  ),
                  TweenSequenceItem(
                    tween: Tween(begin: 1.05, end: 0.18).chain(
                      CurveTween(curve: Curves.easeInCubic),
                    ),
                    weight: 65,
                  ),
                ]).transform(_heartCtrl.value);

                final opacity = TweenSequence<double>([
                  TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 12),
                  TweenSequenceItem(tween: ConstantTween(1.0), weight: 68),
                  TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 20),
                ]).transform(_heartCtrl.value);

                return Positioned(
                  left: pos.dx - baseSize / 2,
                  top: pos.dy - baseSize / 2,
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: opacity.clamp(0.0, 1.0),
                      child: Transform.scale(
                        scale: scale,
                        child: Image.asset(
                          'Serce.png',
                          width: baseSize,
                          height: baseSize,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
              child: Column(
                children: [
                  const Spacer(),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _FeedInfoButton(onTap: widget.onOpenFishInfo),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                _FeedAvatar(label: post.user),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      post.user,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      post.timeLabel,
                                      style: const TextStyle(
                                        color: Color(0xFFBFDBFE),
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Icon(
                                  Icons.place_rounded,
                                  size: 14,
                                  color: Color(0xFF5B8DEF),
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: GestureDetector(
                                    onTap: widget.onOpenSpot,
                                    child: Text(
                                      post.spotName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0xFFBFDBFE),
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ),
                                if (d != null) ...[
                                  const SizedBox(width: 6),
                                  Text(
                                    '${d.toStringAsFixed(1)} km',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          KeyedSubtree(
                            key: _likeButtonKey,
                            child: _ReelsActionButton(
                              iconWidget: AppHeartButton(
                                key: ValueKey(
                                  'reel_like_${post.id}_${widget.liked}',
                                ),
                                liked: widget.liked,
                                size: 36,
                              ),
                              label: '$likes',
                              active: widget.liked,
                              onTap: widget.onLike == null
                                  ? null
                                  : () {
                                      widget.onLike?.call();
                                      _triggerHeart();
                                    },
                            ),
                          ),
                          const SizedBox(height: 14),
                          _ReelsActionButton(
                            iconWidget: const Icon(
                              LucideIcons.mapPinned,
                              color: Colors.white,
                              size: 22,
                            ),
                            label: 'Sprawdź\nmiejscówkę',
                            filled: true,
                            wide: true,
                            onTap: widget.onOpenSpot,
                          ),
                          const SizedBox(height: 14),
                          _ReelsActionButton(
                            icon: Icons.flag_outlined,
                            label: 'Zgłoś',
                            filled: true,
                            small: true,
                            onTap: widget.onReport,
                          ),
                          const SizedBox(height: 14),
                          _ReelsActionButton(
                            icon: Icons.more_horiz,
                            label: 'Więcej',
                            filled: true,
                            small: true,
                            onTap: _openMoreMenu,
                          ),
                        ],
                      )
                          .animate()
                          .fadeIn(duration: 180.ms)
                          .slideX(begin: 0.06, end: 0),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReelsActionButton extends StatelessWidget {
  final IconData icon;
  final Widget? iconWidget;
  final String label;
  final VoidCallback? onTap;
  final bool filled;
  final bool small;
  final bool active;
  final bool wide;

  const _ReelsActionButton({
    this.icon = Icons.circle,
    this.iconWidget,
    required this.label,
    this.onTap,
    this.filled = false,
    this.small = false,
    this.active = false,
    this.wide = false,
  });

  @override
  Widget build(BuildContext context) {
    final size = small ? 40.0 : 48.0;
    final width = wide ? 84.0 : size;
    final bgColor = filled
        ? Colors.black.withValues(alpha: 0.2)
        : Colors.transparent;
    final borderColor =
        active ? const Color(0xFFFF4D8C) : Colors.white.withValues(alpha: 0.12);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Column(
        children: [
          Container(
            width: width,
            height: size,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: borderColor),
              boxShadow: filled
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 6),
                      ),
                    ]
                  : null,
            ),
            child: Center(
              child: iconWidget ??
                  Icon(icon, color: Colors.white, size: small ? 18 : 22),
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: width + 8,
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              softWrap: true,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                height: 1.05,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeedInfoButton extends StatelessWidget {
  final VoidCallback? onTap;

  const _FeedInfoButton({this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: const Color(0xFF5B8DEF),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1D4ED8).withValues(alpha: 0.4),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: const Icon(Icons.info, color: Colors.white),
      ),
    );
  }
}

class _FeedAvatar extends StatelessWidget {
  final String label;

  const _FeedAvatar({required this.label});

  @override
  Widget build(BuildContext context) {
    final initial = label.isNotEmpty ? label.substring(0, 1) : '?';
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Center(
        child: Text(
          initial,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}
