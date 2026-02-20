// ignore_for_file: unused_element

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/hydro_feature.dart';
import '../models/hydro_name_item.dart';
import '../models/saved_water.dart';
import '../services/api_service.dart';
import '../services/location_service.dart';
import '../ui/app_theme.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';
import '../utils/tile_sources.dart';
import '../widgets/app_toast.dart';
import '../widgets/app_gradient_button.dart';
import 'forecast_page.dart';

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => MapPageState();
}

class MapPageState extends State<MapPage> {
  final ApiService _api = ApiService();
  final LocationService _location = const LocationService();

  final MapController _controller = MapController();
  LatLng? _userLatLng;
  bool _testMode = false;
  LatLng? _testLatLng;
  double _testStepKm = 1.0;
  double _zoom = 6.2;
  final bool _showWaterContours = true;
  MapTileSource _tileSource = mapTileSources.firstWhere(
    (s) => s.id == 'osm_standard',
  );

  Timer? _contoursDebounce;
  Timer? _animateTimer;
  String? _lastContoursKey;
  Map<String, HydroFeature> _hydroById = const <String, HydroFeature>{};
  Map<String, List<HydroFeature>> _hydroByName =
      const <String, List<HydroFeature>>{};
  List<Marker> _contourNameMarkers = const <Marker>[];
  List<SavedWater> _myWaters = const <SavedWater>[];
  bool _myWatersLoading = false;

  bool _infoVisible = false;
  String? _infoName;
  String? _infoSubtitle;
  String? _infoSpotId;
  String? _infoHydroId;

  String? _spotIdForName(String name) {
    for (final w in _myWaters) {
      if (w.name == name) return w.spotId;
    }
    return null;
  }

  String? _spotIdForHydro(String hydroId) {
    for (final w in _myWaters) {
      if (w.hydroFeatureId == hydroId) return w.spotId;
    }
    return null;
  }

  void focusOnWater({
    required String name,
    required double lat,
    required double lng,
  }) {
    if (!mounted) return;
    setState(() {
      _infoVisible = true;
      _infoName = name;
      _infoSubtitle = 'Ładowanie konturów…';
      _infoSpotId = _spotIdForName(name);
      _infoHydroId = null;
    });
    _animateTo(LatLng(lat, lng), max(_zoom, 12.8));
    _scheduleContoursLoad(_controller.camera);
  }

  void _animateTo(LatLng targetCenter, double targetZoom) {
    _animateTimer?.cancel();
    final startCenter = _controller.camera.center;
    final startZoom = _controller.camera.zoom;
    const duration = Duration(milliseconds: 520);
    const tick = Duration(milliseconds: 16);
    final start = DateTime.now();

    _animateTimer = Timer.periodic(tick, (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final t =
          DateTime.now().difference(start).inMilliseconds /
          duration.inMilliseconds;
      final clamped = t.clamp(0.0, 1.0);
      final eased = Curves.easeInOutCubic.transform(clamped);
      final lat =
          startCenter.latitude +
          (targetCenter.latitude - startCenter.latitude) * eased;
      final lng =
          startCenter.longitude +
          (targetCenter.longitude - startCenter.longitude) * eased;
      final zoom = startZoom + (targetZoom - startZoom) * eased;
      _controller.move(LatLng(lat, lng), zoom);
      if (clamped >= 1.0) timer.cancel();
    });
  }

  @override
  void initState() {
    super.initState();
    _loadUserLocation();
    unawaited(_loadMyWaters());
  }

