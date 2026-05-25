import 'package:flutter/material.dart';

import '../models/feed_post.dart';
import '../models/spot.dart';
import '../models/spot_rating.dart';
import '../ui/app_style_mode.dart';
import '../utils/app_config.dart';
import 'backend_api.dart';

class AppState extends ChangeNotifier {
  final BackendApi _api = BackendApi.shared;

  bool _ready = false;
  String? _initError;
  bool _backendOnline = false;
  bool _bootstrapping = false;
  bool _authenticated = false;

  int _xp = 0;
  String _email = '';
  String _username = 'Wędkarz#120';
  final String _region = 'Mazowieckie';
  String _trustLevel = 'NEW';
  int _trustDailyCap = 0;
  int _trustRemainingToday = 0;
  int _trustCooldownSecondsRemaining = 0;
  int _trustAgeDays = 0;
  int _unreadNotifications = 0;
  AppStyleMode _styleMode = AppStyleMode.forecastNavy;

  FishingSession? _activeSession;
  final List<FishingSession> _sessions = [];
  final List<CaughtFish> _catches = [];

  final Set<String> _likedPostIds = {};
  final Map<String, SpotRatingValues> _spotRatings = {};
  final Set<String> _spotRewardClaimed = {};
  final List<FeedPost> _userPosts = [];
  final Map<String, int> _dailyBonusSpeciesCount = {};
  final Set<String> _dailyBonusUsedSpecies = {};
  final Set<String> _dailyFreeFishClaims = {};
  final Map<String, String> _activityViewByDay = {};
  final List<String> _favoriteSpots = [];
  int _savedWatersRevision = 0;

  AppState() {
    _bootstrap();
  }

  bool get ready => _ready;
  String? get initError => _initError;
  bool get backendOnline => _backendOnline;
  bool get isAuthenticated => _authenticated;

  int get xp => _xp;
  String get email => _email;
  String get username => _username;
  String get region => _region;
  String get trustLevel => _trustLevel;
  int get trustDailyCap => _trustDailyCap;
  int get trustRemainingToday => _trustRemainingToday;
  int get trustCooldownSecondsRemaining => _trustCooldownSecondsRemaining;
  int get trustAgeDays => _trustAgeDays;
  int get unreadNotifications => _unreadNotifications;
  AppStyleMode get styleMode => _styleMode;

  FishingSession? get activeSession => _activeSession;
  List<FishingSession> get sessions => List.unmodifiable(_sessions);
  List<CaughtFish> get catches => List.unmodifiable(_catches);
  List<FeedPost> get userPosts => List.unmodifiable(_userPosts);
  List<String> get favoriteSpots => List.unmodifiable(_favoriteSpots);
  int get savedWatersRevision => _savedWatersRevision;

  int get level => _levelForXp(_xp);
  String get levelName => _levelNameFor(level);
  int get totalFishCaught =>
      _catches.fold<int>(0, (sum, c) => sum + c.quantity);

  CaughtFish? getBiggestByLength() {
    final withLength = _catches.where((c) => c.lengthCm != null).toList();
    if (withLength.isEmpty) return null;
    withLength.sort((a, b) => (b.lengthCm ?? 0).compareTo(a.lengthCm ?? 0));
    return withLength.first;
  }

  CaughtFish? getHeaviestByWeight() {
    final withWeight = _catches.where((c) => c.weightKg != null).toList();
    if (withWeight.isEmpty) return null;
    withWeight.sort((a, b) => (b.weightKg ?? 0).compareTo(a.weightKg ?? 0));
    return withWeight.first;
  }

  Map<String, FishDexStats> get fishDexStats {
    final map = <String, FishDexStats>{};
    for (final c in _catches) {
      final current = map[c.fish] ?? const FishDexStats();
      map[c.fish] = current.merge(c);
    }
    return map;
  }

  bool isPostLiked(String postId) => _likedPostIds.contains(postId);

  SpotRatingValues? getSpotRating(String spotId) => _spotRatings[spotId];

  bool canRateSpot(String spotId) => !_spotRatings.containsKey(spotId);

  String _todayKey() {
    final now = DateTime.now();
    final d = DateTime(now.year, now.month, now.day);
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final dd = d.day.toString().padLeft(2, '0');
    return '$y-$m-$dd';
  }

  String _dailyFishKey(String spotId) => '${_todayKey()}::$spotId';

  int get todayPublicPosts =>
      _userPosts.where((p) => p.timeLabel == 'Dziś').length;

  int get dailyBonusSpeciesCount =>
      _dailyBonusSpeciesCount[_todayKey()] ?? 0;

  int get dailyBonusSpeciesRemaining =>
      (AppConfig.maxSpeciesCountedPerDay - dailyBonusSpeciesCount)
          .clamp(0, AppConfig.maxSpeciesCountedPerDay);

