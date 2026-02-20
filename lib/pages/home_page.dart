import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../utils/constants.dart';
import '../utils/helpers.dart';
import '../services/api_service.dart';
import '../services/app_state.dart';
import '../services/app_shell_actions.dart';
import '../utils/app_config.dart';
import '../models/forecast.dart';
import '../models/hydro_name_item.dart';
import '../models/saved_water.dart';
import '../models/water_body.dart';
import '../services/location_service.dart';
import '../widgets/favorite_spot_card.dart';
import '../widgets/app_gradient_button.dart';
import '../widgets/app_gradient_card.dart';
import '../widgets/app_segmented_control.dart';
import 'forecast_page.dart';
import 'spot_community_page.dart';
import 'spot_details_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final ApiService _api = ApiService();
  final LocationService _location = const LocationService();
  late Future<_HomeData> _future;
  bool _initialized = false;
  bool _heroExpanded = false;

  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    setState(() {
      _future = _load();
    });
    _initialized = true;
  }

  Future<_HomeData> _load() async {
    final pos = await _location.getCurrentLocation();
    final userPos = pos ?? (52.2297, 21.0122);
    final waters = await _api.getMyWaters();
    final Map<String, ForecastData> forecasts = {};
    for (final w in waters) {
      try {
        forecasts[w.spotId] = await _api.getForecast(w.spotId);
      } catch (_) {}
    }
    final recommendedRaw = await _api.getWatersNear(
      lat: userPos.$1,
      lng: userPos.$2,
      radiusKm: 35,
      limit: 18,
      namedOnly: true,
    );
    final takenNames = waters.map((w) => w.nameKey).toSet();
    final recommended = recommendedRaw
        .where((w) => (w.name ?? '').trim().isNotEmpty)
        .where((w) => !takenNames.contains(normalizeNameKey(w.name ?? '')))
        .toList(growable: false);
    return _HomeData(
      waters: waters,
      forecasts: forecasts,
      recommended: recommended,
      userPos: userPos,
    );
  }

  Future<void> refreshData() async {
    setState(() {
      _future = _load();
    });
    await _future;
  }

  Future<void> _openAddSpotSheet({
    required List<SavedWater> waters,
    required (double, double) userPos,
  }) async {
    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      showDragHandle: false,
      builder: (_) => _AddSpotSheet(api: _api, userPos: userPos),
    );
    if (added == true && mounted) {
      await refreshData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: refreshData,
      child: FutureBuilder<_HomeData>(
        future: _future,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const _HomeLoadingView();
          }

          final data = snapshot.data!;
          final sections = <Widget>[
            _buildHeroHeader(context, AppStateScope.of(context), data.waters),
            const SizedBox(height: 12),
            _RecommendedSpotsSection(
              spots: data.recommended,
              userPos: data.userPos,
              onOpenSpot: (spot) {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => SpotCommunityPage(
                      spotId: spot.id,
                      spotName: spot.name ?? 'Miejscówka',
                      hydroFeatureId: spot.id,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            _MyWatersSection(
              state: AppStateScope.of(context),
              waters: data.waters,
              forecasts: data.forecasts,
              onOpenAddSheet: () =>
                  _openAddSpotSheet(waters: data.waters, userPos: data.userPos),
              onRemoveWater: (w) async {
                await _api.removeMyWater(nameKey: w.nameKey);
                if (mounted) await refreshData();
              },
              onOpenMapToWater: (w) => AppShellActions.openMap?.call(
                waterName: w.name,
                lat: w.centroidLat,
                lng: w.centroidLng,
              ),
              onOpenForecast: (spotId, name) {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        ForecastPage(spotId: spotId, spotName: name),
                  ),
                );
              },
            ),
          ];

          return Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF061A3A).withValues(alpha: 0.45),
                  AppColors.background,
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: sections
                  .animate(interval: 60.ms)
                  .fadeIn(duration: 240.ms, curve: Curves.easeOutCubic)
                  .slideY(begin: 0.06, end: 0, curve: Curves.easeOutCubic),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeroHeader(
    BuildContext context,
    AppState state,
    List<SavedWater> waters,
  ) {
    final xp = state.xp;
    final level = AppConfig.levelForXp(xp);
    final current = AppConfig.currentLevel(xp);
    final next = AppConfig.nextLevel(xp);
    final nextXp = next?.minXp ?? current.minXp;
    final progress = AppConfig.progressToNext(xp);
    final tasks = _taskItems(state, waters);

    return InkWell(
      onTap: () => setState(() => _heroExpanded = !_heroExpanded),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.accentBlue, AppColors.primary],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 18,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Image.asset(
                  'Puchar.png',
                  width: 46,
                  height: 46,
                  fit: BoxFit.contain,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Cześć, ${state.username}',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Zdobądź punkty',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.72),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${current.name} • Level $level',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.72),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$xp XP',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _WaveProgressBar(
                    value: progress,
                    height: 12,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '$xp / $nextXp',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.75),
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  'Zadania i punkty',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: Colors.white.withValues(alpha: 0.88),
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const Spacer(),
                Icon(
                  _heroExpanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  color: Colors.white.withValues(alpha: 0.90),
                ),
              ],
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              child: !_heroExpanded || tasks.isEmpty
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Column(
                        children: [
                          for (final task in tasks) ...[
                            _CompactTaskRow(task: task, inHero: true),
                            const SizedBox(height: 8),
                          ],
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  List<_TaskItem> _taskItems(AppState state, List<SavedWater> waters) {
    final tasks = <_TaskItem>[];

    final posted = state.todayPublicPosts > 0;
    tasks.add(
      _TaskItem(
        title: 'Udostępnij zdjęcie w społeczności',
        subtitle: posted ? 'Zrobione dziś' : 'Raz dziennie',
        xp: AppConfig.xpShareCatch,
        progress: posted ? 1 : 0,
      ),
    );

    final bonusProgress =
        AppConfig.maxSpeciesCountedPerDay == 0
            ? 0.0
            : state.dailyBonusSpeciesCount /
                AppConfig.maxSpeciesCountedPerDay;
    tasks.add(
      _TaskItem(
        title: 'Uzupełnij na co bierze (3 gatunki)',
        subtitle:
            '${state.dailyBonusSpeciesCount}/${AppConfig.maxSpeciesCountedPerDay} dziś',
        xp: AppConfig.xpCatchBonusWithBait,
        progress: bonusProgress.clamp(0.0, 1.0),
      ),
    );

    if (waters.isNotEmpty) {
      final unrated = waters.firstWhere(
        (w) => state.getSpotRating(w.spotId) == null,
        orElse: () => waters.first,
      );
      final ratedCount =
          waters.where((w) => state.getSpotRating(w.spotId) != null).length;
      final progress =
          waters.isEmpty ? 0.0 : ratedCount / waters.length.clamp(1, 999);
      final hasUnrated = state.getSpotRating(unrated.spotId) == null;

      tasks.add(
        _TaskItem(
          title: hasUnrated
              ? 'Oceń miejscówkę i zgarnij XP'
              : 'Wszystkie miejscówki ocenione',
          subtitle: hasUnrated ? unrated.name : 'Brawo!',
          xp: AppConfig.xpSpotRating,
          progress: hasUnrated ? progress.clamp(0.0, 1.0) : 1,
        ),
      );
    }

    return tasks;
  }
}

class _HomeLoadingView extends StatelessWidget {
  const _HomeLoadingView();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: const [
        SizedBox(height: 140),
        Center(child: CircularProgressIndicator()),
      ],
    );
  }
}

