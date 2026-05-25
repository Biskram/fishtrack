import 'dart:convert';
import 'dart:io';

import '../models/feed_post.dart';
import '../models/spot.dart';
import '../models/spot_details.dart';
import '../models/spot_rating.dart';
import '../models/water_body.dart';
import '../models/hydro_name_item.dart';
import '../models/saved_water.dart';
import '../models/water_community.dart';
import '../models/home_snapshot.dart';
import '../models/weather_data.dart';
import '../models/daily_stats.dart';
import '../models/fish_count.dart';
import '../models/bite_forecast_day.dart';
import '../models/recent_catch_photo.dart';
import '../models/app_notification.dart';
import '../models/public_profile.dart';

String _timeLabelFrom(DateTime createdAt) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final date = DateTime(createdAt.year, createdAt.month, createdAt.day);
  final diff = today.difference(date).inDays;
  if (diff == 0) return 'Dziś';
  if (diff == 1) return 'Wczoraj';
  return '$diff dni temu';
}

class BackendApi {
  static String _defaultBaseUrl() {
    const env = String.fromEnvironment('API_BASE_URL', defaultValue: '');
    if (env.trim().isNotEmpty) return env.trim();
    return 'https://marion-achievement-advantages-val.trycloudflare.com';
  }

  static final BackendApi shared = BackendApi(baseUrl: _defaultBaseUrl());

  final String baseUrl;
  final HttpClient _client = HttpClient();

  String? _accessToken;
  String? _refreshToken;
  BackendApi({required this.baseUrl});

  // Configure client (avoid hanging refreshes / better UX under bad network).
  void _configureClientIfNeeded() {
    // Idempotent: setting the same value repeatedly is fine.
    _client.connectionTimeout = const Duration(seconds: 8);
  }

  bool get isConfigured => baseUrl.trim().isNotEmpty;
  bool get isAuthed => (_accessToken?.isNotEmpty ?? false);
  Map<String, String> _headers({bool auth = false}) {
    final headers = <String, String>{
      HttpHeaders.contentTypeHeader: 'application/json',
      HttpHeaders.acceptHeader: 'application/json',
    };
    if (auth && isAuthed) {
      headers[HttpHeaders.authorizationHeader] = 'Bearer $_accessToken';
    }
    return headers;
  }

  Uri _uri(String path, [Map<String, Object?>? query]) {
    _configureClientIfNeeded();
    final base = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final p = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$base$p');
    if (query == null || query.isEmpty) return uri;
    final qp = <String, String>{};
    for (final entry in query.entries) {
      final v = entry.value;
      if (v == null) continue;
      qp[entry.key] = v.toString();
    }
    return uri.replace(queryParameters: qp);
  }

  String _publicMediaUrl(String rawUrl) {
    final trimmed = rawUrl.trim();
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) return trimmed;

    final isTunnelUrl = uri.host.endsWith('.trycloudflare.com');
    final isLocalUrl = uri.host == 'localhost' || uri.host == '127.0.0.1';
    if (!uri.path.startsWith('/uploads/') || (!isTunnelUrl && !isLocalUrl)) {
      return trimmed;
    }

