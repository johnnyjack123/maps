import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:maplibre/maplibre.dart';
import 'package:maps/places/photon_client.dart';
import 'package:maps/routing/route_plan.dart';
import 'package:maps/routing/valhalla_client.dart';
import 'package:maps/services/json_client.dart';

import 'fake_services.dart';

const _dresden = Geographic(lon: 13.732, lat: 51.0402);
const _meissen = Geographic(lon: 13.4707, lat: 51.1657);

Matcher _failsWith(ServiceFailure failure) => throwsA(
  isA<ServiceException>().having((e) => e.failure, 'failure', failure),
);

void main() {
  late FakeServices services;
  setUp(() => services = FakeServices());

  group('Photon', () {
    late PhotonClient photon;
    setUp(() => photon = PhotonClient(services.client));

    test('reads names, addresses, kinds and identities', () async {
      final places = await photon.search('dresden haupt', language: 'de');
      final station = places.first;
      expect(station.name, 'Dresden Hauptbahnhof');
      expect(station.kind, 'railway_station');
      expect(station.details, ['Wiener Platz 4', '01069 Dresden']);
      expect(station.osmId, 'W22764481');
      expect(station.position.lat, closeTo(51.0404, 1e-4));
      expect(station.bounds!.south, lessThan(station.bounds!.north));
    });

    test('names cities, streets and bare addresses', () async {
      Map<String, Object?> feature(Map<String, Object?> properties) => {
        'geometry': {
          'type': 'Point',
          'coordinates': [13.7, 51],
        },
        'properties': properties,
      };
      services.answer = (_) => FakeServices.json({
        'features': [
          feature({
            'type': 'city',
            'osm_value': 'city',
            'name': 'Dresden',
            'state': 'Sachsen',
            'country': 'Deutschland',
            'countrycode': 'DE',
          }),
          feature({
            'type': 'house',
            'osm_value': 'yes',
            'street': 'Prager Straße',
            'housenumber': '10',
            'postcode': '01069',
            'city': 'Dresden',
            'countrycode': 'DE',
          }),
          feature({
            'type': 'street',
            'osm_value': 'residential',
            'name': 'Rue de Rivoli',
            'city': 'Paris',
            'country': 'Frankreich',
            'countrycode': 'FR',
          }),
        ],
      });
      final [city, address, street] = await photon.search(
        'abc',
        language: 'de',
      );
      expect((city.title, city.kind), ('Dresden', 'city'));
      expect(city.details, ['Sachsen']);
      expect((address.title, address.kind), ('Prager Straße 10', 'address'));
      expect(address.details, ['01069 Dresden']);
      expect((street.title, street.kind), ('Rue de Rivoli', 'street'));
      expect(street.details, ['Paris', 'Frankreich']);
    });

    test('merges entries for the same place', () async {
      Map<String, Object?> entry(String key, String value, double lat) => {
        'geometry': {
          'type': 'Point',
          'coordinates': [13.7416, lat],
        },
        'properties': {
          'type': 'house',
          'name': 'Frauenkirche',
          'osm_key': key,
          'osm_value': value,
        },
      };
      services.answer = (_) => FakeServices.json({
        'features': [
          entry('emergency', 'fire_detection_system', 51.0519),
          entry('amenity', 'place_of_worship', 51.0520),
          entry('tourism', 'attraction', 51.0520),
          entry('amenity', 'place_of_worship', 48.1386),
        ],
      });
      final places = await photon.search('frauenkirche', language: 'de');
      expect(
        [for (final place in places) (place.kind, place.position.lat)],
        [('place_of_worship', 51.0520), ('place_of_worship', 48.1386)],
      );
    });

    test('asks only once for the same text', () async {
      await photon.search('dresden', language: 'de', near: _dresden);
      await photon.search('dresden', language: 'de', near: _dresden);
      expect(services.requests, hasLength(1));
    });

    test('reverse prefers the place with the known name', () async {
      final place = await photon.reverse(
        _dresden,
        language: 'de',
        name: 'Hoftheater Dresden',
      );
      expect(place!.address.street, 'Hauptstraße 35');
    });
  });

  group('Valhalla', () {
    late ValhallaClient valhalla;
    setUp(() => valhalla = ValhallaClient(services.client));

    Future<List<RouteOption>> route() => valhalla.route(
      [_dresden, _meissen],
      mode: TravelMode.car,
      language: 'de-DE',
    );

    test('reads the routes and their steps, the fastest first', () async {
      final options = await route();
      expect(options, hasLength(3));
      final best = options.first;
      expect([for (final o in options) o.duration.inMinutes], [43, 45, 52]);
      expect(best.meters, closeTo(26385, 1));
      expect(best.via, ['B 6', 'Schweriner Straße']);
      expect(best.steps.first.maneuver, Maneuver.start);
      expect(best.steps.last.maneuver, Maneuver.destination);
      expect(best.path.first.lat, closeTo(_dresden.lat, 0.001));
      expect(best.path.last.lon, closeTo(_meissen.lon, 0.001));

      final body = jsonDecode(services.requests.single.body) as Map;
      expect(body['costing'], 'auto');
      expect(services.requests.single.headers, contains('X-Client-Id'));
    });

    test('tells apart why there is no route', () async {
      for (final (code, failure) in [
        (154, ServiceFailure.tooFar),
        (171, ServiceFailure.noRoute),
        (442, ServiceFailure.noRoute),
        (199, ServiceFailure.unexpected),
      ]) {
        services.answer = (_) => FakeServices.json({'error_code': code}, 400);
        await expectLater(route(), _failsWith(failure), reason: '$code');
      }
      services.answer = (_) => http.Response('slow down', 429);
      await expectLater(route(), _failsWith(ServiceFailure.busy));
      services.answer = (_) => throw http.ClientException('no network');
      await expectLater(route(), _failsWith(ServiceFailure.offline));
      services.answer = (_) => http.Response('<html>', 200);
      await expectLater(route(), _failsWith(ServiceFailure.unexpected));
    });

    test('decodes negative and large coordinates', () {
      // The example of the format's documentation, read with six digits.
      final points = decodePolyline('_p~iF~ps|U_ulLnnqC_mqNvxq`@');
      expect(
        [for (final p in points) (p.lat, p.lon)],
        [(3.85, -12.02), (4.07, -12.095), (4.3252, -12.6453)],
      );
    });
  });
}
