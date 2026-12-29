import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:maplibre/maplibre.dart';
import 'package:maps/app/maps_session.dart';
import 'package:maps/location/location_controller.dart';
import 'package:maps/places/photon_client.dart';
import 'package:maps/routing/valhalla_client.dart';
import 'package:maps/services/json_client.dart';

/// Answers with recorded responses of the real servers.
class FakeServices {
  final requests = <http.Request>[];

  /// Overrides the recorded answer, or fails by throwing.
  FutureOr<http.Response> Function(http.Request request)? answer;

  late final client = JsonClient(
    MockClient((request) async {
      requests.add(request);
      if (answer case final answer?) return answer(request);
      return fixture(
        request.url.path == '/route' ? 'valhalla_route' : 'photon_search',
      );
    }),
  );

  static http.Response fixture(String name) => http.Response.bytes(
    File('test/fixtures/$name.json').readAsBytesSync(),
    200,
  );

  static http.Response json(Object body, [int status = 200]) =>
      http.Response.bytes(utf8.encode(jsonEncode(body)), status);

  MapsSession session({FakeLocation? location}) => MapsSession(
    places: PhotonClient(client),
    routes: ValhallaClient(client),
    location: location ?? FakeLocation(),
  );
}

class FakeLocation extends LocationController {
  FakeLocation({this.position, this.status = LocationStatus.off});

  @override
  Geographic? position;

  @override
  LocationStatus status;

  /// What the device answers once the app asks.
  Geographic? answer;
  LocationStatus answerStatus = LocationStatus.on;

  @override
  Future<Geographic?> locate() async {
    status = answerStatus;
    position = answer;
    notifyListeners();
    return position;
  }
}
