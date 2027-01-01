import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:maplibre/maplibre.dart' show Geographic;

import '../location/location_controller.dart';
import '../routing/route_plan.dart';

/// Where somebody is on a route.
@immutable
class RouteProgress {
  const RouteProgress({
    required this.position,
    required this.heading,
    required this.stepIndex,
    required this.metersToNext,
    required this.metersLeft,
    required this.timeLeft,
  });

  /// The closest point of the route, and the direction it leads in.
  final Geographic position;
  final double heading;

  /// The last maneuver behind this position.
  final int stepIndex;

  /// The distance to the maneuver after [stepIndex].
  final double metersToNext;

  final double metersLeft;
  final Duration timeLeft;
}

/// Finds positions of the device on [route].
///
/// A route can cross itself or come back on the same road, so the search
/// starts around the last match before it looks at the whole route.
class RouteTracker {
  RouteTracker(this.route, {required this.mode})
    : _along = _distances(route.path);

  final RouteOption route;
  final TravelMode mode;

  /// The distance from the start to each point of the path, in meters.
  final List<double> _along;
  double get _length => _along.last;

  double _at = 0;
  int _wrongWay = 0;

  /// How far the search looks back and ahead of the last match.
  static const _back = 60.0;
  static const _ahead = 300.0;

  /// A small way back is usually noise and would make the map tremble.
  static const _noise = 25.0;

  /// How many positions in a row have to move against the route, and how much
  /// against it, until that counts as leaving it.
  static const _maxWrongWay = 6;
  static const _wrongWayAngle = 120.0;

  /// Noise alone must not decide between the way into a street and the way
  /// back out. So each meter along the route since the last match counts as
  /// much as [_aheadCost] meters beside it, and driving against the route as
  /// much as [_againstCost] meters.
  static const _aheadCost = 0.1;
  static const _backCost = 0.5;
  static const _againstCost = 20.0;

  /// The progress at [location], or null if that is not on the route.
  RouteProgress? locate(DeviceLocation location) {
    final reach = _reach(location.accuracy ?? 0);
    var match = _closest(location, _at - _back, _at + _ahead);
    if (match.offset > reach) {
      match = _closest(location, 0, _length, isFar: true);
      if (match.offset > reach) return null;
    }
    if (match.along < _at && _at - match.along < _noise) {
      match = (along: _at, offset: match.offset);
    }
    _at = match.along;
    final progress = _progress();
    return _isWrongWay(location, progress.heading) ? null : progress;
  }

  /// How far off the route still counts as on it. Streets are wider than
  /// their line on the map, and satellites are off by some meters in cities.
  double _reach(double accuracy) =>
      max(mode == TravelMode.car ? 40.0 : 30.0, min(accuracy * 1.5, 80.0));

  bool _isWrongWay(DeviceLocation location, double heading) {
    final course = location.heading;
    final turn = course == null ? 0.0 : angleBetween(heading, course).abs();
    _wrongWay = turn > _wrongWayAngle ? _wrongWay + 1 : 0;
    return _wrongWay >= _maxWrongWay;
  }

  /// The best match between the distances [from] and [to].
  ///
  /// Once somebody [isFar] from the last match, that says little about where
  /// they return to the route.
  ({double along, double offset}) _closest(
    DeviceLocation location,
    double from,
    double to, {
    bool isFar = false,
  }) {
    final path = route.path;
    final plane = _Plane(location.position);
    final course = location.heading;
    var best = (along: _at, offset: double.infinity);
    var lowestCost = double.infinity;
    for (var i = _segmentAt(from); i < path.length - 1; i++) {
      if (_along[i] > to) break;
      final a = plane.project(path[i]);
      final b = plane.project(path[i + 1]);
      final line = b - a;
      final squared = line.x * line.x + line.y * line.y;
      // The position is the origin of the plane.
      final t = squared == 0
          ? 0.0
          : (-(a.x * line.x + a.y * line.y) / squared).clamp(0.0, 1.0);
      final offset = (a + line * t).magnitude;
      final along = _along[i] + (_along[i + 1] - _along[i]) * t;
      final way = along - _at;
      var cost = way * (way > 0 ? _aheadCost : -_backCost);
      if (isFar) cost /= 100;
      cost += offset;
      if (course != null) {
        final turn = angleBetween(_bearing(line), course).abs();
        cost += turn / 180 * _againstCost;
      }
      if (cost < lowestCost) {
        lowestCost = cost;
        best = (along: along, offset: offset);
      }
    }
    return best;
  }

  /// The index of the segment that contains the distance [along].
  int _segmentAt(double along) {
    var low = 0;
    var high = _along.length - 1;
    while (high - low > 1) {
      final middle = (low + high) ~/ 2;
      if (_along[middle] <= along) {
        low = middle;
      } else {
        high = middle;
      }
    }
    return low;
  }

  Geographic _pointAt(double along) {
    final i = _segmentAt(along);
    final a = route.path[i];
    final b = route.path[min(i + 1, route.path.length - 1)];
    final length = i + 1 < _along.length ? _along[i + 1] - _along[i] : 0.0;
    final t = length == 0 ? 0.0 : ((along - _along[i]) / length).clamp(0, 1);
    return Geographic(
      lon: a.lon + (b.lon - a.lon) * t,
      lat: a.lat + (b.lat - a.lat) * t,
    );
  }

  /// The direction over a few meters, so that the map turns through corners
  /// instead of snapping at each point of the path.
  double _headingAt(double along) {
    const span = 12.0;
    final start = min(along, max(0.0, _length - span));
    final plane = _Plane(_pointAt(start));
    final ahead = plane.project(_pointAt(min(start + span, _length)));
    return _bearing(ahead);
  }

  static double _bearing(Point<double> way) =>
      atan2(way.x, way.y) * 180 / pi % 360;

  RouteProgress _progress() {
    final steps = route.steps;
    double startOf(int step) => _along[steps[step].pathIndex];
    var index = 0;
    while (index < steps.length - 1 && startOf(index + 1) <= _at) {
      index++;
    }
    final next = index + 1 < steps.length ? startOf(index + 1) : _length;
    final stepLength = next - startOf(index);
    var left = stepLength <= 0
        ? Duration.zero
        : steps[index].duration * ((next - _at) / stepLength);
    for (final step in steps.skip(index + 1)) {
      left += step.duration;
    }
    return RouteProgress(
      position: _pointAt(_at),
      heading: _headingAt(_at),
      stepIndex: index,
      metersToNext: next - _at,
      metersLeft: _length - _at,
      timeLeft: left,
    );
  }

  static List<double> _distances(List<Geographic> path) {
    var sum = 0.0;
    return [
      for (final (i, point) in path.indexed)
        sum += i == 0 ? 0 : _Plane(path[i - 1]).project(point).magnitude,
    ];
  }
}

/// The turn in degrees from [from] to [to] the shorter way round, from -180 to
/// 180.
double angleBetween(double from, double to) => (to - from + 540) % 360 - 180;

/// Meters to the east and north of an origin. Flat, which is exact enough
/// within a few kilometers.
class _Plane {
  _Plane(this.origin) : _lonScale = _meters * cos(origin.lat * pi / 180);

  final Geographic origin;
  final double _lonScale;

  /// Meters per degree of latitude.
  static const _meters = 111320.0;

  Point<double> project(Geographic point) => Point(
    (point.lon - origin.lon) * _lonScale,
    (point.lat - origin.lat) * _meters,
  );
}
