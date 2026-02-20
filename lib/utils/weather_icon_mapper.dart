import 'package:flutter/widgets.dart';
import 'package:weather_icons/weather_icons.dart';

IconData weatherIconFor(String description) {
  final d = description.toLowerCase().trim();
  final night = d.contains('noc') || d.contains('night');

  bool hasAny(List<String> tokens) => tokens.any(d.contains);

  if (hasAny(['burz', 'storm', 'thunder'])) {
    return night
        ? WeatherIcons.night_alt_thunderstorm
        : WeatherIcons.day_thunderstorm;
  }
  if (hasAny(['śnieg', 'snieg', 'snow', 'zamie', 'blizzard'])) {
    return night ? WeatherIcons.night_alt_snow : WeatherIcons.day_snow;
  }
  if (hasAny(['deszcz', 'opad', 'rain', 'mżaw', 'mzaw', 'drizzle'])) {
    return night ? WeatherIcons.night_alt_rain : WeatherIcons.day_rain;
  }
  if (hasAny(['mgł', 'mgla', 'fog', 'mist'])) {
    return night ? WeatherIcons.night_fog : WeatherIcons.day_fog;
  }
  if (hasAny(['wiatr', 'wind'])) {
    return WeatherIcons.strong_wind;
  }
  if (hasAny(['bezchm', 'clear', 'słone', 'slone', 'sun'])) {
    return night ? WeatherIcons.night_clear : WeatherIcons.day_sunny;
  }
  if (hasAny(['pochm', 'cloud', 'zachmur'])) {
    return night ? WeatherIcons.night_alt_cloudy : WeatherIcons.day_cloudy;
  }
  return night ? WeatherIcons.night_alt_cloudy : WeatherIcons.day_cloudy;
}
