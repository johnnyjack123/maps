import 'package:flutter/widgets.dart';
import 'package:maplibre/maplibre.dart';

import '../places/place.dart';
import '../routing/route_plan.dart';

/// A place or a route as a link that every installed copy of the app opens on
/// its own, without a server in between; docs/links.md describes the format.
///
/// Anyone can write such a link, so reading one trusts none of its parts.
@immutable
sealed class MapLink {
  const MapLink();

  /// Also registered in `AndroidManifest.xml` and `windows/installer/maps.iss`.
  /// Links that people have sent stop working once this changes.
  static const scheme = 'jjmaps';

  static final _pattern = RegExp('$scheme://\\S+', caseSensitive: false);

  /// Whether [text] contains a link, readable or not.
  static bool isIn(String text) => _pattern.hasMatch(text);

  /// The first link in [text], or null if there is none that makes sense.
  static MapLink? find(String text) {
    final uri = Uri.tryParse(_pattern.firstMatch(text)?.group(0) ?? '');
    if (uri == null) return null;
    final Map<String, List<String>> query;
    try {
      query = uri.queryParametersAll;
    } on FormatException {
      return null;
    }
    return switch (uri.host) {
      'place' => PlaceLink._parse(query),
      'route' => RouteLink._parse(query),
      _ => null,
    };
  }

  /// The link as text to send.
  String get url;

  static const _maxNameLength = 200;

  /// `latitude,longitude,name`; five decimals are about one metre.
  static String _formatSpot(Place place) => [
    place.position.lat.toStringAsFixed(5),
    place.position.lon.toStringAsFixed(5),
    if (place.title case final title?) Uri.encodeComponent(title),
  ].join(',');

  static (Geographic, String?)? _parseSpot(String text) {
    final parts = text.split(',');
    if (parts.length < 2) return null;
    final lat = _degrees(parts[0], 90);
    final lon = _degrees(parts[1], 180);
    if (lat == null || lon == null) return null;
    final name = parts.skip(2).join(',').trim();
    return (
      Geographic(lon: lon, lat: lat),
      name.isEmpty ? null : name.characters.take(_maxNameLength).toString(),
    );
  }

  static double? _degrees(String text, double limit) {
    final value = double.tryParse(text);
    // The comparison also fails for NaN.
    return value != null && value.abs() <= limit ? value : null;
  }
}

/// `jjmaps://place?at=51.05196,13.74162,Frauenkirche&kind=place_of_worship`
final class PlaceLink extends MapLink {
  const PlaceLink(this.place);

  final Place place;

  static final _kind = RegExp(r'^[a-z_]{1,40}$');
  static final _osmId = RegExp(r'^[NWR]\d{1,19}$');

  static PlaceLink? _parse(Map<String, List<String>> query) {
    final spot = MapLink._parseSpot(query['at']?.first ?? '');
    if (spot == null) return null;
    final (position, name) = spot;
    String? matching(String key, RegExp pattern) => switch (query[key]?.first) {
      final value? when pattern.hasMatch(value) => value,
      _ => null,
    };
    return PlaceLink(
      Place(
        position: position,
        name: name,
        kind: matching('kind', _kind),
        osmId: matching('osm', _osmId),
        bounds: _parseBox(query['box']?.first ?? ''),
      ),
    );
  }

  static GeoBox? _parseBox(String text) {
    final sides = text.split(',');
    if (sides.length != 4) return null;
    final west = MapLink._degrees(sides[0], 180);
    final south = MapLink._degrees(sides[1], 90);
    final east = MapLink._degrees(sides[2], 180);
    final north = MapLink._degrees(sides[3], 90);
    if (west == null || south == null || east == null || north == null) {
      return null;
    }
    return west < east && south < north
        ? GeoBox(west: west, south: south, east: east, north: north)
        : null;
  }

  @override
  String get url => [
    '${MapLink.scheme}://place?at=${MapLink._formatSpot(place)}',
    if (place.kind case final kind?) 'kind=${Uri.encodeComponent(kind)}',
    if (place.osmId case final id?) 'osm=$id',
    if (place.bounds case final box?)
      'box=${[box.west, box.south, box.east, box.north].map((side) => side.toStringAsFixed(4)).join(',')}',
  ].join('&');
}

/// `jjmaps://route?by=car&stop=&stop=51.16625,13.47144,Dom%20zu%20Mei%C3%9Fen`
final class RouteLink extends MapLink {
  const RouteLink({required this.stops, required this.mode});

  /// Start and destination. Null stands for wherever the reader is: a link
  /// must not give away the position of the person who sends it.
  final List<Place?> stops;
  final TravelMode mode;

  static RouteLink? _parse(Map<String, List<String>> query) {
    final texts = query['stop'] ?? const [];
    // The app has no stops in between yet.
    if (texts.length != 2) return null;
    final stops = <Place?>[];
    for (final text in texts) {
      final spot = MapLink._parseSpot(text);
      if (spot == null && text.isNotEmpty) return null;
      stops.add(spot == null ? null : Place(position: spot.$1, name: spot.$2));
    }
    if (stops.nonNulls.isEmpty) return null;
    return RouteLink(
      stops: stops,
      mode: TravelMode.values.asNameMap()[query['by']?.first] ?? TravelMode.car,
    );
  }

  @override
  String get url => [
    '${MapLink.scheme}://route?by=${mode.name}',
    for (final stop in stops)
      'stop=${stop == null || stop.isMyLocation ? '' : MapLink._formatSpot(stop)}',
  ].join('&');
}
