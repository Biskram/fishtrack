import 'package:flutter/material.dart';

import '../ui/app_theme.dart';
import '../utils/constants.dart';

class AppBottomNavItem {
  final IconData icon;
  final IconData? activeIcon;
  final String label;
  final bool showDot;

  const AppBottomNavItem({
    required this.icon,
    this.activeIcon,
    required this.label,
    this.showDot = false,
  });
}

class AppBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<AppBottomNavItem> items;

  const AppBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 2, 12, 8),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            decoration: BoxDecoration(
              color: chrome.navBackground.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: chrome.navBorder.withValues(alpha: 0.75)),
              boxShadow: [
                BoxShadow(
                  color: chrome.favoriteSpotShadow.withValues(alpha: 0.45),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: [
                for (var i = 0; i < items.length; i++)
                  Expanded(
                    child: _NavItem(
                      item: items[i],
                      selected: i == currentIndex,
                      onTap: () => onTap(i),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final AppBottomNavItem item;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    final iconColor = selected ? Colors.white : chrome.navUnselected;
    final labelStyle = TextStyle(
      color: selected ? Colors.white : chrome.navUnselected,
      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
      fontSize: 10,
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
        padding: const EdgeInsets.symmetric(vertical: 5),
        decoration: BoxDecoration(
          color: selected
              ? chrome.navSelected
              : chrome.subtleSurface.withValues(alpha: 0.20),
          borderRadius: BorderRadius.circular(18),
          border: selected
              ? Border.all(color: Colors.white.withValues(alpha: 0.18))
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  selected ? (item.activeIcon ?? item.icon) : item.icon,
                  color: iconColor,
                  size: 22,
                ),
                if (item.showDot)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: AppColors.success,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: chrome.navBackground,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(item.label, style: labelStyle),
          ],
        ),
      ),
    );
  }
}
