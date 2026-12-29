import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre/maplibre.dart';
import 'package:maps/links/map_link.dart';
import 'package:maps/places/place.dart';
import 'package:maps/routing/route_plan.dart';

const _church = Place(
  position: Geographic(lon: 13.741622, lat: 51.051961),
  name: 'Café & Kirche, „Über“ 100 %?#+',
  kind: 'place_of_worship',
  osmId: 'W123',
  address: PlaceAddress(street: 'Neumarkt', city: 'Dresden'),
);

void main() {
  // People have links like these in their chats, so they must keep working.
  test('reads links that were sent earlier', () {
    final place = MapLink.find(
      'jjmaps://place?at=51.05196,13.74162,Frauenkirche'
      '&kind=place_of_worship&osm=W123&box=13.7,51,13.8,51.1',
    );
    expect(place, isA<PlaceLink>());
    final read = (place! as PlaceLink).place;
    expect(read.name, 'Frauenkirche');
    expect(read.kind, 'place_of_worship');
    expect(read.osmId, 'W123');
    expect((read.position.lat, read.position.lon), (51.05196, 13.74162));
    expect((read.bounds!.west, read.bounds!.north), (13.7, 51.1));

    final route = MapLink.find(
      'jjmaps://route?by=foot&stop=&stop=51.16625,13.47144,Dom%20zu%20Mei%C3%9Fen',
    );
    expect(route, isA<RouteLink>());
    final RouteLink(:stops, :mode) = route! as RouteLink;
    expect(mode, TravelMode.foot);
    expect(stops.first, isNull);
    expect(stops.last!.name, 'Dom zu Meißen');
  });

  test('a place survives the way through its link', () {
    final url = const PlaceLink(_church).url;
    expect(url, isNot(contains(' ')));
    final read = (MapLink.find(url)! as PlaceLink).place;
    expect(read.name, _church.name);
    expect(read.kind, _church.kind);
    expect(read.osmId, _church.osmId);
    expect(read.position.lat, closeTo(_church.position.lat, 1e-5));
  });

  test('an address travels as the name, a bare spot without one', () {
    const address = Place(
      position: Geographic(lon: 13.7, lat: 51),
      address: PlaceAddress(street: 'Weg 1', city: 'Meißen'),
    );
    final read =
        (MapLink.find(const PlaceLink(address).url)! as PlaceLink).place;
    expect(read.name, 'Weg 1');

    const spot = Place(position: Geographic(lon: -13.7, lat: -51));
    expect(const PlaceLink(spot).url, 'jjmaps://place?at=-51.00000,-13.70000');
  });

  test('never gives away where the sender is', () {
    const link = RouteLink(
      stops: [
        Place.myLocation(Geographic(lon: 13.7373, lat: 51.0504)),
        _church,
      ],
      mode: TravelMode.bicycle,
    );
    expect(
      link.url,
      startsWith('jjmaps://route?by=bicycle&stop=&stop=51.05196,'),
    );
    expect(link.url, isNot(contains('13.7373')));
  });

  test('finds a link inside a message, however it was pasted', () {
    for (final text in [
      'Treffen wir uns hier? jjmaps://place?at=51,13.7 Bis dann',
      // Single-line fields drop line breaks.
      'Frauenkirche, 01067 Dresdenjjmaps://place?at=51,13.7',
      // Some browsers add a slash or change the case.
      'JJMAPS://place/?at=51,13.7',
    ]) {
      expect(MapLink.find(text), isA<PlaceLink>(), reason: text);
    }
  });

  test('rejects what makes no sense', () {
    for (final text in [
      '',
      'Dresden',
      'https://example.org/place?at=51,13.7',
      'jjmaps://',
      'jjmaps://place',
      'jjmaps://place?at=',
      'jjmaps://place?at=51',
      'jjmaps://place?at=91,13.7',
      'jjmaps://place?at=51,181',
      'jjmaps://place?at=NaN,NaN',
      'jjmaps://place?at=Infinity,0',
      'jjmaps://place?at=51,13.7,%FF',
      'jjmaps://route?stop=&stop=',
      'jjmaps://route?stop=51,13.7',
      'jjmaps://route?stop=51,13.7&stop=oops',
      'jjmaps://route?stop=51,13&stop=52,13&stop=53,13',
      'jjmaps://settings?reset=1',
    ]) {
      expect(MapLink.find(text), isNull, reason: text);
    }
  });

  test('keeps a place whose extras are broken, without them', () {
    final link = MapLink.find(
      'jjmaps://place?at=51,13.7,${'x' * 5000}'
      '&kind=<b>&osm=../../etc&box=20,51,10,52&later=1',
    );
    final Place(:name, :kind, :osmId, :bounds) = (link! as PlaceLink).place;
    expect(name, hasLength(200));
    expect((kind, osmId, bounds), (null, null, null));
  });
}
