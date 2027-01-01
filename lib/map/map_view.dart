import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:maplibre/maplibre.dart';
import 'package:material_ui/material_ui.dart';

import '../app/maps_session.dart';
import '../design/app_tokens.dart';
import '../location/location_controller.dart';
import '../navigation/navigation.dart';
import '../routing/route_draft.dart';
import '../routing/route_plan.dart';
import 'map_commands.dart';
import 'map_credits.dart';
import 'map_features.dart';
import 'map_palette.dart';
import 'map_style.dart';
import 'navigation_arrow.dart';

/// The map with the route, the pin and the user's position on it.
class MapView extends StatefulWidget {
  const MapView({
    required this.session,
    required this.commands,
    required this.padding,
    required this.creditInset,
    super.key,
  });

  final MapsSession session;
  final MapCommands commands;

  /// The part of the map that panels cover.
  final EdgeInsets padding;

  /// How far a bottom sheet pushes the map credit up.
  final ValueListenable<double> creditInset;

  @override
  State<MapView> createState() => _MapViewState();
}

class _MapViewState extends State<MapView> {
  static final Json _json = buildMapStyle(MapPalette.light);
  static final MapStyle _style = MapStyle.json(jsonEncode(_json));

  /// The layers that show something with a name, topmost first.
  static final List<String> _placeLayers = [
    for (final layer in (_json['layers']! as List).cast<Json>())
      if (layer['type'] == 'symbol' &&
          const {
            'poi',
            'place',
            'aerodrome_label',
          }.contains(layer['source-layer']))
        layer['id']! as String,
  ];

  static const _start = CameraUpdate.position(
    center: Geographic(lon: 13.389, lat: 52.516),
    zoom: 13,
  );

  /// Zoom that shows a single address with its surroundings.
  static const _addressZoom = 15.5;

  StyleController? _loaded;
  (RouteDraft?, Navigation?)? _drawnRoute;
  Navigation? _navigation;

  /// Whether the map is where the user is and moves along from now on.
  bool _isRiding = false;

  static final Future<MarkerIcon> _drawnArrow = drawNavigationArrow();
  MarkerIcon? _arrow;
  PointerDeviceKind _pointer = PointerDeviceKind.touch;

  MapsSession get _session => widget.session;

  @override
  void initState() {
    super.initState();
    _session
      ..addListener(_draw)
      ..addListener(_onSession);
    _session.focus.addListener(_onFocus);
  }

  @override
  void dispose() {
    _session
      ..removeListener(_draw)
      ..removeListener(_onSession);
    _navigation?.removeListener(_onNavigation);
    _session.focus.removeListener(_onFocus);
    widget.commands.controller = null;
    super.dispose();
  }

  void _onStyleLoaded(StyleController style) {
    _loaded = style;
    _drawnRoute = null;
    _draw();
  }

  void _draw() {
    final style = _loaded;
    if (style == null) return;
    final route = (_session.route, _session.navigation);
    if (route != _drawnRoute) {
      _drawnRoute = route;
      _update(
        style,
        routeSource,
        routeFeatures(route.$1, withAlternatives: route.$2 == null),
      );
    }
    _update(style, pinSource, pinFeatures(_session));
  }

  void _update(StyleController style, String source, Json data) => unawaited(
    style.sources.updateGeoJsonData(source, GeoJsonData.json(data)),
  );

  void _onSession() {
    final navigation = _session.navigation;
    if (navigation == _navigation) return;
    _navigation?.removeListener(_onNavigation);
    setState(() {
      _navigation = navigation?..addListener(_onNavigation);
      _isRiding = false;
    });
    if (navigation == null) return;
    unawaited(_ride(navigation));
    unawaited(
      _drawnArrow.then((arrow) {
        if (mounted) setState(() => _arrow = arrow);
      }),
    );
  }

  bool _isApproaching = false;

