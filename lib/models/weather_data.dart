class WeatherData {
  final int tempC;
  final int pressureHpa;
  final int windKmh;
  final String description;
  final String rating;

  const WeatherData({
    required this.tempC,
    required this.pressureHpa,
    required this.windKmh,
    required this.description,
    required this.rating,
  });
}
