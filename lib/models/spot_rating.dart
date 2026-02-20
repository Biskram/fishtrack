class SpotRatingValues {
  final int cleanliness;
  final int bites;
  final int fishCondition;
  final int access;
  final int quiet;
  final int fishingSpots;

  const SpotRatingValues({
    required this.cleanliness,
    required this.bites,
    required this.fishCondition,
    required this.access,
    required this.quiet,
    required this.fishingSpots,
  });

  factory SpotRatingValues.defaults() {
    return const SpotRatingValues(
      cleanliness: 3,
      bites: 3,
      fishCondition: 3,
      access: 3,
      quiet: 3,
      fishingSpots: 3,
    );
  }

  factory SpotRatingValues.fromJson(Map<String, dynamic> json) {
    int read(String key) => (json[key] as num?)?.round().clamp(1, 5) ?? 3;
    return SpotRatingValues(
      cleanliness: read('cleanliness'),
      bites: read('bites'),
      fishCondition: read('fishCondition'),
      access: read('access'),
      quiet: read('quiet'),
      fishingSpots: read('fishingSpots'),
    );
  }

  Map<String, int> toJson() {
    return {
      'cleanliness': cleanliness,
      'bites': bites,
      'fishCondition': fishCondition,
      'access': access,
      'quiet': quiet,
      'fishingSpots': fishingSpots,
    };
  }

  double get average =>
      (cleanliness + bites + fishCondition + access + quiet + fishingSpots) / 6.0;
}

class SpotRatingAverages {
  final double? cleanliness;
  final double? bites;
  final double? fishCondition;
  final double? access;
  final double? quiet;
  final double? fishingSpots;

  const SpotRatingAverages({
    this.cleanliness,
    this.bites,
    this.fishCondition,
    this.access,
    this.quiet,
    this.fishingSpots,
  });

  factory SpotRatingAverages.fromJson(Map<String, dynamic> json) {
    double? read(String key) {
      final val = json[key];
      if (val == null) return null;
      return (val as num).toDouble();
    }

    return SpotRatingAverages(
      cleanliness: read('cleanliness'),
      bites: read('bites'),
      fishCondition: read('fishCondition'),
      access: read('access'),
      quiet: read('quiet'),
      fishingSpots: read('fishingSpots'),
    );
  }

  double? get overall {
    final values = [
      cleanliness,
      bites,
      fishCondition,
      access,
      quiet,
      fishingSpots,
    ].whereType<double>().toList(growable: false);
    if (values.isEmpty) return null;
    final sum = values.fold<double>(0, (a, b) => a + b);
    return sum / values.length;
  }
}

class SpotRatingReview {
  final String id;
  final String spotId;
  final String username;
  final DateTime createdAt;
  final SpotRatingValues values;
  final int helpful;
  final int notHelpful;
  final bool? myVote;
  final List<SpotReviewComment> comments;

  const SpotRatingReview({
    required this.id,
    required this.spotId,
    required this.username,
    required this.createdAt,
    required this.values,
    required this.helpful,
    required this.notHelpful,
    this.myVote,
    this.comments = const [],
  });

  factory SpotRatingReview.fromJson(Map<String, dynamic> json) {
    return SpotRatingReview(
      id: json['id'] as String,
      spotId: json['spotId'] as String? ?? '',
      username: (json['username'] as String?) ?? 'Wędkarz',
      createdAt: DateTime.parse(json['createdAt'] as String),
      values: SpotRatingValues.fromJson(
        (json['values'] as Map<String, dynamic>? ?? const {}),
      ),
      helpful: (json['helpful'] as num?)?.toInt() ?? 0,
      notHelpful: (json['notHelpful'] as num?)?.toInt() ?? 0,
      myVote: json['myVote'] as bool?,
      comments: ((json['comments'] as List<dynamic>? ?? const [])
          .cast<Map>()
          .map((m) => SpotReviewComment.fromJson(m.cast<String, dynamic>()))
          .toList(growable: false)),
    );
  }
}

class SpotReviewComment {
  final String id;
  final String username;
  final String text;
  final DateTime createdAt;

  const SpotReviewComment({
    required this.id,
    required this.username,
    required this.text,
    required this.createdAt,
  });

  factory SpotReviewComment.fromJson(Map<String, dynamic> json) {
    return SpotReviewComment(
      id: json['id'] as String,
      username: (json['username'] as String?) ?? 'Wędkarz',
      text: (json['text'] as String?) ?? '',
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