class _HomeData {
  final List<SavedWater> waters;
  final Map<String, ForecastData> forecasts;
  final List<WaterBody> recommended;
  final (double, double) userPos;

  const _HomeData({
    required this.waters,
    required this.forecasts,
    required this.recommended,
    required this.userPos,
  });
}

class _WaveProgressBar extends StatefulWidget {
  final double value;
  final double height;

  const _WaveProgressBar({required this.value, this.height = 10});

  @override
  State<_WaveProgressBar> createState() => _WaveProgressBarState();
}

class _WaveProgressBarState extends State<_WaveProgressBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final value = widget.value.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: widget.height,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return CustomPaint(
              painter: _WavePainter(
                progress: value,
                phase: _controller.value * 2 * 3.14159,
                baseColor: Colors.white.withValues(alpha: 0.24),
                fillColor: Colors.white.withValues(alpha: 0.92),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  final double progress;
  final double phase;
  final Color baseColor;
  final Color fillColor;

  _WavePainter({
    required this.progress,
    required this.phase,
    required this.baseColor,
    required this.fillColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final basePaint = Paint()..color = baseColor;
    canvas.drawRect(Offset.zero & size, basePaint);

    final width = size.width * progress;
    if (width <= 0) return;

    final fillPaint = Paint()..color = fillColor;
    canvas.drawRect(Rect.fromLTWH(0, 0, width, size.height), fillPaint);

    // Subtle animated “wave” only at the end-cap (so the bar doesn’t look cut off).
    final capWidth = math.min(18.0, width);
    final capStart = math.max(0.0, width - capWidth);
    final amplitude = size.height * 0.22;
    final capPhase = math.sin(phase) * amplitude;

    final capPath = Path()
      ..moveTo(capStart, size.height)
      ..quadraticBezierTo(
        capStart + capWidth * 0.4,
        size.height * 0.6 + capPhase,
        width,
        size.height * 0.5,
      )
      ..quadraticBezierTo(
        capStart + capWidth * 0.4,
        size.height * 0.4 - capPhase,
        capStart,
        0,
      )
      ..lineTo(width, 0)
      ..lineTo(width, size.height)
      ..close();

    final capPaint = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.35);
    canvas.drawPath(capPath, capPaint);
  }

  @override
  bool shouldRepaint(covariant _WavePainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.phase != phase;
  }
}

class _CompactTaskRow extends StatelessWidget {
  final _TaskItem task;
  final bool inHero;

  const _CompactTaskRow({required this.task, this.inHero = false});

  @override
  Widget build(BuildContext context) {
    final progress = task.progress.clamp(0.0, 1.0);
    final done = progress >= 1.0;

    final bg = inHero
        ? Colors.black.withValues(alpha: 0.16)
        : AppColors.surface3;
    final border = inHero
        ? Colors.white.withValues(alpha: 0.14)
        : AppColors.surface4.withValues(alpha: 0.6);
    final pillBg = inHero
        ? Colors.white.withValues(alpha: 0.16)
        : AppColors.primary.withValues(alpha: 0.20);
    final pillBorder = inHero
        ? Colors.white.withValues(alpha: 0.14)
        : AppColors.primary.withValues(alpha: 0.55);
    final barBg = inHero
        ? Colors.white.withValues(alpha: 0.18)
        : Colors.white.withValues(alpha: 0.14);
    final barFg = inHero ? Colors.white : AppColors.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: done
                      ? (inHero
                          ? Colors.white.withValues(alpha: 0.22)
                          : AppColors.primary.withValues(alpha: 0.18))
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: done
                        ? Colors.transparent
                        : (inHero
                            ? Colors.white.withValues(alpha: 0.34)
                            : AppColors.primary.withValues(alpha: 0.55)),
                  ),
                ),
                child: done
                    ? const Icon(Icons.check, size: 13, color: Colors.white)
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      task.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.74),
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: pillBg,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: pillBorder,
                  ),
                ),
                child: Text(
                  '+${task.xp} XP',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 2.6,
              backgroundColor: barBg,
              color: barFg,
            ),
          ),
        ],
      ),
    );
  }
}