  void _onNavigation() {
    final navigation = _navigation!;
    if (!navigation.isFollowing) {
      if (_isRiding) setState(() => _isRiding = false);
    } else if (!_isRiding && !_isApproaching && _touch == null) {
      unawaited(_ride(navigation));
    }
  }

  /// Moves the map to the user and keeps it there.
  Future<void> _ride(Navigation navigation) async {
    _isApproaching = true;
    // The same wait for the panels as in [_moveToFocus].
    await WidgetsBinding.instance.endOfFrame;
    await WidgetsBinding.instance.endOfFrame;
    final position = navigation.position;
    if (mounted && navigation == _navigation && position != null) {
      await widget.commands.ride(
        position.position,
        heading: position.heading,
        zoom: switch (navigation.mode) {
          TravelMode.car => 16.5,
          TravelMode.bicycle => 17,
          TravelMode.foot => 17.5,
        },
      );
    }
    _isApproaching = false;
    if (!mounted || navigation != _navigation || position == null) return;
    if (navigation.isFollowing && _touch == null) {
      setState(() => _isRiding = true);
    }
  }

  /// Where the finger came down that holds the map during navigation.
  Offset? _touch;

  /// A map that moves along pulls itself out from under the finger, so it
  /// waits until it is clear whether the user wants to move it.
  void _onPointerDown(PointerDownEvent event) {
    _pointer = event.kind;
    final navigation = _navigation;
    if (navigation == null) return;
    // Two fingers zoom or turn the map.
    if (_touch != null) navigation.isFollowing = false;
    _touch = event.position;
    if (_isRiding) setState(() => _isRiding = false);
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (_touch case final touch?
        when (event.position - touch).distance > kTouchSlop) {
      _navigation?.isFollowing = false;
    }
  }

  void _onPointerEnd(PointerEvent _) {
    if (_touch == null) return;
    _touch = null;
    // The approach starts the ride itself when it is done.
    if (_isApproaching) return;
    if (_navigation?.isFollowing ?? false) setState(() => _isRiding = true);
  }

  void _onPointerSignal(PointerSignalEvent event) {
    if (event is PointerScrollEvent) _navigation?.isFollowing = false;
  }

  void _onFocus() => unawaited(_moveToFocus());

