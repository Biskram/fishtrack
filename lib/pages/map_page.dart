// ignore_for_file: unused_element, unused_field

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../models/hydro_feature.dart';
import '../models/hydro_name_item.dart';
import '../models/saved_water.dart';
import '../services/api_service.dart';
import '../services/app_state.dart';
import '../services/location_service.dart';
import '../ui/app_theme.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';
import '../utils/tile_sources.dart';
import '../widgets/app_toast.dart';
import '../widgets/app_gradient_button.dart';
import 'forecast_page.dart';
import 'spot_community_page.dart';

const TextScaler _mapHudTextScaler = TextScaler.noScaling;

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => MapPageState();
}

class MapPageState extends State<MapPage> {
  final ApiService _api = ApiService();
  final LocationService _location = const LocationService();
  final TextEditingController _mapSearchController = TextEditingController();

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
  bool _contoursLoading = false;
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
  bool _searchMode = false;
  bool _searchLoading = false;
  String? _searchError;
  int _searchRequestSeq = 0;
  Timer? _mapSearchDebounce;
  List<HydroNameItem> _searchCandidates = const <HydroNameItem>[];
  String? _selectedSearchCandidateKey;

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
    if (_infoVisible) {
      setState(() {
        _infoVisible = false;
        _infoName = null;
        _infoSubtitle = null;
        _infoSpotId = null;
        _infoHydroId = null;
      });
    }
    _animateTo(LatLng(lat, lng), max(_zoom, 12.8));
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
    _mapSearchController.addListener(_onMapSearchChanged);
    _loadUserLocation();
    unawaited(_loadMyWaters());
  }

  @override
  void dispose() {
    _contoursDebounce?.cancel();
    _animateTimer?.cancel();
    _mapSearchDebounce?.cancel();
    _mapSearchController.dispose();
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

  void _markMyWatersChanged() {
    AppStateScope.of(context).markSavedWatersChanged();
  }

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

  void _onMapSearchChanged() {
    _mapSearchDebounce?.cancel();
    _mapSearchDebounce = Timer(
      const Duration(milliseconds: 260),
      _runMapSearch,
    );
  }

  void _openMapSearch() {
    setState(() {
      _searchMode = true;
      _searchError = null;
      _searchCandidates = const <HydroNameItem>[];
      _infoVisible = false;
    });
    _mapSearchController.clear();
  }

  void openSearchMode() {
    if (_searchMode) return;
    _openMapSearch();
  }

  void _closeMapSearch() {
    setState(() {
      _searchMode = false;
      _searchLoading = false;
      _searchError = null;
      _searchCandidates = const <HydroNameItem>[];
    });
    _mapSearchController.clear();
  }

  Future<void> _runMapSearch() async {
    final query = _mapSearchController.text.trim();
    final seq = ++_searchRequestSeq;
    if (query.length < 2) {
      if (!mounted) return;
      setState(() {
        _searchLoading = false;
        _searchError = null;
        _searchCandidates = const <HydroNameItem>[];
      });
      return;
    }
    setState(() {
      _searchLoading = true;
      _searchError = null;
    });
    try {
      final items = await _api.searchHydroNames(query: query, limit: 16);
      if (!mounted || seq != _searchRequestSeq) return;
      setState(() {
        _searchLoading = false;
        _searchCandidates = items;
      });
      if (items.isNotEmpty) {
        _fitMapToSearchCandidates(items);
      }
    } catch (_) {
      if (!mounted || seq != _searchRequestSeq) return;
      setState(() {
        _searchLoading = false;
        _searchError = 'Nie udało się wyszukać miejscówek.';
        _searchCandidates = const <HydroNameItem>[];
      });
    }
  }

  Future<void> _addMapCandidate(HydroNameItem item) async {
    try {
      final list = await _api.addMyWater(
        name: item.name,
        centroidLat: item.centroidLat,
        centroidLng: item.centroidLng,
        hydroFeatureId: item.hydroFeatureId,
        isPrivate: false,
      );
      if (!mounted) return;
      setState(() {
        _myWaters = list;
      });
      _markMyWatersChanged();
      _closeMapSearch();
      _animateTo(LatLng(item.centroidLat, item.centroidLng), max(_zoom, 12.6));
    } catch (_) {
      if (!mounted) return;
      showAppToast(
        context,
        icon: AppToastIcon.error,
        message: 'Nie udało się dodać miejscówki.',
      );
    }
  }

  void _fitMapToSearchCandidates(List<HydroNameItem> items) {
    if (items.isEmpty) return;
    if (items.length == 1) {
      final first = items.first;
      _animateTo(LatLng(first.centroidLat, first.centroidLng), max(_zoom, 8.8));
      return;
    }
    final points = items
        .map((item) => LatLng(item.centroidLat, item.centroidLng))
        .toList(growable: false);
    final bounds = LatLngBounds.fromPoints(points);
    final fit = CameraFit.bounds(
      bounds: bounds,
      padding: const EdgeInsets.fromLTRB(44, 44, 96, 132),
      maxZoom: 11.2,
    );
    final fitted = fit.fit(_controller.camera);
    _animateTo(fitted.center, fitted.zoom);
  }

  int _activityScoreForWater(SavedWater water) {
    final seed = water.nameKey.codeUnits.fold<int>(0, (sum, ch) => sum + ch);
    return 48 + (seed % 45);
  }

  bool _isRecommendedWater(SavedWater water) =>
      _activityScoreForWater(water) >= 74;

  SavedWater? _topActivityWater() {
    if (_myWaters.isEmpty) return null;
    final sorted = [..._myWaters]
      ..sort(
        (a, b) =>
            _activityScoreForWater(b).compareTo(_activityScoreForWater(a)),
      );
    return sorted.first;
  }

  void _showSavedWater(SavedWater water) {
    setState(() {
      _infoVisible = true;
      _infoName = water.name;
      _infoSubtitle = '';
      _infoSpotId = water.spotId;
      _infoHydroId = water.hydroFeatureId;
    });
    _animateTo(LatLng(water.centroidLat, water.centroidLng), max(_zoom, 12.8));
  }

  int? _activeInfoScore() {
    final spotId = _infoSpotId;
    if (spotId == null) return null;
    for (final water in _myWaters) {
      if (water.spotId == spotId) return _activityScoreForWater(water);
    }
    return null;
  }

  List<Marker> _buildSavedWaterMarkers() {
    return _myWaters
        .map((water) {
          final point = LatLng(water.centroidLat, water.centroidLng);
          final score = _activityScoreForWater(water);
          return Marker(
            width: 134,
            height: 74,
            point: point,
            alignment: Alignment.topCenter,
            child: GestureDetector(
              onTap: () => _showSavedWater(water),
              child: _SavedWaterMarker(
                name: water.name,
                activity: score,
                recommended: _isRecommendedWater(water),
                selected: _infoVisible && _infoSpotId == water.spotId,
              ),
            ),
          );
        })
        .toList(growable: false);
  }

  List<Marker> _buildSearchCandidateMarkers() {
    if (!_searchMode || _searchCandidates.isEmpty) return const <Marker>[];
    final savedKeys = _myWaters.map((w) => w.nameKey).toSet();
    return _searchCandidates
        .map((item) {
          final alreadySaved = savedKeys.contains(item.nameKey);
          return Marker(
            width: 188,
            height: 90,
            point: LatLng(item.centroidLat, item.centroidLng),
            alignment: Alignment.topCenter,
            child: GestureDetector(
              onTap: alreadySaved ? null : () => _addMapCandidate(item),
              child: _SearchCandidateMarker(
                name: item.name,
                count: item.count,
                alreadySaved: alreadySaved,
              ),
            ),
          );
        })
        .toList(growable: false);
  }

  String _contoursKey(LatLngBounds bounds, double zoom) {
    double q(double v) => (v * 100).roundToDouble() / 100;
    final z = zoom.floor();
    return '${q(bounds.southWest.latitude)},${q(bounds.southWest.longitude)},'
        '${q(bounds.northEast.latitude)},${q(bounds.northEast.longitude)},z$z';
  }

  void _scheduleContoursLoad(MapCamera camera) {
    if (!_showWaterContours) return;
    if (_zoom < 10.2) {
      setState(() {
        _contoursLoading = false;
        _hydroById = const <String, HydroFeature>{};
        _hydroByName = const <String, List<HydroFeature>>{};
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
      if (mounted) {
        setState(() => _contoursLoading = true);
      }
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
      final labels = _renderBaseSpotMarkers(features);
      setState(() {
        _contoursLoading = false;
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
          width: 152,
          height: 36,
          alignment: Alignment.center,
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

  List<Marker> _renderBaseSpotMarkers(List<HydroFeature> features) {
    if (_zoom < 10.2) return const <Marker>[];
    final named = features
        .where((f) => (f.name ?? '').trim().isNotEmpty)
        .where(_shouldShowMarker)
        .toList(growable: false);
    if (named.isEmpty) return const <Marker>[];

    final markers = <Marker>[];
    final seen = <String>{};
    for (final feature in named) {
      final name = (feature.name ?? '').trim();
      final dedupeKey =
          '${name.toLowerCase()}::${feature.featureType}::'
          '${feature.centroidLat.toStringAsFixed(3)}::${feature.centroidLng.toStringAsFixed(3)}';
      if (!seen.add(dedupeKey)) continue;
      markers.add(
        Marker(
          width: 24,
          height: 24,
          point: LatLng(feature.centroidLat, feature.centroidLng),
          alignment: Alignment.center,
          child: GestureDetector(
            onTap: () => _showHydroInfoById(feature.id),
            child: const _BaseSpotMarker(),
          ),
        ),
      );
    }

    return markers.take(220).toList(growable: false);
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

  LatLng? _markerPointForFeature(HydroFeature feature, LatLngBounds bounds) {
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
      return _firstVisiblePoint(toLatLngList(rings.first as List), bounds);
    }
    if (type == 'MultiPolygon' && coords is List) {
      for (final poly in coords) {
        if (poly is! List || poly.isEmpty || poly.first is! List) continue;
        final pt = _firstVisiblePoint(toLatLngList(poly.first as List), bounds);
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
    final chrome = context.chrome;
    final savedMarkers = _buildSavedWaterMarkers();
    final searchMarkers = _buildSearchCandidateMarkers();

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
            if (_searchMode && _contourNameMarkers.isNotEmpty)
              MarkerLayer(markers: _contourNameMarkers),
            if (savedMarkers.isNotEmpty) MarkerLayer(markers: savedMarkers),
            if (searchMarkers.isNotEmpty) MarkerLayer(markers: searchMarkers),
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
                        LucideIcons.userRound,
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
        IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  chrome.pageBackground.withValues(alpha: 0.94),
                  chrome.pageBackground.withValues(alpha: 0.54),
                  Colors.transparent,
                  Colors.transparent,
                  chrome.pageBackground.withValues(alpha: 0.26),
                  chrome.pageBackground.withValues(alpha: 0.82),
                ],
                stops: const [0, 0.12, 0.3, 0.66, 0.84, 1],
              ),
            ),
            child: const SizedBox.expand(),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 0, 0),
            child: Align(
              alignment: Alignment.topLeft,
              child: _MapTopBackButton(
                onTap: () => Navigator.of(context).maybePop(),
              ).animate().fadeIn(duration: 180.ms),
            ),
          ),
        ),
        Positioned(
          right: 12,
          bottom: 26,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _MapZoomButton(icon: LucideIcons.focus, onTap: _centerOnUser),
              const SizedBox(height: 10),
              _MapZoomButton(icon: LucideIcons.plus, onTap: () => _zoomBy(1.0)),
              const SizedBox(height: 10),
              _MapZoomButton(
                icon: LucideIcons.minus,
                onTap: () => _zoomBy(-1.0),
              ),
              const SizedBox(height: 12),
              _MapActionButton(
                icon: LucideIcons.bookmarkPlus,
                label: _searchMode ? 'Zamknij' : 'Znajdź łowisko',
                onTap: _searchMode ? _closeMapSearch : _openMapSearch,
                emphasized: true,
              ),
            ],
          ),
        ),
        if (_infoVisible && (_infoName ?? '').trim().isNotEmpty)
          Positioned(
            left: 16,
            right: 78,
            bottom: 28,
            child: _HydroInfoBubble(
              title: _infoName!.trim(),
              spotId: _infoSpotId,
              activityScore: _activeInfoScore(),
              onClose: () => setState(() => _infoVisible = false),
              onOpenForecast: _infoSpotId == null
                  ? null
                  : () {
                      final id = _infoSpotId!;
                      final title = _infoName!.trim();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              ForecastPage(spotId: id, spotName: title),
                        ),
                      );
                    },
              onOpenCommunity: _infoSpotId == null
                  ? null
                  : () {
                      final id = _infoSpotId!;
                      final title = _infoName!.trim();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => SpotCommunityPage(
                            spotId: id,
                            spotName: title,
                            hydroFeatureId: _infoHydroId,
                          ),
                        ),
                      );
                    },
            ).animate().fadeIn(duration: 180.ms).slideY(begin: 0.06, end: 0),
          ),
        if (_searchMode)
          Positioned(
            left: 12,
            right: 74,
            bottom: 26,
            child: _MapSearchOverlay(
              controller: _mapSearchController,
              loading: _searchLoading,
              error: _searchError,
              resultCount: _searchCandidates.length,
              onClose: _closeMapSearch,
            ).animate().fadeIn(duration: 180.ms).slideY(begin: 0.08, end: 0),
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
    } finally {
      if (mounted) setState(() => _myWatersLoading = false);
    }
  }

  Future<void> _openWaterPicker(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.chrome.cardBackgroundAlt,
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
            _markMyWatersChanged();
            _controller.move(LatLng(item.centroidLat, item.centroidLng), 12.6);
          },
          onRemove: (nameKey) async {
            await _api.removeMyWater(nameKey: nameKey);
            if (!mounted) return;
            await _loadMyWaters();
            if (!mounted) return;
            _markMyWatersChanged();
          },
        );
      },
    );
  }

  Future<void> _openTestControls(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.chrome.cardBackgroundAlt,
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
                          const Icon(LucideIcons.layers),
                          const SizedBox(width: 6),
                          Text(_tileSource.name),
                          const SizedBox(width: 6),
                          const Icon(LucideIcons.chevronDown),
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
    final chrome = context.chrome;
    final color = () {
      switch (kind) {
        case 'RIVER':
        case 'STREAM':
        case 'CANAL':
          return chrome.primaryAccentStrong;
        case 'LAKE':
        case 'POND':
        case 'RESERVOIR':
        default:
          return chrome.primaryAccent;
      }
    }();

    return Container(
      constraints: const BoxConstraints(maxWidth: 150),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: chrome.cardBackgroundAlt.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: chrome.cardBorder),
        boxShadow: [
          BoxShadow(
            color: chrome.favoriteSpotShadow.withValues(alpha: 0.28),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.mapPin, size: 13, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textScaler: _mapHudTextScaler,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 11.5,
              ),
            ),
          ),
        ],
      ),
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
          context: context,
          icon: Icons.grid_4x4_outlined,
          label: showContours ? 'Kontury: ON' : 'Kontury: OFF',
          selected: showContours,
          onTap: onToggleContours,
        ),
        const SizedBox(width: 8, height: 8),
        _pill(
          context: context,
          icon: Icons.route_outlined,
          label: showRiversOverlay ? 'Rzeki: ON' : 'Rzeki: OFF',
          selected: showRiversOverlay,
          onTap: onToggleRivers,
        ),
      ],
    );
  }

  Widget _pill({
    required BuildContext context,
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final chrome = context.chrome;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          gradient: selected ? chrome.primaryGradient : null,
          color: selected
              ? null
              : chrome.cardBackgroundAlt.withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? Colors.white.withValues(alpha: 0.16)
                : chrome.cardBorder,
          ),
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
    final chrome = context.chrome;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: chrome.cardBackgroundAlt.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: chrome.cardBorder),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              FilledButton.tonalIcon(
                onPressed: onToggle,
                icon: Icon(
                  enabled ? LucideIcons.toggleRight : LucideIcons.toggleLeft,
                ),
                label: const Text('Test'),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                onPressed: onCenter,
                icon: const Icon(LucideIcons.focus),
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
                dropdownColor: chrome.cardBackgroundAlt,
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
                icon: LucideIcons.chevronUp,
                onPressed: enabled ? () => onNudge(stepKm, 0) : null,
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _MoveButton(
                icon: LucideIcons.chevronLeft,
                onPressed: enabled ? () => onNudge(0, -stepKm) : null,
              ),
              const SizedBox(width: 8),
              _MoveButton(
                icon: LucideIcons.chevronDown,
                onPressed: enabled ? () => onNudge(-stepKm, 0) : null,
              ),
              const SizedBox(width: 8),
              _MoveButton(
                icon: LucideIcons.chevronRight,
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
    final chrome = context.chrome;
    final label = () {
      if (loading) return 'Miejscówki: ładowanie…';
      if (message != null) return message!;
      return 'Zapisane miejscówki: $count';
    }();

    final maxWidth = MediaQuery.sizeOf(context).width - 32;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth.clamp(220, 600)),
      child: Container(
        decoration: BoxDecoration(
          gradient: chrome.primaryGradient,
          borderRadius: BorderRadius.circular(999),
        ),
        padding: const EdgeInsets.all(1.4),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: chrome.cardBackgroundAlt.withValues(alpha: 0.88),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: chrome.cardBorder),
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
                Icon(LucideIcons.mapPinned, color: chrome.mutedText, size: 16),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textScaler: _mapHudTextScaler,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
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
    final chrome = context.chrome;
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
              'Dodaj do ${widget.maxWaters} nazw. Duplikaty z bazy są grupowane w jeden wybór, a mapa pokazuje tylko Twoje zapisane miejscówki.',
              style: TextStyle(color: chrome.mutedText),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final w in widget.myWaters)
                  InputChip(
                    label: Text(w.name),
                    backgroundColor: chrome.cardBackground,
                    side: BorderSide(color: chrome.cardBorder),
                    labelStyle: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                    deleteIconColor: chrome.mutedText,
                    onDeleted: () => unawaited(_remove(w.nameKey)),
                  ),
                if (widget.myWaters.isEmpty)
                  Text(
                    'Brak zapisanych wód',
                    style: TextStyle(color: chrome.mutedText),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Szukaj jeziora / rzeki / stawu…',
                prefixIcon: const Icon(LucideIcons.search),
                suffixIcon: _controller.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _controller.clear();
                          _load();
                        },
                        icon: const Icon(LucideIcons.x),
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
                      color: chrome.cardBackground,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: chrome.cardBorder),
                      ),
                      child: ListTile(
                        leading: const Icon(LucideIcons.lock),
                        title: Text('Dodaj prywatną miejscówkę: $queryText'),
                        subtitle: Text(
                          'Nie wymaga bazy konturów. Nie da się jej udostępnić do społeczności.',
                          style: TextStyle(color: chrome.mutedText),
                        ),
                        trailing: const Icon(LucideIcons.plus),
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
                    Padding(
                      padding: EdgeInsets.only(top: 24),
                      child: Center(
                        child: Text(
                          'Brak wyników',
                          style: TextStyle(color: chrome.mutedText),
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
                          subtitle: Text(
                            item.count > 1
                                ? '$typeLabel • ${item.count} odcinków pod tą nazwą'
                                : typeLabel,
                          ),
                          trailing: already
                              ? Icon(
                                  LucideIcons.check,
                                  color: chrome.primaryAccent,
                                )
                              : const Icon(LucideIcons.plus),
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
    final chrome = context.chrome;
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          color: chrome.cardBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: chrome.cardBorder),
        ),
        child: IconButton(
          onPressed: onPressed,
          icon: Icon(icon, color: Colors.white),
        ),
      ),
    );
  }
}

