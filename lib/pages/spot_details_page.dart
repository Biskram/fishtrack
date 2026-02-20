import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/saved_water.dart';
import '../services/app_state.dart';
import '../utils/constants.dart';
import '../utils/image_providers.dart';
import '../widgets/app_gradient_card.dart';
import '../widgets/app_gradient_button.dart';
import '../widgets/app_toast.dart';
import '../widgets/spot_segmented_tabs.dart';
import 'forecast_page.dart';
import 'spot_community_page.dart';

class SpotDetailsPage extends StatefulWidget {
  final SavedWater water;

  const SpotDetailsPage({super.key, required this.water});

  @override
  State<SpotDetailsPage> createState() => _SpotDetailsPageState();
}

class _SpotDetailsPageState extends State<SpotDetailsPage> {
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final spotId = widget.water.spotId;

    final catches = state.catches
        .where((c) => c.spotId == spotId)
        .toList(growable: false);
    final sessions = state.sessions
        .where((s) => s.spot.id == spotId)
        .toList(growable: false);

    final fishCounts = <String, int>{};
    for (final c in catches) {
      fishCounts.update(c.fish, (v) => v + 1, ifAbsent: () => 1);
    }
    final species = fishCounts.keys.toList()..sort();

    final bestLength = catches
        .where((c) => c.lengthCm != null && (c.photoUrl?.isNotEmpty ?? false))
        .fold<CaughtFish?>(null, (best, c) {
          if (best == null) return c;
          return (c.lengthCm ?? 0) > (best.lengthCm ?? 0) ? c : best;
        });
    final bestWeight = catches
        .where((c) => c.weightKg != null && (c.photoUrl?.isNotEmpty ?? false))
        .fold<CaughtFish?>(null, (best, c) {
          if (best == null) return c;
          return (c.weightKg ?? 0) > (best.weightKg ?? 0) ? c : best;
        });

