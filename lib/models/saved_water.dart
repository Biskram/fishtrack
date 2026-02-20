class SavedWater {
  final String id;
  final String name;
  final String nameKey;
  final String? hydroFeatureId;
  final String spotId;
  final double centroidLat;
  final double centroidLng;
  final DateTime createdAt;
  final bool isPrivate;

  const SavedWater({
    required this.id,
    required this.name,
    required this.nameKey,
    this.hydroFeatureId,
    required this.spotId,
    required this.centroidLat,
    required this.centroidLng,
    required this.createdAt,
    this.isPrivate = false,
  });

  factory SavedWater.fromJson(Map<String, dynamic> json) {
    return SavedWater(
      id: json['id'] as String,
      name: json['name'] as String,
      nameKey: json['nameKey'] as String,
      hydroFeatureId: json['hydroFeatureId'] as String?,
      spotId: json['spotId'] as String,
      centroidLat: (json['centroidLat'] as num).toDouble(),
      centroidLng: (json['centroidLng'] as num).toDouble(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      isPrivate: (json['isPrivate'] as bool?) ?? false,
    );
  }
}
