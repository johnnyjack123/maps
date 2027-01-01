import 'dart:async';
import 'dart:ui' show Locale;

import 'package:flutter/foundation.dart';
import 'package:maplibre/maplibre.dart';

import '../l10n/app_strings.dart';
import '../links/map_link.dart';
import '../location/location_controller.dart';
import '../navigation/guidance_device.dart';
import '../navigation/navigation.dart';
import '../places/photon_client.dart';
import '../places/place.dart';
import '../places/place_search.dart';
import '../routing/route_draft.dart';
import '../routing/route_plan.dart';
import '../routing/valhalla_client.dart';
import '../services/json_client.dart';

/// The text field that suggestions are for.
@immutable
sealed class SearchTarget {
  const SearchTarget();
}

/// The main search field.
final class ExploreTarget extends SearchTarget {
  const ExploreTarget();
}

/// The field of the stop [index] of the route.
final class StopTarget extends SearchTarget {
  const StopTarget(this.index);

  final int index;

  @override
  bool operator ==(Object other) => other is StopTarget && index == other.index;

  @override
  int get hashCode => index.hashCode;
}

enum AddressStatus { known, loading, failed }

/// What the map should bring into view.
sealed class MapFocus {
  const MapFocus();
}

final class FocusPlace extends MapFocus {
  const FocusPlace(this.place, {this.keepView = false});

  final Place place;

  /// Only move the map if the place is hidden, as after a tap on it.
  final bool keepView;
}

final class FocusRoute extends MapFocus {
  const FocusRoute(this.bounds);

  final GeoBox bounds;
}

final class FocusStep extends MapFocus {
  const FocusStep(this.position);

  final Geographic position;
}

/// Everything the page shows besides the map itself; see docs/ui-plan.md.
class MapsSession extends ChangeNotifier {
  MapsSession({
    required this._places,
    required this._routes,
    required this.location,
    required this._device,
    this.language = 'de',
    this.stepLanguage = 'de-DE',
  }) : search = PlaceSearch(_places, language: language);

  final PhotonClient _places;
  final ValhallaClient _routes;
  final LocationController location;
  final GuidanceDevice _device;
  final PlaceSearch search;
  final String language;
  final String stepLanguage;

  /// Requests to move the map. Listeners act once per notification.
  final ValueNotifier<MapFocus?> focus = ValueNotifier(null);

  /// The field that shows suggestions, or null while nobody is searching.
  SearchTarget? get target => _target;
  SearchTarget? _target;

  /// Whether the next tap on the map fills [target]. Phones hide the
  /// suggestions meanwhile, which otherwise cover the map.
  bool get isPicking => _isPicking;
  bool _isPicking = false;

  Place? get place => _place;
  Place? _place;

  AddressStatus get addressStatus => _addressStatus;
  AddressStatus _addressStatus = AddressStatus.known;

  RouteDraft? get route => _route;
  RouteDraft? _route;

  int _addressRequest = 0;
  int _routeRequest = 0;
  final _routeCache = <(TravelMode, List<Geographic>), List<RouteOption>>{};
  static const _maxCachedRoutes = 30;

  bool get canGoBack => _target != null || _route != null || _place != null;

  /// Undoes one level: navigation, suggestions, then the route, then the place.
  void back() {
    if (_navigation != null) {
      endNavigation();
    } else if (_target != null) {
      closeSearch();
    } else if (_route != null) {
      closeRoute();
    } else if (_place != null) {
      closePlace();
    }
  }

  // Search

  /// Handles [text] from a search field: a link that was pasted opens at once
  /// and returns true, anything else is searched for.
  bool type(String text) {
    final link = MapLink.find(text);
    if (link == null) {
      search.type(text);
      return false;
    }
    if (link case PlaceLink(:final place)) {
      choose(place);
    } else {
      openLink(link);
    }
    return true;
  }

  void openSearch(SearchTarget target) {
    if (_target == target && !_isPicking) return;
    _setTarget(target);
    notifyListeners();
  }

  void pickOnMap() {
    if (_target == null) return;
    _isPicking = true;
    notifyListeners();
  }

  void _setTarget(SearchTarget? target) {
    _target = target;
    _isPicking = false;
    search.clear();
  }

  void closeSearch() {
    if (_target == null) return;
    _setTarget(null);
    notifyListeners();
  }