  bool canClaimDailyFish(String spotId) =>
      !_dailyFreeFishClaims.contains(_dailyFishKey(spotId));

  bool canViewActivity(String spotId) {
    if (!AppConfig.activityLimitEnabled) return true;
    final key = _todayKey();
    final existing = _activityViewByDay[key];
    return existing == null || existing == spotId;
  }

  void markActivityViewed(String spotId) {
    if (!AppConfig.activityLimitEnabled) return;
    final key = _todayKey();
    _activityViewByDay[key] = spotId;
    notifyListeners();
  }

  int get uniqueSpeciesCaught => fishDexStats.length;

  String? get mostCaughtSpecies {
    if (_catches.isEmpty) return null;
    final counts = <String, int>{};
    for (final c in _catches) {
      counts.update(c.fish, (v) => v + c.quantity, ifAbsent: () => c.quantity);
    }
    final top = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return top.isEmpty ? null : top.first.key;
  }

  bool hasClaimedSpotReward(String spotId) =>
      _spotRewardClaimed.contains(spotId);

  Future<void> refreshNotifications() async {
    if (!_api.isConfigured) return;
    try {
      final count = await _api.getUnreadNotificationsCount();
      _unreadNotifications = count;
      notifyListeners();
    } catch (_) {
      // ignore
    }
  }

  void toggleStyleMode() {
    _styleMode = _styleMode == AppStyleMode.homeBlue
        ? AppStyleMode.forecastNavy
        : AppStyleMode.homeBlue;
    notifyListeners();
  }

  void setStyleMode(AppStyleMode mode) {
    if (_styleMode == mode) return;
    _styleMode = mode;
    notifyListeners();
  }

  void _resetUserState() {
    _xp = 0;
    _email = '';
    _username = 'Wędkarz';
    _trustLevel = 'NEW';
    _trustDailyCap = 0;
    _trustRemainingToday = 0;
    _trustCooldownSecondsRemaining = 0;
    _trustAgeDays = 0;
    _unreadNotifications = 0;
    _activeSession = null;
    _sessions.clear();
    _catches.clear();
    _likedPostIds.clear();
    _spotRatings.clear();
    _spotRewardClaimed.clear();
    _userPosts.clear();
    _dailyBonusSpeciesCount.clear();
    _dailyBonusUsedSpecies.clear();
    _dailyFreeFishClaims.clear();
    _activityViewByDay.clear();
    _favoriteSpots.clear();
  }

