class WaterBody {
  final String id;
  final String? name;
  final String? waterType;
  final double lat;
  final double lng;

  const WaterBody({
    required this.id,
    required this.lat,
    required this.lng,
    this.name,
    this.waterType,
  });
}
