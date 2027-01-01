import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:maplibre/maplibre.dart';
import 'package:maps/app/maps_session.dart';
import 'package:maps/location/location_controller.dart';
import 'package:maps/navigation/guidance_device.dart';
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

  MapsSession session({FakeLocation? location, FakeDevice? device}) =>
      MapsSession(
        places: PhotonClient(client),
        routes: ValhallaClient(client),
        location: location ?? FakeLocation(),
        device: device ?? FakeDevice(),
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

  /// Null unless the app tracks the device closely.
  TrackingNotice? tracking;

  @override
  Future<void> startTracking(TrackingNotice notice) async => tracking = notice;

  @override
  Future<void> stopTracking() async => tracking = null;

  /// Moves the device.
  void moveTo(DeviceLocation location) {
    status = LocationStatus.on;
    position = location.position;
    report(location);
  }

  @override
  Future<Geographic?> locate() async {
    if (status == LocationStatus.on) return position;
    status = answerStatus;
    position = answer;
    notifyListeners();
    return position;
  }
}

/// Remembers what was said instead of saying it.
class FakeDevice extends GuidanceDevice {
  FakeDevice({this.canSpeak = true});

  final bool? canSpeak;
  final spoken = <String>[];
  bool isScreenKeptOn = false;

  @override
  Future<bool?> begin(String language) async {
    isScreenKeptOn = true;
    return canSpeak;
  }

  @override
  Future<void> speak(String text) async => spoken.add(text);

  @override
  Future<void> hush() async {}

  @override
  Future<void> end() async => isScreenKeptOn = false;
}