class _MapHeroBar extends StatelessWidget {
  final String subtitle;
  final int watersCount;
  final String activityMessage;
  final String? featuredName;
  final int? featuredScore;
  final bool hasRecommendation;
  final VoidCallback onBack;
  final VoidCallback onOpenWaters;
  final VoidCallback onCenter;

  const _MapHeroBar({
    required this.subtitle,
    required this.watersCount,
    required this.activityMessage,
    required this.featuredName,
    required this.featuredScore,
    required this.hasRecommendation,
    required this.onBack,
    required this.onOpenWaters,
    required this.onCenter,
  });

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
      decoration: BoxDecoration(
        color: chrome.cardBackgroundAlt.withValues(alpha: 0.84),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: chrome.cardBorder.withValues(alpha: 0.95)),
        boxShadow: [
          BoxShadow(
            color: chrome.favoriteSpotShadow.withValues(alpha: 0.42),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          _MapTopActionButton(icon: LucideIcons.chevronLeft, onTap: onBack),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Mapa wod',
                  textScaler: _mapHudTextScaler,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 20,
                    decoration: TextDecoration.none,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textScaler: _mapHudTextScaler,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.68),
                    fontWeight: FontWeight.w600,
                    fontSize: 11.5,
                    decoration: TextDecoration.none,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (featuredScore != null)
            _TopActivityChip(
              score: featuredScore!,
              recommended: hasRecommendation,
              onTap: onCenter,
            ),
          const SizedBox(width: 8),
          _MapTopActionButton(
            icon: LucideIcons.bookmarkPlus,
            onTap: onOpenWaters,
          ),
        ],
      ),
    );
  }
}

