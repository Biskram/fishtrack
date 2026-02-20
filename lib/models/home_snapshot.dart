import 'daily_stats.dart';
import 'feed_post.dart';
import 'recent_catch_photo.dart';
import 'weather_data.dart';
import 'bite_forecast_day.dart';

class HomeSnapshot {
  final WeatherData weather;
  final DailyStats stats;
  final List<BiteForecastDay> weekForecast;
  final List<FeedPost> topPosts;
  final List<RecentCatchPhoto> recentPhotos;

  const HomeSnapshot({
    required this.weather,
    required this.stats,
    required this.weekForecast,
    required this.topPosts,
    required this.recentPhotos,
  });
}