  Future<void> signIn({
    required String login,
    required String password,
  }) async {
    _ready = false;
    _initError = null;
    notifyListeners();
    try {
      await _api.login(login: login, password: password);
      _authenticated = true;
      await _bootstrap();
    } catch (e) {
      _authenticated = false;
      _ready = true;
      _initError = null;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> signOut() async {
    await _api.logout();
    _authenticated = false;
    _ready = true;
    _initError = null;
    _backendOnline = false;
    _resetUserState();
    notifyListeners();
  }

  Future<bool> rateSpotRemote(
    String spotId,
    SpotRatingValues rating,
  ) async {
    if (!canRateSpot(spotId)) return false;

    if (_api.isConfigured) {
      try {
        await _api.rateSpot(spotId: spotId, rating: rating);
        _spotRatings[spotId] = rating;
        if (_spotRewardClaimed.add(spotId)) {
          _xp += AppConfig.xpSpotRating;
        }
        notifyListeners();
        return true;
      } catch (_) {
        // Fall back to local below.
      }
    }

    return rateSpotLocal(spotId, rating);
  }

  bool rateSpotLocal(String spotId, SpotRatingValues rating) {
    if (!canRateSpot(spotId)) return false;
    _spotRatings[spotId] = rating;
    if (_spotRewardClaimed.add(spotId)) {
      _xp += AppConfig.xpSpotRating;
    }
    notifyListeners();
    return true;
  }

  SpotAutoStats getSpotAutoStats(String spotId) {
    final sessionIds = _sessions
        .where((s) => s.spot.id == spotId)
        .map((s) => s.id)
        .toSet();

    final fishCounts = <String, int>{};
    final baitCounts = <String, int>{};
    for (final c in _catches) {
      if (!sessionIds.contains(c.sessionId)) continue;
      if (!c.countedForStats) continue;
      fishCounts.update(c.fish, (v) => v + 1, ifAbsent: () => 1);
      final baitType = c.baitType;
      if (baitType != null && baitType.trim().isNotEmpty) {
        baitCounts.update(baitType, (v) => v + 1, ifAbsent: () => 1);
      }
    }

    return SpotAutoStats(
      uniqueDaysFished: _uniqueFishingDaysAtSpot(spotId),
      fishCounts: fishCounts,
      baitCounts: baitCounts,
    );
  }

  int _uniqueFishingDaysAtSpot(String spotId) {
    final sessionsWithCatch = _catches.map((c) => c.sessionId).toSet();
    final days = <String>{};
    for (final s in _sessions) {
      if (s.spot.id != spotId) continue;
      if (!sessionsWithCatch.contains(s.id)) continue;
      days.add(_dayKey(s.startedAt));
    }
    return days.length;
  }

  void toggleLikeLocal(FeedPost post) {
    if (_likedPostIds.contains(post.id)) {
      _likedPostIds.remove(post.id);
    } else {
      _likedPostIds.add(post.id);
    }
    notifyListeners();
  }

  Future<bool> startSession({required FishingSpot spot}) async {
    if (_activeSession != null) return false;

    if (_backendOnline) {
      try {
        final sessionJson = await _api.startSession(spotId: spot.id);
        final startedAt = DateTime.parse(sessionJson['startedAt'] as String);
        _activeSession = FishingSession(
          id: sessionJson['id'] as String,
          spot: spot,
          method: 'Mieszane',
          startedAt: startedAt,
          xpAtStart: _xp,
        );
        notifyListeners();
        return true;
      } catch (_) {
        // Fall back to local below.
      }
    }

    _activeSession = FishingSession(
      id: 'session_${DateTime.now().millisecondsSinceEpoch}',
      spot: spot,
      method: 'Mieszane',
      startedAt: DateTime.now(),
      xpAtStart: _xp,
    );
    notifyListeners();
    return true;
  }

  Future<EndSessionResult?> endSession({bool sharePublicly = false}) async {
    final session = _activeSession;
    if (session == null) return null;

    if (_api.isConfigured && !session.id.startsWith('session_')) {
      try {
        final json = await _api.endSession(
          sessionId: session.id,
          sharePublicly: sharePublicly,
        );

        _activeSession = null;
        final ended = session.copyWith(
          endedAt: DateTime.parse(
            (json['session'] as Map<String, dynamic>)['endedAt'] as String,
          ),
          xpAtEnd: _xp,
          shared: sharePublicly || session.shared,
        );
        _sessions.insert(0, ended);

        final xpGained = (json['xpGained'] as num).toInt();
        _xp += xpGained;

        final reward = json['rewardPrompt'] as Map<String, dynamic>?;
        final rewardPrompt = reward == null
            ? null
            : SpotRewardPrompt(
                spotId: reward['spotId'] as String,
                spotName: reward['spotName'] as String,
              );

        notifyListeners();
        return EndSessionResult(
          session: ended,
          catches: _catches
              .where((c) => c.sessionId == ended.id)
              .toList(growable: false),
          xpGained: xpGained,
          rewardPrompt: rewardPrompt,
        );
      } catch (_) {
        // Fall back to local below.
      }
    }

    final spotId = session.spot.id;
    final before = _uniqueFishingDaysAtSpot(spotId);

    _activeSession = null;
    final endedAt = DateTime.now();
    final ended = session.copyWith(
      endedAt: endedAt,
      xpAtEnd: _xp,
      shared: sharePublicly || session.shared,
    );
    _sessions.insert(0, ended);

    if (sharePublicly) _xp += AppConfig.xpShareCatch;

    final after = _uniqueFishingDaysAtSpot(spotId);
    final shouldPrompt =
        before < 3 && after >= 3 && !_spotRewardClaimed.contains(spotId);
    final rewardPrompt = shouldPrompt
        ? SpotRewardPrompt(spotId: spotId, spotName: ended.spot.name)
        : null;

    final catchesInSession = _catches
        .where((c) => c.sessionId == ended.id)
        .toList(growable: false);
    final xpGained = (_xp - ended.xpAtStart).clamp(0, 1 << 30);

    notifyListeners();
    return EndSessionResult(
      session: ended,
      catches: catchesInSession,
      xpGained: xpGained,
      rewardPrompt: rewardPrompt,
    );
  }

  Future<CaughtFish?> addCatch({
    required String method,
    required String fish,
    required String photoUrl,
    String photoSource = 'CAMERA',
    bool sharePublic = false,
    FishingSpot? spot,
    DateTime? capturedAt,
    int? lengthCm,
    double? weightKg,
    String? baitType,
    String? baitColor,
  }) async {
    final normalizedFish = fish.trim();
    if (normalizedFish.isEmpty || photoUrl.trim().isEmpty) return null;
    final localPhotoUrl = photoUrl.trim();

    final beforeStats = fishDexStats[normalizedFish];
    final prevCount = beforeStats?.count ?? 0;
    final prevBestLen = beforeStats?.bestLengthCm;
    final prevBestW = beforeStats?.bestWeightKg;

    final session = _activeSession;
    final useSpot = session?.spot ?? spot;
    if (useSpot == null) return null;
    final isQuick = session == null;
    final isPrivateSpot = useSpot.isPrivate;

    if (_backendOnline && !(session?.id.startsWith('session_') ?? false)) {
      try {
        final storedPhotoUrl = _isRemotePhotoUrl(localPhotoUrl)
            ? localPhotoUrl
            : await _api.uploadCatchPhoto(localPhotoUrl);
        final json = isQuick
            ? await _api.quickCatch(
                spotId: useSpot.id,
                method: _methodToApi(method),
                fish: normalizedFish,
                photoUrl: storedPhotoUrl,
                photoSource: photoSource,
                sharePublic: sharePublic,
                capturedAt: capturedAt,
                lengthCm: lengthCm,
                weightKg: weightKg,
                baitType: baitType?.trim().isEmpty == true
                    ? null
                    : baitType?.trim(),
                baitColor: baitColor?.trim().isEmpty == true
                    ? null
                    : baitColor?.trim(),
              )
            : await _api.addCatch(
                sessionId: session.id,
                method: _methodToApi(method),
                fish: normalizedFish,
                photoUrl: storedPhotoUrl,
                photoSource: photoSource,
                sharePublic: sharePublic,
                capturedAt: capturedAt,
                lengthCm: lengthCm,
                weightKg: weightKg,
                baitType: baitType?.trim().isEmpty == true
                    ? null
                    : baitType?.trim(),
                baitColor: baitColor?.trim().isEmpty == true
                    ? null
                    : baitColor?.trim(),
              );

        final catchJson = isQuick
            ? (json['catch'] as Map).cast<String, dynamic>()
            : json;
        final createdAt = DateTime.parse(catchJson['createdAt'] as String);
        final counted = catchJson['countedForStats'] as bool? ?? false;

        final nextLen = catchJson['lengthCm'] as int?;
        final nextW = (catchJson['weightKg'] as num?)?.toDouble();
        final isNewSpecies = prevCount == 0;
        final isNewRecord =
            (nextLen != null &&
                (prevBestLen == null || nextLen > prevBestLen)) ||
            (nextW != null && (prevBestW == null || nextW > prevBestW));

        final entry = CaughtFish(
          id: catchJson['id'] as String,
          sessionId: isQuick ? (json['sessionId'] as String) : session.id,
          spotId: useSpot.id,
          method: _methodFromApi(catchJson['method'] as String),
          fish: normalizedFish,
          quantity: (catchJson['quantity'] as num?)?.toInt() ?? 1,
          photoUrl: catchJson['photoUrl'] as String?,
          photoSource: (catchJson['photoSource'] as String?) ?? 'CAMERA',
          publishStatus: (catchJson['publishStatus'] as String?) ?? 'PRIVATE',
          publishMessage: catchJson['publishMessage'] as String?,
          lengthCm: nextLen,
          weightKg: nextW,
          isNewSpecies: isNewSpecies,
          isNewRecord: isNewRecord,
          previousBestLengthCm: prevBestLen,
          previousBestWeightKg: prevBestW,
          baitType: catchJson['baitType'] as String?,
          baitColor: catchJson['baitColor'] as String?,
          countedForStats: counted,
          createdAt: createdAt,
        );
        _catches.insert(0, entry);

        final xpGained =
            (isQuick ? (json['xpGained'] as num?) : (json['xpGained'] as num?))
                ?.toInt() ??
            0;
        _xp += xpGained;

        if (isQuick) {
          _sessions.insert(
            0,
            FishingSession(
              id: json['sessionId'] as String,
              spot: useSpot,
              method: 'Mieszane',
              startedAt: createdAt,
              endedAt: createdAt,
              xpAtStart: _xp,
              xpAtEnd: _xp,
            ),
          );
        }

        notifyListeners();
        return entry;
      } catch (_) {
        // Fall back to local below.
      }
    }

    // Local anti-spam rules (no backend).
    final day = _dayKey(DateTime.now());
    final speciesDayKey = '$day::$normalizedFish';
    final firstOfSpeciesToday = !_catches.any(
      (c) => _dayKey(c.createdAt) == day && c.fish == normalizedFish,
    );

    final bonusCount = _dailyBonusSpeciesCount[day] ?? 0;
    final canGetBonus =
        !isPrivateSpot &&
        firstOfSpeciesToday &&
        bonusCount < AppConfig.maxSpeciesCountedPerDay &&
        !_dailyBonusUsedSpecies.contains(speciesDayKey);
    final hasBaitInfo = (baitType?.trim().isNotEmpty ?? false);
    final grantBonus = canGetBonus && hasBaitInfo;

    final createdAt = DateTime.now();
    final sessionId =
        session?.id ?? 'session_${DateTime.now().millisecondsSinceEpoch}';
    if (isQuick) {
      _sessions.insert(
        0,
        FishingSession(
          id: sessionId,
          spot: useSpot,
          method: 'Mieszane',
          startedAt: createdAt,
          endedAt: createdAt,
          xpAtStart: _xp,
          xpAtEnd: _xp,
        ),
      );
    }

    final nextLen = lengthCm;
    final nextW = weightKg;
    final isNewSpecies = prevCount == 0;
    final isNewRecord =
        (nextLen != null && (prevBestLen == null || nextLen > prevBestLen)) ||
        (nextW != null && (prevBestW == null || nextW > prevBestW));

    final entry = CaughtFish(
      id: 'catch_${DateTime.now().millisecondsSinceEpoch}',
      sessionId: sessionId,
      spotId: useSpot.id,
      method: method,
      fish: normalizedFish,
      quantity: 1,
      photoUrl: localPhotoUrl,
      photoSource: photoSource,
      publishStatus: (photoSource == 'CAMERA' &&
              sharePublic &&
              _isRemotePhotoUrl(localPhotoUrl))
          ? 'PUBLISHED'
          : 'PRIVATE',
      publishMessage: (photoSource == 'CAMERA' &&
              sharePublic &&
              _isRemotePhotoUrl(localPhotoUrl))
          ? 'Opublikowano.'
          : 'Dodano do historii.',
      lengthCm: lengthCm,
      weightKg: weightKg,
      isNewSpecies: isNewSpecies,
      isNewRecord: isNewRecord,
      previousBestLengthCm: prevBestLen,
      previousBestWeightKg: prevBestW,
      baitType: baitType?.trim().isEmpty == true ? null : baitType?.trim(),
      baitColor: baitColor?.trim().isEmpty == true ? null : baitColor?.trim(),
      countedForStats: grantBonus,
      createdAt: createdAt,
    );
    _catches.insert(0, entry);

    _xp += AppConfig.xpCatchWithPhoto;
    if (isNewSpecies) _xp += AppConfig.xpFishDexNew;
    if (grantBonus) {
      _xp += AppConfig.xpCatchBonusWithBait;
      _dailyBonusUsedSpecies.add(speciesDayKey);
      _dailyBonusSpeciesCount[day] = bonusCount + 1;
    }
    if (photoSource == 'CAMERA' &&
        sharePublic &&
        _isRemotePhotoUrl(localPhotoUrl)) {
      _xp += AppConfig.xpShareCatch;
    }

    notifyListeners();
    return entry;
  }

  Future<CaughtFish?> addQuickCountCatch({
    required String fish,
    required int quantity,
    String method = 'Spinning',
  }) async {
    final session = _activeSession;
    if (session == null) return null;
    final normalizedFish = fish.trim();
    if (normalizedFish.isEmpty) return null;
    final qty = quantity.clamp(1, 30);

    final beforeStats = fishDexStats[normalizedFish];
    final prevCount = beforeStats?.count ?? 0;
    final prevBestLen = beforeStats?.bestLengthCm;
    final prevBestW = beforeStats?.bestWeightKg;

    if (!_backendOnline || session.id.startsWith('session_')) {
      return null;
    }

    final json = await _api.addQuickCatch(
      sessionId: session.id,
      method: _methodToApi(method),
      fish: normalizedFish,
      quantity: qty,
    );
    final createdAt = DateTime.parse(json['createdAt'] as String);
    final xpGained = (json['xpGained'] as num?)?.toInt() ?? 0;

    final entry = CaughtFish(
      id: json['id'] as String,
      sessionId: session.id,
      spotId: session.spot.id,
      method: _methodFromApi(json['method'] as String),
      fish: normalizedFish,
      quantity: (json['quantity'] as num?)?.toInt() ?? qty,
      photoUrl: json['photoUrl'] as String?,
      photoSource: (json['photoSource'] as String?) ?? 'GALLERY',
      publishStatus: (json['publishStatus'] as String?) ?? 'PRIVATE',
      publishMessage: json['publishMessage'] as String?,
      lengthCm: json['lengthCm'] as int?,
      weightKg: (json['weightKg'] as num?)?.toDouble(),
      isNewSpecies: prevCount == 0,
      isNewRecord: false,
      previousBestLengthCm: prevBestLen,
      previousBestWeightKg: prevBestW,
      baitType: json['baitType'] as String?,
      baitColor: json['baitColor'] as String?,
      countedForStats: json['countedForStats'] as bool? ?? false,
      createdAt: createdAt,
    );
    _catches.insert(0, entry);
    if (xpGained > 0) _xp += xpGained;
    notifyListeners();
    return entry;
  }

  Future<CaughtFish?> addDailyFreeFish({
    required FishingSpot spot,
    required String fish,
  }) async {
    final key = _dailyFishKey(spot.id);
    if (_dailyFreeFishClaims.contains(key)) return null;

    final normalizedFish = fish.trim();
    if (normalizedFish.isEmpty) return null;

    final session = _ensureDailySession(spot);

    final beforeStats = fishDexStats[normalizedFish];
    final prevCount = beforeStats?.count ?? 0;
    final prevBestLen = beforeStats?.bestLengthCm;
    final prevBestW = beforeStats?.bestWeightKg;

    final entry = CaughtFish(
      id: 'daily_${DateTime.now().millisecondsSinceEpoch}',
      sessionId: session.id,
      spotId: spot.id,
      method: 'Mieszane',
      fish: normalizedFish,
      quantity: 1,
      photoUrl: null,
      photoSource: 'GALLERY',
      publishStatus: 'PRIVATE',
      publishMessage: 'Ryba dnia (darmowe dodanie).',
      isNewSpecies: prevCount == 0,
      isNewRecord: false,
      previousBestLengthCm: prevBestLen,
      previousBestWeightKg: prevBestW,
      countedForStats: true,
      createdAt: DateTime.now(),
    );

    _catches.insert(0, entry);
    _dailyFreeFishClaims.add(key);
    notifyListeners();
    return entry;
  }

  Future<bool> addPostFromCatch(CaughtFish c) async {
    final url = c.photoUrl;
    if (url == null || url.trim().isEmpty) return false;
    if (c.photoSource != 'CAMERA') return false;

    final postedToday = _userPosts.where((p) => p.timeLabel == 'Dziś').length;
    if (postedToday >= AppConfig.feedMaxPostsPerDay) return false;

    if (_backendOnline && !c.id.startsWith('catch_')) {
      try {
        final created = await _api.createPostFromCatch(catchId: c.id);
        final postId = created['id'] as String?;
        final xpGained = (created['xpGained'] as num?)?.toInt() ?? 0;

        final FishingSession? session = () {
          for (final s in _sessions) {
            if (s.id == c.sessionId) return s;
          }
          if (_activeSession?.id == c.sessionId) return _activeSession;
          return null;
        }();
        final spot = session?.spot;

        if (postId != null && spot != null) {
          _userPosts.insert(
            0,
            FeedPost(
              id: postId,
              user: username,
              fish: c.fish,
              region: region,
              spotId: spot.id,
              spotName: spot.name,
              likes: 0,
              imageUrl: url,
              timeLabel: 'Dziś',
              lat: spot.lat,
              lng: spot.lng,
            ),
          );
        }
        _xp += xpGained;
        notifyListeners();
        return true;
      } catch (_) {
        // Fall back to local below.
      }
    }

    final post = FeedPost(
      id: 'user_post_${DateTime.now().millisecondsSinceEpoch}',
      user: username,
      fish: c.fish,
      region: region,
      spotId: c.spotId,
      spotName: 'Miejscówka',
      likes: 0,
      imageUrl: url,
      timeLabel: 'Dziś',
      lat: 52.2297,
      lng: 21.0122,
    );
    _userPosts.insert(0, post);
    _xp += AppConfig.xpShareCatch;
    notifyListeners();
    return true;
  }

  int spotTimesFished(String spotId) {
    final sessionsWithCatch = _catches.map((c) => c.sessionId).toSet();
    return _sessions
        .where((s) => s.spot.id == spotId && sessionsWithCatch.contains(s.id))
        .length;
  }

  int spotFishCaught(String spotId) {
    final sessionIds = _sessions
        .where((s) => s.spot.id == spotId)
        .map((s) => s.id)
        .toSet();
    return _catches
        .where((c) => sessionIds.contains(c.sessionId))
        .fold<int>(0, (sum, c) => sum + c.quantity);
  }

  bool addFavoriteSpot(String spotId) {
    if (_favoriteSpots.contains(spotId)) return true;
    if (_favoriteSpots.length >= 2) return false;
    _favoriteSpots.add(spotId);
    notifyListeners();
    return true;
  }

  void removeFavoriteSpot(String spotId) {
    _favoriteSpots.remove(spotId);
    notifyListeners();
  }

  void markSavedWatersChanged() {
    _savedWatersRevision++;
    notifyListeners();
  }

  FishingSession _ensureDailySession(FishingSpot spot) {
    final today = _todayKey();
    for (final s in _sessions) {
      if (s.spot.id != spot.id) continue;
      if (_dayKey(s.startedAt) == today) return s;
    }

    final now = DateTime.now();
    final session = FishingSession(
      id: 'daily_${spot.id}_$today',
      spot: spot,
      method: 'Mieszane',
      startedAt: now,
      endedAt: now,
      xpAtStart: _xp,
      xpAtEnd: _xp,
      shared: false,
    );
    _sessions.insert(0, session);
    return session;
  }

  Future<void> _bootstrap() async {
    if (_bootstrapping) return;
    _bootstrapping = true;
    if (!_api.isConfigured) {
      _ready = true;
      notifyListeners();
      _bootstrapping = false;
      return;
    }

    try {
      _backendOnline = await _api.ping();
      if (!_backendOnline) {
        _ready = true;
        _initError = 'Backend nieosiągalny: ${_api.baseUrl}';
        notifyListeners();
        _bootstrapping = false;
        return;
      }

      if (!_api.isAuthed) {
        _authenticated = false;
        _ready = true;
        _initError = null;
        _resetUserState();
        notifyListeners();
        _bootstrapping = false;
        return;
      }

      _authenticated = true;
      await _api.processPendingPublications();

      final me = await _api.getMe();
      _xp = (me['xp'] as num?)?.toInt() ?? 0;
      _email = (me['email'] as String?) ?? _email;
      _username = (me['username'] as String?) ?? _username;
      final trust = (me['trust'] as Map?)?.cast<String, dynamic>();
      if (trust != null) {
        _trustLevel = (trust['level'] as String?) ?? _trustLevel;
        _trustDailyCap = (trust['dailyCap'] as num?)?.toInt() ?? _trustDailyCap;
        _trustRemainingToday =
            (trust['remainingToday'] as num?)?.toInt() ?? _trustRemainingToday;
        _trustCooldownSecondsRemaining =
            (trust['cooldownSecondsRemaining'] as num?)?.toInt() ??
            _trustCooldownSecondsRemaining;
        _trustAgeDays = (trust['ageDays'] as num?)?.toInt() ?? _trustAgeDays;
      }

      try {
        _unreadNotifications = await _api.getUnreadNotificationsCount();
      } catch (_) {
        _unreadNotifications = 0;
      }

      _sessions.clear();
      _catches.clear();
      _activeSession = null;

      final resp = await _api.listSessions(
        includeActive: true,
        includeCatches: true,
      );
      for (final s in resp.items) {
        final spotJson = (s['spot'] as Map).cast<String, dynamic>();
        final spot = FishingSpot(
          id: spotJson['id'] as String,
          name: spotJson['name'] as String,
          lat: (spotJson['lat'] as num).toDouble(),
          lng: (spotJson['lng'] as num).toDouble(),
        );

        final methodRaw = s['method'] as String?;
        final sessionMethod = methodRaw == null
            ? 'Mieszane'
            : _methodFromApi(methodRaw);
        final startedAt = DateTime.parse(s['startedAt'] as String);
        final endedAtRaw = s['endedAt'];
        final endedAt = endedAtRaw == null
            ? null
            : DateTime.parse(endedAtRaw as String);

        final sessionEntry = FishingSession(
          id: s['id'] as String,
          spot: spot,
          method: sessionMethod,
          startedAt: startedAt,
          endedAt: endedAt,
          shared: s['shared'] as bool? ?? false,
          xpAtStart: _xp,
          xpAtEnd: null,
        );

        final catches =
            (s['catches'] as List<dynamic>?)?.cast<Map<String, dynamic>>() ??
            const [];
        for (final c in catches) {
          final catchMethod = _methodFromApi(c['method'] as String);
          _catches.add(
            CaughtFish(
              id: c['id'] as String,
              sessionId: sessionEntry.id,
              spotId: spot.id,
              method: catchMethod,
              fish: c['fish'] as String,
              quantity: (c['quantity'] as num?)?.toInt() ?? 1,
              photoUrl: c['photoUrl'] as String?,
              photoSource: (c['photoSource'] as String?) ?? 'CAMERA',
              publishStatus: (c['publishStatus'] as String?) ?? 'PRIVATE',
              publishMessage: c['publishMessage'] as String?,
              lengthCm: c['lengthCm'] as int?,
              weightKg: (c['weightKg'] as num?)?.toDouble(),
              baitType: c['baitType'] as String?,
              baitColor: c['baitColor'] as String?,
              countedForStats: c['countedForStats'] as bool? ?? false,
              createdAt: DateTime.parse(c['createdAt'] as String),
            ),
          );
        }

        if (endedAt == null) {
          _activeSession = FishingSession(
            id: sessionEntry.id,
            spot: spot,
            method: sessionMethod,
            startedAt: startedAt,
            shared: s['shared'] as bool? ?? false,
            xpAtStart: _xp,
          );
        } else {
          _sessions.add(sessionEntry);
        }
      }

      _catches.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      _sessions.sort((a, b) => b.startedAt.compareTo(a.startedAt));

      _ready = true;
      _backendOnline = true;
      _initError = null;
      notifyListeners();
    } catch (e) {
      _authenticated = false;
      _ready = true;
      _backendOnline = false;
      _initError = e.toString();
      notifyListeners();
    } finally {
      _bootstrapping = false;
    }
  }
}

class AppStateScope extends InheritedNotifier<AppState> {
  const AppStateScope({
    super.key,
    required AppState state,
    required super.child,
  }) : super(notifier: state);

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppStateScope>();
    assert(scope != null, 'AppStateScope not found in widget tree.');
    return scope!.notifier!;
  }
}

class FishingSession {
  final String id;
  final FishingSpot spot;
  final String method;
  final DateTime startedAt;
  final DateTime? endedAt;
  final bool shared;
  final int xpAtStart;
  final int? xpAtEnd;

