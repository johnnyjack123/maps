import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../places/place.dart';

/// How places, durations and distances read on screen.
extension PlaceText on Place {
  String label(AppStrings strings) =>
      isMyLocation ? strings.myLocation : title ?? strings.unknownPlace;

  /// "Restaurant", or null for kinds without a translation.
  String? kindLabel(AppStrings strings) =>
      switch (strings.placeKind(kind ?? '')) {
        '' => null,
        final label => label,
      };

  /// Kind and address in one line, for lists.
  String summary(AppStrings strings) => [
    ?kindLabel(strings),
    if (details.isNotEmpty) details.join(', '),
  ].join(' · ');

  String get coordinates =>
      '${position.lat.toStringAsFixed(5)}, ${position.lon.toStringAsFixed(5)}';

  IconData get icon => switch (kind) {
    'restaurant' || 'fast_food' || 'food_court' => Icons.restaurant,
    'cafe' || 'bakery' => Icons.local_cafe_outlined,
    'bar' || 'pub' || 'beer' || 'biergarten' => Icons.sports_bar_outlined,
    'supermarket' ||
    'grocery' ||
    'convenience' ||
    'mall' => Icons.shopping_cart_outlined,
    'station' ||
    'railway_station' ||
    'halt' ||
    'subway' => Icons.train_outlined,
    'tram_stop' => Icons.tram_outlined,
    'bus_stop' || 'bus_station' => Icons.directions_bus_outlined,
    'aerodrome' || 'airport' => Icons.flight,
    'hotel' || 'lodging' || 'hostel' || 'guest_house' => Icons.hotel_outlined,
    'museum' ||
    'gallery' ||
    'attraction' ||
    'castle' ||
    'monument' => Icons.museum_outlined,
    'hospital' || 'clinic' || 'doctors' => Icons.local_hospital_outlined,
    'pharmacy' => Icons.local_pharmacy_outlined,
    'fuel' => Icons.local_gas_station_outlined,
    'park' || 'garden' || 'forest' || 'nature_reserve' => Icons.park_outlined,
    'city' ||
    'town' ||
    'village' ||
    'suburb' ||
    'administrative' => Icons.location_city,
    'street' => Icons.signpost_outlined,
    _ => Icons.place_outlined,
  };
}

String formatDuration(AppStrings strings, Duration duration) {
  // Nobody arrives after zero minutes.
  final minutes = (duration.inSeconds / 60).round().clamp(1, 1 << 30);
  return minutes < 60
      ? strings.durationMinutes(minutes)
      : strings.durationHours(minutes ~/ 60, minutes % 60);
}

String formatDistance(AppStrings strings, double meters) {
  if (meters < 1000) {
    final step = meters < 100 ? 10 : 50;
    final rounded = (meters / step).round() * step;
    if (rounded < 1000) return strings.distanceMeters(rounded);
  }
  final kilometers = meters / 1000;
  final format = NumberFormat.decimalPatternDigits(
    locale: strings.localeName,
    decimalDigits: kilometers < 10 ? 1 : 0,
  );
  return strings.distanceKilometers(format.format(kilometers));
}
