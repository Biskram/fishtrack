import 'dart:async';

import 'package:flutter/material.dart';

import '../ui/app_theme.dart';
enum AppToastIcon { success, error, fish, trophy }

String _assetFor(AppToastIcon icon) {
  switch (icon) {
    case AppToastIcon.success:
      return 'Udane.png';
    case AppToastIcon.error:
      return 'Nieudane.png';
    case AppToastIcon.fish:
      return 'Ryba.png';
    case AppToastIcon.trophy:
      return 'Puchar.png';
  }
}

Future<void> showCenterOverlay(
  BuildContext context, {
  required String title,
  String? message,
  required String asset,
  double badgeSize = 80,
  Offset badgeOffset = const Offset(-14, -14),
  Alignment? badgeAlignment,
  Offset badgeTranslate = Offset.zero,
  Widget? badgeWidget,
  Duration duration = const Duration(seconds: 3),
  Widget? content,
  Alignment alignment = const Alignment(0, 0.08),
  double? maxWidth,
  double? titleFontSize,
  bool centerTitle = false,
  Widget? titleTrailing,
  bool showCloseButton = true,
}) async {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;

  final done = Completer<void>();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (ctx) => _CenterOverlayToast(
      title: title,
      message: message,
      asset: asset,
      badgeSize: badgeSize,
      badgeOffset: badgeOffset,
      badgeAlignment: badgeAlignment,
      badgeTranslate: badgeTranslate,
      badgeWidget: badgeWidget,
      duration: duration,
      content: content,
      alignment: alignment,
      maxWidth: maxWidth,
      titleFontSize: titleFontSize,
      centerTitle: centerTitle,
      titleTrailing: titleTrailing,
      showCloseButton: showCloseButton,
      onDone: () {
        if (entry.mounted) entry.remove();
        if (!done.isCompleted) done.complete();
      },
    ),
  );

  overlay.insert(entry);
  await done.future;
}

void showAppToast(
  BuildContext context, {
  required String message,
  AppToastIcon icon = AppToastIcon.fish,
  Duration duration = const Duration(seconds: 2),
}) {
  final chrome = context.chrome;
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      duration: duration,
      backgroundColor: chrome.toastBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: chrome.toastBorder),
      ),
      behavior: SnackBarBehavior.floating,
      content: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.asset(
              _assetFor(icon),
              width: 30,
              height: 30,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    ),
  );
}

class _CenterOverlayToast extends StatefulWidget {
  final String title;
  final String? message;
  final String asset;
  final double badgeSize;
  final Offset badgeOffset;
  final Alignment? badgeAlignment;
  final Offset badgeTranslate;
  final Widget? badgeWidget;
  final Duration duration;
  final Widget? content;
  final Alignment alignment;
  final double? maxWidth;
  final double? titleFontSize;
  final bool centerTitle;
  final Widget? titleTrailing;
  final bool showCloseButton;
  final VoidCallback onDone;

  const _CenterOverlayToast({
    required this.title,
    required this.message,
    required this.asset,
    required this.badgeSize,
    required this.badgeOffset,
    required this.badgeAlignment,
    required this.badgeTranslate,
    required this.badgeWidget,
    required this.duration,
    required this.content,
    required this.alignment,
    required this.maxWidth,
    required this.titleFontSize,
    required this.centerTitle,
    required this.titleTrailing,
    required this.showCloseButton,
    required this.onDone,
  });

  @override
  State<_CenterOverlayToast> createState() => _CenterOverlayToastState();
}

