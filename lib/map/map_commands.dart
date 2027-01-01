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

  /// Navigation tilts and turns the map and moves its center down; the next
  /// move to a place or a route undoes that.
  bool _isRiding = false;

  static const _ridePitch = 50.0;

  /// Most of the map shows what lies ahead.
  static const rideFocus = Alignment(0, 0.6);

  /// Goes to [position] and looks in the direction of [heading] from there.
  Future<void> ride(
    Geographic position, {
    required double? heading,
    required double zoom,
  }) async {
    _isRiding = true;
    await _move(
      CameraUpdate.position(
        center: position,
        zoom: zoom,
        bearing: heading,
        pitch: _ridePitch,
        focus: rideFocus,
      ),
      _fly,
    );
  }

  ({double? bearing, double? pitch, Alignment? focus}) _level() {
    if (!_isRiding) return (bearing: null, pitch: null, focus: null);
    _isRiding = false;
    return (bearing: 0, pitch: 0, focus: Alignment.center);
  }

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
    final level = _level();
    _move(
      CameraUpdate.position(
        center: position,
        zoom: zoom >= minZoom ? null : minZoom,
        bearing: level.bearing,
        pitch: level.pitch,
        focus: level.focus,
      ),
      zoom >= minZoom ? _glide : _fly,
      jump: jump,
    );
  }

  void fit(
    GeoBox bounds, {
    EdgeInsets margin = EdgeInsets.zero,
    double? maxZoom,
    bool jump = false,
  }) {
    final level = _level();
    _move(
      CameraUpdate.bounds(
        bounds,
        margin: margin,
        maxZoom: maxZoom,
        bearing: level.bearing,
        pitch: level.pitch,
        focus: level.focus,
      ),
      _fly,
      jump: jump,
    );
  }

  Future<void> _move(
    CameraUpdate update,
    CameraAnimation animation, {
    bool jump = false,
  }) async {
    final controller = this.controller;
    if (controller == null) return;
    await (reduceMotion || jump
        ? controller.moveCamera(update)
        : controller.animateCamera(update, animation: animation));
  }

  void dispose() => bearing.dispose();
}
