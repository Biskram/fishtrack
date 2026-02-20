import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../services/api_service.dart';
import '../services/app_shell_actions.dart';
import '../services/app_state.dart';
import '../models/forecast.dart';
import '../utils/constants.dart';
import '../models/saved_water.dart';
import '../widgets/app_gradient_card.dart';
import 'spot_details_page.dart';

class MySpotsPage extends StatefulWidget {
  const MySpotsPage({super.key});

  @override
  State<MySpotsPage> createState() => _MySpotsPageState();
}

class _MySpotsPageState extends State<MySpotsPage> {
  final ApiService _api = ApiService();
  late Future<List<SavedWater>> _future;
  final Map<String, ForecastData> _forecasts = {};

  @override
  void initState() {
    super.initState();
    _future = _api.getMyWaters();
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    setState(() {
      _future = _api.getMyWaters();
    });
    try {
      await _future;
    } catch (_) {
      // RefreshIndicator future should not crash the app.
    }
  }

  Future<ForecastData?> _loadForecast(String spotId) async {
    final existing = _forecasts[spotId];
    if (existing != null) return existing;
    try {
      final f = await _api.getForecast(spotId);
      if (!mounted) return null;
      setState(() => _forecasts[spotId] = f);
      return f;
    } catch (_) {
      return null;
    }
  }

  int? _next3hScore(ForecastData f) {
    if (f.hourly.isEmpty) return null;
    final now = DateTime.now();
    final idx = now.hour.clamp(0, f.hourly.length - 1);
    final slice = f.hourly.skip(idx).take(3).toList(growable: false);
    if (slice.isEmpty) return null;
    final avg = slice.fold<int>(0, (s, h) => s + h.score) / slice.length;
    return avg.round();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Moje miejscówki')),
      body: FutureBuilder<List<SavedWater>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          const Text(
                            'Nie udało się odświeżyć miejscówek.',
                            style: TextStyle(fontWeight: FontWeight.w800),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Sprawdź czy backend działa i spróbuj ponownie.',
                            style: TextStyle(color: AppColors.textSecondary),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          TextButton.icon(
                            onPressed: _refresh,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Odśwież'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          final waters = snapshot.data ?? const <SavedWater>[];

          if (waters.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: const [
                  Text(
                    'Nie masz jeszcze dodanych miejscówek.\nDodaj je z Mapy przyciskiem +.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children:
                  <Widget>[
                        AppGradientCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Moje miejscówki',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(color: Colors.white),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Tylko dodane miejscówki mają kontur na mapie i statystyki.',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.78),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        for (final w in waters)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: AppGradientCard(
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => SpotDetailsPage(water: w),
                                ),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          w.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Wrap(
                                          spacing: 10,
                                          runSpacing: 6,
                                          children: [
                                            _MiniStat(
                                              label: 'Ryby',
                                              value:
                                                  '${state.spotFishCaught(w.spotId)}',
                                            ),
                                            _MiniStat(
                                              label: 'Dni',
                                              value:
                                                  '${state.spotTimesFished(w.spotId)}',
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        FutureBuilder<ForecastData?>(
                                          future: _loadForecast(w.spotId),
                                          builder: (context, snap) {
                                            final f = snap.data;
                                            final score = f == null
                                                ? null
                                                : _next3hScore(f);
                                            return Text(
                                              score == null
                                                  ? 'Aktywność (3h): —'
                                                  : 'Aktywność (3h): $score/100',
                                              style: TextStyle(
                                                color: Colors.white.withValues(
                                                  alpha: 0.70,
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _IconPill(
                                        tooltip: 'Mapa',
                                        icon: Icons.map_outlined,
                                        onTap: () {
                                          AppShellActions.openMap?.call(
                                            waterName: w.name,
                                            lat: w.centroidLat,
                                            lng: w.centroidLng,
                                          );
                                          Navigator.of(context).pop();
                                        },
                                      ),
                                      const SizedBox(height: 8),
                                      _IconPill(
                                        tooltip: 'Usuń',
                                        icon: Icons.delete_outline,
                                        onTap: () async {
                                          await _api.removeMyWater(
                                            nameKey: w.nameKey,
                                          );
                                          await _refresh();
                                        },
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ]
                      .animate(interval: 70.ms)
                      .fadeIn(duration: 220.ms, curve: Curves.easeOutCubic)
                      .slideY(begin: 0.05, end: 0, curve: Curves.easeOutCubic),
            ),
          );
        },
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  const _MiniStat({required this.label, required this.value});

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
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.78),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _IconPill extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  const _IconPill({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Tooltip(
        message: tooltip,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
          ),
          child: Icon(
            icon,
            size: 18,
            color: Colors.white.withValues(alpha: 0.85),
          ),
        ),
      ),
    );
  }
}
