class MapTileSource {
  final String id;
  final String name;
  final String urlTemplate;
  final List<String> subdomains;
  final String attribution;

  const MapTileSource({
    required this.id,
    required this.name,
    required this.urlTemplate,
    required this.subdomains,
    required this.attribution,
  });
}

const mapTileSources = <MapTileSource>[
  MapTileSource(
    id: 'osm_standard',
    name: 'OSM Standard',
    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
    subdomains: [],
    attribution: '© OpenStreetMap contributors',
  ),
  MapTileSource(
    id: 'carto_dark',
    name: 'Ciemna (CARTO)',
    urlTemplate:
        'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png',
    subdomains: ['a', 'b', 'c', 'd'],
    attribution: '© OpenStreetMap, © CARTO',
  ),
  MapTileSource(
    id: 'carto_light',
    name: 'Jasna (CARTO)',
    urlTemplate:
        'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}{r}.png',
    subdomains: ['a', 'b', 'c', 'd'],
    attribution: '© OpenStreetMap, © CARTO',
  ),
  MapTileSource(
    id: 'cyclosm',
    name: 'CyclOSM',
    urlTemplate:
        'https://{s}.tile-cyclosm.openstreetmap.fr/cyclosm/{z}/{x}/{y}.png',
    subdomains: ['a', 'b', 'c'],
    attribution: '© OpenStreetMap contributors, style: CyclOSM',
  ),
  MapTileSource(
    id: 'opentopomap',
    name: 'OpenTopoMap',
    urlTemplate: 'https://{s}.tile.opentopomap.org/{z}/{x}/{y}.png',
    subdomains: ['a', 'b', 'c'],
    attribution: '© OpenStreetMap contributors, © OpenTopoMap',
  ),
  MapTileSource(
    id: 'wikimedia',
    name: 'Wikimedia',
    urlTemplate: 'https://maps.wikimedia.org/osm-intl/{z}/{x}/{y}.png',
    subdomains: [],
    attribution: '© OpenStreetMap contributors, © Wikimedia',
  ),
];
