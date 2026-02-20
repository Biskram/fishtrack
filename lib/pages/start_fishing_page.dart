import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../models/spot.dart';
import '../services/api_service.dart';
import '../services/app_state.dart';
import '../services/location_service.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';
import '../widgets/app_gradient_button.dart';
import '../widgets/app_gradient_card.dart';

class StartFishingPage extends StatefulWidget {
  const StartFishingPage({super.key});

  @override
  State<StartFishingPage> createState() => _StartFishingPageState();
}

class _StartFishingPageState extends State<StartFishingPage> {
  final ApiService _api = ApiService();
  final LocationService _location = const LocationService();

  late Future<_Data> _future;
  FishingSpot? _selectedSpot;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_Data> _load() async {
    final pos = await _location.getCurrentLocation();
    final (lat, lng) = pos ?? (52.2297, 21.0122);
    final spots = await _api.getMySpots();

    final scored =
        spots
            .map((s) {
              final km = haversineKm(
                lat1: lat,
                lng1: lng,
                lat2: s.lat,
                lng2: s.lng,
              );
              return _SpotWithDistance(spot: s, distanceKm: km);
            })
            .toList(growable: false)
          ..sort((a, b) => a.distanceKm.compareTo(b.distanceKm));

    return _Data(userLat: lat, userLng: lng, spots: scored);
  }

  Future<void> _start() async {
    final spot = _selectedSpot;
    if (spot == null) return;
    final ok = await AppStateScope.of(context).startSession(spot: spot);
    if (!mounted) return;
    if (ok) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Wybierz miejscówkę')),
      body: FutureBuilder<_Data>(
        future: _future,
        builder: (context, snapshot) {
          final data = snapshot.data;
          if (data == null) {
            return const Center(child: CircularProgressIndicator());
          }

          if (_selectedSpot == null && data.spots.isNotEmpty) {
            _selectedSpot = data.spots.first.spot;
          }

          if (data.spots.isEmpty) {
            return ListView(
              padding: const EdgeInsets.all(16),
              children:
                  [
                        AppGradientCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Brak miejscówek',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(color: Colors.white),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Nie masz jeszcze dodanych miejscówek.\nDodaj je w Home (+) albo utwórz prywatną.',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.78),
                                ),
                              ),
                              const SizedBox(height: 12),
                              AppGradientButton(
                                onPressed: () async {
                                  final created = await _api.ensurePrivateSpot(
                                    lat: data.userLat,
                                    lng: data.userLng,
                                  );
                                  if (!mounted) return;
                                  setState(() {
                                    _selectedSpot = created;
                                    _future = _load();
                                  });
                                },
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.lock_outline, size: 18),
                                    SizedBox(width: 10),
                                    Text('Utwórz prywatną miejscówkę'),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ]
                      .animate(interval: 70.ms)
                      .fadeIn(duration: 220.ms, curve: Curves.easeOutCubic)
                      .slideY(begin: 0.05, end: 0, curve: Curves.easeOutCubic),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children:
                <Widget>[
                      AppGradientCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Najbliższe łowiska (GPS)',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(color: Colors.white),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Wybierz miejscówkę — pokażemy ile razy tam łowiłeś i ile ryb złowiłeś.',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.78),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...data.spots.take(10).map((it) {
                        final s = it.spot;
                        final times = state.spotTimesFished(s.id);
                        final fish = state.spotFishCaught(s.id);
                        final selected = _selectedSpot?.id == s.id;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _SpotSelectCard(
                            title: s.name,
                            subtitle:
                                '${it.distanceKm.toStringAsFixed(1)} km  •  $times× dni  •  $fish× ryby',
                            selected: selected,
                            onTap: () => setState(() => _selectedSpot = s),
                          ),
                        );
                      }),
                      AppGradientButton(
                        onPressed: _selectedSpot == null ? null : _start,
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.play_arrow, size: 18),
                            SizedBox(width: 10),
                            Text('Zapisz miejscówkę'),
                          ],
                        ),
                      ),
                    ]
                    .animate(interval: 70.ms)
                    .fadeIn(duration: 220.ms, curve: Curves.easeOutCubic)
                    .slideY(begin: 0.05, end: 0, curve: Curves.easeOutCubic),
          );
        },
      ),
    );
  }
}

class _Data {
  final double userLat;
  final double userLng;
  final List<_SpotWithDistance> spots;

  const _Data({
    required this.userLat,
    required this.userLng,
    required this.spots,
  });
}

class _SpotWithDistance {
  final FishingSpot spot;
  final double distanceKm;

  const _SpotWithDistance({required this.spot, required this.distanceKm});
}

class _SpotSelectCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _SpotSelectCard({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final border = selected
        ? Border.all(color: AppColors.primary.withValues(alpha: 0.85), width: 1.4)
        : Border.all(color: Colors.white.withValues(alpha: 0.08));
    final bg = selected
        ? Color.lerp(AppColors.primary, AppColors.background, 0.78)!
        : AppColors.surface2;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(18),
            border: border,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.20),
                blurRadius: 16,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected
                      ? AppColors.primary.withValues(alpha: 0.95)
                      : Colors.white.withValues(alpha: 0.10),
                  border: Border.all(
                    color: selected
                        ? Colors.white.withValues(alpha: 0.18)
                        : Colors.white.withValues(alpha: 0.10),
                  ),
                ),
                child: selected
                    ? const Icon(Icons.check, size: 16, color: Colors.white)
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