  @override
  void dispose() {
    _contoursDebounce?.cancel();
    _animateTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadUserLocation() async {
    final pos = await _location.getCurrentLocation();
    if (!mounted) return;
    setState(() {
      _userLatLng = pos == null ? null : LatLng(pos.$1, pos.$2);
      _testLatLng ??= _userLatLng;
    });
  }

  LatLng? get _activeUserLatLng => _testMode ? _testLatLng : _userLatLng;

  void _setTestLatLng(LatLng value) {
    setState(() => _testLatLng = value);
  }

  void _nudgeKm({required double northKm, required double eastKm}) {
    final current = _testLatLng ?? _userLatLng;
    if (current == null) return;
    final dLat = northKm / 111.0;
    final cosLat = cos(current.latitudeInRad).abs().clamp(0.2, 1.0);
    final dLng = eastKm / (111.0 * cosLat);
    _setTestLatLng(LatLng(current.latitude + dLat, current.longitude + dLng));
  }

  void _centerOnUser() {
    final pos = _activeUserLatLng;
    if (pos == null) return;
    _controller.move(pos, 11.5);
  }

  String _contoursKey(LatLngBounds bounds, double zoom) {
    double q(double v) => (v * 100).roundToDouble() / 100;
    final z = zoom.floor();
    return '${q(bounds.southWest.latitude)},${q(bounds.southWest.longitude)},'
        '${q(bounds.northEast.latitude)},${q(bounds.northEast.longitude)},z$z';
  }

  void _scheduleContoursLoad(MapCamera camera) {
    if (!_showWaterContours) return;
    if (_zoom < 8.0) {
      setState(() {
        _hydroById = const <String, HydroFeature>{};
        _contourNameMarkers = const <Marker>[];
      });
      return;
    }

    final bounds = camera.visibleBounds;
    final key = _contoursKey(bounds, _zoom);
    if (key == _lastContoursKey) return;

    _contoursDebounce?.cancel();
    _contoursDebounce = Timer(const Duration(milliseconds: 260), () async {
      final currentBounds = _controller.camera.visibleBounds;
      final nextKey = _contoursKey(currentBounds, _zoom);
      if (nextKey == _lastContoursKey) return;
      List<HydroFeature> features;
      try {
        features = await _api.getWaterContours(
          minLat: currentBounds.southWest.latitude,
          minLng: currentBounds.southWest.longitude,
          maxLat: currentBounds.northEast.latitude,
          maxLng: currentBounds.northEast.longitude,
          zoom: _zoom,
          namedOnly: true,
        );
      } catch (_) {
        features = const <HydroFeature>[];
      }
      if (!mounted) return;
      final labels = _renderContourLabels(features, currentBounds);
      setState(() {
        _lastContoursKey = nextKey;
        _hydroById = {for (final f in features) f.id: f};
        _hydroByName = () {
          final out = <String, List<HydroFeature>>{};
          for (final f in features) {
            final name = (f.name ?? '').trim();
            if (name.isEmpty) continue;
            (out[name] ??= <HydroFeature>[]).add(f);
          }
          return out;
        }();
        _contourNameMarkers = labels;
      });
      _refreshInfoSubtitleIfNeeded();
    });
  }

  void _refreshInfoSubtitleIfNeeded() {
    if (!_infoVisible) return;
    final hydroId = _infoHydroId;
    if (hydroId != null) {
      final feature = _hydroById[hydroId];
      if (feature == null) return;
      final type = () {
        if (feature.featureType == 'RIVER' ||
            feature.featureType == 'STREAM' ||
            feature.featureType == 'CANAL') {
          return 'Rzeka';
        }
        if (feature.featureType == 'LAKE') return 'Jezioro';
        if (feature.featureType == 'POND') return 'Staw';
        if (feature.featureType == 'RESERVOIR') return 'Zbiornik';
        return 'Woda';
      }();
      if (!mounted) return;
      setState(() {
        _infoSubtitle = type;
        _infoSpotId = _spotIdForHydro(hydroId);
      });
      return;
    }

    final name = (_infoName ?? '').trim();
    if (name.isEmpty) return;
    final features = _hydroByName[name] ?? const <HydroFeature>[];
    final type = () {
      if (features.any(
        (f) =>
            f.featureType == 'RIVER' ||
            f.featureType == 'STREAM' ||
            f.featureType == 'CANAL',
      )) {
        return 'Rzeka';
      }
      if (features.any((f) => f.featureType == 'LAKE')) return 'Jezioro';
      if (features.any((f) => f.featureType == 'POND')) return 'Staw';
      if (features.any((f) => f.featureType == 'RESERVOIR')) return 'Zbiornik';
      return 'Woda';
    }();
    final subtitle = type;
    if (!mounted) return;
    setState(() {
      _infoSubtitle = subtitle;
      _infoSpotId = _spotIdForName(name);
    });
  }

  void _showHydroInfoById(String id) {
    final feature = _hydroById[id];
    if (feature == null || !mounted) return;
    final typeLabel = switch (feature.featureType) {
      'RIVER' || 'STREAM' || 'CANAL' => 'Rzeka',
      'LAKE' => 'Jezioro',
      'POND' => 'Staw',
      'RESERVOIR' => 'Zbiornik',
      _ => 'Woda',
    };

    setState(() {
      _infoVisible = true;
      _infoName = (feature.name ?? 'Bez nazwy').trim();
      _infoSubtitle = typeLabel;
      _infoSpotId = _spotIdForHydro(id);
      _infoHydroId = id;
    });
  }

  void _showHydroInfoByName(String name) {
    final features = _hydroByName[name] ?? const <HydroFeature>[];
    if (!mounted) return;

    final type = () {
      if (features.any(
        (f) =>
            f.featureType == 'RIVER' ||
            f.featureType == 'STREAM' ||
            f.featureType == 'CANAL',
      )) {
        return 'Rzeka';
      }
      if (features.any((f) => f.featureType == 'LAKE')) return 'Jezioro';
      if (features.any((f) => f.featureType == 'POND')) return 'Staw';
      if (features.any((f) => f.featureType == 'RESERVOIR')) return 'Zbiornik';
      return 'Woda';
    }();
    final subtitle = features.isEmpty
        ? type
        : '$type • połączono: ${features.length} konturów';

    setState(() {
      _infoVisible = true;
      _infoName = name;
      _infoSubtitle = subtitle;
      _infoSpotId = _spotIdForName(name);
      _infoHydroId = null;
    });
  }

  List<Marker> _renderContourLabels(
    List<HydroFeature> features,
    LatLngBounds bounds,
  ) {
    if (_zoom < 10.8) return const <Marker>[];
    final named = features
        .where((f) => (f.name ?? '').trim().isNotEmpty)
        .where(_shouldShowMarker)
        .toList(growable: false);
    if (named.isEmpty) return const <Marker>[];

    final byKey = <String, List<HydroFeature>>{};
    final labelByKey = <String, String>{};
    for (final f in named) {
      final name = f.name!.trim();
      final key = (f.featureType == 'RIVER' || f.featureType == 'CANAL')
          ? name
          : '${name}__${f.id}';
      labelByKey[key] = name;
      (byKey[key] ??= <HydroFeature>[]).add(f);
    }

    final markers = <Marker>[];
    for (final entry in byKey.entries) {
      final label = labelByKey[entry.key] ?? entry.key;
      LatLng? point;
      for (final f in entry.value) {
        point = _markerPointForFeature(f, bounds);
        if (point != null) break;
      }
      if (point == null) continue;
      final isGroupedRiver =
          entry.value.first.featureType == 'RIVER' ||
          entry.value.first.featureType == 'CANAL';
      markers.add(
        Marker(
          width: 160,
          height: 46,
          alignment: Alignment.topCenter,
          point: point,
          child: GestureDetector(
            onTap: () => isGroupedRiver
                ? _showHydroInfoByName(label)
                : _showHydroInfoById(entry.value.first.id),
            child: _ContourNameLabel(
              name: label,
              kind: entry.value.first.featureType,
            ),
          ),
        ),
      );
    }

    return markers.take(160).toList(growable: false);
  }

  bool _shouldShowMarker(HydroFeature feature) {
    final name = (feature.name ?? '').trim();
    if (name.isEmpty) return false;
    final type = feature.featureType;
    if (type == 'RIVER' || type == 'CANAL') return true;
    final normalized = _stripPolish(name).toLowerCase();
    const keywords = [
      'kanal',
      'staw',
      'stawy',
      'zalew',
      'jezioro',
      'jeziora',
      'lowisko',
    ];
    return keywords.any((k) => normalized.contains(k));
  }

  String _stripPolish(String input) {
    return input
        .replaceAll('ą', 'a')
        .replaceAll('ć', 'c')
        .replaceAll('ę', 'e')
        .replaceAll('ł', 'l')
        .replaceAll('ń', 'n')
        .replaceAll('ó', 'o')
        .replaceAll('ś', 's')
        .replaceAll('ż', 'z')
        .replaceAll('ź', 'z')
        .replaceAll('Ą', 'a')
        .replaceAll('Ć', 'c')
        .replaceAll('Ę', 'e')
        .replaceAll('Ł', 'l')
        .replaceAll('Ń', 'n')
        .replaceAll('Ó', 'o')
        .replaceAll('Ś', 's')
        .replaceAll('Ż', 'z')
        .replaceAll('Ź', 'z');
  }

  LatLng? _markerPointForFeature(
    HydroFeature feature,
    LatLngBounds bounds,
  ) {
    final type = feature.geometry['type'];
    final coords = feature.geometry['coordinates'];
    if (type == null || coords == null) return null;

    List<LatLng> toLatLngList(List<dynamic> list) {
      final points = <LatLng>[];
      for (final p in list) {
        if (p is! List || p.length < 2) continue;
        points.add(LatLng((p[1] as num).toDouble(), (p[0] as num).toDouble()));
      }
      return points;
    }

    LatLng? fromLine(List<dynamic> line) {
      final points = toLatLngList(line);
      return _firstVisiblePoint(points, bounds);
    }

    if (type == 'LineString' && coords is List) {
      return fromLine(coords);
    }
    if (type == 'MultiLineString' && coords is List) {
      for (final line in coords) {
        if (line is! List) continue;
        final pt = fromLine(line);
        if (pt != null) return pt;
      }
      return null;
    }
    if (type == 'Polygon' && coords is List) {
      final rings = coords;
      if (rings.isEmpty || rings.first is! List) return null;
      return _firstVisiblePoint(
        toLatLngList(rings.first as List),
        bounds,
      );
    }
    if (type == 'MultiPolygon' && coords is List) {
      for (final poly in coords) {
        if (poly is! List || poly.isEmpty || poly.first is! List) continue;
        final pt = _firstVisiblePoint(
          toLatLngList(poly.first as List),
          bounds,
        );
        if (pt != null) return pt;
      }
    }
    return null;
  }

  LatLng? _firstVisiblePoint(List<LatLng> points, LatLngBounds bounds) {
    for (final p in points) {
      if (bounds.contains(p)) return p;
    }
    for (var i = 1; i < points.length; i += 1) {
      final hit = _segmentIntersectionWithBounds(
        points[i - 1],
        points[i],
        bounds,
      );
      if (hit != null) return hit;
    }
    return null;
  }

  LatLng? _segmentIntersectionWithBounds(
    LatLng a,
    LatLng b,
    LatLngBounds bounds,
  ) {
    if (bounds.contains(a)) return a;
    if (bounds.contains(b)) return b;

    final sw = bounds.southWest;
    final ne = bounds.northEast;
    final nw = LatLng(ne.latitude, sw.longitude);
    final se = LatLng(sw.latitude, ne.longitude);

    return _segmentIntersection(a, b, sw, nw) ??
        _segmentIntersection(a, b, nw, ne) ??
        _segmentIntersection(a, b, ne, se) ??
        _segmentIntersection(a, b, se, sw);
  }

  LatLng? _segmentIntersection(LatLng a, LatLng b, LatLng c, LatLng d) {
    final p = Point(a.longitude, a.latitude);
    final r = Point(b.longitude - a.longitude, b.latitude - a.latitude);
    final q = Point(c.longitude, c.latitude);
    final s = Point(d.longitude - c.longitude, d.latitude - c.latitude);

    double cross(Point u, Point v) => (u.x * v.y - u.y * v.x).toDouble();
    final rxs = cross(r, s);
    final qmp = Point(q.x - p.x, q.y - p.y);
    final qpxr = cross(qmp, r);
    if (rxs.abs() < 1e-12) return null;
    final t = cross(qmp, s) / rxs;
    final u = qpxr / rxs;
    if (t < 0 || t > 1 || u < 0 || u > 1) return null;
    return LatLng(p.y + t * r.y, p.x + t * r.x);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        FlutterMap(
          mapController: _controller,
          options: MapOptions(
            initialCenter: const LatLng(52.2297, 21.0122),
            initialZoom: 6.2,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all,
            ),
            onTap: (tapPosition, point) {
              if (_infoVisible) {
                setState(() => _infoVisible = false);
              }
            },
            onPositionChanged: (pos, _) {
              final z = pos.zoom;
              if ((z - _zoom).abs() > 0.01) {
                setState(() => _zoom = z);
              }
              _scheduleContoursLoad(pos);
            },
            onMapReady: () {
              final pos = _activeUserLatLng ?? _userLatLng;
              if (pos == null) return;
              _controller.move(pos, 10.5);
              _scheduleContoursLoad(_controller.camera);
            },
            onLongPress: (tapPosition, point) {
              if (!_testMode) return;
              _setTestLatLng(point);
            },
          ),
          children: [
            TileLayer(
              urlTemplate: _tileSource.urlTemplate,
              subdomains: _tileSource.subdomains,
              userAgentPackageName: 'fishtrack',
            ),
            if (_showWaterContours && _contourNameMarkers.isNotEmpty)
              MarkerLayer(markers: _contourNameMarkers),
            if (_activeUserLatLng != null)
              MarkerLayer(
                markers: [
                  Marker(
                    width: 26,
                    height: 26,
                    point: _activeUserLatLng!,
                    child: Container(
                      decoration: BoxDecoration(
                        color: _testMode
                            ? const Color(0xFF22C55E)
                            : AppColors.primary,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: const Icon(
                        Icons.person,
                        size: 14,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            RichAttributionWidget(
              attributions: [
                TextSourceAttribution(_tileSource.attribution, onTap: () {}),
              ],
            ),
          ],
        ),
        SafeArea(
          child: Align(
            alignment: Alignment.topLeft,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: _MapExitButton(
                onTap: () => Navigator.of(context).maybePop(),
              ),
            ),
          ),
        ),
        if (_infoVisible && (_infoName ?? '').trim().isNotEmpty)
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: _HydroInfoBubble(
              title: _infoName!.trim(),
              subtitle: (_infoSubtitle ?? '').trim(),
              spotId: _infoSpotId,
              onClose: () => setState(() => _infoVisible = false),
              onOpenForecast: _infoSpotId == null
                  ? null
                  : () {
                      final id = _infoSpotId!;
                      final title = _infoName!.trim();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ForecastPage(
                            spotId: id,
                            spotName: title,
                          ),
                        ),
                      );
                    },
            ).animate().fadeIn(duration: 180.ms).slideY(begin: 0.06, end: 0),
          ),
        Positioned(
          right: 12,
          bottom: 20,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _MapZoomButton(
                icon: Icons.add,
                onTap: () => _zoomBy(1.0),
              ),
              const SizedBox(height: 8),
              _MapZoomButton(
                icon: Icons.remove,
                onTap: () => _zoomBy(-1.0),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _zoomBy(double delta) {
    final target = (_controller.camera.zoom + delta).clamp(3.0, 18.0);
    _controller.move(_controller.camera.center, target);
  }

  Future<void> _loadMyWaters() async {
    if (_myWatersLoading) return;
    setState(() => _myWatersLoading = true);
    try {
      final items = await _api.getMyWaters();
      if (!mounted) return;
      setState(() => _myWaters = items);
      // If user already has waters, ensure contours load.
      _scheduleContoursLoad(_controller.camera);
    } finally {
      if (mounted) setState(() => _myWatersLoading = false);
    }
  }

  Future<void> _openWaterPicker(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) {
        return _WaterPickerSheet(
          myWaters: _myWaters,
          maxWaters: 2,
          defaultCenter: _activeUserLatLng ?? _controller.camera.center,
          onAdd: (item, {required bool isPrivate}) async {
            final list = await _api.addMyWater(
              name: item.name,
              centroidLat: item.centroidLat,
              centroidLng: item.centroidLng,
              hydroFeatureId: item.hydroFeatureId,
              isPrivate: isPrivate,
            );
            if (!mounted) return;
            setState(() {
              _myWaters = list;
            });
            _controller.move(LatLng(item.centroidLat, item.centroidLng), 12.6);
            _scheduleContoursLoad(_controller.camera);
          },
          onRemove: (nameKey) async {
            await _api.removeMyWater(nameKey: nameKey);
            if (!mounted) return;
            await _loadMyWaters();
          },
        );
      },
    );
  }

  Future<void> _openTestControls(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Ustawienia mapy (test)',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    PopupMenuButton<MapTileSource>(
                      tooltip: 'Styl mapy',
                      onSelected: (v) => setState(() => _tileSource = v),
                      itemBuilder: (context) {
                        return mapTileSources
                            .map(
                              (s) => PopupMenuItem<MapTileSource>(
                                value: s,
                                child: Text(s.name),
                              ),
                            )
                            .toList(growable: false);
                      },
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.layers_outlined),
                          const SizedBox(width: 6),
                          Text(_tileSource.name),
                          const SizedBox(width: 6),
                          const Icon(Icons.expand_more),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _TestModeControls(
                  enabled: _testMode,
                  stepKm: _testStepKm,
                  onToggle: () => setState(() => _testMode = !_testMode),
                  onStepChanged: (v) => setState(() => _testStepKm = v),
                  onCenter: _centerOnUser,
                  onReset: () => setState(() => _testLatLng = _userLatLng),
                  onNudge: (northKm, eastKm) =>
                      _nudgeKm(northKm: northKm, eastKm: eastKm),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ContourNameLabel extends StatelessWidget {
  final String name;
  final String kind;

  const _ContourNameLabel({required this.name, required this.kind});

  @override
  Widget build(BuildContext context) {
    final color = () {
      switch (kind) {
        case 'RIVER':
        case 'STREAM':
        case 'CANAL':
          return AppColors.accentBlue;
        case 'LAKE':
        case 'POND':
        case 'RESERVOIR':
        default:
          return AppColors.accentBlueDark;
      }
    }();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          constraints: const BoxConstraints(maxWidth: 150),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.place, size: 14, color: color),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Icon(Icons.location_pin, size: 22, color: color),
      ],
    );
  }
}

class _MapLayersRow extends StatelessWidget {
  final bool showRiversOverlay;
  final bool showContours;
  final VoidCallback onToggleRivers;
  final VoidCallback onToggleContours;

  const _MapLayersRow({
    required this.showRiversOverlay,
    required this.showContours,
    required this.onToggleRivers,
    required this.onToggleContours,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      children: [
        _pill(
          icon: Icons.grid_4x4_outlined,
          label: showContours ? 'Kontury: ON' : 'Kontury: OFF',
          selected: showContours,
          onTap: onToggleContours,
        ),
        const SizedBox(width: 8, height: 8),
        _pill(
          icon: Icons.route_outlined,
          label: showRiversOverlay ? 'Rzeki: ON' : 'Rzeki: OFF',
          selected: showRiversOverlay,
          onTap: onToggleRivers,
        ),
      ],
    );
  }

  Widget _pill({
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          gradient: selected ? AppGradients.primary : null,
          color: selected ? null : Colors.black.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: Colors.white.withValues(alpha: selected ? 1 : 0.85),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: selected ? 1 : 0.78),
                fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TestModeControls extends StatelessWidget {
  final bool enabled;
  final double stepKm;
  final VoidCallback onToggle;
  final ValueChanged<double> onStepChanged;
  final VoidCallback onCenter;
  final VoidCallback onReset;
  final void Function(double northKm, double eastKm) onNudge;

  const _TestModeControls({
    required this.enabled,
    required this.stepKm,
    required this.onToggle,
    required this.onStepChanged,
    required this.onCenter,
    required this.onReset,
    required this.onNudge,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              FilledButton.tonalIcon(
                onPressed: onToggle,
                icon: Icon(enabled ? Icons.toggle_on : Icons.toggle_off),
                label: const Text('Test'),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                onPressed: onCenter,
                icon: const Icon(Icons.center_focus_strong),
                label: const Text('Centruj'),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                onPressed: enabled ? onReset : null,
                child: const Text('Reset'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Krok:', style: TextStyle(color: Colors.white70)),
              const SizedBox(width: 8),
              DropdownButton<double>(
                value: stepKm,
                dropdownColor: AppColors.surface,
                items: const [
                  DropdownMenuItem(value: 0.1, child: Text('100 m')),
                  DropdownMenuItem(value: 0.5, child: Text('500 m')),
                  DropdownMenuItem(value: 1.0, child: Text('1 km')),
                  DropdownMenuItem(value: 5.0, child: Text('5 km')),
                  DropdownMenuItem(value: 10.0, child: Text('10 km')),
                ],
                onChanged: enabled ? (v) => onStepChanged(v ?? stepKm) : null,
              ),
              const SizedBox(width: 14),
              const Text(
                'Long-press przenosi znacznik',
                style: TextStyle(color: Colors.white70),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _MoveButton(
                icon: Icons.keyboard_arrow_up,
                onPressed: enabled ? () => onNudge(stepKm, 0) : null,
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _MoveButton(
                icon: Icons.keyboard_arrow_left,
                onPressed: enabled ? () => onNudge(0, -stepKm) : null,
              ),
              const SizedBox(width: 8),
              _MoveButton(
                icon: Icons.keyboard_arrow_down,
                onPressed: enabled ? () => onNudge(-stepKm, 0) : null,
              ),
              const SizedBox(width: 8),
              _MoveButton(
                icon: Icons.keyboard_arrow_right,
                onPressed: enabled ? () => onNudge(0, stepKm) : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ContoursStatusPill extends StatelessWidget {
  final bool loading;
  final int count;
  final String? message;

  const _ContoursStatusPill({
    required this.loading,
    required this.count,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    final label = () {
      if (loading) return 'Kontury: ładowanie…';
      if (message != null) return 'Kontury: $message';
      return 'Kontury: $count';
    }();

    final maxWidth = MediaQuery.sizeOf(context).width - 32;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth.clamp(220, 600)),
      child: Container(
        decoration: BoxDecoration(
          gradient: AppGradients.primary,
          borderRadius: BorderRadius.circular(999),
        ),
        padding: const EdgeInsets.all(1.4),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.24),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (loading) ...[
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 8),
              ] else ...[
                const Icon(Icons.water, color: Colors.white70, size: 16),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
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

class _WaterPickerSheet extends StatefulWidget {
  final List<SavedWater> myWaters;
  final int maxWaters;
  final Future<void> Function(HydroNameItem item, {required bool isPrivate})
  onAdd;
  final Future<void> Function(String nameKey) onRemove;
  final LatLng defaultCenter;

  const _WaterPickerSheet({
    required this.myWaters,
    required this.maxWaters,
    required this.onAdd,
    required this.onRemove,
    required this.defaultCenter,
  });

  @override
  State<_WaterPickerSheet> createState() => _WaterPickerSheetState();
}

class _WaterPickerSheetState extends State<_WaterPickerSheet> {
  final ApiService _api = ApiService();
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;
  bool _loading = false;
  List<HydroNameItem> _results = const <HydroNameItem>[];
  String? _error;
  int _requestSeq = 0;

  @override
  void initState() {
    super.initState();
    _load();
    _controller.addListener(_onChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 240), _load);
  }

  Future<void> _load() async {
    if (!mounted) return;
    final seq = ++_requestSeq;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final q = _controller.text.trim();
      final items = await _api.searchHydroNames(query: q.isEmpty ? null : q);
      if (!mounted || seq != _requestSeq) return;
      setState(() => _results = items);
    } catch (_) {
      if (!mounted || seq != _requestSeq) return;
      setState(() => _error = 'Nie udało się pobrać listy wód');
    } finally {
      if (mounted && seq == _requestSeq) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _remove(String nameKey) async {
    try {
      await widget.onRemove(nameKey);
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      showAppToast(
        context,
        icon: AppToastIcon.error,
        message: 'Nie udało się usunąć wody.',
      );
    }
  }

  bool _isAlreadySaved(String nameKey) =>
      widget.myWaters.any((w) => sameNameKey(w.nameKey, nameKey));

  @override
  Widget build(BuildContext context) {
    final canAddMore = widget.myWaters.length < widget.maxWaters;
    final queryText = _controller.text.trim().replaceAll(RegExp(r'\\s+'), ' ');
    final canCreateCustom = canAddMore && queryText.length >= 3;
    final maxSuggestions = _controller.text.trim().isEmpty ? 20 : 12;
    final shown = _results.take(maxSuggestions).toList(growable: false);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 14,
          right: 14,
          top: 8,
          bottom: 14 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Twoje wody (kontury)',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            Text(
              'Dodaj do ${widget.maxWaters} nazw. Kontury na mapie pokazują tylko Twoje zapisane wody.',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final w in widget.myWaters)
                  InputChip(
                    label: Text(w.name),
                    onDeleted: () => unawaited(_remove(w.nameKey)),
                  ),
                if (widget.myWaters.isEmpty)
                  const Text(
                    'Brak zapisanych wód',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Szukaj jeziora / rzeki / stawu…',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _controller.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _controller.clear();
                          _load();
                        },
                        icon: const Icon(Icons.close),
                      ),
              ),
            ),
            const SizedBox(height: 10),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.redAccent)),
            if (_loading) const LinearProgressIndicator(minHeight: 2),
            const SizedBox(height: 6),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  if (canCreateCustom)
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.lock_outline),
                        title: Text('Dodaj prywatną miejscówkę: $queryText'),
                        subtitle: const Text(
                          'Nie wymaga bazy konturów. Nie da się jej udostępnić do społeczności.',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                        trailing: const Icon(Icons.add),
                        onTap: () async {
                          final nameKey = normalizeNameKeySearch(queryText);
                          final custom = HydroNameItem(
                            name: queryText,
                            nameKey: nameKey,
                            featureType: 'OTHER',
                            count: 1,
                            centroidLat: widget.defaultCenter.latitude,
                            centroidLng: widget.defaultCenter.longitude,
                          );
                          try {
                            await widget.onAdd(custom, isPrivate: true);
                            if (!context.mounted) return;
                            Navigator.of(context).pop();
                          } catch (_) {
                            if (!context.mounted) return;
                            showAppToast(
                              context,
                              icon: AppToastIcon.error,
                              message: 'Nie udało się dodać miejscówki.',
                            );
                          }
                        },
                      ),
                    ),
                  if (shown.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 24),
                      child: Center(
                        child: Text(
                          'Brak wyników',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ),
                    )
                  else
                    ...shown.expand((item) {
                      final already = _isAlreadySaved(item.nameKey);
                      final disabled = already || !canAddMore;
                      final typeLabel = switch (item.featureType) {
                        'RIVER' || 'STREAM' || 'CANAL' => 'Rzeka',
                        'LAKE' => 'Jezioro',
                        'POND' => 'Staw',
                        'RESERVOIR' => 'Zbiornik',
                        _ => 'Woda',
                      };
                      return [
                        ListTile(
                          dense: true,
                          title: Text(item.name),
                          subtitle: Text('$typeLabel • ${item.count} konturów'),
                          trailing: already
                              ? const Icon(
                                  Icons.check,
                                  color: AppColors.primary,
                                )
                              : const Icon(Icons.add),
                          enabled: !disabled,
                          onTap: disabled
                              ? null
                              : () async {
                                  try {
                                    await widget.onAdd(item, isPrivate: false);
                                    if (!context.mounted) return;
                                    Navigator.of(context).pop();
                                  } catch (_) {
                                    if (!context.mounted) return;
                                    showAppToast(
                                      context,
                                      icon: AppToastIcon.error,
                                      message: 'Nie udało się dodać wody.',
                                    );
                                  }
                                },
                        ),
                        const Divider(height: 1),
                      ];
                    }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MoveButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;

  const _MoveButton({required this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return IconButton.filledTonal(onPressed: onPressed, icon: Icon(icon));
  }
}

class _MapExitButton extends StatelessWidget {
  const _MapExitButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: AppColors.surface2,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: const Icon(Icons.close, color: Colors.white, size: 20),
      ),
    );
  }
}

class _MapZoomButton extends StatelessWidget {
  const _MapZoomButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: AppColors.surface2,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.32),
              blurRadius: 14,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 18),
      ),
    );
  }
}

class _HydroInfoBubble extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? spotId;
  final VoidCallback onClose;
  final VoidCallback? onOpenForecast;

  const _HydroInfoBubble({
    required this.title,
    required this.subtitle,
    required this.spotId,
    required this.onClose,
    required this.onOpenForecast,
  });

  @override
  Widget build(BuildContext context) {
    final maxWidth = MediaQuery.sizeOf(context).width - 32;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth.clamp(240, 640)),
      child: Container(
        decoration: BoxDecoration(
          gradient: AppGradients.primary,
          borderRadius: BorderRadius.circular(18),
        ),
        padding: const EdgeInsets.all(1.4),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: 18,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Zamknij',
                    onPressed: onClose,
                    icon: Icon(
                      Icons.close,
                      size: 18,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                subtitle.isEmpty ? ' ' : subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.white.withValues(alpha: 0.78)),
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      spotId == null
                          ? 'To nie jest Twoja miejscówka — dodaj ją przyciskiem +.'
                          : 'Twoja miejscówka • prognoza i statystyki',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                      ),
                    ),
                  ),
                  if (onOpenForecast != null) ...[
                    const SizedBox(width: 10),
                    AppGradientButton(
                      onPressed: onOpenForecast,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.bolt, size: 18),
                          SizedBox(width: 10),
                          Text('Prognoza'),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
