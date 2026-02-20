import 'package:flutter/material.dart';

import 'app_segmented_control.dart';

enum SpotTab { forecast, community, stats }

class SpotSegmentedTabs extends StatelessWidget implements PreferredSizeWidget {
  final SpotTab selected;
  final ValueChanged<SpotTab> onSelected;
  final bool statsEnabled;

  const SpotSegmentedTabs({
    super.key,
    required this.selected,
    required this.onSelected,
    this.statsEnabled = true,
  });

  @override
  Size get preferredSize => const Size.fromHeight(52);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: AppSegmentedControl<SpotTab>(
        value: selected,
        onChanged: (value) {
          if (value == SpotTab.stats && !statsEnabled) return;
          onSelected(value);
        },
        segments: [
          const AppSegment(value: SpotTab.forecast, label: 'Prognoza'),
          const AppSegment(value: SpotTab.community, label: 'Społeczność'),
          AppSegment(
            value: SpotTab.stats,
            label: 'Statystyki',
            enabled: statsEnabled,
          ),
        ],
      ),
    );
  }
}