class _TaskItem {
  final String title;
  final String subtitle;
  final int xp;
  final double progress;

  const _TaskItem({
    required this.title,
    required this.subtitle,
    required this.xp,
    required this.progress,
  });
}

class _RecommendedSpotsSection extends StatelessWidget {
  final List<WaterBody> spots;
  final (double, double) userPos;
  final void Function(WaterBody spot) onOpenSpot;

  const _RecommendedSpotsSection({
    required this.spots,
    required this.userPos,
    required this.onOpenSpot,
  });

  @override
  Widget build(BuildContext context) {
    if (spots.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Polecane w Twojej okolicy',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 112,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: spots.length.clamp(0, 12),
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, i) {
              final spot = spots[i];
              final distance = haversineKm(
                lat1: userPos.$1,
                lng1: userPos.$2,
                lat2: spot.lat,
                lng2: spot.lng,
              );
              return _RecommendedSpotCard(
                name: spot.name ?? 'Miejscówka',
                type: (spot.waterType ?? '').toUpperCase(),
                distanceKm: distance,
                onTap: () => onOpenSpot(spot),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _RecommendedSpotCard extends StatelessWidget {
  final String name;
  final String type;
  final double distanceKm;
  final VoidCallback onTap;

  const _RecommendedSpotCard({
    required this.name,
    required this.type,
    required this.distanceKm,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 220,
        child: AppGradientCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (type.isNotEmpty)
                Text(
                  type,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              const SizedBox(height: 6),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                ),
              ),
              const Spacer(),
              Row(
                children: [
                  const Icon(
                    Icons.place_outlined,
                    size: 16,
                    color: Colors.white70,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${distanceKm.toStringAsFixed(1)} km',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MyWatersSection extends StatelessWidget {
  final AppState state;
  final List<SavedWater> waters;
  final Map<String, ForecastData> forecasts;
  final VoidCallback onOpenAddSheet;
  final Future<void> Function(SavedWater water) onRemoveWater;
  final void Function(SavedWater water) onOpenMapToWater;
  final void Function(String spotId, String name) onOpenForecast;

  const _MyWatersSection({
    required this.state,
    required this.waters,
    required this.forecasts,
    required this.onOpenAddSheet,
    required this.onRemoveWater,
    required this.onOpenMapToWater,
    required this.onOpenForecast,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Twoje miejscówki',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (waters.isEmpty)
          Column(
            children: [
              _AddSpotCard(onTap: onOpenAddSheet),
              const SizedBox(height: 10),
              Text(
                'Dodaj miejscówkę',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: Colors.white.withValues(alpha: 0.82),
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Prognoza, społeczność i statystyki',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          )
        else
          Column(
            children: [
              for (final w in waters)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: forecasts[w.spotId] == null
                      ? Card(
                          child: ListTile(
                            title: Text(w.name),
                            subtitle: const Text(
                              'Brak prognozy (chwilowo) — spróbuj odświeżyć',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.bolt),
                              onPressed: () => onOpenForecast(w.spotId, w.name),
                            ),
                            onTap: () => onOpenMapToWater(w),
                          ),
                        )
                      : FavoriteSpotCard(
                          forecast: forecasts[w.spotId]!,
                          spotName: w.name,
                          spotLat: w.centroidLat,
                          spotLng: w.centroidLng,
                          fishCaught: state.spotFishCaught(w.spotId),
                          onRemove: () async {
                            final ok = await showDialog<bool>(
                              context: context,
                              builder: (_) => AlertDialog(
                                title: const Text('Usunąć miejscówkę?'),
                                content: Text(
                                  'Miejscówka "${w.name}" zniknie z Twojej listy, ale Twoje dane się nie usuną.',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.of(context).pop(false),
                                    child: const Text('Anuluj'),
                                  ),
                                  AppGradientButton(
                                    onPressed: () =>
                                        Navigator.of(context).pop(true),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 10,
                                    ),
                                    child: const Text('Usuń'),
                                  ),
                                ],
                              ),
                            );
                            if (ok != true) return;
                            await onRemoveWater(w);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Usunięto miejscówkę.'),
                                ),
                              );
                            }
                          },
                          onOpenMap: () => onOpenMapToWater(w),
                          onOpenForecast: () =>
                              onOpenForecast(w.spotId, w.name),
                          onOpenCommunity: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => SpotCommunityPage(
                                spotId: w.spotId,
                                spotName: w.name,
                                hydroFeatureId: w.hydroFeatureId,
                              ),
                            ),
                          ),
                          onOpenStats: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => SpotDetailsPage(water: w),
                            ),
                          ),
                        ),
                ),
              _AddSpotCard(onTap: onOpenAddSheet),
            ],
          ),
      ],
    );
  }
}

