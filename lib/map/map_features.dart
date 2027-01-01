import 'package:maplibre/maplibre.dart';

import '../app/maps_session.dart';
import '../places/place.dart';
import '../routing/route_draft.dart';

/// Converts between what the map draws and what the app works with.

/// The place behind a label or pin of the base map, or null for others.
Place? placeFromFeature(RenderedFeature feature) {
  final Geographic position;
  if (feature.geometry case final Point point) {
    position = Geographic.from(point.position);
  } else {
    return null;
  }
  String? text(String key) => switch (feature.properties[key]) {
    final String value when value.isNotEmpty => value,
    _ => null,
  };
  // The same order as the labels of the map style.
  final name =
      text('name:de') ?? text('name_de') ?? text('name:latin') ?? text('name');
  if (name == null) return null;
  return Place(
    position: position,
    name: name,
    // The class groups several kinds, `railway` for example.
    kind: text('subclass') ?? text('class'),
  );
}

/// The lines of [route] for the route source of the map style.
Map<String, Object?> routeFeatures(
  RouteDraft? route, {
  bool withAlternatives = true,
}) => _collection([
  if (route != null)
    for (final (index, option) in route.options.indexed)
      if (withAlternatives || index == route.selected)
        {
          'type': 'Feature',
          'properties': {
            'option': index,
            'selected': index == route.selected,
            'mode': route.mode.name,
          },
          'geometry': {
            'type': 'LineString',
            'coordinates': [
              for (final point in option.path) [point.lon, point.lat],
            ],
          },
        },
]);

/// The start and the pin for the pin source of the map style.
Map<String, Object?> pinFeatures(MapsSession session) {
  final route = session.route;
  return _collection([
    if (route == null)
      if (session.place case final place?) _pin('pin', place),
    if (route != null) ...[
      // The position of the user already marks the start, and covers it once
      // they are on the way.
      if (route.stops.first case final start?
          when !start.isMyLocation && session.navigation == null)
        _pin('start', start),
      if (route.stops.last case final end? when !end.isMyLocation)
        _pin('pin', end),
    ],
  ]);
}

Map<String, Object?> _pin(String type, Place place) => {
  'type': 'Feature',
  'properties': {'type': type},
  'geometry': {
    'type': 'Point',
    'coordinates': [place.position.lon, place.position.lat],
  },
};

Map<String, Object?> _collection(List<Object> features) => {
  'type': 'FeatureCollection',
  'features': features,
};