class _MapTopActionButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _MapTopActionButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: chrome.subtleSurface.withValues(alpha: 0.78),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: chrome.cardBorder),
        ),
        child: Icon(icon, color: Colors.white, size: 19),
      ),
    );
  }
}

class _TopActivityChip extends StatelessWidget {
  final int score;
  final bool recommended;
  final VoidCallback onTap;

  const _TopActivityChip({
    required this.score,
    required this.recommended,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    final color = recommended
        ? const Color(0xFF2DD4BF)
        : chrome.primaryAccentStrong;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: chrome.subtleSurface.withValues(alpha: 0.82),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: chrome.cardBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                value: score / 100,
                strokeWidth: 2.2,
                backgroundColor: Colors.white.withValues(alpha: 0.12),
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$score%',
              textScaler: _mapHudTextScaler,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 12,
                decoration: TextDecoration.none,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SavedWaterMarker extends StatelessWidget {
  final String name;
  final int activity;
  final bool recommended;
  final bool selected;

  const _SavedWaterMarker({
    required this.name,
    required this.activity,
    required this.recommended,
    required this.selected,
  });

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    final ringColor = recommended
        ? const Color(0xFF2DD4BF)
        : chrome.primaryAccentStrong;
    return Stack(
      alignment: Alignment.topCenter,
      clipBehavior: Clip.none,
      children: [
        Positioned(
          top: -10,
          child:
              Container(
                    width: recommended ? 26 : 18,
                    height: recommended ? 26 : 18,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: ringColor.withValues(
                        alpha: recommended ? 0.18 : 0.14,
                      ),
                    ),
                  )
                  .animate(onPlay: (controller) => controller.repeat())
                  .scale(
                    duration: 1400.ms,
                    begin: const Offset(0.7, 0.7),
                    end: const Offset(1.25, 1.25),
                    curve: Curves.easeOut,
                  )
                  .fade(duration: 1400.ms, begin: 0.8, end: 0),
        ),
        Container(
          constraints: const BoxConstraints(maxWidth: 164),
          padding: const EdgeInsets.fromLTRB(8, 8, 10, 8),
          decoration: BoxDecoration(
            color: chrome.cardBackgroundAlt.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected
                  ? chrome.primaryAccentStrong
                  : chrome.cardBorder.withValues(alpha: 0.95),
              width: selected ? 1.4 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: chrome.favoriteSpotShadow.withValues(alpha: 0.3),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _MarkerActivityRing(score: activity, color: ringColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textScaler: _mapHudTextScaler,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SearchCandidateMarker extends StatelessWidget {
  final String name;
  final int count;
  final bool alreadySaved;

  const _SearchCandidateMarker({
    required this.name,
    required this.count,
    required this.alreadySaved,
  });

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.scale(
            scale: 0.94 + (0.06 * value),
            alignment: Alignment.center,
            child: child,
          ),
        );
      },
      child: Container(
        constraints: const BoxConstraints(maxWidth: 188),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: chrome.cardBackgroundAlt.withValues(alpha: 0.96),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: alreadySaved
                ? const Color(0xFF2DD4BF).withValues(alpha: 0.65)
                : chrome.primaryAccentStrong.withValues(alpha: 0.82),
          ),
          boxShadow: [
            BoxShadow(
              color: chrome.favoriteSpotShadow.withValues(alpha: 0.28),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                gradient: alreadySaved ? null : chrome.primaryGradient,
                color: alreadySaved ? const Color(0xFF2DD4BF) : null,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                alreadySaved ? LucideIcons.check : LucideIcons.plus,
                size: 15,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textScaler: _mapHudTextScaler,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                      decoration: TextDecoration.none,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    alreadySaved
                        ? 'Już dodana'
                        : count > 1
                        ? '$count odcinków pod tą nazwą'
                        : 'Dodaj z mapy',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textScaler: _mapHudTextScaler,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.68),
                      fontWeight: FontWeight.w700,
                      fontSize: 10.5,
                      decoration: TextDecoration.none,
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

class _BaseSpotMarker extends StatelessWidget {
  const _BaseSpotMarker();

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: chrome.cardBackgroundAlt.withValues(alpha: 0.94),
        shape: BoxShape.circle,
        border: Border.all(
          color: chrome.primaryAccentStrong.withValues(alpha: 0.82),
        ),
        boxShadow: [
          BoxShadow(
            color: chrome.favoriteSpotShadow.withValues(alpha: 0.18),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(
        LucideIcons.mapPin,
        size: 11,
        color: chrome.primaryAccentStrong,
      ),
    );
  }
}

class _MarkerActivityRing extends StatelessWidget {
  final int score;
  final Color color;

  const _MarkerActivityRing({required this.score, required this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 28,
      height: 28,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(
              value: score / 100,
              strokeWidth: 2.6,
              backgroundColor: Colors.white.withValues(alpha: 0.12),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          Text(
            '$score',
            textScaler: _mapHudTextScaler,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 8.5,
              decoration: TextDecoration.none,
            ),
          ),
        ],
      ),
    );
  }
}

class _PulseActivityRing extends StatelessWidget {
  final double progress;
  final double size;
  final double strokeWidth;
  final bool pulse;

  const _PulseActivityRing({
    super.key,
    required this.progress,
    this.size = 42,
    this.strokeWidth = 3.2,
    this.pulse = true,
  });

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    final normalized = progress.clamp(0.0, 1.0);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (pulse)
            Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: chrome.primaryAccent.withValues(alpha: 0.14),
                  ),
                )
                .animate(onPlay: (controller) => controller.repeat())
                .scale(
                  duration: 1600.ms,
                  begin: const Offset(0.8, 0.8),
                  end: const Offset(1.15, 1.15),
                  curve: Curves.easeOut,
                )
                .fade(begin: 0.7, end: 0, duration: 1600.ms),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: normalized),
            duration: const Duration(milliseconds: 850),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) {
              return Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: chrome.primaryAccentStrong.withValues(alpha: 0.18),
                      blurRadius: size * 0.22,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: CircularProgressIndicator(
                  value: value,
                  strokeWidth: strokeWidth,
                  backgroundColor: Colors.white.withValues(alpha: 0.1),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    chrome.primaryAccentStrong,
                  ),
                ),
              );
            },
          ),
          Container(
            width: size - (strokeWidth * 3.2),
            height: size - (strokeWidth * 3.2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: chrome.cardBackgroundAlt.withValues(alpha: 0.96),
              border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
            ),
          ),
          Text(
            '${(normalized * 100).round()}',
            textScaler: _mapHudTextScaler,
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: size * 0.25,
              decoration: TextDecoration.none,
              letterSpacing: -0.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _BubbleActionButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final IconData icon;
  final String label;
  final bool primary;

  const _BubbleActionButton({
    required this.onPressed,
    required this.icon,
    required this.label,
    this.primary = false,
  });

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    if (primary) {
      return AppGradientButton(
        onPressed: onPressed,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18),
            const SizedBox(width: 10),
            Text(label),
          ],
        ),
      );
    }
    return OutlinedButton.icon(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        side: BorderSide(color: chrome.cardBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        foregroundColor: Colors.white,
        backgroundColor: chrome.subtleSurface.withValues(alpha: 0.72),
      ),
      icon: Icon(icon, size: 18),
      label: Text(label),
    );
  }
}