class _AddSpotCard extends StatelessWidget {
  final VoidCallback onTap;

  const _AddSpotCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 18,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Icon(
              Icons.add,
              color: Colors.white,
              size: 30,
            ),
          ),
        ),
      ),
    );
  }
}

class _AddSpotSheet extends StatefulWidget {
  final ApiService api;
  final (double, double) userPos;

  const _AddSpotSheet({required this.api, required this.userPos});

  @override
  State<_AddSpotSheet> createState() => _AddSpotSheetState();
}

class _AddSpotSheetState extends State<_AddSpotSheet> {
  final TextEditingController _search = TextEditingController();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _address = TextEditingController();
  final TextEditingController _lat = TextEditingController();
  final TextEditingController _lng = TextEditingController();

  bool _loading = false;
  String? _error;
  List<HydroNameItem> _results = const [];
  int _tab = 0;

  @override
  void dispose() {
    _search.dispose();
    _name.dispose();
    _address.dispose();
    _lat.dispose();
    _lng.dispose();
    super.dispose();
  }

  Future<void> _searchNames() async {
    final q = _search.text.trim();
    if (q.isEmpty) {
      setState(() {
        _results = const [];
        _error = null;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await widget.api.searchHydroNames(query: q, limit: 30);
      if (!mounted) return;
      setState(() {
        _results = items;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Nie udało się pobrać miejscówek.';
      });
    }
  }

  String _distanceLabel(HydroNameItem item) {
    final d = haversineKm(
      lat1: widget.userPos.$1,
      lng1: widget.userPos.$2,
      lat2: item.centroidLat,
      lng2: item.centroidLng,
    );
    return d < 10 ? '${d.toStringAsFixed(1)} km' : '${d.toStringAsFixed(0)} km';
  }

  (Color bg, Color fg, IconData icon) _typeStyle(String featureType) {
    final t = featureType.toLowerCase();
    if (t.contains('rzeka')) {
      return (
        const Color(0xFF00C2A8).withValues(alpha: 0.16),
        const Color(0xFF00C2A8),
        Icons.water_rounded,
      );
    }
    return (
      AppColors.primary.withValues(alpha: 0.16),
      AppColors.primary,
      Icons.waves_rounded,
    );
  }

  Future<void> _addFromDb(HydroNameItem item) async {
    final next = await widget.api.addMyWater(
      name: item.name,
      centroidLat: item.centroidLat,
      centroidLng: item.centroidLng,
      hydroFeatureId: item.hydroFeatureId,
      isPrivate: false,
    );
    if (!mounted) return;
    if (next.isNotEmpty) Navigator.of(context).pop(true);
  }

  Future<void> _addCustom() async {
    final name = _name.text.trim();
    final lat = double.tryParse(_lat.text.replaceAll(',', '.'));
    final lng = double.tryParse(_lng.text.replaceAll(',', '.'));
    if (name.length < 2 || lat == null || lng == null) {
      setState(() => _error = 'Podaj nazwę oraz poprawne współrzędne.');
      return;
    }
    final next = await widget.api.addMyWater(
      name: name,
      centroidLat: lat,
      centroidLng: lng,
      isPrivate: true,
    );
    if (!mounted) return;
    if (next.isNotEmpty) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final sheetHeight = MediaQuery.sizeOf(context).height * 0.86;
    return SafeArea(
      top: false,
      child: SizedBox(
        height: sheetHeight,
        child: Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 12,
            bottom: 16 + MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Dodaj łowisko',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Zamknij',
                    onPressed: () => Navigator.of(context).pop(false),
                    icon: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: AppColors.surface2,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.10),
                        ),
                      ),
                      child: const Icon(Icons.close, color: Colors.white),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              AppSegmentedControl<int>(
                value: _tab,
                onChanged: (v) => setState(() => _tab = v),
                segments: const [
                  AppSegment(value: 0, label: 'Z bazy'),
                  AppSegment(value: 1, label: 'Poza bazą'),
                ],
              ),
              const SizedBox(height: 12),
              if (_tab == 0) ...[
                TextField(
                  controller: _search,
                  onChanged: (_) => _searchNames(),
                  decoration: InputDecoration(
                    hintText: 'Szukaj łowiska (np. Jezioro…)',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: AppColors.surface2,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: Colors.white.withValues(alpha: 0.08),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: AppColors.primary.withValues(alpha: 0.65),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: _loading
                      ? const Center(child: CircularProgressIndicator())
                      : _error != null
                      ? Center(
                          child: Text(
                            _error!,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        )
                      : _results.isEmpty
                      ? const Center(
                          child: Text(
                            'Brak wyników.',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        )
                      : ListView.separated(
                          itemCount: _results.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (context, i) {
                            final item = _results[i];
                            final style = _typeStyle(item.featureType);
                            return Material(
                              color: AppColors.surface2,
                              borderRadius: BorderRadius.circular(16),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () => _addFromDb(item),
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: style.$1,
                                          borderRadius: BorderRadius.circular(14),
                                          border: Border.all(
                                            color: style.$2.withValues(alpha: 0.30),
                                          ),
                                        ),
                                        child: Icon(
                                          style.$3,
                                          color: style.$2,
                                          size: 22,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${item.featureType.toUpperCase()}  •  ${_distanceLabel(item)}',
                                              style: TextStyle(
                                                color: Colors.white.withValues(
                                                  alpha: 0.70,
                                                ),
                                                fontWeight: FontWeight.w700,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      _AddRowButton(
                                        onPressed: () => _addFromDb(item),
                                        label: 'Dodaj',
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ] else ...[
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      TextField(
                        controller: _name,
                        decoration: const InputDecoration(
                          hintText: 'Nazwa miejscówki',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _address,
                        decoration: const InputDecoration(
                          hintText: 'Adres/opis (opcjonalnie)',
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _lat,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    signed: true,
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                hintText: 'Szerokość (lat)',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: _lng,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    signed: true,
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                hintText: 'Długość (lng)',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Miejscówki spoza bazy są prywatne i nie mają statystyk społeczności.',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      AppGradientButton(
                        onPressed: _addCustom,
                        child: const Text('Dodaj prywatną'),
                      ),
                    ],
                  ),
                ),
              ],
              if (_error != null && !_loading && _tab == 1) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AddRowButton extends StatelessWidget {
  final VoidCallback onPressed;
  final String label;

  const _AddRowButton({required this.onPressed, required this.label});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.55)),
          ),
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }
}
