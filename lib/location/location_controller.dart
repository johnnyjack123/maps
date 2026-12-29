import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:maplibre/maplibre.dart' hide Position;

enum LocationStatus { off, searching, on, denied, disabled, unavailable }

/// Follows the position of the device once the user asks for it.
class LocationController extends ChangeNotifier {
  LocationStatus get status => _status;
  LocationStatus _status = LocationStatus.off;

  Geographic? get position => _last?.position;
  UserLocation? _last;

  final _updates = StreamController<UserLocation>.broadcast();
  StreamSubscription<Position>? _subscription;
  Future<Geographic?>? _running;

  /// Every position, starting with the last known one.
  late final Stream<UserLocation> positions = Stream.multi((listener) {
    if (_last case final last?) listener.add(last);
    final subscription = _updates.stream.listen(listener.add);
    listener.onCancel = subscription.cancel;
  });

  /// The current position, or null if there is none; [status] says why.
  ///
  /// The first call may show the permission dialog of the platform, so only
  /// call it when the user asked for their location.
  Future<Geographic?> locate() {
    if (_status == LocationStatus.on) return Future.value(position);
    return _running ??= _start().whenComplete(() => _running = null);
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
      final first = Completer<Geographic?>();
      await _subscription?.cancel();
      _subscription =
          Geolocator.getPositionStream(
            locationSettings: const LocationSettings(distanceFilter: 5),
          ).listen(
            (position) {
              _last = UserLocation(
                position: Geographic(
                  lon: position.longitude,
                  lat: position.latitude,
                ),
                accuracy: position.accuracy,
                // Without movement, platforms report a meaningless course.
                heading: position.speed > 0.5 ? position.heading : null,
                timestamp: position.timestamp,
              );
              _updates.add(_last!);
              _setStatus(LocationStatus.on);
              if (!first.isCompleted) first.complete(_last!.position);
            },
            onError: (Object error) {
              final status = error is PermissionDeniedException
                  ? LocationStatus.denied
                  : LocationStatus.unavailable;
              if (!first.isCompleted) {
                first.complete(_fail(status));
              } else if (status == LocationStatus.denied) {
                _fail(status);
              }
            },
          );
      return await first.future.timeout(
        const Duration(seconds: 20),
        onTimeout: () => _fail(LocationStatus.unavailable),
      );
    } on Object catch (error) {
      debugPrint('Location failed: $error');
      return _fail(LocationStatus.unavailable);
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
    unawaited(_updates.close());
    super.dispose();
  }
}
