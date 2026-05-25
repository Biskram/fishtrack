import 'package:flutter/material.dart';

import '../ui/app_theme.dart';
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
    final chrome = context.chrome;
    final selectedIndex = segments.indexWhere((s) => s.value == value);
    final activeIndex = selectedIndex < 0 ? 0 : selectedIndex;

    return LayoutBuilder(
      builder: (context, constraints) {
        final totalWidth = constraints.maxWidth;
        final segmentWidth = totalWidth / segments.length;
        return Container(
          decoration: BoxDecoration(
            color: chrome.cardBackgroundAlt.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: chrome.cardBorder),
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
                        gradient: chrome.primaryGradient,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.18),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: chrome.favoriteSpotShadow.withValues(alpha: 0.35),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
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
                                        ? Colors.white
                                        : chrome.navUnselected)
                                    : chrome.navUnselected.withValues(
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
