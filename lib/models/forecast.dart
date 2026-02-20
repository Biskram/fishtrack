class ForecastHour {
  final String hour;
  final int score;
  final double tempC;
  final int rainProb;
  final double rainMm;
  final double windKmh;
  final int windDirDeg;
  final int pressureHpa;
  final int humidity;

  const ForecastHour({
    required this.hour,
    required this.score,
    required this.tempC,
    required this.rainProb,
    required this.rainMm,
    required this.windKmh,
    required this.windDirDeg,
    required this.pressureHpa,
    required this.humidity,
  });
}

class ForecastData {
  final String spotId;
  final String spotName;
  final String region;
  final String dateIso;
  final int dayScore;
  final List<(String, String)> bestWindows;
  final List<(String, String)> goodWindows;
  final List<ForecastHour> hourly;
  final WeatherNow weatherNow;
  final SunInfo sun;
  final MoonInfo moon;

  const ForecastData({
    required this.spotId,
    required this.spotName,
    required this.region,
    required this.dateIso,
    required this.dayScore,
    required this.bestWindows,
    required this.goodWindows,
    required this.hourly,
    required this.weatherNow,
    required this.sun,
    required this.moon,
  });
}

class WeatherNow {
  final int tempC;
  final double feelsLikeC;
  final String description;
  final int rainProb;
  final int humidity;
  final int pressureHpa;
  final int uvIndex;
  final double windKmh;
  final double windGustKmh;
  final int windDirDeg;
  final double tempMin;
  final double tempMax;

  const WeatherNow({
    required this.tempC,
    required this.feelsLikeC,
    required this.description,
    required this.rainProb,
    required this.humidity,
    required this.pressureHpa,
    required this.uvIndex,
    required this.windKmh,
    required this.windGustKmh,
    required this.windDirDeg,
    required this.tempMin,
    required this.tempMax,
  });
}

class SunInfo {
  final String sunrise;
  final String sunset;
  final String dawn;
  final String dusk;
  final double dayLengthHours;

  const SunInfo({
    required this.sunrise,
    required this.sunset,
    required this.dawn,
    required this.dusk,
    required this.dayLengthHours,
  });
}

class MoonInfo {
  final double illuminationPct;
  final double ageDays;
  final double phase;
  final String rise;
  final String set;

  const MoonInfo({
    required this.illuminationPct,
    required this.ageDays,
    required this.phase,
    required this.rise,
    required this.set,
  });
}