  Future<void> _moveToFocus({bool jump = false}) async {
    final focus = _session.focus.value;
    // The panel that goes with the place or route is laid out in the next
    // frame and reports its size, and with it the map's padding, after that.
    await WidgetsBinding.instance.endOfFrame;
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted || focus != _session.focus.value) return;
    final commands = widget.commands;
    switch (focus) {
      case FocusPlace(:final place, keepView: true):
        if (_isHidden(place.position)) {
          commands.show(place.position, jump: jump);
        }
      case FocusPlace(:final place):
        if (place.bounds case final bounds?) {
          commands.fit(bounds, maxZoom: _addressZoom + 1, jump: jump);
        } else {
          commands.show(place.position, minZoom: _addressZoom, jump: jump);
        }
      case FocusRoute(:final bounds):
        commands.fit(
          bounds,
          // The map buttons float over the right edge.
          margin: const EdgeInsets.all(AppSizes.routeMargin)
              .copyWith(right: AppSizes.routeMargin + AppSizes.touchTarget),
          maxZoom: _addressZoom,
          jump: jump,
        );
      case FocusStep(:final position):
        commands.show(position, minZoom: _addressZoom + 1, jump: jump);
      case null:
    }
  }

  bool _isHidden(Geographic position) {
    final controller = widget.commands.controller;
    if (controller == null) return false;
    final visible = widget.padding
        .deflateRect(Offset.zero & context.size!)
        .deflate(AppSpacing.xl);
    return !visible.contains(controller.toScreenLocation(position));
  }

  Future<void> _onClick(MapEventClick event) async {
    final controller = widget.commands.controller;
    if (controller == null || _navigation != null) return;
    // Fingers need more room than a mouse.
    final reach = _pointer == PointerDeviceKind.mouse ? 3.0 : 14.0;
    final area = QueryGeometry.rect(
      Rect.fromCircle(center: event.screenPoint, radius: reach),
    );
    final route = _session.route;
    if (route != null && _session.target is! StopTarget) {
      final lines = await controller.queryRenderedFeatures(
        area,
        layerIds: routeAlternativeLayers,
      );
      if (lines.firstOrNull?.properties['option'] case final num option
          when mounted && identical(route, _session.route)) {
        _session.selectOption(option.toInt());
      }
      return;
    }
    final features = await controller.queryRenderedFeatures(
      area,
      layerIds: _placeLayers,
    );
    if (!mounted) return;
    _session.tapMap(
      event.point,
      features.map(placeFromFeature).nonNulls.firstOrNull,
    );
  }

  void _onCameraMoveEnd() {
    final camera = widget.commands.controller?.camera;
    if (camera == null) return;
    _session.search
      ..near = camera.center
      ..zoom = camera.zoom;
  }

  Widget _userLocation() {
    const anchor = LayerAnchor.below('pin-start');
    const style = UserLocationStyle(color: AppColors.accent);
    final navigation = _navigation;
    if (navigation == null) {
      return UserLocationLayer(
        locations: _session.location.positions,
        anchor: anchor,
        style: style,
      );
    }
    return UserLocationLayer(
      locations: navigation.positions,
      animationDuration: AppDurations.ride,
      tracking: _isRiding
          ? UserLocationTracking.positionAndHeading
          : UserLocationTracking.none,
      trackingAlignment: MapCommands.rideFocus,
      trackingDuration: AppDurations.cameraShort,
      anchor: anchor,
      style: style.copyWith(icon: _arrow, showAccuracy: false),
    );
  }

  @override
  Widget build(BuildContext context) {
    final commands = widget.commands;
    final isPhone = MediaQuery.sizeOf(context).width < AppBreakpoints.phone;
    return Listener(
      onPointerDown: _onPointerDown,
      onPointerMove: _onPointerMove,
      onPointerUp: _onPointerEnd,
      onPointerCancel: _onPointerEnd,
      onPointerSignal: _onPointerSignal,
      child: MapLibreMap(
        options: MapOptions(
          style: _style,
          initCamera: _start,
          minZoom: 2,
          loadColor: AppColors.mapLand,
          padding: widget.padding,
          paddingKeep: PaddingKeep.picture,
        ),
        onMapCreated: (controller) {
          commands.controller = controller;
          _onCameraMoveEnd();
          // The app was opened with a link, before there was a map to move.
          unawaited(_moveToFocus(jump: true));
        },
        onStyleLoaded: _onStyleLoaded,
        onClick: _onClick,
        onLongClick: (event) => _session.pinMap(event.point),
        onSecondaryClick: (event) => _session.pinMap(event.point),
        onCameraMove: (event) => commands.bearing.value = event.camera.bearing,
        onCameraMoveEnd: (_) => _onCameraMoveEnd(),
        children: [
          ListenableBuilder(
            listenable: _session.location,
            builder: (context, _) =>
                _session.location.status == LocationStatus.on
                ? _userLocation()
                : const SizedBox.shrink(),
          ),
          // The data licence requires visible credits. Phones may fold them
          // into the info button once the user moves the map.
          ValueListenableBuilder(
            valueListenable: widget.creditInset,
            builder: (context, inset, _) => MapCredits(
              sources: StyleController.maybeOf(context)?.attributions ?? [],
              foldOnChangeOf: isPhone ? CameraPosition.maybeOf(context) : null,
              padding: const EdgeInsets.all(AppSpacing.xs)
                  .copyWith(bottom: inset + AppSpacing.xs),
            ),
          ),
        ],
      ),
    );
  }
}
