import '../models/feed_post.dart';
import '../models/home_snapshot.dart';
import '../models/public_profile.dart';
import '../models/friend.dart';
import '../models/spot.dart';
import '../models/spot_details.dart';
import '../models/spot_summary.dart';
import '../models/water_body.dart';
import '../models/hydro_name_item.dart';
import '../models/saved_water.dart';
import '../models/water_community.dart';
import '../models/forecast.dart';
import '../models/hydro_feature.dart';
import 'backend_api.dart';

class ApiService {
  static final ApiService _instance = ApiService._();
  factory ApiService() => _instance;

  final BackendApi _backend;

  ApiService._() : _backend = BackendApi.shared;

  bool get usesBackend => _backend.isConfigured;

  void _requireBackend() {
    if (!usesBackend) {
      throw StateError('Backend API is not configured.');
    }
  }

  Future<HomeSnapshot> getHomeSnapshot() async {
    _requireBackend();
    return _backend.getHomeSnapshot();
  }

  Future<List<SpotSummary>> getSpotSummaries() async {
    _requireBackend();
    throw UnimplementedError('Spot summaries require backend support.');
  }

  Future<List<FishingSpot>> getSpots() async {
    _requireBackend();
    return _backend.getSpots();
  }

  Future<List<FishingSpot>> getMySpots() async {
    final waters = await getMyWaters();
    return waters
        .map(
          (w) => FishingSpot(
            id: w.spotId,
            name: w.name,
            lat: w.centroidLat,
            lng: w.centroidLng,
            isPrivate: w.isPrivate,
          ),
        )
        .toList(growable: false);
  }

  Future<FishingSpotDetails> getSpotDetails(String spotId) async {
    _requireBackend();
    return _backend.getSpotDetails(spotId);
  }

  Future<({List<FeedPost> items, Map<String, String>? nextCursor})>
  getFeedPage({
    int days = 3,
    String scope = 'national',
    double? lat,
    double? lng,
    double radiusKm = 50,
    Map<String, String>? cursor,
  }) async {
    _requireBackend();
    return _backend.getFeedPosts(
      scope: scope,
      days: days,
      lat: lat,
      lng: lng,
      radiusKm: radiusKm,
      cursor: cursor,
    );
  }

  Future<List<FeedPost>> getLocalFeedPosts({
    required double userLat,
    required double userLng,
    double radiusKm = 50,
    int days = 3,
  }) async {
    final resp = await getFeedPage(
      days: days,
      scope: 'local',
      lat: userLat,
      lng: userLng,
      radiusKm: radiusKm,
    );
    return resp.items;
  }

  Future<bool> toggleLike({required String postId, required bool like}) async {
    _requireBackend();
    return _backend.toggleLike(postId: postId, like: like);
  }

  Future<List<WaterBody>> getWatersNear({
    required double lat,
    required double lng,
    double radiusKm = 20,
    int limit = 200,
    bool namedOnly = true,
  }) async {
    _requireBackend();
    return _backend.getWatersNear(
      lat: lat,
      lng: lng,
      radiusKm: radiusKm,
      limit: limit,
      namedOnly: namedOnly,
    );
  }

  Future<List<PublicUserSummary>> searchUsers(String query) async {
    _requireBackend();
    return _backend.searchUsers(query: query, limit: 24);
  }

  Future<PublicUserProfile> getPublicProfile(String userId) async {
    _requireBackend();
    return _backend.getPublicProfile(userId: userId);
  }

  Future<bool> followUser({required String userId}) async {
    _requireBackend();
    await _backend.followUser(userId: userId);
    return true;
  }

  Future<bool> unfollowUser({required String userId}) async {
    _requireBackend();
    await _backend.unfollowUser(userId: userId);
    return true;
  }

  Future<List<FriendUser>> getMyFollows({int limit = 200}) async {
    _requireBackend();
    final items = await _backend.getFollows(limit: limit);
    return items.map((m) => FriendUser.fromJson(m)).toList(growable: false);
  }

  Future<List<HydroFeature>> getWaterContours({
    required double minLat,
    required double minLng,
    required double maxLat,
    required double maxLng,
    required double zoom,
    int limit = 450,
    bool namedOnly = true,
    List<String>? names,
  }) async {
    _requireBackend();
    final json = await _backend.getWaterContours(
      minLat: minLat,
      minLng: minLng,
      maxLat: maxLat,
      maxLng: maxLng,
      zoom: zoom,
      limit: limit,
      namedOnly: namedOnly,
      names: names,
    );
    final items = (json['items'] as List<dynamic>? ?? const []).cast<Map>();
    return items
        .map((m) => HydroFeature.fromJson(m.cast<String, dynamic>()))
        .toList(growable: false);
  }

  Future<List<HydroNameItem>> searchHydroNames({
    String? query,
    int limit = 60,
  }) async {
    _requireBackend();
    return _backend.searchHydroNames(query: query, limit: limit);
  }

  Future<WaterCommunitySnapshot> getWaterCommunity({
    String? spotId,
    String? nameKey,
    String? hydroFeatureId,
    int days = 7,
    int limit = 60,
  }) async {
    _requireBackend();
    return await _backend.getWaterCommunity(
      spotId: spotId,
      nameKey: nameKey,
      hydroFeatureId: hydroFeatureId,
      days: days,
      limit: limit,
    );
  }

  Future<List<SavedWater>> getMyWaters() async {
    _requireBackend();
    return _backend.listMyWaters();
  }

