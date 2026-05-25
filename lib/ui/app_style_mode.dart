enum AppStyleMode {
  homeBlue,
  forecastNavy;

  bool get isHomeBlue => this == AppStyleMode.homeBlue;
  bool get isForecastNavy => this == AppStyleMode.forecastNavy;

  String get shortLabel => switch (this) {
    AppStyleMode.homeBlue => 'Home',
    AppStyleMode.forecastNavy => 'Prognoza',
  };
}
