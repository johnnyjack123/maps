import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:maplibre/maplibre.dart';

import '../design/app_tokens.dart';

/// Moves the map on behalf of the widgets around it.
///
/// Does nothing until the map is there.
class MapCommands {
  MapController? controller;

  /// Jump instead of gliding, for people who turned animations off.
  bool reduceMotion = false;

  /// The bearing of the map in degrees; 0 has north on top.
  final ValueNotifier<double> bearing = ValueNotifier(0);

  static const _glide = CameraAnimation.ease(
    duration: AppDurations.cameraShort,
  );
  static const _fly = CameraAnimation.fly(duration: AppDurations.camera);

  void zoomBy(double levels) {
    final zoom = controller?.camera?.zoom;
    if (zoom != null) _move(CameraUpdate.position(zoom: zoom + levels), _glide);
  }

  void faceNorth() =>
      _move(const CameraUpdate.position(bearing: 0, pitch: 0), _glide);

  /// Centers [position], zooming in to at least [minZoom].
  ///
  /// With [jump], here and in [fit], the map is there at once.
  void show(Geographic position, {double minZoom = 0, bool jump = false}) {
    final zoom = controller?.camera?.zoom;
    if (zoom == null) return;
    if (zoom >= minZoom) {
      _move(CameraUpdate.position(center: position), _glide, jump: jump);
    } else {
      _move(
        CameraUpdate.position(center: position, zoom: minZoom),
        _fly,
        jump: jump,
      );
    }
  }

  void fit(
    GeoBox bounds, {
    EdgeInsets margin = EdgeInsets.zero,
    double? maxZoom,
    bool jump = false,
  }) => _move(
    CameraUpdate.bounds(bounds, margin: margin, maxZoom: maxZoom),
    _fly,
    jump: jump,
  );

  void _move(
    CameraUpdate update,
    CameraAnimation animation, {
    bool jump = false,
  }) {
    final controller = this.controller;
    if (controller == null) return;
    unawaited(
      reduceMotion || jump
          ? controller.moveCamera(update)
          : controller.animateCamera(update, animation: animation),
    );
  }

  void dispose() => bearing.dispose();
}
