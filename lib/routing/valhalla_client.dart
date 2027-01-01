import 'package:maplibre/maplibre.dart';

import '../services/json_client.dart';
import '../services/service_config.dart';
import 'route_plan.dart';

/// Plans routes on a Valhalla server.
class ValhallaClient {
  ValhallaClient(this._client, {this.baseUrl = ServiceConfig.routingUrl});

  final JsonClient _client;
  final String baseUrl;

  /// Up to three routes through [stops], the fastest first.
  ///
  /// [language] is a tag such as `de-DE`; it sets the language of the steps.
  /// With the [heading] of somebody on the move, in degrees, the route starts
  /// in that direction instead of asking for a U-turn.
  Future<List<RouteOption>> route(
    List<Geographic> stops, {
    required TravelMode mode,
    required String language,
    double? heading,
    bool alternatives = true,
  }) async {
    final json = await _client.post(
      Uri.parse('$baseUrl/route'),
      {
        'locations': [
          for (final (index, stop) in stops.indexed)
            {
              'lat': stop.lat,
              'lon': stop.lon,
              if (index == 0) 'heading': ?heading?.round(),
            },
        ],
        'costing': mode.costing,
        'alternates': alternatives ? 2 : 0,
        'units': 'kilometers',
        'language': language,
      },
      headers: {'X-Client-Id': ServiceConfig.clientId},
      explain: _explain,
    );
    try {
      return [
        parseTrip(json['trip']! as Map<String, Object?>),
        for (final alternate in json['alternates'] as List? ?? const [])
          parseTrip((alternate as Map)['trip'] as Map<String, Object?>),
      ]..sort((a, b) => a.duration.compareTo(b.duration));
    } on Object {
      throw const ServiceException(ServiceFailure.unexpected);
    }
  }

  /// See the error codes in
  /// https://valhalla.github.io/valhalla/api/turn-by-turn/api-reference/.
  static ServiceFailure? _explain(Map<String, Object?> error) =>
      switch (error['error_code']) {
        154 => ServiceFailure.tooFar,
        170 || 171 || 441 || 442 => ServiceFailure.noRoute,
        _ => null,
      };

  static RouteOption parseTrip(Map<String, Object?> trip) {
    final summary = trip['summary']! as Map;
    final path = <Geographic>[];
    final steps = <RouteStep>[];
    final metersByRoad = <String, double>{};
    for (final leg in (trip['legs']! as List).cast<Map<String, Object?>>()) {
      final shape = decodePolyline(leg['shape']! as String);
      for (final step in (leg['maneuvers']! as List).cast<Map>()) {
        final meters = _number(step['length']) * 1000;
        steps.add(
          RouteStep(
            maneuver: Maneuver.fromValhalla(step['type'] as int),
            instruction: step['instruction'] as String,
            meters: meters,
            duration: _seconds(step['time']),
            position: shape[step['begin_shape_index'] as int],
            pathIndex: path.length + (step['begin_shape_index'] as int),
            spokenEarly: step['verbal_transition_alert_instruction'] as String?,
            spoken: step['verbal_pre_transition_instruction'] as String?,
            spokenAfter: step['verbal_post_transition_instruction'] as String?,
          ),
        );
        if (step['street_names'] case [final String road, ...]) {
          metersByRoad.update(road, (m) => m + meters, ifAbsent: () => meters);
        }
      }
      path.addAll(shape);
    }
    final total = _number(summary['length']) * 1000;
    final roads =
        metersByRoad.entries.where((e) => e.value > total / 5).toList()
          ..sort((a, b) => b.value.compareTo(a.value));
    return RouteOption(
      path: path,
      bounds: GeoBox(
        west: _number(summary['min_lon']),
        south: _number(summary['min_lat']),
        east: _number(summary['max_lon']),
        north: _number(summary['max_lat']),
      ),
      duration: _seconds(summary['time']),
      meters: total,
      steps: steps,
      via: [for (final road in roads.take(2)) road.key],
    );
  }

  static double _number(Object? value) => (value! as num).toDouble();

  static Duration _seconds(Object? value) =>
      Duration(seconds: _number(value).round());
}

/// Decodes a polyline with six decimal digits, the format of Valhalla.
///
/// https://developers.google.com/maps/documentation/utilities/polylinealgorithm
List<Geographic> decodePolyline(String encoded) {
  final points = <Geographic>[];
  var index = 0;
  var lat = 0;
  var lon = 0;

  int next() {
    var result = 0;
    var factor = 1;
    int chunk;
    do {
      chunk = encoded.codeUnitAt(index++) - 63;
      // Multiplied instead of shifted: on the web, shifts are 32 bits wide.
      result += (chunk & 0x1f) * factor;
      factor *= 32;
    } while (chunk >= 0x20);
    return result.isOdd ? -(result ~/ 2) - 1 : result ~/ 2;
  }

  while (index < encoded.length) {
    lat += next();
    lon += next();
    points.add(Geographic(lat: lat / 1e6, lon: lon / 1e6));
  }
  return points;
}