    final photos =
        catches
            .where((c) => c.photoUrl != null && c.photoUrl!.isNotEmpty)
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.water.name),
        bottom: SpotSegmentedTabs(
          selected: SpotTab.stats,
          onSelected: (tab) {
            if (tab == SpotTab.stats) return;
            if (tab == SpotTab.forecast) {
              Navigator.of(context).pushReplacement(
                PageRouteBuilder<void>(
                  transitionDuration: const Duration(milliseconds: 220),
                  reverseTransitionDuration: const Duration(milliseconds: 180),
                  pageBuilder: (_, animation, __) => FadeTransition(
                    opacity: animation,
                    child: ForecastPage(
                      spotId: widget.water.spotId,
                      spotName: widget.water.name,
                    ),
                  ),
                ),
              );
              return;
            }
            Navigator.of(context).pushReplacement(
              PageRouteBuilder<void>(
                transitionDuration: const Duration(milliseconds: 220),
                reverseTransitionDuration: const Duration(milliseconds: 180),
                pageBuilder: (_, animation, __) => FadeTransition(
                  opacity: animation,
                  child: SpotCommunityPage(
                    spotId: widget.water.spotId,
                    spotName: widget.water.name,
                    hydroFeatureId: widget.water.hydroFeatureId,
                  ),
                ),
              ),
            );
          },
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children:
            <Widget>[
                  _SpotMiniHeader(
                    fishCaught: catches.length,
                    sessions: sessions.length,
                  ),
                  const SizedBox(height: 12),
                  _SpotMiniMapCard(
                    name: widget.water.name,
                    lat: widget.water.centroidLat,
                    lng: widget.water.centroidLng,
                  ),
                  const SizedBox(height: 12),
                  if (species.isNotEmpty) ...[
                    Text(
                      'Złowione gatunki',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final s in species.take(18))
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surface2,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: AppColors.divider),
                            ),
                            child: Text('$s (${fishCounts[s]})'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                  Text(
                    'Rekordy miejscówki',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _RecordCard(
                          title: 'Najdłuższa',
                          fish: bestLength?.fish,
                          value: bestLength?.lengthCm == null
                              ? null
                              : '${bestLength!.lengthCm} cm',
                          photoUrl: bestLength?.photoUrl,
                          onTap: bestLength == null
                              ? null
                              : () => _openCatchPreview(
                                  context,
                                  state,
                                  bestLength,
                                ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _RecordCard(
                          title: 'Najcięższa',
                          fish: bestWeight?.fish,
                          value: bestWeight?.weightKg == null
                              ? null
                              : '${bestWeight!.weightKg} kg',
                          photoUrl: bestWeight?.photoUrl,
                          onTap: bestWeight == null
                              ? null
                              : () => _openCatchPreview(
                                  context,
                                  state,
                                  bestWeight,
                                ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Zdjęcia',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  if (photos.isEmpty)
                    const Text(
                      'Brak zdjęć dla tej miejscówki.',
                      style: TextStyle(color: AppColors.textSecondary),
                    )
                  else
                    SizedBox(
                      height: 120,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: photos.length.clamp(0, 20),
                        separatorBuilder: (_, __) => const SizedBox(width: 10),
                        itemBuilder: (context, i) {
                          final c = photos[i];
                          return _PhotoThumb(
                            url: c.photoUrl!,
                            label: '${c.fish} • ${_dateLabel(c.createdAt)}',
                            onTap: () => _openCatchPreview(context, state, c),
                          );
                        },
                      ),
                    ),
                ]
                .animate(interval: 60.ms)
                .fadeIn(duration: 220.ms, curve: Curves.easeOutCubic)
                .slideY(begin: 0.04, end: 0, curve: Curves.easeOutCubic),
      ),
    );
  }

  static String _dateLabel(DateTime dt) {
    final d = DateTime(dt.year, dt.month, dt.day);
    return '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}';
  }

  static Future<void> _openCatchPreview(
    BuildContext context,
    AppState state,
    CaughtFish c,
  ) async {
    final spotName = () {
      for (final s in state.sessions) {
        if (s.spot.id == c.spotId) return s.spot.name;
      }
      return 'Miejscówka';
    }();
    await showDialog<void>(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${c.fish} • $spotName',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (c.photoUrl != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: AspectRatio(
                      aspectRatio: 4 / 5,
                      child: Image(
                        image: appImageProvider(c.photoUrl!),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                const SizedBox(height: 10),
                Text(
                  [
                    if (c.lengthCm != null) '${c.lengthCm} cm',
                    if (c.weightKg != null) '${c.weightKg} kg',
                    c.method,
                    if (c.baitType != null) 'przynęta: ${c.baitType}',
                    if (c.baitColor != null) 'kolor: ${c.baitColor}',
                    _dateLabel(c.createdAt),
                  ].join(' • '),
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SpotMiniHeader extends StatelessWidget {
  final int fishCaught;
  final int sessions;

  const _SpotMiniHeader({
    required this.fishCaught,
    required this.sessions,
  });

  @override
  Widget build(BuildContext context) {
    return AppGradientCard(
      child: Row(
        children: [
          Expanded(
            child: _Metric(label: 'Ryby', value: '$fishCaught'),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _Metric(label: 'Dni', value: '$sessions'),
          ),
        ],
      ),
    );
  }
}

class _SpotMiniMapCard extends StatelessWidget {
  final String name;
  final double lat;
  final double lng;

  const _SpotMiniMapCard({
    required this.name,
    required this.lat,
    required this.lng,
  });

  Future<void> _openExternalMap(BuildContext context) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng',
    );
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!context.mounted) return;
      showAppToast(
        context,
        message: 'Nie udało się otworzyć map.',
        icon: AppToastIcon.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppGradientCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.map_outlined, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Mapa miejscówki',
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            height: 110,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
            alignment: Alignment.center,
            child: Text(
              name,
              style: const TextStyle(
                color: Colors.white70,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: AppGradientButton(
                  onPressed: () => _openExternalMap(context),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.directions, size: 18),
                      SizedBox(width: 10),
                      Text('Pokieruj'),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  final String label;
  final String value;
  const _Metric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.78)),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _RecordCard extends StatelessWidget {
  final String title;
  final String? fish;
  final String? value;
  final String? photoUrl;
  final VoidCallback? onTap;

  const _RecordCard({
    required this.title,
    required this.fish,
    required this.value,
    required this.photoUrl,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Ink(
        height: 140,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: const Border.fromBorderSide(
            BorderSide(color: AppColors.divider),
          ),
        ),
        child: Stack(
          children: [
            if (photoUrl != null)
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image(
                    image: appImageProvider(photoUrl!),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.65),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.asset(
                          'Puchar.png',
                          width: 28,
                          height: 28,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    fish ?? '—',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    value ?? 'brak danych',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.78),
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

class _PhotoThumb extends StatelessWidget {
  final String url;
  final String label;
  final VoidCallback onTap;

  const _PhotoThumb({
    required this.url,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 120,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image(
                image: appThumbnailProvider(url, maxWidth: 320),
                fit: BoxFit.cover,
              ),
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.65),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 8,
                right: 8,
                bottom: 8,
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
