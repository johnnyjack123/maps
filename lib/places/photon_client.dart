import 'package:maplibre/maplibre.dart';

import '../services/json_client.dart';
import '../services/service_config.dart';
import 'place.dart';

/// Finds places by name and by position on a Photon server.
class PhotonClient {
  PhotonClient(this._client, {this.baseUrl = ServiceConfig.searchUrl});

  final JsonClient _client;
  final String baseUrl;

  /// Answers of this session, so that deleting a letter costs no request.
  final _cache = <Uri, List<Place>>{};
  static const _maxCached = 200;

  /// Places matching [query], preferring those around [near] at map [zoom].
  Future<List<Place>> search(
    String query, {
    required String language,
    Geographic? near,
    double zoom = 12,
  }) => _places('/api', {
    'q': query,
    'lang': language,
    'limit': '7',
    if (near != null) ...{
      // About 1 km: enough to rank results, and small moves of the map still
      // find their answer in the cache.
      'lat': near.lat.toStringAsFixed(2),
      'lon': near.lon.toStringAsFixed(2),
      'zoom': '${zoom.round().clamp(4, 16)}',
    },
  });

  /// The place closest to [position], or null in the middle of nowhere.
  ///
  /// Prefers one called [name] over closer neighbours. [layer] limits the
  /// answer to one of Photon's layers, such as `city`.
  Future<Place?> reverse(
    Geographic position, {
    required String language,
    String? name,
    String? layer,
  }) async {
    final found = await _places('/reverse', {
      'lat': position.lat.toStringAsFixed(6),
      'lon': position.lon.toStringAsFixed(6),
      'lang': language,
      'limit': name == null ? '1' : '5',
      'layer': ?layer,
    });
    return found.where((p) => p.name == name).firstOrNull ?? found.firstOrNull;
  }

  Future<List<Place>> _places(String path, Map<String, String> query) async {
    final url = Uri.parse('$baseUrl$path').replace(queryParameters: query);
    if (_cache[url] case final cached?) return cached;
    final json = await _client.get(url);
    final places = [
      for (final feature in json['features'] as List? ?? const [])
        ?_parse(feature as Map<String, Object?>),
    ];
    if (_cache.length >= _maxCached) _cache.remove(_cache.keys.first);
    return _cache[url] = _merge(places);
  }

  /// OpenStreetMap often holds one place several times, such as a church as a
  /// building, as an attraction and as the owner of a fire alarm, or a street
  /// in many pieces. The first one stays, unless only a later one says what
  /// the place is.
  static List<Place> _merge(List<Place> places) {
    final merged = <Place>[];
    for (final place in places) {
      final index = merged.indexWhere((other) => _isSame(other, place));
      if (index < 0) {
        merged.add(place);
      } else if (merged[index].kind == null) {
        merged[index] = place;
      }
    }
    return merged;
  }

  /// Whether both have the same title and lie within about 300 m.
  static bool _isSame(Place a, Place b) =>
      a.title == b.title &&
      (a.position.lat - b.position.lat).abs() < 0.003 &&
      (a.position.lon - b.position.lon).abs() < 0.004;

  static Place? _parse(Map<String, Object?> feature) {
    final geometry = feature['geometry'] as Map?;
    final properties = feature['properties'] as Map?;
    if (geometry?['coordinates'] case [final num lon, final num lat]) {
      String? text(String key) => switch (properties?[key]) {
        final String value when value.isNotEmpty => value,
        _ => null,
      };
      final type = text('type');
      final name = text('name');
      final street = text('street') ?? (type == 'street' ? name : null);
      final number = text('housenumber');
      // A fire alarm says nothing about the building that it is named after.
      final isEquipment = text('osm_key') == 'emergency';
      return Place(
        position: Geographic(lon: lon.toDouble(), lat: lat.toDouble()),
        name: name,
        kind: switch ((type, name, text('osm_value'))) {
          ('street', _, _) => 'street',
          ('house', null, _) => 'address',
          (_, _, 'yes') => null,
          _ when isEquipment => null,
          (_, _, final value) => value,
        },
        address: PlaceAddress(
          street: number == null || street == null ? street : '$street $number',
          postcode: text('postcode'),
          district: text('district') ?? text('locality'),
          // Photon names a city itself only in `name`.
          city: text('city') ?? (type == 'city' ? name : null),
          state: text('state'),
          country: text('country'),
          countryCode: text('countrycode')?.toUpperCase(),
        ),
        osmId: switch ((text('osm_type'), properties?['osm_id'])) {
          (final type?, final int id) => '$type$id',
          _ => null,
        },
        bounds: switch (properties?['extent']) {
          [final num west, final num north, final num east, final num south] =>
            GeoBox(
              west: west.toDouble(),
              south: south.toDouble(),
              east: east.toDouble(),
              north: north.toDouble(),
            ),
          _ => null,
        },
      );
    }
    return null;
  }
}
