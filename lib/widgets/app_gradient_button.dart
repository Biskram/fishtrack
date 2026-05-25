import 'package:flutter/material.dart';

import '../ui/app_theme.dart';

class AppGradientButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius borderRadius;
  final Gradient gradient;

  const AppGradientButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    this.borderRadius = const BorderRadius.all(Radius.circular(AppRadii.md)),
    this.gradient = AppGradients.primary,
  });

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    final disabled = onPressed == null;
    return Material(
      color: Colors.transparent,
      borderRadius: borderRadius,
      child: Ink(
        decoration: BoxDecoration(
          gradient: disabled ? null : (gradient == AppGradients.primary ? chrome.primaryGradient : gradient),
          color: disabled
              ? chrome.cardBackgroundAlt
              : null,
          borderRadius: borderRadius,
          border: Border.all(
            color: disabled
                ? chrome.cardBorder.withValues(alpha: 0.6)
                : Colors.white.withValues(alpha: 0.18),
          ),
          boxShadow: disabled
              ? const []
              : [
                  BoxShadow(
                    color: chrome.favoriteSpotShadow.withValues(alpha: 0.55),
                    blurRadius: 18,
                    offset: const Offset(0, 10),
                  ),
                ],
        ),
        child: InkWell(
          onTap: onPressed,
          borderRadius: borderRadius,
          child: Padding(
            padding: padding,
            child: DefaultTextStyle.merge(
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: disabled
                    ? Colors.white.withValues(alpha: 0.45)
                    : Colors.white,
                fontWeight: FontWeight.w800,
              ),
              child: IconTheme.merge(
                data: IconThemeData(
                  color: disabled
                      ? Colors.white.withValues(alpha: 0.45)
                      : Colors.white,
                ),
                child: Center(child: child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