  const FishingSession({
    required this.id,
    required this.spot,
    required this.method,
    required this.startedAt,
    this.shared = false,
    required this.xpAtStart,
    this.endedAt,
    this.xpAtEnd,
  });

  FishingSession copyWith({DateTime? endedAt, int? xpAtEnd, bool? shared}) {
    return FishingSession(
      id: id,
      spot: spot,
      method: method,
      startedAt: startedAt,
      endedAt: endedAt ?? this.endedAt,
      shared: shared ?? this.shared,
      xpAtStart: xpAtStart,
      xpAtEnd: xpAtEnd ?? this.xpAtEnd,
    );
  }
}

class CaughtFish {
  final String id;
  final String sessionId;
  final String spotId;
  final String method;
  final String fish;
  final int quantity;
  final String? photoUrl;
  final String photoSource;
  final String publishStatus;
  final String? publishMessage;
  final int? lengthCm;
  final double? weightKg;
  final bool isNewSpecies;
  final bool isNewRecord;
  final int? previousBestLengthCm;
  final double? previousBestWeightKg;
  final String? baitType;
  final String? baitColor;
  final bool countedForStats;
  final DateTime createdAt;

  const CaughtFish({
    required this.id,
    required this.sessionId,
    required this.spotId,
    required this.method,
    required this.fish,
    required this.createdAt,
    this.quantity = 1,
    this.photoUrl,
    this.photoSource = 'CAMERA',
    this.publishStatus = 'PRIVATE',
    this.publishMessage,
    this.lengthCm,
    this.weightKg,
    this.isNewSpecies = false,
    this.isNewRecord = false,
    this.previousBestLengthCm,
    this.previousBestWeightKg,
    this.baitType,
    this.baitColor,
    required this.countedForStats,
  });
}

class FishDexStats {
  final int count;
  final int? bestLengthCm;
  final double? bestWeightKg;

