import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:maplibre/maplibre.dart';

import '../l10n/app_strings.dart';
import '../location/latest_stream.dart';
import '../location/location_controller.dart';
import '../routing/route_plan.dart';
import '../services/json_client.dart';
import 'announcer.dart';
import 'guidance_device.dart';
import 'route_tracker.dart';

enum NavigationStatus {
  /// There is no position that is exact enough.
  waiting,
  onRoute,
  offRoute,
  arrived,
}

/// Plans a new route from [from] to the same destination. [heading] is the
/// direction of travel, if known.
typedef Reroute = Future<RouteOption> Function(
  Geographic from, {
  double? heading,
});

/// Guides somebody along a route, from the start until the destination.
class Navigation extends ChangeNotifier {
  Navigation({
    required RouteOption route,
    required this.mode,
    required Stream<DeviceLocation> locations,
    required this._reroute,
    required this._device,
    required this._strings,
    required String language,
    this._onArrived,
  }) {
    _follow(route);
    _restartSignalTimer();
    _subscription = locations.listen(_onLocation);
    unawaited(_prepareVoice(language));
  }

  final TravelMode mode;
  final Reroute _reroute;
  final GuidanceDevice _device;
  final AppStrings _strings;
  final VoidCallback? _onArrived;

  late final StreamSubscription<DeviceLocation> _subscription;
  late RouteTracker _tracker;
  late Announcer _announcer;

  RouteOption get route => _tracker.route;

  NavigationStatus get status => _status;
  NavigationStatus _status = NavigationStatus.waiting;

  /// Null until the first position on the route, and after a new route.
  RouteProgress? get progress => _progress;
  RouteProgress? _progress;

  /// Why there is no new route after leaving the old one.
  ServiceFailure? get failure => _failure;
  ServiceFailure? _failure;

  /// Whether the map moves along. It stops once the user moves the map.
  bool get isFollowing => _isFollowing;
  bool _isFollowing = true;

  /// Null while it is unknown, and on platforms without announcements.
  bool? get canSpeak => _canSpeak;
  bool? _canSpeak;
  bool _isVoiceReady = false;

  bool get isMuted => _isMuted;
  bool _isMuted = false;

  /// Where the map shows the user: on the route if they are on it.
  UserLocation? get position => _positions.last;
  Stream<UserLocation> get positions => _positions.stream;
  final _positions = LatestStream<UserLocation>();

  /// Positions that are less exact than this say nothing about the street.
  static const _maxInaccuracy = 100.0;

  /// How long the last good position counts.
  static const _signalTimeout = Duration(seconds: 12);

  /// How many positions in a row have to be off the route. A single one is
  /// mostly a reflection between houses.
  static const _offRouteCount = 4;

  /// The shortest time between two requests for a new route. The server is
  /// shared by all users of the app, so each failure doubles it, up to two
  /// minutes.
  static const _reroutePause = Duration(seconds: 15);

  static const _arrivalMeters = 25.0;

  Timer? _signalTimer;
  Timer? _rerouteTimer;
  DeviceLocation? _last;
  int _misses = 0;
  int _failedReroutes = 0;
  bool _isRerouting = false;
  bool _isDisposed = false;

  void toggleMuted() {
    _isMuted = !_isMuted;
    if (_isMuted) unawaited(_device.hush());
    notifyListeners();
  }

  set isFollowing(bool value) {
    if (_isFollowing == value) return;
    _isFollowing = value;
    notifyListeners();
  }

  void _follow(RouteOption route) {
    _tracker = RouteTracker(route, mode: mode);
    _announcer = Announcer(route, mode: mode, strings: _strings);
    _progress = null;
    _misses = 0;
  }

  Future<void> _prepareVoice(String language) async {
    final canSpeak = await _device.begin(language);
    if (_isDisposed) return;
    _canSpeak = canSpeak;
    _isVoiceReady = true;
    notifyListeners();
  }

  void _onLocation(DeviceLocation location) {
    if (_status == NavigationStatus.arrived) return;
    if ((location.accuracy ?? 0) > _maxInaccuracy) return;
    _restartSignalTimer();
    final isFirst = _last == null;
    _last = location;
    final progress = _tracker.locate(location);
    if (progress == null) {
      _positions.add(location);
      _misses++;
      // Navigation may begin somewhere else than the planned route.
      if (_misses >= _offRouteCount || isFirst) _leaveRoute();
    } else {
      _misses = 0;
      _progress = progress;
      _positions.add(
        UserLocation(
          position: progress.position,
          heading: progress.heading,
          accuracy: location.accuracy,
          timestamp: location.timestamp,
        ),
      );
      _stayOnRoute(progress, location.speed);
    }
    notifyListeners();
  }

  void _stayOnRoute(RouteProgress progress, double speed) {
    _failure = null;
    if (progress.metersLeft <= _arrivalMeters) {
      _status = NavigationStatus.arrived;
      _signalTimer?.cancel();
      _say(_strings.navigationArrived);
      unawaited(_device.end());
      _onArrived?.call();
      return;
    }
    _status = NavigationStatus.onRoute;
    // The first announcement waits for the voice.
    if (!_isVoiceReady) return;
    if (_announcer.next(progress, speed: speed) case final text?) _say(text);
  }

  void _leaveRoute() {
    _status = NavigationStatus.offRoute;
    if (_isRerouting || _rerouteTimer != null) return;
    unawaited(_loadNewRoute());
  }

  Future<void> _loadNewRoute() async {
    final from = _last!;
    _isRerouting = true;
    var pause = _reroutePause;
    try {
      final route = await _reroute(from.position, heading: from.heading);
      if (_isDisposed || _status == NavigationStatus.arrived) return;
      _failedReroutes = 0;
      _failure = null;
      _follow(route);
      _onLocation(_last!);
    } on ServiceException catch (error) {
      if (_isDisposed) return;
      _failure = error.failure;
      pause *= pow(2, min(_failedReroutes++, 3));
      notifyListeners();
    } finally {
      _isRerouting = false;
    }
    _rerouteTimer = Timer(pause, () {
      _rerouteTimer = null;
      if (_status == NavigationStatus.offRoute) _leaveRoute();
    });
  }

  void _restartSignalTimer() {
    _signalTimer?.cancel();
    _signalTimer = Timer(_signalTimeout, () {
      _status = NavigationStatus.waiting;
      notifyListeners();
    });
  }

  void _say(String text) {
    if (!_isMuted) unawaited(_device.speak(text));
  }

  @override
  void dispose() {
    _isDisposed = true;
    _signalTimer?.cancel();
    _rerouteTimer?.cancel();
    unawaited(_subscription.cancel());
    unawaited(_positions.close());
    unawaited(_device.hush());
    unawaited(_device.end());
    super.dispose();
  }
}
