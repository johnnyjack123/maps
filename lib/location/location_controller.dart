import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:maplibre/maplibre.dart' hide Position;

import 'latest_stream.dart';

enum LocationStatus { off, searching, on, denied, disabled, unavailable }

/// A location with the [speed] of the device, in meters per second.
class DeviceLocation extends UserLocation {
  const DeviceLocation({
    required super.position,
    super.accuracy,
    super.heading,
    super.timestamp,
    this.speed = 0,
  });

  final double speed;
}

/// What the notification says that Android shows while the app may use the
/// location in the background.
typedef TrackingNotice = ({String title, String text});

/// Follows the position of the device once the user asks for it.
class LocationController extends ChangeNotifier {
  LocationStatus get status => _status;
  LocationStatus _status = LocationStatus.off;

  Geographic? get position => _locations.last?.position;
  final _locations = LatestStream<DeviceLocation>();

  StreamSubscription<Position>? _subscription;
  Future<Geographic?>? _running;
  TrackingNotice? _tracking;

  /// Every position, starting with the last known one.
  Stream<DeviceLocation> get positions => _locations.stream;

  /// The current position, or null if there is none; [status] says why.
  ///
  /// The first call may show the permission dialog of the platform, so only
  /// call it when the user asked for their location.
  Future<Geographic?> locate() {
    if (_status == LocationStatus.on) return Future.value(position);
    return _running ??= _start().whenComplete(() => _running = null);
  }

  /// Reports positions as often and exactly as the device can, also while
  /// another app is open, until [stopTracking]. Costs a lot of battery.
  Future<void> startTracking(TrackingNotice notice) => _setTracking(notice);

  Future<void> stopTracking() => _setTracking(null);

  Future<void> _setTracking(TrackingNotice? notice) async {
    if (_tracking == notice) return;
    _tracking = notice;
    // The settings of a running stream can't change.
    if (_subscription != null) await _listen();
  }

  Future<Geographic?> _start() async {
    _setStatus(LocationStatus.searching);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return _fail(LocationStatus.disabled);
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return _fail(LocationStatus.denied);
      }
      final first = _first = Completer();
      await _listen();
      return await first.future.timeout(
        const Duration(seconds: 20),
        onTimeout: () => _fail(LocationStatus.unavailable),
      );
    } on Object catch (error) {
      debugPrint('Location failed: $error');
      return _fail(LocationStatus.unavailable);
    }
  }

  /// Completes with the first position, or null if there is none.
  Completer<Geographic?>? _first;

  /// (Re)starts the stream of the platform, one call after the other: the old
  /// stream has to end before the next one gets its own settings.
  Future<void> _listen() {
    Future<void> restart([Object? _]) async {
      await _subscription?.cancel();
      _subscription = Geolocator.getPositionStream(locationSettings: _settings)
          .listen(_onPosition, onError: _onError);
    }

    return _listening = _listening.then(restart, onError: restart);
  }

  Future<void> _listening = Future.value();

  LocationSettings get _settings => switch (_tracking) {
    null => const LocationSettings(distanceFilter: 5),
    final notice
        when !kIsWeb && defaultTargetPlatform == TargetPlatform.android =>
      AndroidSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        intervalDuration: const Duration(seconds: 1),
        foregroundNotificationConfig: ForegroundNotificationConfig(
          notificationTitle: notice.title,
          notificationText: notice.text,
          notificationChannelName: notice.title,
          notificationIcon: const AndroidResource(name: 'ic_navigation'),
          enableWakeLock: true,
          setOngoing: true,
        ),
      ),
    _ => const LocationSettings(accuracy: LocationAccuracy.bestForNavigation),
  };

  void _onPosition(Position position) => report(
    DeviceLocation(
      position: Geographic(lon: position.longitude, lat: position.latitude),
      accuracy: position.accuracy,
      // Without movement, platforms report a meaningless course.
      heading: position.speed > 0.5 ? position.heading : null,
      speed: position.speed,
      timestamp: position.timestamp,
    ),
  );

  @protected
  void report(DeviceLocation location) {
    _locations.add(location);
    _setStatus(LocationStatus.on);
    _completeFirst(location.position);
  }

  void _onError(Object error) {
    final status = error is PermissionDeniedException
        ? LocationStatus.denied
        : LocationStatus.unavailable;
    if (_first?.isCompleted == false) {
      _completeFirst(_fail(status));
    } else if (status == LocationStatus.denied) {
      _fail(status);
    }
  }

  void _completeFirst(Geographic? position) {
    if (_first case final first? when !first.isCompleted) {
      first.complete(position);
    }
  }

  Geographic? _fail(LocationStatus status) {
    unawaited(_subscription?.cancel());
    _subscription = null;
    _setStatus(status);
    return null;
  }

  void _setStatus(LocationStatus status) {
    if (_status == status) return;
    _status = status;
    notifyListeners();
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    unawaited(_locations.close());
    super.dispose();
  }
}
