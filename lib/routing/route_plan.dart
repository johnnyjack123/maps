import 'package:flutter/foundation.dart';
import 'package:maplibre/maplibre.dart';

/// Ways to travel, with the name Valhalla uses for each.
enum TravelMode {
  car('auto'),
  bicycle('bicycle'),
  foot('pedestrian');

  const TravelMode(this.costing);

  final String costing;
}

/// One way to get from start to destination.
@immutable
class RouteOption {
  const RouteOption({
    required this.path,
    required this.bounds,
    required this.duration,
    required this.meters,
    required this.steps,
    this.via = const [],
  });

  final List<Geographic> path;
  final GeoBox bounds;
  final Duration duration;
  final double meters;
  final List<RouteStep> steps;

  /// The one or two roads that cover most of the distance.
  final List<String> via;
}

@immutable
class RouteStep {
  const RouteStep({
    required this.maneuver,
    required this.instruction,
    required this.meters,
    required this.position,
  });

  final Maneuver maneuver;
  final String instruction;
  final double meters;
  final Geographic position;
}

enum Maneuver {
  start,
  destination,
  straight,
  slightRight,
  right,
  sharpRight,
  uTurnRight,
  uTurnLeft,
  sharpLeft,
  left,
  slightLeft,
  rampRight,
  rampLeft,
  forkRight,
  forkLeft,
  merge,
  roundabout,
  ferry,
  stairs,
  elevator;

  /// See the maneuver types in
  /// https://valhalla.github.io/valhalla/api/turn-by-turn/api-reference/.
  static Maneuver fromValhalla(int type) => switch (type) {
    1 || 2 || 3 => start,
    4 || 5 || 6 => destination,
    9 => slightRight,
    10 => right,
    11 => sharpRight,
    12 => uTurnRight,
    13 => uTurnLeft,
    14 => sharpLeft,
    15 => left,
    16 => slightLeft,
    18 || 20 => rampRight,
    19 || 21 => rampLeft,
    23 => forkRight,
    24 => forkLeft,
    25 || 37 || 38 => merge,
    26 || 27 => roundabout,
    28 || 29 => ferry,
    39 => elevator,
    40 || 41 => stairs,
    _ => straight,
  };
}
