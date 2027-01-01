import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:maplibre/maplibre.dart';
import 'package:maps/app/maps_session.dart';
import 'package:maps/links/map_link.dart';
import 'package:maps/location/location_controller.dart';
import 'package:maps/navigation/navigation.dart';
import 'package:maps/places/place.dart';
import 'package:maps/places/place_search.dart';
import 'package:maps/routing/route_draft.dart';
import 'package:maps/routing/route_plan.dart';
import 'package:maps/services/json_client.dart';

import 'fake_services.dart';

const _here = Geographic(lon: 13.7, lat: 51);
const _museum = Place(
  position: Geographic(lon: 13.4707, lat: 51.1657),
  name: 'Museum',
  kind: 'museum',
  address: PlaceAddress(street: 'Weg 1', city: 'Meißen'),
);

void main() {
  late FakeServices services;
  setUp(() => services = FakeServices());

  testWidgets('typing sends one request after a pause', (tester) async {
    final session = services.session()..openSearch(const ExploreTarget());
    for (final text in ['d', 'dr', 'dre', 'dres', 'dresden']) {
      session.search.type(text);
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(services.requests, isEmpty);
    await tester.pump(PlaceSearch.typingPause);
    await tester.pump();
    expect(services.requests, hasLength(1));
    expect(session.search.results, isNotEmpty);
  });

  test('a late answer does not replace a newer one', () async {
    final slow = Completer<http.Response>();
    services.answer = (request) => request.url.query.contains('q=old')
        ? slow.future
        : FakeServices.fixture('photon_search');
    final search = services.session().search..type('old');
    final first = search.submit();
    search.type('new');
    await search.submit();
    expect(search.results, hasLength(5));
    slow.complete(FakeServices.json({'features': <Object>[]}));
    await first;
    expect(search.results, hasLength(5));
  });

  test('a place from the map gets its address afterwards', () async {
    final session = services.session()
      ..tapMap(_here, const Place(position: _here, name: 'Dresden Hbf'));
    expect(session.place!.name, 'Dresden Hbf');
    expect(session.addressStatus, AddressStatus.loading);
    await pumpEventQueue();
    expect(session.addressStatus, AddressStatus.known);
    expect(session.place!.address.street, 'Wiener Platz 4');
    expect(session.place!.osmId, 'N25397500');
  });

  test('a route asks for the missing start, then loads', () async {
    final session = services.session()
      ..showPlace(_museum)
      ..openRoute(destination: _museum);
    expect(session.target, const StopTarget(0));
    expect(services.requests, isEmpty);

    session.tapMap(_here, null);
    expect(session.target, isNull);
    expect(session.route!.status, RouteStatus.loading);
    await pumpEventQueue();
    expect(session.route!.status, RouteStatus.ready);
    expect(session.focus.value, isA<FocusRoute>());

    session.selectOption(1);
    expect(session.route!.option, same(session.route!.options[1]));
  });

  test('a known position is the start of a route', () async {
    final session = services.session(
      location: FakeLocation(position: _here, status: LocationStatus.on),
    )..openRoute(destination: _museum);
    expect(session.route!.stops.first!.isMyLocation, isTrue);
    expect(session.route!.status, RouteStatus.loading);
    await pumpEventQueue();
  });

  test('going back to a way of travel costs no request', () async {
    final session = services.session(
      location: FakeLocation(position: _here, status: LocationStatus.on),
    )..openRoute(destination: _museum);
    await pumpEventQueue();
    session.setMode(TravelMode.foot);
    await pumpEventQueue();
    session.setMode(TravelMode.car);
    expect(session.route!.status, RouteStatus.ready);
    expect(services.requests, hasLength(2));
  });

  test('back leads from the suggestions to the route to the place', () async {
    final session = services.session()
      ..showPlace(_museum)
      ..openRoute(destination: _museum)
      ..back();
    expect((session.target, session.route != null), (null, true));
    session.back();
    expect((session.route, session.place), (null, _museum));
    session.back();
    expect(session.canGoBack, isFalse);
  });

  test('closing a route ignores its late answer', () async {
    final session = services.session(
      location: FakeLocation(position: _here, status: LocationStatus.on),
    )..openRoute(destination: _museum);
    session.closeRoute();
    await pumpEventQueue();
    expect(session.route, isNull);
  });

  test('a refused position keeps the field open and says why', () async {
    final location = FakeLocation()..answerStatus = LocationStatus.denied;
    final session = services.session(location: location)
      ..openRoute(destination: _museum);
    await session.chooseMyLocation();
    expect(session.target, const StopTarget(0));
    expect(location.status, LocationStatus.denied);
  });

  test('a failed route can be tried again', () async {
    services.answer = (_) => http.Response('', 503);
    final session = services.session(
      location: FakeLocation(position: _here, status: LocationStatus.on),
    )..openRoute(destination: _museum);
    await pumpEventQueue();
    expect(session.route!.failure, ServiceFailure.busy);
    services.answer = null;
    await session.loadRoute();
    expect(session.route!.status, RouteStatus.ready);
  });

  test('taps never close a finished route', () async {
    final session = services.session(
      location: FakeLocation(position: _here, status: LocationStatus.on),
    )..openRoute(destination: _museum);
    await pumpEventQueue();
    session
      ..tapMap(_here, null)
      ..tapMap(_here, _museum)
      ..pinMap(_here);
    expect(session.route!.status, RouteStatus.ready);
  });

  test('a link to a place replaces a route and finds the address', () async {
    final session = services.session(
      location: FakeLocation(position: _here, status: LocationStatus.on),
    )..openRoute(destination: _museum);
    session.openLink(MapLink.find('jjmaps://place?at=51.04,13.73,Hbf')!);
    expect((session.route, session.place!.name), (null, 'Hbf'));
    await pumpEventQueue();
    expect(session.route, isNull);
    expect(session.addressStatus, AddressStatus.known);
    expect(session.place!.address.isEmpty, isFalse);
  });

  test('a link to a route starts where its reader is', () async {
    const url = 'jjmaps://route?by=foot&stop=&stop=51.16,13.47,Dom';
    final session = services.session(
      location: FakeLocation(position: _here, status: LocationStatus.on),
    )..openLink(MapLink.find(url)!);
    expect(session.route!.mode, TravelMode.foot);
    expect(session.route!.stops.first!.position, _here);
    await pumpEventQueue();
    expect(session.route!.status, RouteStatus.ready);

    final unknown = services.session()..openLink(MapLink.find(url)!);
    expect(unknown.target, const StopTarget(0));
    expect(unknown.route!.stops.last!.name, 'Dom');
  });

  test('a pasted link opens instead of being searched for', () async {
    final session = services.session()..openSearch(const ExploreTarget());
    expect(session.type('Dom jjmaps://place?at=51.16,13.47,Dom'), isTrue);
    expect((session.target, session.place!.name), (null, 'Dom'));
    await pumpEventQueue();
    expect(services.requests.single.url.path, '/reverse');

    // In a field of the route it fills that field.
    session.openRoute(destination: _museum);
    expect(session.target, const StopTarget(0));
    session.type('jjmaps://place?at=51,13.7,Start');
    expect(session.route!.stops.first!.name, 'Start');
    expect(session.route!.stops.last, _museum);
    await pumpEventQueue();
  });

  group('navigation', () {
    late FakeLocation location;
    late FakeDevice device;

    /// A session with a route that starts where the device is.
    Future<MapsSession> plan() async {
      location = FakeLocation(position: _here, status: LocationStatus.on);
      device = FakeDevice();
      final session = services.session(location: location, device: device)
        ..openRoute(destination: _museum);
      await pumpEventQueue();
      return session;
    }

    test('follows the device closely until it ends', () async {
      final session = await plan();
      expect(await session.startNavigation(), isTrue);
      expect(location.tracking, isNotNull);
      expect(session.navigation!.route, session.route!.option);
      // The map is for looking at the way only.
      session
        ..tapMap(_here, _museum)
        ..selectOption(1);
      expect((session.place, session.route!.selected), (null, 0));

      session.back();
      expect(session.navigation, isNull);
      expect(session.route!.status, RouteStatus.ready);
      expect(session.focus.value, isA<FocusRoute>());
      expect(location.tracking, isNull);
      expect(device.isScreenKeptOn, isFalse);
    });

    test('a position beside the route plans a new one from there', () async {
      final session = await plan();
      session.selectOption(1);
      await session.startNavigation();
      const elsewhere = Geographic(lon: 13.9, lat: 51.2);
      location.moveTo(
        const DeviceLocation(position: elsewhere, heading: 90.4, speed: 9),
      );
      await pumpEventQueue();
      final body = jsonDecode(services.requests.last.body) as Map;
      expect(body['alternates'], 0);
      expect(body['locations'], [
        {'lat': 51.2, 'lon': 13.9, 'heading': 90},
        {'lat': _museum.position.lat, 'lon': _museum.position.lon},
      ]);
      expect(session.route!.stops.first!.position, elsewhere);
      expect(session.route!.stops.last, _museum);
      expect(session.navigation!.route, session.route!.option);
      session.endNavigation();
    });

    test('needs the position of the device', () async {
      final session =
          services.session(
            location: location = FakeLocation()
              ..answerStatus = LocationStatus.denied,
          )..openLink(
            MapLink.find(
              'jjmaps://route?by=car&stop=51,13.7,Hier&stop=51.16,13.47,Dom',
            )!,
          );
      await pumpEventQueue();
      expect(await session.startNavigation(), isFalse);
      expect(session.navigation, isNull);
      expect(session.isStartingNavigation, isFalse);
      expect(location.tracking, isNull);
    });

    test('a link ends it', () async {
      final session = await plan();
      await session.startNavigation();
      session.openLink(MapLink.find('jjmaps://place?at=51.04,13.73,Hbf')!);
      expect((session.navigation, session.route), (null, null));
      expect(location.tracking, isNull);
      await pumpEventQueue();
    });

    test('arriving gives the battery a rest', () async {
      final session = await plan();
      await session.startNavigation();
      location.moveTo(
        DeviceLocation(position: session.route!.option!.path.last),
      );
      await pumpEventQueue();
      expect(session.navigation!.status, NavigationStatus.arrived);
      expect(location.tracking, isNull);
      expect(device.isScreenKeptOn, isFalse);
      session.back();
    });
  });
}
