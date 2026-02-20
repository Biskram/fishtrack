class HydroFeature {
  final String id;
  final String? name;
  final String featureType;
  final String geometryKind;
  final double centroidLat;
  final double centroidLng;
  final Map<String, dynamic> geometry;

  const HydroFeature({
    required this.id,
    required this.name,
    required this.featureType,
    required this.geometryKind,
    required this.centroidLat,
    required this.centroidLng,
    required this.geometry,
  });

  factory HydroFeature.fromJson(Map<String, dynamic> json) {
    return HydroFeature(
      id: json['id'] as String,
      name: json['name'] as String?,
      featureType: (json['featureType'] as String?) ?? 'OTHER',
      geometryKind: (json['geometryKind'] as String?) ?? 'POLYGON',
      centroidLat: (json['centroidLat'] as num).toDouble(),
      centroidLng: (json['centroidLng'] as num).toDouble(),
      geometry: (json['geometry'] as Map).cast<String, dynamic>(),
    );
  }
}