  const FishDexStats({this.count = 0, this.bestLengthCm, this.bestWeightKg});

  FishDexStats merge(CaughtFish catchEntry) {
    final nextCount = count + catchEntry.quantity;
    final nextBestLengthCm = () {
      if (catchEntry.lengthCm == null) return bestLengthCm;
      if (bestLengthCm == null) return catchEntry.lengthCm;
      return catchEntry.lengthCm! > bestLengthCm!
          ? catchEntry.lengthCm
          : bestLengthCm;
    }();
    final nextBestWeightKg = () {
      if (catchEntry.weightKg == null) return bestWeightKg;
      if (bestWeightKg == null) return catchEntry.weightKg;
      return catchEntry.weightKg! > bestWeightKg!
          ? catchEntry.weightKg
          : bestWeightKg;
    }();

    return FishDexStats(
      count: nextCount,
      bestLengthCm: nextBestLengthCm,
      bestWeightKg: nextBestWeightKg,
    );
  }
}

class SpotAutoStats {
  final int uniqueDaysFished;
  final Map<String, int> fishCounts;
  final Map<String, int> baitCounts;

  const SpotAutoStats({
    required this.uniqueDaysFished,
    required this.fishCounts,
    required this.baitCounts,
  });
}

class SpotRewardPrompt {
  final String spotId;
  final String spotName;

