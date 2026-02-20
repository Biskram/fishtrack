class HydroNameItem {
  final String? hydroFeatureId;
  final String name;
  final String nameKey;
  final String featureType;
  final int count;
  final double centroidLat;
  final double centroidLng;

  const HydroNameItem({
    this.hydroFeatureId,
    required this.name,
    required this.nameKey,
    required this.featureType,
    required this.count,
    required this.centroidLat,
    required this.centroidLng,
  });

  factory HydroNameItem.fromJson(Map<String, dynamic> json) {
    return HydroNameItem(
      hydroFeatureId: json['hydroFeatureId'] as String?,
      name: json['name'] as String,
      nameKey: json['nameKey'] as String,
      featureType: json['featureType'] as String? ?? 'OTHER',
      count: (json['count'] as num?)?.toInt() ?? 0,
      centroidLat: (json['centroidLat'] as num?)?.toDouble() ?? 0,
      centroidLng: (json['centroidLng'] as num?)?.toDouble() ?? 0,
    );
  }
}
