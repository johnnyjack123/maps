import 'package:flutter/painting.dart';

import '../map/map_palette.dart';

/// Colours of the interface around the map. Widgets read them through the
/// theme's `ColorScheme`, see `app_theme.dart`.
abstract final class AppColors {
  static final Color mapLand = _parse(MapPalette.light.land);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF1F3F4);
  static const Color text = Color(0xFF1F1F1F);
  static const Color textMuted = Color(0xFF5E5E5E);
  static const Color border = Color(0xFFE1E4E8);
  static const Color accent = Color(0xFF1A73E8);
  static const Color onAccent = Color(0xFFFFFFFF);
  static const Color accentSoft = Color(0xFFE8F0FE);
  static const Color onAccentSoft = Color(0xFF174EA6);
  static const Color error = Color(0xFFB3261E);
  static const Color shadow = Color(0xFF000000);
  static const Color creditSurface = Color(0xD9FFFFFF);

  static Color _parse(String hex) =>
      Color(0xFF000000 | int.parse(hex.substring(1), radix: 16));
}

abstract final class AppText {
  /// The font of the map labels, so that map and interface look like one.
  static const String fontFamily = 'Roboto';

  static const TextStyle credit = TextStyle(
    fontFamily: fontFamily,
    fontSize: 10,
    height: 1.3,
    color: AppColors.textMuted,
  );
}

abstract final class AppSpacing {
  static const double xxs = 2;
  static const double xs = 4;
  static const double s = 8;
  static const double m = 12;
  static const double l = 16;
  static const double xl = 24;
}

abstract final class AppRadii {
  static const double s = 8;
  static const double m = 12;
  static const double l = 20;
  static const double pill = 26;
}

abstract final class AppSizes {
  static const double touchTarget = 48;
  static const double searchBar = 52;
  static const double panelWidth = 400;
  static const double icon = 24;
  static const double iconSmall = 20;

  /// The button at the end of the map credits, and its icon.
  static const double credit = 32;
  static const double creditIcon = 18;

  /// Height of the route sheet on phones before it is pulled up.
  static const double sheetPeek = 236;
  static const double sheetHandleWidth = 36;

  /// Map that stays visible above a sheet that is pulled up all the way.
  static const double mapStrip = 72;

  /// The next maneuver during navigation, readable at arm's length.
  static const double maneuverIcon = 48;
  static const double navigationArrow = 52;

  /// The widest that the navigation column gets beside the map.
  static const double navigationShare = 0.45;

  /// Space between a route and the edges of the visible map.
  static const double routeMargin = 48;
}

abstract final class AppElevation {
  /// Everything that floats above the map.
  static const double floating = 4;
}

abstract final class AppDurations {
  static const Duration enter = Duration(milliseconds: 220);
  static const Duration exit = Duration(milliseconds: 140);
  static const Duration camera = Duration(milliseconds: 900);
  static const Duration cameraShort = Duration(milliseconds: 280);
  static const Duration message = Duration(seconds: 6);

  /// As long as the pause between two positions, so that the map never stops
  /// during navigation.
  static const Duration ride = Duration(seconds: 1);
}

/// Widths at which the layout changes.
abstract final class AppBreakpoints {
  static const double phone = 600;

  /// From here on, a panel fits beside the map.
  static const double wide = 840;
}
