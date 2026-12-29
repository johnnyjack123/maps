import 'package:flutter/foundation.dart';

import '../places/place.dart';
import '../services/json_client.dart';
import 'route_plan.dart';

enum RouteStatus { incomplete, loading, ready, failed }

/// The route the user is planning.
@immutable
class RouteDraft {
  const RouteDraft({
    required this.stops,
    this.mode = TravelMode.car,
    this.status = RouteStatus.incomplete,
    this.options = const [],
    this.selected = 0,
    this.failure,
  });

  /// Start, destination and later any stops in between; null while empty.
  final List<Place?> stops;
  final TravelMode mode;
  final RouteStatus status;
  final List<RouteOption> options;
  final int selected;
  final ServiceFailure? failure;

  bool get isComplete => !stops.contains(null);

  int? get firstEmptyStop {
    final index = stops.indexOf(null);
    return index < 0 ? null : index;
  }

  RouteOption? get option => options.elementAtOrNull(selected);

  /// The same plan with [stops] or [mode] replaced and no routes yet.
  RouteDraft edit({List<Place?>? stops, TravelMode? mode}) =>
      RouteDraft(stops: stops ?? this.stops, mode: mode ?? this.mode);

  RouteDraft loading() =>
      RouteDraft(stops: stops, mode: mode, status: RouteStatus.loading);

  RouteDraft failed(ServiceFailure failure) => RouteDraft(
    stops: stops,
    mode: mode,
    status: RouteStatus.failed,
    failure: failure,
  );

  RouteDraft ready(List<RouteOption> options, {int selected = 0}) => RouteDraft(
    stops: stops,
    mode: mode,
    status: RouteStatus.ready,
    options: options,
    selected: selected,
  );
}