class _MapInfoBadge extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MapInfoBadge({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: chrome.subtleSurface.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: chrome.cardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 7),
          Text(
            label,
            textScaler: _mapHudTextScaler,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 12,
              decoration: TextDecoration.none,
            ),
          ),
        ],
      ),
    );
  }
}

class _MapExitButton extends StatelessWidget {
  const _MapExitButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: chrome.cardBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: chrome.cardBorder),
          boxShadow: [
            BoxShadow(
              color: chrome.favoriteSpotShadow.withValues(alpha: 0.35),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: const Icon(LucideIcons.x, color: Colors.white, size: 20),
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
    final chrome = context.chrome;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: chrome.cardBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: chrome.cardBorder),
          boxShadow: [
            BoxShadow(
              color: chrome.favoriteSpotShadow.withValues(alpha: 0.32),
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

class _MapActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool emphasized;

  const _MapActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.emphasized,
  });

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          gradient: emphasized ? chrome.primaryGradient : null,
          color: emphasized ? null : chrome.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: emphasized
                ? Colors.white.withValues(alpha: 0.18)
                : chrome.cardBorder,
          ),
          boxShadow: [
            BoxShadow(
              color: chrome.favoriteSpotShadow.withValues(alpha: 0.32),
              blurRadius: 14,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              textScaler: _mapHudTextScaler,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 12,
                decoration: TextDecoration.none,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapTopBackButton extends StatelessWidget {
  final VoidCallback onTap;

  const _MapTopBackButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: chrome.cardBackgroundAlt.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: chrome.cardBorder),
          boxShadow: [
            BoxShadow(
              color: chrome.favoriteSpotShadow.withValues(alpha: 0.28),
              blurRadius: 14,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: const Icon(
          LucideIcons.chevronLeft,
          color: Colors.white,
          size: 20,
        ),
      ),
    );
  }
}

