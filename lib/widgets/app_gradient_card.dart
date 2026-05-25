import 'package:flutter/material.dart';

import '../ui/app_theme.dart';
import '../utils/constants.dart';

class AppGradientCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final BorderRadius borderRadius;
  final Gradient gradient;
  final Color backgroundColor;
  final Color? borderColor;
  final EdgeInsetsGeometry padding;

  const AppGradientCard({
    super.key,
    required this.child,
    this.onTap,
    this.borderRadius = const BorderRadius.all(Radius.circular(AppRadii.lg)),
    // Kept for backward compatibility; the app no longer uses "glass/gradient cards".
    this.gradient = const LinearGradient(colors: [AppColors.surface2, AppColors.surface2]),
    this.backgroundColor = AppColors.surface2,
    this.borderColor = const Color(0xFF4D4D4D),
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    final resolvedBackground = backgroundColor == AppColors.surface2
        ? chrome.cardBackground
        : backgroundColor;
    final resolvedBorder = borderColor == const Color(0xFF4D4D4D)
        ? chrome.cardBorder
        : borderColor;
    final useCustomGradient = backgroundColor == AppColors.surface2;
    final resolvedGradient = useCustomGradient ? gradient : null;
    return Material(
      color: resolvedBackground,
      borderRadius: borderRadius,
      child: Ink(
        decoration: BoxDecoration(
          color: resolvedBackground,
          gradient: resolvedGradient,
          borderRadius: borderRadius,
          border: resolvedBorder == null ? null : Border.all(color: resolvedBorder),
          boxShadow: [
            BoxShadow(
              color: chrome.favoriteSpotShadow.withValues(alpha: 0.42),
              blurRadius: 18,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: borderRadius,
          child: Padding(
            padding: padding,
            child: DefaultTextStyle.merge(
              style: const TextStyle(color: AppColors.textPrimary),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