  Future<List<SavedWater>> addMyWater({
    required String name,
    required double centroidLat,
    required double centroidLng,
    String? hydroFeatureId,
    bool isPrivate = false,
  }) async {
    _requireBackend();
    return _backend.addMyWater(
      name: name,
      centroidLat: centroidLat,
      centroidLng: centroidLng,
      hydroFeatureId: hydroFeatureId,
      isPrivate: isPrivate,
    );
  }

  Future<FishingSpot> ensurePrivateSpot({double? lat, double? lng}) async {
    return _backend.ensurePrivateSpot(lat: lat, lng: lng);
  }

  Future<void> removeMyWater({required String nameKey}) async {
    _requireBackend();
    await _backend.removeMyWater(nameKey: nameKey);
  }

  Future<List<Map<String, dynamic>>> getComments({
    required String postId,
  }) async {
    _requireBackend();
    return _backend.getComments(postId: postId);
  }

  Future<void> addComment({
    required String postId,
    required String text,
  }) async {
    _requireBackend();
    await _backend.addComment(postId: postId, text: text);
  }

  Future<void> reportPost({required String postId, String? reason}) async {
    _requireBackend();
    await _backend.reportPost(postId: postId, reason: reason);
  }

  Future<Map<String, dynamic>> voteSpotReview({
    required String spotId,
    required String reviewId,
    required bool helpful,
  }) async {
    _requireBackend();
    return await _backend.voteSpotReview(
      spotId: spotId,
      reviewId: reviewId,
      helpful: helpful,
    );
  }

  Future<Map<String, dynamic>> addSpotReviewComment({
    required String spotId,
    required String reviewId,
    required String text,
  }) async {
    _requireBackend();
    return await _backend.addSpotReviewComment(
      spotId: spotId,
      reviewId: reviewId,
      text: text,
    );
  }

  Future<Map<String, dynamic>> addSpotTip({
    required String spotId,
    required String text,
  }) async {
    _requireBackend();
    return await _backend.addSpotTip(spotId: spotId, text: text);
  }

  Future<Map<String, dynamic>> voteSpotTip({
    required String spotId,
    required String tipId,
    required bool helpful,
  }) async {
    _requireBackend();
    return await _backend.voteSpotTip(
      spotId: spotId,
      tipId: tipId,
      helpful: helpful,
    );
  }

  Future<ForecastData> getForecast(String spotId, {DateTime? day}) async {
    final json = await _backend.getForecast(spotId: spotId, day: day);
    final hourly = (json['hourly'] as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(
          (h) => ForecastHour(
            hour: h['hour'] as String,
            score: (h['score'] as num).toInt(),
            tempC: (h['tempC'] as num).toDouble(),
            rainProb: (h['rainProb'] as num).toInt(),
            rainMm: ((h['rainMm'] ?? 0) as num).toDouble(),
            windKmh: (h['windKmh'] as num).toDouble(),
            windDirDeg: (h['windDirDeg'] as num?)?.toInt() ?? 0,
            pressureHpa: (h['pressureHpa'] as num).toInt(),
            humidity: (h['humidity'] as num).toInt(),
          ),
        )
        .toList(growable: false);

    List<(String, String)> parseWindows(String key) {
      final list = (json[key] as List<dynamic>).cast<Map<String, dynamic>>();
      return list
          .map((w) => (w['start'] as String, w['end'] as String))
          .toList(growable: false);
    }

    final sunJson = json['sun'] as Map<String, dynamic>;
    final moonJson = json['moon'] as Map<String, dynamic>;
    final nowJson = json['weatherNow'] as Map<String, dynamic>;
    final dateIso =
        (json['date'] as String?) ?? (json['dateIso'] as String?);
    if (dateIso == null) {
      throw Exception('Forecast response missing date/dateIso');
    }
    return ForecastData(
      spotId: (json['spot'] as Map<String, dynamic>)['id'] as String,
      spotName: (json['spot'] as Map<String, dynamic>)['name'] as String,
      region: (json['spot'] as Map<String, dynamic>)['region'] as String,
      dateIso: dateIso,
      dayScore: (json['dayScore'] as num).toInt(),
      bestWindows: parseWindows('bestWindows'),
      goodWindows: parseWindows('goodWindows'),
      hourly: hourly,
      weatherNow: WeatherNow(
        tempC: (nowJson['tempC'] as num).toInt(),
        feelsLikeC: (nowJson['feelsLikeC'] as num).toDouble(),
        description: nowJson['description'] as String? ?? '',
        rainProb: (nowJson['rainProb'] as num).toInt(),
        humidity: (nowJson['humidity'] as num).toInt(),
        pressureHpa: (nowJson['pressureHpa'] as num).toInt(),
        uvIndex: (nowJson['uvIndex'] as num).toInt(),
        windKmh: (nowJson['windKmh'] as num).toDouble(),
        windGustKmh: (nowJson['windGustKmh'] as num).toDouble(),
        windDirDeg: (nowJson['windDirDeg'] as num).toInt(),
        tempMin: (nowJson['tempMin'] as num).toDouble(),
        tempMax: (nowJson['tempMax'] as num).toDouble(),
      ),
      sun: SunInfo(
        sunrise: sunJson['sunrise'] as String,
        sunset: sunJson['sunset'] as String,
        dawn: sunJson['dawn'] as String,
        dusk: sunJson['dusk'] as String,
        dayLengthHours: (sunJson['dayLengthHours'] as num).toDouble(),
      ),
      moon: MoonInfo(
        illuminationPct: (moonJson['illuminationPct'] as num).toDouble(),
        ageDays: (moonJson['ageDays'] as num).toDouble(),
        phase: (moonJson['phase'] as num).toDouble(),
        rise: moonJson['rise'] as String,
        set: moonJson['set'] as String,
      ),
    );
  }
}