    final base = Uri.tryParse(baseUrl);
    if (base == null || !base.hasScheme || base.host.isEmpty) return trimmed;
    return base.replace(path: uri.path, query: uri.query).toString();
  }

  Future<Map<String, dynamic>> _requestJson(
    String method,
    String path, {
    Map<String, Object?>? query,
    Object? body,
    bool auth = false,
    bool allowRefresh = true,
  }) async {
    final req = await _client.openUrl(method, _uri(path, query));
    _headers(auth: auth).forEach(req.headers.set);
    if (body != null) {
      req.add(utf8.encode(jsonEncode(body)));
    }
    final resp = await req.close();
    final text = await resp.transform(utf8.decoder).join();
    final dynamic decoded = text.isEmpty ? null : jsonDecode(text);

    if (resp.statusCode == 401 &&
        auth &&
        allowRefresh &&
        _refreshToken != null) {
      final refreshed = await _refresh();
      if (refreshed) {
        return _requestJson(
          method,
          path,
          query: query,
          body: body,
          auth: auth,
          allowRefresh: false,
        );
      }
    }

    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw HttpException('HTTP ${resp.statusCode}: $decoded');
    }

    if (decoded is Map<String, dynamic>) return decoded;
    throw HttpException('Expected JSON object, got: ${decoded.runtimeType}');
  }

  Future<List<dynamic>> _requestJsonList(
    String method,
    String path, {
    Map<String, Object?>? query,
    Object? body,
    bool auth = false,
    bool allowRefresh = true,
  }) async {
    final req = await _client.openUrl(method, _uri(path, query));
    _headers(auth: auth).forEach(req.headers.set);
    if (body != null) {
      req.add(utf8.encode(jsonEncode(body)));
    }
    final resp = await req.close();
    final text = await resp.transform(utf8.decoder).join();
    final dynamic decoded = text.isEmpty ? null : jsonDecode(text);

    if (resp.statusCode == 401 &&
        auth &&
        allowRefresh &&
        _refreshToken != null) {
      final refreshed = await _refresh();
      if (refreshed) {
        return _requestJsonList(
          method,
          path,
          query: query,
          body: body,
          auth: auth,
          allowRefresh: false,
        );
      }
    }

    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw HttpException('HTTP ${resp.statusCode}: $decoded');
    }

    if (decoded is List<dynamic>) return decoded;
    throw HttpException('Expected JSON list, got: ${decoded.runtimeType}');
  }

  Future<bool> _refresh() async {
    final rt = _refreshToken;
    if (rt == null || rt.isEmpty) return false;
    try {
      final json = await _requestJson(
        'POST',
        '/api/auth/refresh',
        body: {'refreshToken': rt},
        auth: false,
        allowRefresh: false,
      );
      _accessToken = json['accessToken'] as String?;
      _refreshToken = json['refreshToken'] as String?;
      return isAuthed;
    } catch (_) {
      _accessToken = null;
      _refreshToken = null;
      return false;
    }
  }

  Future<void> login({required String login, required String password}) async {
    final json = await _requestJson(
      'POST',
      '/api/auth/login',
      body: {'login': login, 'password': password},
      auth: false,
    );
    _accessToken = json['accessToken'] as String?;
    _refreshToken = json['refreshToken'] as String?;
  }

  Future<String> uploadCatchPhoto(
    String filePath, {
    bool allowRefresh = true,
  }) async {
    await ensureDemoAuth();
    final req = await _client.openUrl('POST', _uri('/api/uploads/catch-photo'));
    req.headers.set(HttpHeaders.acceptHeader, 'application/json');
    req.headers.set(HttpHeaders.contentTypeHeader, _imageContentType(filePath));
    req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $_accessToken');
    await req.addStream(File(filePath).openRead());

    final resp = await req.close();
    final text = await resp.transform(utf8.decoder).join();
    final dynamic decoded = text.isEmpty ? null : jsonDecode(text);

    if (resp.statusCode == 401 && allowRefresh && _refreshToken != null) {
      final refreshed = await _refresh();
      if (refreshed) return uploadCatchPhoto(filePath, allowRefresh: false);
    }

    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw HttpException('HTTP ${resp.statusCode}: $decoded');
    }

    final url = decoded is Map<String, dynamic> ? decoded['url'] : null;
    if (url is String && url.trim().isNotEmpty) return url;
    throw const HttpException('Upload response has no photo URL');
  }

  String _imageContentType(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.heic')) return 'image/heic';
    if (lower.endsWith('.heif')) return 'image/heif';
    return 'image/jpeg';
  }

  Future<void> processPendingPublications() async {
    if (!isAuthed) return;
    try {
      await _requestJson('POST', '/api/me/process-pending', auth: true);
    } catch (_) {
      // ignore
    }
  }

  Future<void> ensureDemoAuth() async {
    if (isAuthed) return;
    throw StateError('Not authenticated');
  }

  Future<void> logout() async {
    final refreshToken = _refreshToken;
    if (refreshToken != null && refreshToken.trim().isNotEmpty) {
      try {
        await _requestJson(
          'POST',
          '/api/auth/logout',
          body: {'refreshToken': refreshToken},
          auth: false,
          allowRefresh: false,
        );
      } catch (_) {
        // ignore
      }
    }
    _accessToken = null;
    _refreshToken = null;
  }

  Future<Map<String, dynamic>> quickCatch({
    required String spotId,
    required String method,
    required String fish,
    required String photoUrl,
    required String photoSource,
    required bool sharePublic,
    DateTime? capturedAt,
    int? lengthCm,
    double? weightKg,
    String? baitType,
    String? baitColor,
  }) {
    return _requestJson(
      'POST',
      '/api/sessions/quick-catch',
      auth: true,
      body: {
        'spotId': spotId,
        'method': method,
        'fish': fish,
        'photoUrl': photoUrl,
        'photoSource': photoSource,
        'sharePublic': sharePublic,
        if (capturedAt != null)
          'capturedAt': capturedAt.toUtc().toIso8601String(),
        if (lengthCm != null) 'lengthCm': lengthCm,
        if (weightKg != null) 'weightKg': weightKg,
        if (baitType != null) 'baitType': baitType,
        if (baitColor != null) 'baitColor': baitColor,
      },
    );
  }

  Future<Map<String, dynamic>> getMe() =>
      _requestJson('GET', '/api/me', auth: true);

  Future<int> getUnreadNotificationsCount() async {
    await ensureDemoAuth();
    final json = await _requestJson(
      'GET',
      '/api/me/notifications/unread-count',
      auth: true,
    );
    return (json['unread'] as num?)?.toInt() ?? 0;
  }

  Future<({List<AppNotification> items, Map<String, String>? nextCursor})>
  getNotifications({Map<String, String>? cursor, int limit = 30}) async {
    await ensureDemoAuth();
    final json = await _requestJson(
      'GET',
      '/api/me/notifications',
      auth: true,
      query: {
        'limit': limit,
        if (cursor != null) 'cursorCreatedAt': cursor['createdAt'],
        if (cursor != null) 'cursorId': cursor['id'],
      },
    );
    final items = (json['items'] as List<dynamic>? ?? const []).cast<Map>();
    final parsed = items
        .map((m) => AppNotification.fromJson(m.cast<String, dynamic>()))
        .toList(growable: false);
    final next = (json['nextCursor'] as Map?)?.cast<String, dynamic>();
    return (
      items: parsed,
      nextCursor: next == null
          ? null
          : {
              'createdAt': next['createdAt'] as String,
              'id': next['id'] as String,
            },
    );
  }

  Future<void> markNotificationsRead({
    List<String>? ids,
    bool all = false,
  }) async {
    await ensureDemoAuth();
    await _requestJson(
      'POST',
      '/api/me/notifications/mark-read',
      auth: true,
      body: {
        if (all) 'all': true,
        if (!all && ids != null && ids.isNotEmpty) 'ids': ids,
      },
    );
  }

  Future<List<SavedWater>> listMyWaters() async {
    await ensureDemoAuth();
    final json = await _requestJson('GET', '/api/me/waters', auth: true);
    final items = (json['items'] as List<dynamic>? ?? const []).cast<Map>();
    return items
        .map((m) => SavedWater.fromJson(m.cast<String, dynamic>()))
        .toList(growable: false);
  }

  Future<List<SavedWater>> addMyWater({
    required String name,
    required double centroidLat,
    required double centroidLng,
    String? hydroFeatureId,
    bool isPrivate = false,
  }) async {
    await ensureDemoAuth();
    final json = await _requestJson(
      'POST',
      '/api/me/waters',
      auth: true,
      body: {
        'name': name,
        'centroidLat': centroidLat,
        'centroidLng': centroidLng,
        if (hydroFeatureId != null) 'hydroFeatureId': hydroFeatureId,
        'isPrivate': isPrivate,
      },
    );
    final items = (json['items'] as List<dynamic>? ?? const []).cast<Map>();
    return items
        .map((m) => SavedWater.fromJson(m.cast<String, dynamic>()))
        .toList(growable: false);
  }

  Future<FishingSpot> ensurePrivateSpot({double? lat, double? lng}) async {
    await ensureDemoAuth();
    final json = await _requestJson(
      'POST',
      '/api/spots/private',
      auth: true,
      body: {if (lat != null) 'lat': lat, if (lng != null) 'lng': lng},
    );
    return FishingSpot(
      id: json['id'] as String,
      name: json['name'] as String,
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      isPrivate: (json['isPrivate'] as bool?) ?? true,
    );
  }

  Future<void> removeMyWater({required String nameKey}) async {
    await ensureDemoAuth();
    final req = await _client.openUrl(
      'DELETE',
      _uri('/api/me/waters/$nameKey'),
    );
    _headers(auth: true).forEach(req.headers.set);
    final resp = await req.close();
    if (resp.statusCode == 204) return;
    final text = await resp.transform(utf8.decoder).join();
    if (resp.statusCode == 401) {
      final refreshed = await _refresh();
      if (refreshed) return removeMyWater(nameKey: nameKey);
    }
    throw HttpException('HTTP ${resp.statusCode}: $text');
  }

  Future<List<HydroNameItem>> searchHydroNames({
    String? query,
    int limit = 60,
  }) async {
    final json = await _requestJson(
      'GET',
      '/api/waters/names',
      query: {'q': query, 'limit': limit},
      auth: false,
    );
    final items = (json['items'] as List<dynamic>? ?? const []).cast<Map>();
    return items
        .map((m) => HydroNameItem.fromJson(m.cast<String, dynamic>()))
        .toList(growable: false);
  }

  Future<WaterCommunitySnapshot> getWaterCommunity({
    String? spotId,
    String? nameKey,
    String? hydroFeatureId,
    int days = 7,
    int limit = 60,
  }) async {
    final json = await _requestJson(
      'GET',
      '/api/waters/community',
      query: {
        if (spotId != null) 'spotId': spotId,
        if (nameKey != null) 'nameKey': nameKey,
        if (hydroFeatureId != null) 'hydroFeatureId': hydroFeatureId,
        'days': days,
        'limit': limit,
      },
      auth: isAuthed,
    );
    return WaterCommunitySnapshot.fromJson(json);
  }

  Future<bool> ping() async {
    try {
      await _requestJson(
        'GET',
        '/api/health',
        auth: false,
        allowRefresh: false,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>?> getActiveSession() async {
    await ensureDemoAuth();
    final req = await _client.openUrl('GET', _uri('/api/sessions/active'));
    _headers(auth: true).forEach(req.headers.set);
    final resp = await req.close();
    final text = await resp.transform(utf8.decoder).join();
    if (resp.statusCode == 204 || text.isEmpty) return null;
    if (resp.statusCode == 404) return null;
    if (resp.statusCode == 401) {
      final refreshed = await _refresh();
      if (refreshed) return getActiveSession();
    }
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw HttpException('HTTP ${resp.statusCode}: $text');
    }
    final decoded = jsonDecode(text);
    if (decoded == null) return null;
    return (decoded as Map).cast<String, dynamic>();
  }

  Future<({List<Map<String, dynamic>> items, Map<String, String>? nextCursor})>
  listSessions({
    int limit = 50,
    bool includeActive = true,
    bool includeCatches = true,
    Map<String, String>? cursor,
  }) async {
    await ensureDemoAuth();
    final json = await _requestJson(
      'GET',
      '/api/sessions',
      query: {
        'limit': limit,
        'includeActive': includeActive,
        'includeCatches': includeCatches,
        if (cursor != null) 'cursorStartedAt': cursor['startedAt'],
        if (cursor != null) 'cursorId': cursor['id'],
      },
      auth: true,
    );
    final items = (json['items'] as List<dynamic>)
        .cast<Map>()
        .map((m) => m.cast<String, dynamic>())
        .toList(growable: false);
    final next = json['nextCursor'] as Map<String, dynamic>?;
    final nextCursor = next == null
        ? null
        : {
            'startedAt': next['startedAt'] as String,
            'id': next['id'] as String,
          };
    return (items: items, nextCursor: nextCursor);
  }

  Future<Map<String, dynamic>> getForecast({
    required String spotId,
    DateTime? day,
  }) {
    String? dayParam;
    if (day != null) {
      final d = DateTime(day.year, day.month, day.day);
      dayParam =
          '${d.year.toString().padLeft(4, "0")}-${d.month.toString().padLeft(2, "0")}-${d.day.toString().padLeft(2, "0")}';
    }
    return _requestJson(
      'GET',
      '/api/forecast',
      query: {'spotId': spotId, if (dayParam != null) 'day': dayParam},
    );
  }

  Future<Map<String, dynamic>> startSession({required String spotId}) async {
    await ensureDemoAuth();
    return _requestJson(
      'POST',
      '/api/sessions/start',
      auth: true,
      body: {'spotId': spotId},
    );
  }

  Future<Map<String, dynamic>> addCatch({
    required String sessionId,
    required String method,
    required String fish,
    required String photoUrl,
    String photoSource = 'CAMERA',
    bool sharePublic = false,
    int? lengthCm,
    double? weightKg,
    String? baitType,
    String? baitColor,
    DateTime? capturedAt,
  }) async {
    await ensureDemoAuth();
    return _requestJson(
      'POST',
      '/api/sessions/$sessionId/catches',
      auth: true,
      body: {
        'method': method,
        'fish': fish,
        'photoUrl': photoUrl,
        'photoSource': photoSource,
        'sharePublic': sharePublic,
        if (capturedAt != null)
          'capturedAt': capturedAt.toUtc().toIso8601String(),
        if (lengthCm != null) 'lengthCm': lengthCm,
        if (weightKg != null) 'weightKg': weightKg,
        if (baitType != null) 'baitType': baitType,
        if (baitColor != null) 'baitColor': baitColor,
      },
    );
  }

  Future<Map<String, dynamic>> addQuickCatch({
    required String sessionId,
    required String method,
    required String fish,
    int quantity = 1,
  }) async {
    await ensureDemoAuth();
    return _requestJson(
      'POST',
      '/api/sessions/$sessionId/quick-add',
      auth: true,
      body: {'method': method, 'fish': fish, 'quantity': quantity},
    );
  }

  Future<Map<String, dynamic>> endSession({
    required String sessionId,
    bool sharePublicly = false,
  }) async {
    await ensureDemoAuth();
    return _requestJson(
      'POST',
      '/api/sessions/$sessionId/end',
      auth: true,
      body: {'sharePublicly': sharePublicly},
    );
  }

  Future<Map<String, dynamic>> createPostFromCatch({
    required String catchId,
  }) async {
    await ensureDemoAuth();
    return _requestJson(
      'POST',
      '/api/feed',
      auth: true,
      body: {'catchId': catchId},
    );
  }

  Future<void> rateSpot({
    required String spotId,
    required SpotRatingValues rating,
  }) async {
    await ensureDemoAuth();
    await _requestJson(
      'PUT',
      '/api/spots/$spotId/rating',
      auth: true,
      body: rating.toJson(),
    );
  }

  Future<Map<String, dynamic>> voteSpotReview({
    required String spotId,
    required String reviewId,
    required bool helpful,
  }) async {
    await ensureDemoAuth();
    final json = await _requestJson(
      'POST',
      '/api/spots/$spotId/reviews/$reviewId/vote',
      auth: true,
      body: {'helpful': helpful},
    );
    return (json as Map).cast<String, dynamic>();
  }

  Future<Map<String, dynamic>> addSpotReviewComment({
    required String spotId,
    required String reviewId,
    required String text,
  }) async {
    await ensureDemoAuth();
    final json = await _requestJson(
      'POST',
      '/api/spots/$spotId/reviews/$reviewId/comments',
      auth: true,
      body: {'text': text},
    );
    return (json as Map).cast<String, dynamic>();
  }

  Future<Map<String, dynamic>> addSpotTip({
    required String spotId,
    required String text,
  }) async {
    await ensureDemoAuth();
    final json = await _requestJson(
      'POST',
      '/api/spots/$spotId/tips',
      auth: true,
      body: {'text': text},
    );
    return (json as Map).cast<String, dynamic>();
  }

  Future<Map<String, dynamic>> voteSpotTip({
    required String spotId,
    required String tipId,
    required bool helpful,
  }) async {
    await ensureDemoAuth();
    final json = await _requestJson(
      'POST',
      '/api/spots/$spotId/tips/$tipId/vote',
      auth: true,
      body: {'helpful': helpful},
    );
    return (json as Map).cast<String, dynamic>();
  }

  Future<HomeSnapshot> getHomeSnapshot() async {
    final json = await _requestJson('GET', '/api/home');
    final weatherJson = json['weather'] as Map<String, dynamic>;
    final statsJson = json['stats'] as Map<String, dynamic>;
    final weekJson = (json['weekForecast'] as List<dynamic>)
        .cast<Map<String, dynamic>>();
    final topPostsJson = (json['topPosts'] as List<dynamic>)
        .cast<Map<String, dynamic>>();
    final recentPhotosJson = (json['recentPhotos'] as List<dynamic>)
        .cast<Map<String, dynamic>>();

    return HomeSnapshot(
      weather: WeatherData(
        tempC: (weatherJson['tempC'] as num).toInt(),
        pressureHpa: (weatherJson['pressureHpa'] as num).toInt(),
        windKmh: (weatherJson['windKmh'] as num).toInt(),
        description: (weatherJson['description'] as String?) ?? '',
        rating: (weatherJson['rating'] as String?) ?? '',
      ),
      stats: DailyStats(
        fishCaught: (statsJson['fishCaught'] as num).toInt(),
        mostActiveRegion:
            (statsJson['mostActiveRegion'] as String?) ?? 'Polska',
        opinion: (statsJson['opinion'] as String?) ?? '',
        activeAnglers: (statsJson['activeAnglers'] as num).toInt(),
        fishCaughtTotal: (statsJson['fishCaughtTotal'] as num).toInt(),
        bestFishToday: (statsJson['bestFishToday'] as String?) ?? 'Okoń',
        bestWhyToday: (statsJson['bestWhyToday'] as String?) ?? '',
        breakdownByFish: (statsJson['breakdownByFish'] as List<dynamic>)
            .cast<Map<String, dynamic>>()
            .map(
              (m) => FishCount(
                fish: m['fish'] as String,
                count: (m['count'] as num).toInt(),
              ),
            )
            .toList(growable: false),
      ),
      weekForecast: weekJson
          .map(
            (d) => BiteForecastDay(
              id: d['id'] as String,
              label: d['label'] as String,
              score0to100: (d['score0to100'] as num).toInt(),
              isToday: d['isToday'] as bool? ?? false,
              recommendations: (d['recommendations'] as List<dynamic>)
                  .cast<Map<String, dynamic>>()
                  .map(
                    (r) => FishRecommendation(
                      fish: r['fish'] as String,
                      score0to100: (r['score0to100'] as num).toInt(),
                      why: r['why'] as String,
                    ),
                  )
                  .toList(growable: false),
            ),
          )
          .toList(growable: false),
      topPosts: topPostsJson
          .map(
            (p) => FeedPost(
              id: p['id'] as String,
              user: p['user'] as String,
              fish: p['fish'] as String,
              region: p['region'] as String,
              spotId: p['spotId'] as String,
              hydroFeatureId: p['hydroFeatureId'] as String?,
              spotName: p['spotName'] as String,
              likes: (p['likes'] as num).toInt(),
              imageUrl: _publicMediaUrl(p['imageUrl'] as String),
              timeLabel: p['timeLabel'] as String? ?? 'Ostatnio',
              lat: (p['lat'] as num).toDouble(),
              lng: (p['lng'] as num).toDouble(),
            ),
          )
          .toList(growable: false),
      recentPhotos: recentPhotosJson
          .map(
            (p) => RecentCatchPhoto(
              id: p['id'] as String,
              user: p['user'] as String,
              fish: p['fish'] as String,
              likes: (p['likes'] as num).toInt(),
              imageUrl: _publicMediaUrl(p['imageUrl'] as String),
            ),
          )
          .toList(growable: false),
    );
  }

  Future<List<FishingSpot>> getSpots() async {
    await ensureDemoAuth();
    final list = await _requestJsonList('GET', '/api/spots', auth: true);
    return list
        .cast<Map<String, dynamic>>()
        .map(
          (s) => FishingSpot(
            id: s['id'] as String,
            name: s['name'] as String,
            lat: (s['lat'] as num).toDouble(),
            lng: (s['lng'] as num).toDouble(),
            isPrivate: (s['isPrivate'] as bool?) ?? false,
          ),
        )
        .toList(growable: false);
  }

  Future<FishingSpotDetails> getSpotDetails(String spotId) async {
    final json = await _requestJson(
      'GET',
      '/api/spots/$spotId',
      auth: isAuthed,
    );

    final spot = json['spot'] as Map<String, dynamic>;
    final spotLat = (spot['lat'] as num).toDouble();
    final spotLng = (spot['lng'] as num).toDouble();
    final spotRegion = (spot['region'] as String?) ?? 'Polska';

    final stats = json['stats'] as Map<String, dynamic>;
    final topFish = (stats['topFish'] as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map((x) => x['name'] as String)
        .toList(growable: false);
    final topBaits = (stats['topBaits'] as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map((x) => x['name'] as String)
        .toList(growable: false);

    final recent = (json['recentPosts'] as List<dynamic>)
        .cast<Map<String, dynamic>>();
    final ratingJson = (json['rating'] as Map<String, dynamic>?) ?? const {};
    final ratingAvgJson = (ratingJson['avg'] as Map<String, dynamic>?)
        ?.cast<String, dynamic>();
    final ratingAvg = ratingAvgJson == null
        ? null
        : SpotRatingAverages.fromJson(ratingAvgJson).overall;

    return FishingSpotDetails(
      spotId: spotId,
      fishCommon: topFish.take(6).toList(growable: false),
      baitsCommon: topBaits.take(6).toList(growable: false),
      rating: ratingAvg ?? 0.0,
      reportsCount: 0,
      recentPosts2Days: recent
          .map(
            (p) => FeedPost(
              id: p['id'] as String,
              user: p['username'] as String,
              fish: p['fish'] as String,
              region: spotRegion,
              spotId: spotId,
              spotName: spot['name'] as String,
              hydroFeatureId: null,
              likes: (p['likes'] as num).toInt(),
              imageUrl: _publicMediaUrl(p['photoUrl'] as String),
              timeLabel: _timeLabelFrom(
                DateTime.parse(p['createdAt'] as String),
              ),
              lat: spotLat,
              lng: spotLng,
              lengthCm: (p['lengthCm'] as num?)?.toInt(),
              weightKg: (p['weightKg'] as num?)?.toDouble(),
            ),
          )
          .toList(growable: false),
    );
  }

  Future<({List<FeedPost> items, Map<String, String>? nextCursor})>
  getFeedPosts({
    required String scope,
    int days = 3,
    double? lat,
    double? lng,
    double radiusKm = 50,
    Map<String, String>? cursor,
  }) async {
    final json = await _requestJson(
      'GET',
      '/api/feed',
      query: {
        'scope': scope,
        'days': days,
        if (lat != null) 'lat': lat,
        if (lng != null) 'lng': lng,
        'radiusKm': radiusKm,
        if (cursor != null) 'cursorCreatedAt': cursor['createdAt'],
        if (cursor != null) 'cursorId': cursor['id'],
      },
      auth: isAuthed,
    );

    final itemsJson = (json['items'] as List<dynamic>)
        .cast<Map<String, dynamic>>();
    final next = json['nextCursor'] as Map<String, dynamic>?;

    final items = itemsJson
        .map((p) {
          final createdAt = DateTime.parse(p['createdAt'] as String);
          return FeedPost(
            id: p['id'] as String,
            user: p['username'] as String,
            fish: p['fish'] as String,
            region: p['region'] as String,
            spotId: p['spotId'] as String,
            spotName: p['spotName'] as String,
            hydroFeatureId: p['hydroFeatureId'] as String?,
            likes: (p['likes'] as num).toInt(),
            imageUrl: _publicMediaUrl(p['photoUrl'] as String),
            timeLabel: _timeLabelFrom(createdAt),
            lat: (p['lat'] as num).toDouble(),
            lng: (p['lng'] as num).toDouble(),
            lengthCm: (p['lengthCm'] as num?)?.toInt(),
            weightKg: (p['weightKg'] as num?)?.toDouble(),
            baitType: p['baitType'] as String?,
            baitColor: p['baitColor'] as String?,
            method: p['method'] as String?,
            likedByMe: (p['likedByMe'] as bool?) ?? false,
          );
        })
        .toList(growable: false);

    final nextCursor = next == null
        ? null
        : {
            'createdAt': next['createdAt'] as String,
            'id': next['id'] as String,
          };

    return (items: items, nextCursor: nextCursor);
  }

  Future<bool> toggleLike({required String postId, required bool like}) async {
    await ensureDemoAuth();
    final path = '/api/feed/$postId/like';
    if (like) {
      await _requestJson('POST', path, auth: true);
      return true;
    } else {
      await _requestJson('DELETE', path, auth: true);
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> getComments({
    required String postId,
  }) async {
    final list = await _requestJsonList('GET', '/api/feed/$postId/comments');
    return list
        .cast<Map>()
        .map((m) => m.cast<String, dynamic>())
        .toList(growable: false);
  }

  Future<void> addComment({
    required String postId,
    required String text,
  }) async {
    await ensureDemoAuth();
    await _requestJson(
      'POST',
      '/api/feed/$postId/comments',
      auth: true,
      body: {'text': text},
    );
  }

  Future<void> reportPost({required String postId, String? reason}) async {
    await ensureDemoAuth();
    await _requestJson(
      'POST',
      '/api/feed/$postId/report',
      auth: true,
      body: {'reason': reason},
    );
  }

  Future<List<PublicUserSummary>> searchUsers({
    required String query,
    int limit = 20,
  }) async {
    final json = await _requestJson(
      'GET',
      '/api/users/search',
      query: {'q': query, 'limit': limit},
      auth: isAuthed,
    );
    final items = (json['items'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>();
    return items.map(PublicUserSummary.fromJson).toList(growable: false);
  }

  Future<void> followUser({required String userId}) async {
    await ensureDemoAuth();
    final req = await _client.openUrl('POST', _uri('/api/me/follows/$userId'));
    _headers(auth: true).forEach(req.headers.set);
    final resp = await req.close();
    if (resp.statusCode == 204) return;
    final text = await resp.transform(utf8.decoder).join();
    if (resp.statusCode == 401) {
      final refreshed = await _refresh();
      if (refreshed) return followUser(userId: userId);
    }
    throw HttpException('HTTP ${resp.statusCode}: $text');
  }

  Future<void> unfollowUser({required String userId}) async {
    await ensureDemoAuth();
    final req = await _client.openUrl(
      'DELETE',
      _uri('/api/me/follows/$userId'),
    );
    _headers(auth: true).forEach(req.headers.set);
    final resp = await req.close();
    if (resp.statusCode == 204) return;
    final text = await resp.transform(utf8.decoder).join();
    if (resp.statusCode == 401) {
      final refreshed = await _refresh();
      if (refreshed) return unfollowUser(userId: userId);
    }
    throw HttpException('HTTP ${resp.statusCode}: $text');
  }

  Future<List<Map<String, dynamic>>> getFollows({int limit = 200}) async {
    final json = await _requestJson(
      'GET',
      '/api/me/follows',
      auth: true,
      query: {'limit': limit},
    );
    return (json['items'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>();
  }

  Future<PublicUserProfile> getPublicProfile({required String userId}) async {
    final json = await _requestJson(
      'GET',
      '/api/users/$userId',
      auth: isAuthed,
    );
    return PublicUserProfile.fromJson(json);
  }

  Future<List<WaterBody>> getWatersNear({
    required double lat,
    required double lng,
    double radiusKm = 20,
    int limit = 200,
    bool namedOnly = true,
  }) async {
    final list = await _requestJsonList(
      'GET',
      '/api/waters/near',
      query: {
        'lat': lat,
        'lng': lng,
        'radiusKm': radiusKm,
        'limit': limit,
        'namedOnly': namedOnly,
      },
    );

    return list
        .cast<Map<String, dynamic>>()
        .map(
          (w) => WaterBody(
            id: w['id'] as String,
            name: w['name'] as String?,
            waterType: w['waterType'] as String?,
            lat: (w['lat'] as num).toDouble(),
            lng: (w['lng'] as num).toDouble(),
          ),
        )
        .toList(growable: false);
  }

  Future<Map<String, dynamic>> getWaterContours({
    required double minLat,
    required double minLng,
    required double maxLat,
    required double maxLng,
    required double zoom,
    int limit = 450,
    bool namedOnly = true,
    List<String>? names,
  }) {
    return _requestJson(
      'GET',
      '/api/waters/geom',
      query: {
        'minLat': minLat,
        'minLng': minLng,
        'maxLat': maxLat,
        'maxLng': maxLng,
        'zoom': zoom,
        'limit': limit,
        'namedOnly': namedOnly,
        if (names != null && names.isNotEmpty) 'names': names.join('|'),
      },
    );
  }
}
