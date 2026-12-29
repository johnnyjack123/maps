import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform, exit;

import 'package:flutter/foundation.dart';
import 'package:maplibre/maplibre.dart';
import 'package:maps/map/map_palette.dart';
import 'package:maps/map/map_style.dart';
import 'package:material_ui/material_ui.dart';

/// Pans across Berlin and prints how evenly the map draws.
///
/// Run with `flutter run --profile -d windows -t tool/pan_benchmark.dart`.
/// Leave the window alone meanwhile: a click stops the pan, and a minimized
/// map draws nothing. Repeat runs, as other load on the computer shows.
/// `DROP=poi-,transit-` leaves out layers by id prefix, to find out what a
/// group of layers costs: an environment variable, or `?drop=` on web.
final _drop = kIsWeb
    ? Uri.base.queryParameters['drop'] ?? ''
    : Platform.environment['DROP'] ?? '';
const _zooms = [5.0, 12.0, 14.5];

void main() => runApp(const MaterialApp(home: _Benchmark()));

class _Benchmark extends StatefulWidget {
  const _Benchmark();

  @override
  State<_Benchmark> createState() => _BenchmarkState();
}

class _BenchmarkState extends State<_Benchmark> {
  final _clock = Stopwatch()..start();
  final _frames = <int>[];
  final _cpu = <double>[];
  var _drawCalls = 0;
  var _started = false;

  late final MapStyle _style = () {
    final style = buildMapStyle(MapPalette.light);
    final prefixes = _drop.split(',').where((p) => p.isNotEmpty);
    (style['layers']! as List).removeWhere(
      (l) => prefixes.any(((l as Map)['id'] as String).startsWith),
    );
    return MapStyle.json(jsonEncode(style));
  }();

  Future<void> _run(MapController map) async {
    for (final zoom in _zooms) {
      const start = Geographic(lon: 13.30, lat: 52.50);
      await map.moveCamera(CameraUpdate.position(center: start, zoom: zoom));
      await Future<void>.delayed(const Duration(seconds: 3));
      // Every zoom crosses the same number of screen pixels.
      final span = 0.09 * (1 << 14) / (1 << zoom.floor());
      for (final pass in ['cold', 'warm']) {
        _frames.clear();
        _cpu.clear();
        final result = await map.animateCamera(
          CameraUpdate.position(
            center: Geographic(
              lon: pass == 'cold' ? start.lon + span : start.lon,
              lat: start.lat,
            ),
          ),
          animation: const CameraAnimation.ease(duration: Duration(seconds: 3)),
        );
        if (result == CameraAnimationResult.cancelled) {
          debugPrint('BENCH z$zoom $pass: interrupted');
          continue;
        }
        _report('z$zoom $pass');
      }
    }
    debugPrint('BENCH done');
    if (!kIsWeb && Platform.isWindows) exit(0);
  }

  void _report(String label) {
    if (_frames.length < 3) return debugPrint('BENCH $label: no frames');
    final gaps = [
      for (var i = 1; i < _frames.length; i++)
        (_frames[i] - _frames[i - 1]) / 1000,
    ]..sort();
    String at(double q) =>
        gaps[(gaps.length * q).floor().clamp(0, gaps.length - 1)]
            .toStringAsFixed(1);
    final seconds = (_frames.last - _frames.first) / 1e6;
    debugPrint(
      'BENCH $label: ${(gaps.length / seconds).toStringAsFixed(0)} fps, '
      'median ${at(0.5)} ms, p95 ${at(0.95)} ms, worst ${at(1)} ms, '
      'over 33 ms: ${gaps.where((g) => g > 33.4).length}, '
      'map work ${_cpu.isEmpty ? '?' : (_cpu.reduce((a, b) => a + b) / _cpu.length).toStringAsFixed(1)} ms, '
      '$_drawCalls draw calls',
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: MapLibreMap(
      options: MapOptions(
        style: _style,
        initCamera: const CameraUpdate.position(
          center: Geographic(lon: 13.30, lat: 52.50),
          zoom: 12,
        ),
      ),
      onRenderFrame: (event) {
        _frames.add(_clock.elapsedMicroseconds);
        if (event.stats case final stats?) {
          _cpu.add(
            (stats.encodingTime + stats.renderingTime).inMicroseconds / 1000,
          );
          _drawCalls = stats.drawCalls;
        }
      },
      onMapCreated: (map) {
        if (_started) return;
        _started = true;
        unawaited(_run(map));
      },
    ),
  );
}
