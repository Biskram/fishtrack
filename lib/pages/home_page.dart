import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../ui/app_theme.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';
import '../services/api_service.dart';
import '../services/app_state.dart';
import '../services/app_shell_actions.dart';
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

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const double _floatingTopBarHeight = 64;
  final ApiService _api = ApiService();
  final LocationService _location = const LocationService();
  late Future<_HomeData> _future;
  bool _initialized = false;
  bool _topBarVisible = true;
  double _lastScrollOffset = 0;
  AppState? _appState;
  int _seenSavedWatersRevision = -1;

  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = AppStateScope.of(context);
    if (!identical(_appState, state)) {
      _appState?.removeListener(_handleAppStateChanged);
      _appState = state;
      _seenSavedWatersRevision = state.savedWatersRevision;
      state.addListener(_handleAppStateChanged);
    }
    if (_initialized) return;
    _future = _load();
    _initialized = true;
  }

  @override
  void dispose() {
    _appState?.removeListener(_handleAppStateChanged);
    super.dispose();
  }

  void _handleAppStateChanged() {
    final state = _appState;
    if (state == null || !_initialized || !mounted) return;
    final revision = state.savedWatersRevision;
    if (revision == _seenSavedWatersRevision) return;
    _seenSavedWatersRevision = revision;
    setState(() {
      _future = _load();
    });
  }

  Future<_HomeData> _load() async {
    final pos = await _location.getCurrentLocation();
    final userPos = pos ?? (52.2297, 21.0122);
    final waters = await _api.getMyWaters();
    final forecastsFuture = _loadForecasts(waters);
    final recommendationsFuture = _loadRecommendations(
      userPos: userPos,
      waters: waters,
    );

    return _HomeData(
      waters: waters,
      forecasts: await forecastsFuture,
      recommended: await recommendationsFuture,
      userPos: userPos,
    );
  }

  Future<Map<String, ForecastData>> _loadForecasts(
    List<SavedWater> waters,
  ) async {
    final Map<String, ForecastData> forecasts = {};
    final results = await Future.wait(
      waters.map((water) async {
        try {
          final forecast = await _api
              .getForecast(water.spotId)
              .timeout(const Duration(seconds: 8));
          return MapEntry(water.spotId, forecast);
        } catch (_) {
          return null;
        }
      }),
    );

    for (final result in results) {
      if (result != null) forecasts[result.key] = result.value;
    }
    return forecasts;
  }

  Future<List<WaterBody>> _loadRecommendations({
    required (double, double) userPos,
    required List<SavedWater> waters,
  }) async {
    List<WaterBody> recommendedRaw;
    try {
      recommendedRaw = await _api
          .getWatersNear(
            lat: userPos.$1,
            lng: userPos.$2,
            radiusKm: 35,
            limit: 18,
            namedOnly: true,
          )
          .timeout(const Duration(seconds: 8));
    } catch (_) {
      return const [];
    }

    final takenNames = waters.map((w) => w.nameKey).toSet();
    return recommendedRaw
        .where((w) => (w.name ?? '').trim().isNotEmpty)
        .where((w) => !takenNames.contains(normalizeNameKey(w.name ?? '')))
        .toList(growable: false);
  }

  Future<void> refreshData() async {
    setState(() {
      _future = _load();
    });
    await _future;
  }

  bool _handleHomeScroll(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;
    if (notification is ScrollUpdateNotification) {
      final offset = notification.metrics.pixels;
      final delta = offset - _lastScrollOffset;
      if (offset <= 8 && !_topBarVisible) {
        setState(() => _topBarVisible = true);
      } else if (delta > 4 && offset > 44 && _topBarVisible) {
        setState(() => _topBarVisible = false);
      } else if (delta < -4 && !_topBarVisible) {
        setState(() => _topBarVisible = true);
      }
      _lastScrollOffset = offset;
    }
    return false;
  }

  Future<void> _openAddSpotSheet({
    required List<SavedWater> waters,
    required (double, double) userPos,
  }) async {
    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.chrome.cardBackgroundAlt,
      showDragHandle: false,
      builder: (_) => _AddSpotSheet(api: _api, userPos: userPos),
    );
    if (added == true && mounted) {
      _appState?.markSavedWatersChanged();
      await refreshData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: _handleHomeScroll,
      child: RefreshIndicator(
        onRefresh: refreshData,
        child: FutureBuilder<_HomeData>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _HomeLoadErrorView(onRetry: refreshData);
            }
            if (!snapshot.hasData) {
              return const _HomeLoadingView();
            }

            final state = AppStateScope.of(context);
            final data = snapshot.data!;
            final sections = <Widget>[
              SizedBox(height: _floatingTopBarHeight + 12),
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
                state: state,
                waters: data.waters,
                forecasts: data.forecasts,
                onOpenAddSheet: () =>
                    AppShellActions.openMap?.call(searchMode: true),
                onRemoveWater: (w) async {
                  await _api.removeMyWater(nameKey: w.nameKey);
                  _appState?.markSavedWatersChanged();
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

            return Stack(
              children: [
                Container(
                  color: context.chrome.pageBackground,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    children: sections
                        .animate(interval: 60.ms)
                        .fadeIn(duration: 240.ms, curve: Curves.easeOutCubic)
                        .slideY(
                          begin: 0.06,
                          end: 0,
                          curve: Curves.easeOutCubic,
                        ),
                  ),
                ),
                Positioned(
                  top: 12,
                  left: 16,
                  right: 16,
                  child: IgnorePointer(
                    ignoring: !_topBarVisible,
                    child: AnimatedSlide(
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutCubic,
                      offset: _topBarVisible
                          ? Offset.zero
                          : const Offset(0, -1.25),
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        opacity: _topBarVisible ? 1 : 0,
                        child: _HomeFloatingTopBar(state: state),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _HomeFloatingTopBar extends StatelessWidget {
  final AppState state;

  const _HomeFloatingTopBar({required this.state});

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    return Container(
      height: _HomePageState._floatingTopBarHeight,
      padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
      decoration: BoxDecoration(
        color: chrome.appBarBackground,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: chrome.appBarBorder),
        boxShadow: [
          BoxShadow(
            color: chrome.favoriteSpotShadow.withValues(alpha: 0.22),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          const Text(
            'FishTrack',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.2,
            ),
          ),
          const Spacer(),
          _HomeTopActionButton(
            icon: LucideIcons.bell,
            badge: state.unreadNotifications > 0
                ? (state.unreadNotifications > 99
                      ? '99+'
                      : '${state.unreadNotifications}')
                : null,
            onTap: () async {
              await AppShellActions.openNotifications?.call();
            },
          ),
          const SizedBox(width: 8),
          _HomeTopActionButton(
            icon: LucideIcons.user,
            onTap: AppShellActions.openProfile,
          ),
        ],
      ),
    );
  }
}

class _HomeTopActionButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final String? badge;

  const _HomeTopActionButton({
    required this.icon,
    required this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          gradient: chrome.primaryGradient,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
          boxShadow: [
            BoxShadow(
              color: chrome.favoriteSpotShadow.withValues(alpha: 0.28),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 20),
            if (badge != null)
              Positioned(
                top: -4,
                right: -4,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1.5,
                  ),
                  decoration: BoxDecoration(
                    gradient: chrome.primaryGradient,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: chrome.appBarBackground,
                      width: 2,
                    ),
                  ),
                  child: Text(
                    badge!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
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

class _HomeLoadErrorView extends StatelessWidget {
  final Future<void> Function() onRetry;

  const _HomeLoadErrorView({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        const SizedBox(height: 120),
        AppGradientCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              const Icon(LucideIcons.cloudOff, size: 28),
              const SizedBox(height: 10),
              Text(
                'Nie udało się załadować ekranu głównego.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              const Text(
                'Sprawdź backend i odśwież.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 14),
              AppGradientButton(
                onPressed: onRetry,
                child: const Text('Odśwież'),
              ),
            ],
          ),
        ),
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
          Column(children: [_AddSpotCard(onTap: onOpenAddSheet)])
        else
          Column(
            children: [
              _AddSpotCard(onTap: onOpenAddSheet),
              const SizedBox(height: 10),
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
                        ),
                ),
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
    final chrome = context.chrome;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: chrome.cardBackgroundAlt.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: chrome.cardBorder),
            boxShadow: [
              BoxShadow(
                color: chrome.favoriteSpotShadow.withValues(alpha: 0.18),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  gradient: chrome.primaryGradient,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.20),
                  ),
                ),
                child: const Icon(
                  LucideIcons.plus,
                  color: Colors.white,
                  size: 19,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Dodaj miejscówkę',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Wyszukaj ją od razu na mapie',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                LucideIcons.chevronRight,
                color: Colors.white.withValues(alpha: 0.76),
                size: 18,
              ),
            ],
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
    final chrome = context.chrome;
    final t = featureType.toLowerCase();
    if (t.contains('rzeka')) {
      return (
        const Color(0xFF00C2A8).withValues(alpha: 0.16),
        const Color(0xFF00C2A8),
        LucideIcons.waves,
      );
    }
    return (
      chrome.primaryAccent.withValues(alpha: 0.16),
      chrome.primaryAccent,
      LucideIcons.waves,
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
    final chrome = context.chrome;
    final sheetHeight = MediaQuery.sizeOf(context).height * 0.86;
    return SafeArea(
      top: false,
      child: SizedBox(
        height: sheetHeight,
        child: Container(
          decoration: BoxDecoration(
            color: chrome.cardBackgroundAlt,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(color: chrome.cardBorder),
          ),
          child: Padding(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 12,
              bottom: 16 + MediaQuery.of(context).viewInsets.bottom,
            ),
            child: Column(
              children: [
                Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Dodaj łowisko',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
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
                          color: chrome.cardBackground,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: chrome.cardBorder),
                        ),
                        child: const Icon(
                          LucideIcons.x,
                          color: Colors.white,
                          size: 18,
                        ),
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
                      prefixIcon: const Icon(LucideIcons.search),
                      filled: true,
                      fillColor: chrome.cardBackground,
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: chrome.cardBorder),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                          color: chrome.primaryAccent.withValues(alpha: 0.8),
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
                              style: TextStyle(
                                color: chrome.mutedText,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          )
                        : _results.isEmpty
                        ? Center(
                            child: Text(
                              'Brak wyników.',
                              style: TextStyle(
                                color: chrome.mutedText,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          )
                        : ListView.separated(
                            itemCount: _results.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, i) {
                              final item = _results[i];
                              final style = _typeStyle(item.featureType);
                              return Material(
                                color: chrome.cardBackground,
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
                                            borderRadius: BorderRadius.circular(
                                              14,
                                            ),
                                            border: Border.all(
                                              color: style.$2.withValues(
                                                alpha: 0.30,
                                              ),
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
                                                  color: chrome.mutedText,
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 12,
                                                ),
                                              ),
                                              if (item.count > 1) ...[
                                                const SizedBox(height: 4),
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 4,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: chrome.primaryAccent
                                                        .withValues(
                                                          alpha: 0.14,
                                                        ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          999,
                                                        ),
                                                    border: Border.all(
                                                      color: chrome
                                                          .primaryAccent
                                                          .withValues(
                                                            alpha: 0.24,
                                                          ),
                                                    ),
                                                  ),
                                                  child: Text(
                                                    '${item.count} odcinków pod tą nazwą',
                                                    style: TextStyle(
                                                      color: chrome
                                                          .primaryAccentStrong,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      fontSize: 11,
                                                    ),
                                                  ),
                                                ),
                                              ],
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
                        Text(
                          'Miejscówki spoza bazy są prywatne i nie mają statystyk społeczności.',
                          style: TextStyle(
                            color: chrome.mutedText,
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
                    style: TextStyle(
                      color: chrome.mutedText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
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
    final chrome = context.chrome;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            gradient: chrome.primaryGradient,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
            boxShadow: [
              BoxShadow(
                color: chrome.favoriteSpotShadow.withValues(alpha: 0.34),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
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
