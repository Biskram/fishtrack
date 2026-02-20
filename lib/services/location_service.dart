class LocationService {
  const LocationService();

  Future<(double lat, double lng)?> getCurrentLocation() async {
    // Mock location (Warszawa) until real permissions + GPS are implemented.
    return (52.2297, 21.0122);
  }
}
