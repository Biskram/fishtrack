import 'feed_post.dart';

class FishingSpotDetails {
  final String spotId;
  final List<String> fishCommon;
  final List<String> baitsCommon;
  final double rating;
  final int reportsCount;
  final List<FeedPost> recentPosts2Days;

  const FishingSpotDetails({
    required this.spotId,
    required this.fishCommon,
    required this.baitsCommon,
    required this.rating,
    required this.reportsCount,
    required this.recentPosts2Days,
  });
}
