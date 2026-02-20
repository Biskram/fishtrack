import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

class AppHeartButton extends StatefulWidget {
  final bool liked;
  final double size;
  final VoidCallback? onTap;
  final bool animateOnLike;
  final double unlikedOpacity;
  final double unlikedScale;

  const AppHeartButton({
    super.key,
    required this.liked,
    this.size = 22,
    this.onTap,
    this.animateOnLike = true,
    this.unlikedOpacity = 0.65,
    this.unlikedScale = 0.92,
  });

  @override
  State<AppHeartButton> createState() => _AppHeartButtonState();
}

class _AppHeartButtonState extends State<AppHeartButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );

  @override
  void didUpdateWidget(covariant AppHeartButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animateOnLike && widget.liked && !oldWidget.liked) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final baseScale = widget.liked ? 1.0 : widget.unlikedScale;
    final baseOpacity = widget.liked ? 1.0 : widget.unlikedOpacity;

    final heart = Opacity(
      opacity: baseOpacity,
      child: Image.asset('Serce.png', width: widget.size, height: widget.size),
    );

    final animated = heart
        .animate(controller: _controller, autoPlay: false)
        .scaleXY(begin: 1.0, end: 1.15, curve: Curves.easeOutCubic, duration: 120.ms)
        .scaleXY(begin: 1.15, end: 1.0, curve: Curves.easeInCubic, duration: 100.ms);

    final content = SizedBox(
      width: widget.size + 18,
      height: widget.size + 18,
      child: Center(
        child: Transform.scale(
          scale: baseScale,
          child: widget.animateOnLike ? animated : heart,
        ),
      ),
    );

    final onTap = widget.onTap;
    if (onTap == null) return IgnorePointer(child: content);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: content,
    );
  }
}
