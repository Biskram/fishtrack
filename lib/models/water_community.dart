import 'spot_rating.dart';

class WaterCommunityItem {
  final String id;
  final String fish;
  final String photoUrl;
  final DateTime createdAt;
  final String username;
  final String spotName;
  final double lat;
  final double lng;
  final String? baitType;
  final String? baitColor;

  const WaterCommunityItem({
    required this.id,
    required this.fish,
    required this.photoUrl,
    required this.createdAt,
    required this.username,
    required this.spotName,
    required this.lat,
    required this.lng,
    this.baitType,
    this.baitColor,
  });

  factory WaterCommunityItem.fromJson(Map<String, dynamic> json) {
    return WaterCommunityItem(
      id: json['id'] as String,
      fish: json['fish'] as String,
      photoUrl: json['photoUrl'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      username: json['username'] as String,
      spotName: json['spotName'] as String,
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      baitType: json['baitType'] as String?,
      baitColor: json['baitColor'] as String?,
    );
  }
}

class WaterCommunityFishStat {
  final String? topBait;
  final String? topColor;
  final int samples;
  final List<WaterCommunityTopBait> topBaits;

  const WaterCommunityFishStat({
    required this.topBait,
    required this.topColor,
    required this.samples,
    this.topBaits = const [],
  });

  factory WaterCommunityFishStat.fromJson(Map<String, dynamic> json) {
    return WaterCommunityFishStat(
      topBait: json['topBait'] as String?,
      topColor: json['topColor'] as String?,
      samples: (json['samples'] as num?)?.toInt() ?? 0,
      topBaits: ((json['topBaits'] as List<dynamic>? ?? const [])
          .cast<Map>()
          .map((m) => WaterCommunityTopBait.fromJson(m.cast<String, dynamic>()))
          .toList(growable: false)),
    );
  }
}

class WaterCommunityTopBait {
  final String bait;
  final String? color;
  final int votes;

  const WaterCommunityTopBait({
    required this.bait,
    required this.color,
    required this.votes,
  });

  factory WaterCommunityTopBait.fromJson(Map<String, dynamic> json) {
    return WaterCommunityTopBait(
      bait: (json['bait'] as String?) ?? '',
      color: json['color'] as String?,
      votes: (json['votes'] as num?)?.toInt() ?? 0,
    );
  }
}

class SpotTip {
  final String id;
  final String spotId;
  final String username;
  final String text;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int helpful;
  final int notHelpful;
  final bool? myVote;

  const SpotTip({
    required this.id,
    required this.spotId,
    required this.username,
    required this.text,
    required this.createdAt,
    required this.updatedAt,
    required this.helpful,
    required this.notHelpful,
    this.myVote,
  });

  factory SpotTip.fromJson(Map<String, dynamic> json) {
    return SpotTip(
      id: json['id'] as String,
      spotId: (json['spotId'] as String?) ?? '',
      username: (json['username'] as String?) ?? 'Wędkarz',
      text: (json['text'] as String?) ?? '',
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(
        (json['updatedAt'] as String?) ?? (json['createdAt'] as String),
      ),
      helpful: (json['helpful'] as num?)?.toInt() ?? 0,
      notHelpful: (json['notHelpful'] as num?)?.toInt() ?? 0,
      myVote: json['myVote'] as bool?,
    );
  }
}

class WaterCommunitySnapshot {
  final String nameKey;
  final String? spotId;
  final int days;
  final int anglers48h;
  final int fish7d;
  final List<WaterCommunityItem> items;
  final Map<String, WaterCommunityFishStat> fishStats;
  final SpotRatingAverages? ratingAvg;
  final int ratingCount;
  final SpotRatingValues? myRating;
  final List<SpotRatingReview> reviews;
  final List<SpotTip> tips;

  const WaterCommunitySnapshot({
    required this.nameKey,
    required this.spotId,
    required this.days,
    required this.anglers48h,
    required this.fish7d,
    required this.items,
    required this.fishStats,
    required this.ratingAvg,
    required this.ratingCount,
    required this.myRating,
    required this.reviews,
    required this.tips,
  });

  factory WaterCommunitySnapshot.fromJson(Map<String, dynamic> json) {
    final itemsJson = (json['items'] as List<dynamic>? ?? const []).cast<Map>();
    final statsJson =
        (json['fishStats'] as Map<String, dynamic>? ?? const {})
            .cast<String, dynamic>();
    final ratingJson = (json['rating'] as Map<String, dynamic>? ?? const {});
    final avgJson =
        (ratingJson['avg'] as Map<String, dynamic>? ?? const {}).cast<String, dynamic>();
    final myRatingJson =
        (ratingJson['myRating'] as Map<String, dynamic>? ?? const {}).cast<String, dynamic>();
    final reviewsJson =
        (json['reviews'] as List<dynamic>? ?? const []).cast<Map>();
    final tipsJson = (json['tips'] as List<dynamic>? ?? const []).cast<Map>();

    final myRating = myRatingJson.isEmpty
        ? null
        : SpotRatingValues.fromJson(myRatingJson);

    return WaterCommunitySnapshot(
      nameKey: json['nameKey'] as String? ?? '',
      spotId: json['spotId'] as String?,
      days: (json['days'] as num?)?.toInt() ?? 7,
      anglers48h: (json['anglers48h'] as num?)?.toInt() ?? 0,
      fish7d: (json['fish7d'] as num?)?.toInt() ?? 0,
      items: itemsJson
          .map((m) => WaterCommunityItem.fromJson(m.cast<String, dynamic>()))
          .toList(growable: false),
      fishStats: statsJson.map(
        (k, v) => MapEntry(
          k,
          WaterCommunityFishStat.fromJson((v as Map).cast<String, dynamic>()),
        ),
      ),
      ratingAvg: avgJson.isEmpty ? null : SpotRatingAverages.fromJson(avgJson),
      ratingCount: (ratingJson['count'] as num?)?.toInt() ?? 0,
      myRating: myRating,
      reviews: reviewsJson
          .map((m) => SpotRatingReview.fromJson(m.cast<String, dynamic>()))
          .toList(growable: false),
      tips: tipsJson
          .map((m) => SpotTip.fromJson(m.cast<String, dynamic>()))
          .toList(growable: false),
    );
  }
}