class _CenterOverlayToastState extends State<_CenterOverlayToast>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
    reverseDuration: const Duration(milliseconds: 180),
  );
  bool _isDismissing = false;
  Timer? _autoDismissTimer;

  @override
  void initState() {
    super.initState();
    _c.forward();
    _autoDismissTimer = Timer(widget.duration, _dismiss);
  }

  @override
  void dispose() {
    _autoDismissTimer?.cancel();
    _c.dispose();
    super.dispose();
  }

  Future<void> _dismiss() async {
    if (_isDismissing || !mounted) return;
    _isDismissing = true;
    await _c.reverse();
    if (!mounted) return;
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    final size = MediaQuery.sizeOf(context);
    final maxWidth = widget.maxWidth ?? size.width.clamp(220, 300).toDouble();
    final anim = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);

    return Positioned.fill(
      child: Stack(
        children: [
          FadeTransition(
            opacity: anim,
            child: const ModalBarrier(
              dismissible: false,
              color: Color(0x99000000),
            ),
          ),
          Align(
            alignment: widget.alignment,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: FadeTransition(
                opacity: anim,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.96, end: 1.0).animate(anim),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          gradient: chrome.primaryGradient,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: chrome.toastBorder),
                          boxShadow: [
                            BoxShadow(
                              color: chrome.favoriteSpotShadow.withValues(alpha: 0.45),
                              blurRadius: 16,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.fromLTRB(14, 12, 10, 14),
                        child: DefaultTextStyle.merge(
                          style: const TextStyle(
                            color: Colors.white,
                            decoration: TextDecoration.none,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (widget.centerTitle && !widget.showCloseButton)
                                    Expanded(
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Flexible(
                                            child: Text(
                                              widget.title,
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                fontSize:
                                                    widget.titleFontSize ?? 16,
                                                fontWeight: FontWeight.w900,
                                                height: 1.1,
                                              ),
                                            ),
                                          ),
                                          if (widget.titleTrailing != null) ...[
                                            const SizedBox(width: 10),
                                            widget.titleTrailing!,
                                          ],
                                        ],
                                      ),
                                    )
                                  else
                                    Expanded(
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              widget.title,
                                              style: TextStyle(
                                                fontSize:
                                                    widget.titleFontSize ?? 16,
                                                fontWeight: FontWeight.w900,
                                                height: 1.1,
                                              ),
                                            ),
                                          ),
                                          if (widget.titleTrailing != null) ...[
                                            const SizedBox(width: 8),
                                            widget.titleTrailing!,
                                          ],
                                        ],
                                      ),
                                    ),
                                  if (widget.showCloseButton)
                                    GestureDetector(
                                      onTap: _dismiss,
                                      behavior: HitTestBehavior.opaque,
                                      child: Container(
                                        width: 30,
                                        height: 30,
                                        decoration: BoxDecoration(
                                          color: Colors.black.withValues(
                                            alpha: 0.18,
                                          ),
                                          borderRadius: BorderRadius.circular(999),
                                          border: Border.all(
                                            color: Colors.white.withValues(
                                              alpha: 0.14,
                                            ),
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.close,
                                          size: 16,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              if (widget.message != null) ...[
                                const SizedBox(height: 6),
                                Text(
                                  widget.message!,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.92),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    height: 1.25,
                                  ),
                                ),
                              ],
                              if (widget.content != null) ...[
                                const SizedBox(height: 10),
                                widget.content!,
                              ],
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        left: widget.badgeOffset.dx,
                        top: widget.badgeOffset.dy,
                        child: widget.badgeAlignment != null
                            ? const SizedBox.shrink()
                            : widget.badgeWidget ??
                                  Image.asset(
                                    widget.asset,
                                    width: widget.badgeSize,
                                    height: widget.badgeSize,
                                    fit: BoxFit.contain,
                                  ),
                      ),
                      if (widget.badgeAlignment != null)
                        Positioned.fill(
                          child: Align(
                            alignment: widget.badgeAlignment!,
                            child: Transform.translate(
                              offset: widget.badgeTranslate,
                              child:
                                  widget.badgeWidget ??
                                  Image.asset(
                                    widget.asset,
                                    width: widget.badgeSize,
                                    height: widget.badgeSize,
                                    fit: BoxFit.contain,
                                  ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
