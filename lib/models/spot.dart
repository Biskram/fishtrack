class FishingSpot {
  final String id;
  final String name;
  final double lat;
  final double lng;
  final bool isPrivate;

  const FishingSpot({
    required this.id,
    required this.name,
    required this.lat,
    required this.lng,
    this.isPrivate = false,
  });
}
