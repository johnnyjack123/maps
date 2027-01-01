import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:maplibre/maplibre.dart';
import 'package:maps/location/location_controller.dart';
import 'package:maps/routing/route_plan.dart';
import 'package:maps/routing/valhalla_client.dart';

/// The recorded route from Dresden to Meißen.
RouteOption recordedRoute() {
  final json = jsonDecode(
    File('test/fixtures/valhalla_route.json').readAsStringSync(),
  ) as Map<String, Object?>;
  return ValhallaClient.parseTrip(json['trip']! as Map<String, Object?>);
}

const _metersPerDegree = 111320.0;

/// [position] moved by [east] and [north] meters.
Geographic shift(Geographic position, {double east = 0, double north = 0}) =>
    Geographic(
      lon:
          position.lon + east / _metersPerDegree / cos(position.lat * pi / 180),
      lat: position.lat + north / _metersPerDegree,
    );

/// What a device reports every second along [path] at [speed], up to [noise]
/// meters beside it.
Iterable<DeviceLocation> drive(
  List<Geographic> path, {
  required double speed,
  double noise = 0,
}) sync* {
  final random = Random(1);
  double jitter() => (random.nextDouble() * 2 - 1) * noise;
  var ahead = 0.0;
  for (var i = 0; i < path.length - 1; i++) {
    final a = path[i];
    final b = path[i + 1];
    final east = (b.lon - a.lon) * _metersPerDegree * cos(a.lat * pi / 180);
    final north = (b.lat - a.lat) * _metersPerDegree;
    final length = sqrt(east * east + north * north);
    while (ahead < length) {
      final t = ahead / length;
      yield DeviceLocation(
        position: shift(
          a,
          east: east * t + jitter(),
          north: north * t + jitter(),
        ),
        accuracy: 8,
        heading: atan2(east, north) * 180 / pi % 360,
        speed: speed,
      );
      ahead += speed;
    }
    ahead -= length;
  }
  yield DeviceLocation(position: path.last, accuracy: 8);
}

/// A route along [corners], given in meters east and north of Dresden, with a
/// maneuver at each of them.
RouteOption routeAlong(List<(double, double)> corners) {
  const origin = Geographic(lon: 13.7373, lat: 51.0504);
  final path = [
    for (final (east, north) in corners)
      shift(origin, east: east, north: north),
  ];
  double length(int i) => i + 1 == corners.length
      ? 0
      : sqrt(
          pow(corners[i + 1].$1 - corners[i].$1, 2) +
              pow(corners[i + 1].$2 - corners[i].$2, 2),
        );
  final lengths = [for (var i = 0; i < corners.length; i++) length(i)];
  final lons = path.map((p) => p.lon);
  final lats = path.map((p) => p.lat);
  return RouteOption(
    path: path,
    bounds: GeoBox(
      west: lons.reduce(min),
      south: lats.reduce(min),
      east: lons.reduce(max),
      north: lats.reduce(max),
    ),
    meters: lengths.reduce((a, b) => a + b),
    duration: Duration(seconds: lengths.reduce((a, b) => a + b) ~/ 10),
    steps: [
      for (final (i, point) in path.indexed)
        RouteStep(
          maneuver: i == 0
              ? Maneuver.start
              : i == path.length - 1
              ? Maneuver.destination
              : Maneuver.right,
          instruction: 'Ecke $i',
          meters: lengths[i],
          duration: Duration(seconds: lengths[i] ~/ 10),
          position: point,
          pathIndex: i,
          spokenAfter: 'Weiter nach $i',
        ),
    ],
  );
}