  /// Picks the highlighted suggestion.
  Future<void> submitSearch() async {
    final target = _target;
    final place = await search.submit();
    if (place != null && target == _target) choose(place);
  }

  /// Uses [place] for the field that is being searched for.
  void choose(Place place) {
    switch (_target) {
      case StopTarget(:final index):
        _setStop(index, place);
      case ExploreTarget() || null:
        showPlace(place);
    }
  }

  Future<void> chooseMyLocation() async {
    final target = _target;
    final position = await location.locate();
    if (position != null && target != null && target == _target) {
      choose(Place.myLocation(position));
    }
  }

  // Map

  /// Handles a tap on [place], or on [position] where the map shows nothing.
  void tapMap(Geographic position, Place? place) {
    if (_navigation != null) return;
    if (_target case StopTarget()) {
      choose(place ?? Place(position: position));
    } else if (_route != null) {
      return;
    } else if (place != null) {
      showPlace(place, fromMap: true);
    } else if (_target != null) {
      closeSearch();
    } else {
      closePlace();
    }
  }

  /// Drops a pin at [position].
  void pinMap(Geographic position) {
    if (_route != null && _target is! StopTarget) return;
    tapMap(position, Place(position: position));
  }

  // Place

  void showPlace(Place place, {bool fromMap = false}) {
    _setTarget(null);
    _place = place;
    focus.value = FocusPlace(place, keepView: fromMap);
    if (place.address.isEmpty && _addressLayer(place) != null) {
      unawaited(loadAddress());
    } else {
      _addressRequest++;
      _addressStatus = AddressStatus.known;
      notifyListeners();
    }
  }

  void closePlace() {
    if (_place == null) return;
    _addressRequest++;
    _place = null;
    notifyListeners();
  }

  /// Looks up the address of [place], which the map itself doesn't know.
  Future<void> loadAddress() async {
    final place = _place;
    if (place == null) return;
    final request = ++_addressRequest;
    _addressStatus = AddressStatus.loading;
    notifyListeners();
    try {
      final layer = _addressLayer(place)!;
      final found = await _places.reverse(
        place.position,
        language: language,
        name: place.name,
        layer: layer.isEmpty ? null : layer,
      );
      if (request != _addressRequest) return;
      if (found != null) _place = place.withAddressOf(found);
      _addressStatus = AddressStatus.known;
    } on ServiceException {
      if (request != _addressRequest) return;
      _addressStatus = AddressStatus.failed;
    }
    notifyListeners();
  }

  /// The Photon layer that knows where [place] is: empty for any, null if
  /// there is nothing to look up. The closest house says little about a city.
  static String? _addressLayer(Place place) => switch (place.kind) {
    'country' || 'state' || 'province' => null,
    'city' || 'town' || 'village' || 'hamlet' => 'city',
    'suburb' || 'quarter' || 'neighbourhood' || 'borough' => 'district',
    _ => '',
  };

  // Links

  /// Shows what [link] leads to instead of the current place and route.
  void openLink(MapLink link) {
    _stopNavigation();
    _routeRequest++;
    _route = null;
    switch (link) {
      case PlaceLink(:final place):
        showPlace(place);
      case RouteLink(:final stops, :final mode):
        _addressRequest++;
        _place = null;
        _lastMode = mode;
        _planRoute(stops);
    }
  }

  // Route

  /// Plans a route to [destination], from the user's position if it is known.
  void openRoute({Place? destination}) => _planRoute([null, destination]);

  /// Plans a route along [stops], with the user's position, if it is known, in
  /// place of the first empty one.
  void _planRoute(List<Place?> stops) {
    final here = location.position;
    final empty = stops.indexOf(null);
    _route = RouteDraft(
      stops: [
        for (final (index, stop) in stops.indexed)
          index == empty && here != null ? Place.myLocation(here) : stop,
      ],
      mode: _lastMode,
    );
    _continueRoute();
  }

  TravelMode _lastMode = TravelMode.car;

  void closeRoute() {
    _routeRequest++;
    _route = null;
    _setTarget(null);
    if (_place case final place?) focus.value = FocusPlace(place);
    notifyListeners();
  }

  void swapStops() {
    final route = _route!;
    _route = route.edit(stops: route.stops.reversed.toList());
    _continueRoute();
  }

