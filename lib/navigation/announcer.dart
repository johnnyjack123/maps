import 'dart:math';

import '../l10n/app_strings.dart';
import '../routing/route_plan.dart';
import 'route_tracker.dart';

/// Decides when to say what on the way along [route].
///
/// Every maneuver is announced twice: early, with its distance, and right
/// before it. How far ahead that is depends on the speed.
class Announcer {
  Announcer(this.route, {required this.mode, required this._strings});

  final RouteOption route;
  final TravelMode mode;
  final AppStrings _strings;

  int? _step;
  bool _saidEarly = false;
  bool _saidNow = false;

  static const _earlySeconds = 30;
  static const _nowSeconds = 5;

  /// The text for [progress], or null if there is nothing new to say.
  /// [speed] is in meters per second.
  String? next(RouteProgress progress, {required double speed}) {
    final steps = route.steps;
    final index = progress.stepIndex;
    final meters = progress.metersToNext;
    final pace = max(speed, _usualSpeed);
    final now = pace * _nowSeconds + 10;
    final early = max(pace * _earlySeconds, now * 2);

    final previous = _step;
    if (previous != index) {
      _step = index;
      _saidEarly = false;
      _saidNow = false;
      if (previous == null) return steps[index].spoken;
      if (steps[index].spokenAfter case final text? when meters > early * 1.5) {
        return text;
      }
    }
    final upcoming = steps.elementAtOrNull(index + 1);
    if (upcoming == null || _saidNow) return null;
    // Reaching the destination has its own message, so there is no second one
    // to keep apart from the first.
    final isLast = upcoming.maneuver == Maneuver.destination;
    if (meters <= now && !isLast) {
      _saidNow = true;
      return upcoming.spoken;
    }
    if (meters <= early && (isLast || meters > now * 1.5) && !_saidEarly) {
      _saidEarly = true;
      return _strings.speakAhead(_distance(meters), upcoming.spokenEarly);
    }
    return null;
  }

  /// Keeps the first announcement early enough while somebody waits at a
  /// traffic light.
  double get _usualSpeed => switch (mode) {
    TravelMode.car => 8,
    TravelMode.bicycle => 4,
    TravelMode.foot => 1.3,
  };

  /// Distances as people say them: 50, 300, 1.5 kilometers.
  String _distance(double meters) {
    if (meters >= 950) {
      final halves = (meters / 500).round();
      return _strings.speakKilometers(
        halves,
        halves.isEven ? '${halves ~/ 2}' : '${halves ~/ 2},5',
      );
    }
    final step = meters < 100 ? 10 : 50;
    return _strings.speakMeters(max(1, (meters / step).round()) * step);
  }
}