  const SpotRewardPrompt({required this.spotId, required this.spotName});
}

class EndSessionResult {
  final FishingSession session;
  final List<CaughtFish> catches;
  final int xpGained;
  final SpotRewardPrompt? rewardPrompt;

  const EndSessionResult({
    required this.session,
    required this.catches,
    required this.xpGained,
    required this.rewardPrompt,
  });
}

String _dayKey(DateTime dt) {
  final d = DateTime(dt.year, dt.month, dt.day);
  return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

bool _isRemotePhotoUrl(String value) {
  final normalized = value.trim().toLowerCase();
  return normalized.startsWith('http://') || normalized.startsWith('https://');
}

int _levelForXp(int xp) => AppConfig.levelForXp(xp);

String _levelNameFor(int level) {
  final idx = (level - 1).clamp(0, AppConfig.levels.length - 1);
  return AppConfig.levels[idx].name;
}

String _methodToApi(String label) {
  if (label == 'Spinning') return 'SPINNING';
  if (label == 'Spławik') return 'FLOAT';
  if (label == 'Grunt') return 'BOTTOM';
  return 'SPINNING';
}

String _methodFromApi(String apiValue) {
  if (apiValue == 'SPINNING') return 'Spinning';
  if (apiValue == 'FLOAT') return 'Spławik';
  if (apiValue == 'BOTTOM') return 'Grunt';
  return 'Spinning';
}