  void setMode(TravelMode mode) {
    final route = _route!;
    if (route.mode == mode) return;
    _lastMode = mode;
    _route = route.edit(mode: mode);
    _continueRoute();
  }

  void selectOption(int index) {
    final route = _route!;
    if (_navigation != null ||
        route.selected == index ||
        index >= route.options.length) {
      return;
    }
    _route = route.ready(route.options, selected: index);
    notifyListeners();
  }

  void showStep(RouteStep step) => focus.value = FocusStep(step.position);

  void _setStop(int index, Place place) {
    final route = _route!;
    _route = route.edit(stops: [...route.stops]..[index] = place);
    _continueRoute();
  }

  /// Asks for the next missing stop, or for the route if none is missing.
  void _continueRoute() {
    final route = _route!;
    _routeRequest++;
    if (route.firstEmptyStop case final index?) {
      _setTarget(StopTarget(index));
      notifyListeners();
    } else {
      _setTarget(null);
      unawaited(loadRoute());
    }
  }

  Future<void> loadRoute() async {
    final route = _route!;
    final request = ++_routeRequest;
    final stops = [for (final stop in route.stops) stop!.position];
    final cached = _routeCache.entries
        .where((e) => e.key.$1 == route.mode && listEquals(e.key.$2, stops))
        .firstOrNull;
    if (cached != null) return _showRoutes(route, cached.value);
    _route = route.loading();
    notifyListeners();
    try {
      final options = await _routes.route(
        stops,
        mode: route.mode,
        language: stepLanguage,
      );
      if (_routeCache.length >= _maxCachedRoutes) {
        _routeCache.remove(_routeCache.keys.first);
      }
      _routeCache[(route.mode, stops)] = options;
      if (request == _routeRequest) _showRoutes(route, options);
    } on ServiceException catch (error) {
      if (request != _routeRequest) return;
      _route = route.failed(error.failure);
      notifyListeners();
    }
  }

  void _showRoutes(RouteDraft route, List<RouteOption> options) {
    _route = route.ready(options);
    focus.value = FocusRoute(options.first.bounds);
    notifyListeners();
  }

  // Navigation

  /// The running navigation along [route]. It reports its own changes.
  Navigation? get navigation => _navigation;
  Navigation? _navigation;

  bool get isStartingNavigation => _isStartingNavigation;
  bool _isStartingNavigation = false;

  late final _strings = lookupAppStrings(Locale(language));

  /// Starts to guide the user along the selected route. Returns false if the
  /// position of the device is missing; the status of [location] says why.
  Future<bool> startNavigation() async {
    final route = _route!;
    if (_isStartingNavigation) return true;
    _isStartingNavigation = true;
    notifyListeners();
    final position = await location.locate();
    _isStartingNavigation = false;
    if (position == null || !identical(route, _route) || _target != null) {
      notifyListeners();
      return position != null;
    }
    unawaited(
      location.startTracking((
        title: _strings.navigationNotice,
        text: _strings.navigationNoticeText,
      )),
    );
    _navigation = Navigation(
      route: route.option!,
      mode: route.mode,
      locations: location.positions,
      reroute: _reroute,
      device: _device,
      strings: _strings,
      language: stepLanguage,
      onArrived: () => unawaited(location.stopTracking()),
    );
    notifyListeners();
    return true;
  }

  /// Goes back to the route.
  void endNavigation() {
    if (_navigation == null) return;
    _stopNavigation();
    focus.value = FocusRoute(_route!.option!.bounds);
    notifyListeners();
  }

  void _stopNavigation() {
    if (_navigation == null) return;
    _navigation!.dispose();
    _navigation = null;
    unawaited(location.stopTracking());
  }

  Future<RouteOption> _reroute(Geographic from, {double? heading}) async {
    final navigation = _navigation;
    final draft = _route!.edit(
      stops: [Place.myLocation(from), ..._route!.stops.skip(1)],
    );
    final options = await _routes.route(
      [for (final stop in draft.stops) stop!.position],
      mode: draft.mode,
      language: stepLanguage,
      heading: heading,
      alternatives: false,
    );
    if (navigation == _navigation) {
      _route = draft.ready(options);
      notifyListeners();
    }
    return options.first;
  }

  @override
  void dispose() {
    _stopNavigation();
    _addressRequest++;
    _routeRequest++;
    search.dispose();
    focus.dispose();
    super.dispose();
  }
}
