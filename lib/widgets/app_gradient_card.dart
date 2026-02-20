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
    return Material(
      color: backgroundColor,
      borderRadius: borderRadius,
      child: Ink(
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: borderRadius,
          border: borderColor == null ? null : Border.all(color: borderColor!),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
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
