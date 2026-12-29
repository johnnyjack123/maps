import 'package:flutter/foundation.dart';
import 'package:maplibre/maplibre.dart';

/// Anything a user can search for, tap on or route to.
@immutable
class Place {
  const Place({
    required this.position,
    this.name,
    this.kind,
    this.address = const PlaceAddress(),
    this.bounds,
    this.osmId,
    this.isMyLocation = false,
  });

  const Place.myLocation(this.position)
    : name = null,
      kind = null,
      address = const PlaceAddress(),
      bounds = null,
      osmId = null,
      isMyLocation = true;

  final Geographic position;

  /// Null for a bare address or a spot on the map.
  final String? name;

  /// An OpenStreetMap value such as `restaurant`, or `street` and `address`.
  final String? kind;

  final PlaceAddress address;

  /// The extent of places larger than a point, such as cities.
  final GeoBox? bounds;

  /// The OpenStreetMap object, such as `N25397500`, if known.
  final String? osmId;

  final bool isMyLocation;

  /// The name, else the address, else null for an unknown spot.
  String? get title => name ?? address.street ?? address.city;

  /// What tells this place apart from others with the same [title].
  List<String> get details => [
    if (name != null && address.street != null && address.street != name)
      address.street!,
    if (address.cityLine case final city? when address.city != title) city,
    if (address.city == null || address.city == title)
      if (address.state case final state? when state != title) state,
    if (address.country case final country?
        when country != title && (address.isAbroad || address.city == null))
      country,
  ];

  /// This place with the address of [found], keeping what the map said.
  Place withAddressOf(Place found) => Place(
    position: position,
    name: name,
    kind: kind,
    address: found.address,
    bounds: bounds,
    osmId: osmId ?? (found.name == name ? found.osmId : null),
  );

  @override
  bool operator ==(Object other) =>
      other is Place &&
      position == other.position &&
      name == other.name &&
      kind == other.kind &&
      address == other.address &&
      isMyLocation == other.isMyLocation;

  @override
  int get hashCode => Object.hash(position, name, kind, address, isMyLocation);
}

@immutable
class PlaceAddress {
  const PlaceAddress({
    this.street,
    this.postcode,
    this.district,
    this.city,
    this.state,
    this.country,
    this.countryCode,
  });

  /// Street and house number.
  final String? street;
  final String? postcode;
  final String? district;
  final String? city;
  final String? state;
  final String? country;

  /// Upper-case ISO 3166-1 code.
  final String? countryCode;

  bool get isEmpty => street == null && city == null && country == null;

  bool get isAbroad => countryCode != null && countryCode != 'DE';

  String? get cityLine => switch ((postcode, city)) {
    (final postcode?, final city?) => '$postcode $city',
    (_, final city) => city,
  };

  @override
  bool operator ==(Object other) =>
      other is PlaceAddress &&
      street == other.street &&
      postcode == other.postcode &&
      district == other.district &&
      city == other.city &&
      state == other.state &&
      country == other.country;

  @override
  int get hashCode =>
      Object.hash(street, postcode, district, city, state, country);
}
