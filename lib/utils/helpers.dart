import 'dart:math';

String clampLabel(String text, {int max = 36}) {
  if (text.length <= max) return text;
  return '${text.substring(0, max - 1)}…';
}

String normalizeNameKey(String name) {
  return name.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
}

String normalizeNameKeySearch(String value) {
  final n = normalizeNameKey(value);
  return n
      .replaceAll('ą', 'a')
      .replaceAll('ć', 'c')
      .replaceAll('ę', 'e')
      .replaceAll('ł', 'l')
      .replaceAll('ń', 'n')
      .replaceAll('ó', 'o')
      .replaceAll('ś', 's')
      .replaceAll('ź', 'z')
      .replaceAll('ż', 'z');
}

bool sameNameKey(String a, String b) {
  return normalizeNameKeySearch(a) == normalizeNameKeySearch(b);
}

double haversineKm({
  required double lat1,
  required double lng1,
  required double lat2,
  required double lng2,
}) {
  const earthRadiusKm = 6371.0;

  double degToRad(double deg) => deg * (3.141592653589793 / 180.0);

  final dLat = degToRad(lat2 - lat1);
  final dLng = degToRad(lng2 - lng1);
  final a =
      (sin(dLat / 2) * sin(dLat / 2)) +
      cos(degToRad(lat1)) *
          cos(degToRad(lat2)) *
          (sin(dLng / 2) * sin(dLng / 2));
  final c = 2 * atan2(sqrt(a), sqrt(1 - a));
  return earthRadiusKm * c;
}
