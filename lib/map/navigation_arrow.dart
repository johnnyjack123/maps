import 'dart:typed_data';
import 'dart:ui';

import 'package:maplibre/maplibre.dart';

import '../design/app_tokens.dart';

/// The arrow on a light disc that marks the user during navigation. The route
/// has the colour of the arrow, so the disc sets them apart.
Future<MarkerIcon> drawNavigationArrow() async {
  const size = AppSizes.navigationArrow;
  const pixelRatio = 3.0;
  const center = Offset(size / 2, size / 2);
  // Leaves room for the shadow.
  const radius = size / 2 - 5;
  final recorder = PictureRecorder();
  final disc = Path()..addOval(Rect.fromCircle(center: center, radius: radius));
  const half = radius * 0.5;
  final arrow = Path()
    ..moveTo(center.dx, center.dy - half * 1.25)
    ..lineTo(center.dx + half, center.dy + half)
    ..lineTo(center.dx, center.dy + half * 0.55)
    ..lineTo(center.dx - half, center.dy + half)
    ..close();
  final accent = Paint()..color = AppColors.accent;
  Canvas(recorder)
    ..scale(pixelRatio)
    ..drawShadow(disc, AppColors.shadow, 3, false)
    ..drawPath(disc, Paint()..color = AppColors.surface)
    ..drawPath(arrow, accent)
    ..drawPath(
      arrow,
      Paint()
        ..color = AppColors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round,
    );
  final picture = recorder.endRecording();
  final pixels = (size * pixelRatio).round();
  final image = await picture.toImage(pixels, pixels);
  picture.dispose();
  final bytes = await image.toByteData(format: ImageByteFormat.png);
  image.dispose();
  return MarkerIcon.bytes(
    Uint8List.sublistView(bytes!),
    pixelRatio: pixelRatio,
  );
}
