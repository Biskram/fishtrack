import 'package:flutter/material.dart';

import '../utils/constants.dart';

class AppSegment<T> {
  final T value;
  final String label;
  final bool enabled;

  const AppSegment({
    required this.value,
    required this.label,
    this.enabled = true,
  });
}

class AppSegmentedControl<T> extends StatelessWidget {
  final List<AppSegment<T>> segments;
  final T value;
  final ValueChanged<T> onChanged;
  final EdgeInsetsGeometry padding;

  const AppSegmentedControl({
    super.key,
    required this.segments,
    required this.value,
    required this.onChanged,
    this.padding = const EdgeInsets.all(4),
  });

  @override
  Widget build(BuildContext context) {
    final selectedIndex = segments.indexWhere((s) => s.value == value);
    final activeIndex = selectedIndex < 0 ? 0 : selectedIndex;

    return LayoutBuilder(
      builder: (context, constraints) {
        final totalWidth = constraints.maxWidth;
        final segmentWidth = totalWidth / segments.length;
        return Container(
          decoration: BoxDecoration(
            color: AppColors.surface2.withValues(alpha: 0.98),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppColors.surface4.withValues(alpha: 0.7)),
          ),
          padding: padding,
          child: SizedBox(
            height: 38,
            child: Stack(
              children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  left: segmentWidth * activeIndex,
                  top: 0,
                  bottom: 0,
                  width: segmentWidth,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.surface3,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: AppColors.surface4.withValues(alpha: 0.8),
                        ),
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (final segment in segments)
                      Expanded(
                        child: GestureDetector(
                          onTap:
                              segment.enabled
                                  ? () => onChanged(segment.value)
                                  : null,
                          child: Center(
                            child: Text(
                              segment.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: segment.enabled
                                    ? (segment.value == value
                                        ? AppColors.textPrimary
                                        : AppColors.textSecondary)
                                    : AppColors.textSecondary.withValues(
                                        alpha: 0.5,
                                      ),
                                fontWeight:
                                    segment.value == value
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
