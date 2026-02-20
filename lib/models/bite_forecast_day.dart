class BiteForecastDay {
  final String id;
  final String label;
  final int score0to100;
  final bool isToday;
  final List<FishRecommendation> recommendations;

  const BiteForecastDay({
    required this.id,
    required this.label,
    required this.score0to100,
    required this.isToday,
    required this.recommendations,
  });
}

class FishRecommendation {
  final String fish;
  final int score0to100;
  final String why;

  const FishRecommendation({
    required this.fish,
    required this.score0to100,
    required this.why,
  });
}
