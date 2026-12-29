import 'dart:convert';
import 'dart:io';

import 'package:maps/map/map_palette.dart';
import 'package:maps/map/map_style.dart';

/// Prints the style JSON, for style editors and browser previews.
///
/// Usage: `dart run tool/export_style.dart [assetBaseUrl]`
void main(List<String> args) {
  final style = args.isEmpty
      ? buildMapStyle(MapPalette.light)
      : buildMapStyle(MapPalette.light, assetBase: args.first);
  stdout.write(jsonEncode(style));
}
