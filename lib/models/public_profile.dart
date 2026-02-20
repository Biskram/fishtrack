class PublicUserSummary {
  final String id;
  final String username;
  final int xp;
  final int totalFish;
  final int totalSpecies;
  final int posts;
  final bool isFollowing;
  final List<PublicTopPost> topPosts;

  const PublicUserSummary({
    required this.id,
    required this.username,
    required this.xp,
    required this.totalFish,
    required this.totalSpecies,
    required this.posts,
    required this.isFollowing,
    required this.topPosts,
  });

  factory PublicUserSummary.fromJson(Map<String, dynamic> json) {
    final top = (json['topPosts'] as List<dynamic>? ?? const [])
        .map((e) => PublicTopPost.fromJson((e as Map).cast<String, dynamic>()))
        .toList(growable: false);
    return PublicUserSummary(
      id: json['id'] as String,
      username: json['username'] as String? ?? 'Wędkarz',
      xp: (json['xp'] as num?)?.toInt() ?? 0,
      totalFish: (json['totalFish'] as num?)?.toInt() ?? 0,
      totalSpecies: (json['totalSpecies'] as num?)?.toInt() ?? 0,
      posts: (json['posts'] as num?)?.toInt() ?? 0,
      isFollowing: (json['isFollowing'] as bool?) ?? false,
      topPosts: top,
    );
  }
}

class PublicTopPost {
  final String id;
  final String fish;
  final String photoUrl;
  final int likes;
  final String spotName;

  const PublicTopPost({
    required this.id,
    required this.fish,
    required this.photoUrl,
    required this.likes,
    required this.spotName,
  });

  factory PublicTopPost.fromJson(Map<String, dynamic> json) {
    return PublicTopPost(
      id: json['id'] as String,
      fish: json['fish'] as String? ?? '',
      photoUrl: json['photoUrl'] as String? ?? '',
      likes: (json['likes'] as num?)?.toInt() ?? 0,
      spotName: json['spotName'] as String? ?? '',
    );
  }
}

class PublicFishStat {
  final String fish;
  final int count;

  const PublicFishStat({required this.fish, required this.count});

  factory PublicFishStat.fromJson(Map<String, dynamic> json) {
    return PublicFishStat(
      fish: json['fish'] as String? ?? '',
      count: (json['count'] as num?)?.toInt() ?? 0,
    );
  }
}

class PublicUserProfile {
  final String id;
  final String username;
  final int xp;
  final int totalFish;
  final int totalSpecies;
  final int posts;
  final int sessions;
  final String? biggestLabel;
  final String? heaviestLabel;
  final List<PublicFishStat> topFish;
  final List<PublicFavoriteSpot> favoriteSpots;
  final List<PublicFishDexGroup> publicFishDex;
  final PublicRecord? publicRecord;

  const PublicUserProfile({
    required this.id,
    required this.username,
    required this.xp,
    required this.totalFish,
    required this.totalSpecies,
    required this.posts,
    required this.sessions,
    required this.biggestLabel,
    required this.heaviestLabel,
    required this.topFish,
    required this.favoriteSpots,
    required this.publicFishDex,
    required this.publicRecord,
  });

  factory PublicUserProfile.fromJson(Map<String, dynamic> json) {
    final stats = (json['stats'] as Map<String, dynamic>?) ?? const {};
    final top = (json['topFish'] as List<dynamic>? ?? const [])
        .map((e) => PublicFishStat.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    final fav = (json['favoriteSpots'] as List<dynamic>? ?? const [])
        .map((e) => PublicFavoriteSpot.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    final dex = (json['publicFishDex'] as List<dynamic>? ?? const [])
        .map((e) => PublicFishDexGroup.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    final recJson = json['publicRecord'];
    return PublicUserProfile(
      id: json['id'] as String,
      username: json['username'] as String? ?? 'Wędkarz',
      xp: (json['xp'] as num?)?.toInt() ?? 0,
      totalFish: (stats['totalFish'] as num?)?.toInt() ?? 0,
      totalSpecies: (stats['totalSpecies'] as num?)?.toInt() ?? 0,
      posts: (stats['posts'] as num?)?.toInt() ?? 0,
      sessions: (stats['sessions'] as num?)?.toInt() ?? 0,
      biggestLabel: json['biggestLabel'] as String?,
      heaviestLabel: json['heaviestLabel'] as String?,
      topFish: top,
      favoriteSpots: fav,
      publicFishDex: dex,
      publicRecord: recJson is Map<String, dynamic>
          ? PublicRecord.fromJson(recJson)
          : null,
    );
  }
}

class PublicFavoriteSpot {
  final String id;
  final String name;
  final int sessions;

  const PublicFavoriteSpot({
    required this.id,
    required this.name,
    required this.sessions,
  });

  factory PublicFavoriteSpot.fromJson(Map<String, dynamic> json) {
    return PublicFavoriteSpot(
      id: json['id'] as String,
      name: json['name'] as String? ?? 'Miejscówka',
      sessions: (json['sessions'] as num?)?.toInt() ?? 0,
    );
  }
}

class PublicFishDexGroup {
  final String fish;
  final int count;
  final int? bestLengthCm;
  final double? bestWeightKg;
  final String heroPhotoUrl;
  final List<PublicFishPhoto> photos;

  const PublicFishDexGroup({
    required this.fish,
    required this.count,
    required this.bestLengthCm,
    required this.bestWeightKg,
    required this.heroPhotoUrl,
    required this.photos,
  });

  factory PublicFishDexGroup.fromJson(Map<String, dynamic> json) {
    final list = (json['photos'] as List<dynamic>? ?? const [])
        .map((e) => PublicFishPhoto.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    return PublicFishDexGroup(
      fish: json['fish'] as String? ?? '',
      count: (json['count'] as num?)?.toInt() ?? 0,
      bestLengthCm: (json['bestLengthCm'] as num?)?.toInt(),
      bestWeightKg: (json['bestWeightKg'] as num?)?.toDouble(),
      heroPhotoUrl: json['heroPhotoUrl'] as String? ?? '',
      photos: list,
    );
  }
}

class PublicFishPhoto {
  final String id;
  final String photoUrl;
  final String spotName;
  final DateTime createdAt;
  final int? lengthCm;
  final double? weightKg;

  const PublicFishPhoto({
    required this.id,
    required this.photoUrl,
    required this.spotName,
    required this.createdAt,
    required this.lengthCm,
    required this.weightKg,
  });

  factory PublicFishPhoto.fromJson(Map<String, dynamic> json) {
    return PublicFishPhoto(
      id: json['id'] as String,
      photoUrl: json['photoUrl'] as String? ?? '',
      spotName: json['spotName'] as String? ?? '',
      createdAt: DateTime.parse(json['createdAt'] as String),
      lengthCm: (json['lengthCm'] as num?)?.toInt(),
      weightKg: (json['weightKg'] as num?)?.toDouble(),
    );
  }
}

class PublicRecord {
  final String fish;
  final int? lengthCm;
  final double? weightKg;
  final String? photoUrl;

  const PublicRecord({
    required this.fish,
    required this.lengthCm,
    required this.weightKg,
    required this.photoUrl,
  });

  factory PublicRecord.fromJson(Map<String, dynamic> json) {
    return PublicRecord(
      fish: json['fish'] as String? ?? '',
      lengthCm: (json['lengthCm'] as num?)?.toInt(),
      weightKg: (json['weightKg'] as num?)?.toDouble(),
      photoUrl: json['photoUrl'] as String?,
    );
  }
}
