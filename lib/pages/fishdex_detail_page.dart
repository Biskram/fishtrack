import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../services/app_state.dart';
import '../utils/app_config.dart';
import '../utils/constants.dart';
import '../utils/image_providers.dart';
import '../widgets/app_gradient_card.dart';

class FishDexDetailPage extends StatelessWidget {
  final String fishName;

  const FishDexDetailPage({super.key, required this.fishName});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);

    final spotNames = <String, String>{};
    for (final s in state.sessions) {
      spotNames[s.spot.id] = s.spot.name;
    }

    final catches = state.catches
        .where((c) => c.fish == fishName)
        .toList(growable: false);
    catches.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    if (catches.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(fishName)),
        body: const Center(
          child: Text(
            'Brak wpisów dla tego gatunku.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
      );
    }

    final stats = state.fishDexStats[fishName];

    CaughtFish? recordByLength;
    for (final c in catches) {
      final len = c.lengthCm;
      if (len == null) continue;
      final current = recordByLength;
      if (current == null || (current.lengthCm ?? 0) < len) recordByLength = c;
    }

    CaughtFish? recordByWeight;
    for (final c in catches) {
      final w = c.weightKg;
      if (w == null) continue;
      final current = recordByWeight;
      if (current == null || (current.weightKg ?? 0) < w) recordByWeight = c;
    }

    final record =
        recordByWeight ?? recordByLength ?? (catches.isNotEmpty ? catches.first : null);

    final recordUrl = (record?.photoUrl ?? '').trim();
    final latin = _latinNames[fishName];

    return Scaffold(
      appBar: AppBar(title: Text(fishName)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          AppGradientCard(
            backgroundColor: AppColors.accentBlue,
            borderColor: null,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            fishName,
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                ),
                          ),
                          if (latin != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              latin,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.78),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                      ),
                      child: Text(
                        '+${AppConfig.xpFishDexNew} XP',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: AspectRatio(
                    aspectRatio: 16 / 10,
                    child: recordUrl.isEmpty
                        ? Container(
                            color: Colors.black.withValues(alpha: 0.12),
                            child: Center(
                              child: Image.asset(
                                'odblokowana.png',
                                width: 120,
                                height: 120,
                                fit: BoxFit.contain,
                              ),
                            ),
                          )
                        : Image(image: appImageProvider(recordUrl), fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _StatBox(
                        icon: Icons.catching_pokemon_rounded,
                        label: 'Złowione',
                        value: '${stats?.count ?? catches.length}×',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatBox(
                        icon: Icons.straighten_rounded,
                        label: 'Długość',
                        value: stats?.bestLengthCm == null ? '—' : '${stats!.bestLengthCm} cm',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _StatBox(
                        icon: Icons.scale_rounded,
                        label: 'Waga',
                        value: stats?.bestWeightKg == null
                            ? '—'
                            : '${stats!.bestWeightKg!.toStringAsFixed(1)} kg',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatBox(
                        icon: Icons.workspace_premium_rounded,
                        label: 'Nagroda',
                        value: '+${AppConfig.xpFishDexNew}',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Twoje zdjęcia',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                ),
          ),
          const SizedBox(height: 10),
          _PhotoGrid(
            fishName: fishName,
            catches: catches,
            spotNames: spotNames,
          ),
        ]
            .animate(interval: 60.ms)
            .fadeIn(duration: 220.ms, curve: Curves.easeOutCubic)
            .slideY(begin: 0.04, end: 0, curve: Curves.easeOutCubic),
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _StatBox({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: Colors.white.withValues(alpha: 0.86)),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.78),
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 20,
              height: 1.0,
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoGrid extends StatelessWidget {
  final String fishName;
  final List<CaughtFish> catches;
  final Map<String, String> spotNames;

  const _PhotoGrid({
    required this.fishName,
    required this.catches,
    required this.spotNames,
  });

  @override
  Widget build(BuildContext context) {
    final photos = catches
        .where((c) => (c.photoUrl ?? '').trim().isNotEmpty)
        .toList(growable: false);
    if (photos.isEmpty) {
      return const Text(
        'Brak zdjęć — dodaj rybę ze zdjęciem, żeby pojawiły się tutaj.',
        style: TextStyle(color: AppColors.textSecondary),
      );
    }

    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: photos.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
      ),
      itemBuilder: (context, i) {
        final c = photos[i];
        final spotName = spotNames[c.spotId] ?? 'Miejscówka';
        return GestureDetector(
          onTap: () => showDialog<void>(
            context: context,
            builder: (_) => _CatchPhotoDialog(
              fishName: fishName,
              catchEntry: c,
              spotName: spotName,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image(
              image: appThumbnailProvider(c.photoUrl!, maxWidth: 320),
              fit: BoxFit.cover,
            ),
          ),
        );
      },
    );
  }
}

class _CatchPhotoDialog extends StatelessWidget {
  final String fishName;
  final CaughtFish catchEntry;
  final String spotName;

  const _CatchPhotoDialog({
    required this.fishName,
    required this.catchEntry,
    required this.spotName,
  });

  @override
  Widget build(BuildContext context) {
    final url = (catchEntry.photoUrl ?? '').trim();
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(14),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.divider),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
              child: AspectRatio(
                aspectRatio: 1,
                child: url.isEmpty
                    ? const Center(
                        child: Text(
                          'Brak zdjęcia',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      )
                    : Image(image: appImageProvider(url), fit: BoxFit.cover),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fishName,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '$spotName • ${_formatDateTime(catchEntry.createdAt)}',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      if (catchEntry.lengthCm != null)
                        _Chip(label: 'Długość', value: '${catchEntry.lengthCm} cm'),
                      if (catchEntry.weightKg != null)
                        _Chip(
                          label: 'Waga',
                          value: '${catchEntry.weightKg!.toStringAsFixed(1)} kg',
                        ),
                      _Chip(label: 'Metoda', value: catchEntry.method),
                      if ((catchEntry.baitType ?? '').trim().isNotEmpty)
                        _Chip(label: 'Przynęta', value: catchEntry.baitType!.trim()),
                      if ((catchEntry.baitColor ?? '').trim().isNotEmpty)
                        _Chip(label: 'Kolor', value: catchEntry.baitColor!.trim()),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Zamknij'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final String value;

  const _Chip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
      ),
      child: Text(
        '$label: $value',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.78),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

String _formatDate(DateTime dt) {
  return '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}.${dt.year.toString().padLeft(4, '0')}';
}

String _formatDateTime(DateTime dt) {
  final hh = dt.hour.toString().padLeft(2, '0');
  final mm = dt.minute.toString().padLeft(2, '0');
  return '${_formatDate(dt)} $hh:$mm';
}

const _latinNames = <String, String>{
  'Szczupak': 'Esox lucius',
  'Okoń': 'Perca fluviatilis',
  'Sandacz': 'Sander lucioperca',
  'Karp': 'Cyprinus carpio',
  'Leszcz': 'Abramis brama',
  'Płoć': 'Rutilus rutilus',
  'Sum': 'Silurus glanis',
  'Lin': 'Tinca tinca',
  'Węgorz': 'Anguilla anguilla',
  'Karaś': 'Carassius carassius',
  'Boleń': 'Aspius aspius',
  'Kleń': 'Squalius cephalus',
};
