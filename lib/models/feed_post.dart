class FeedPost {
  final String id;
  final String user;
  final String fish;
  final String region;
  final String spotId;
  final String? hydroFeatureId;
  final String spotName;
  final int likes;
  final String imageUrl;
  final String timeLabel;
  final double lat;
  final double lng;
  final int? lengthCm;
  final double? weightKg;
  final String? baitType;
  final String? baitColor;
  final String? method;
  final bool likedByMe;

  const FeedPost({
    required this.id,
    required this.user,
    required this.fish,
    required this.region,
    required this.spotId,
    this.hydroFeatureId,
    required this.spotName,
    required this.likes,
    required this.imageUrl,
    required this.timeLabel,
    required this.lat,
    required this.lng,
    this.lengthCm,
    this.weightKg,
    this.baitType,
    this.baitColor,
    this.method,
    this.likedByMe = false,
  });
}