class _MapSearchOverlay extends StatelessWidget {
  final TextEditingController controller;
  final bool loading;
  final String? error;
  final int resultCount;
  final VoidCallback onClose;

  const _MapSearchOverlay({
    required this.controller,
    required this.loading,
    required this.error,
    required this.resultCount,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    final queryLength = controller.text.trim().length;
    final helper =
        error ??
        (queryLength < 2
            ? null
            : loading
            ? 'Szukam miejscówek…'
            : resultCount == 0
            ? 'Brak wyników dla tej nazwy.'
            : resultCount == 1
            ? '1 wynik na mapie'
            : '$resultCount wyników na mapie');
    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        decoration: BoxDecoration(
          color: chrome.cardBackgroundAlt.withValues(alpha: 0.96),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: chrome.cardBorder),
          boxShadow: [
            BoxShadow(
              color: chrome.favoriteSpotShadow.withValues(alpha: 0.34),
              blurRadius: 18,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Dodaj miejscówkę z mapy',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: onClose,
                  icon: Icon(
                    LucideIcons.x,
                    color: Colors.white.withValues(alpha: 0.86),
                  ),
                ),
              ],
            ),
            TextField(
              controller: controller,
              autofocus: true,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Wpisz nazwę miejscówki',
                prefixIcon: const Icon(LucideIcons.search),
                suffixIcon: controller.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: controller.clear,
                        icon: const Icon(LucideIcons.x),
                      ),
              ),
            ),
            const SizedBox(height: 10),
            if (loading) const LinearProgressIndicator(minHeight: 2),
            if (loading || helper != null) const SizedBox(height: 8),
            if (helper != null)
              Text(
                helper,
                textScaler: _mapHudTextScaler,
                style: TextStyle(
                  color: error == null
                      ? Colors.white.withValues(alpha: 0.72)
                      : const Color(0xFFFDA4AF),
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                  decoration: TextDecoration.none,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _HydroInfoBubble extends StatelessWidget {
  final String title;
  final String? spotId;
  final int? activityScore;
  final VoidCallback onClose;
  final VoidCallback? onOpenForecast;
  final VoidCallback? onOpenCommunity;

  const _HydroInfoBubble({
    required this.title,
    required this.spotId,
    required this.activityScore,
    required this.onClose,
    required this.onOpenForecast,
    required this.onOpenCommunity,
  });

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    final maxWidth = MediaQuery.sizeOf(context).width - 32;
    final score = activityScore ?? 0;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth.clamp(240, 640)),
      child: Container(
        decoration: BoxDecoration(
          gradient: chrome.primaryGradient,
          borderRadius: BorderRadius.circular(18),
        ),
        padding: const EdgeInsets.all(1.4),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          decoration: BoxDecoration(
            color: chrome.cardBackgroundAlt.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: chrome.cardBorder),
            boxShadow: [
              BoxShadow(
                color: chrome.favoriteSpotShadow.withValues(alpha: 0.35),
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
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textScaler: _mapHudTextScaler,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        fontSize: 20,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Zamknij',
                    onPressed: onClose,
                    icon: Icon(
                      LucideIcons.x,
                      size: 18,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _PulseActivityRing(
                    key: ValueKey('bubble-ring-$score-$title'),
                    progress: score / 100,
                    size: 62,
                    strokeWidth: 4.6,
                    pulse: true,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$score%',
                          textScaler: _mapHudTextScaler,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 28,
                            decoration: TextDecoration.none,
                            height: 1,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Średnia aktywność ryb',
                          textScaler: _mapHudTextScaler,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.72),
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _BubbleActionButton(
                      onPressed: onOpenForecast,
                      icon: LucideIcons.zap,
                      label: 'Prognoza',
                      primary: true,
                    ),
                  ),
                  if (onOpenCommunity != null) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: _BubbleActionButton(
                        onPressed: onOpenCommunity,
                        icon: LucideIcons.users,
                        label: 'Społeczność',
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
