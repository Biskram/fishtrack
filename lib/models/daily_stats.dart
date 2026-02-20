import 'fish_count.dart';

class DailyStats {
  final int fishCaught;
  final String mostActiveRegion;
  final String opinion;
  final int activeAnglers;
  final int fishCaughtTotal;
  final String bestFishToday;
  final String bestWhyToday;
  final List<FishCount> breakdownByFish;

  const DailyStats({
    required this.fishCaught,
    required this.mostActiveRegion,
    required this.opinion,
    required this.activeAnglers,
    required this.fishCaughtTotal,
    required this.bestFishToday,
    required this.bestWhyToday,
    required this.breakdownByFish,
  });
}
