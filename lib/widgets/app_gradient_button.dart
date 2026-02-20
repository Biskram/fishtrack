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
    final disabled = onPressed == null;
    return Material(
      color: Colors.transparent,
      borderRadius: borderRadius,
      child: Ink(
        decoration: BoxDecoration(
          gradient: disabled ? null : gradient,
          color: disabled
              ? Theme.of(context).colorScheme.surfaceContainerHighest
              : null,
          borderRadius: borderRadius,
          border: Border.all(
            color: disabled
                ? Colors.white.withValues(alpha: 0.08)
                : Colors.white.withValues(alpha: 0.12),
          ),
          boxShadow: disabled
              ? const []
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.35),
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
