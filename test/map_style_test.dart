import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:maps/map/color_mix.dart';
import 'package:maps/map/map_palette.dart';
import 'package:maps/map/map_style.dart';
import 'package:maps/map/poi_catalog.dart';

void main() {
  final style = buildMapStyle(MapPalette.light);
  final layers = (style['layers']! as List).cast<Map<String, Object?>>();

  Set<String> spriteNames(String file) => (jsonDecode(
    File('assets/map/sprite/$file').readAsStringSync(),
  ) as Map<String, dynamic>).keys.toSet();

  test('layer ids are unique', () {
    final ids = layers.map((l) => l['id']).toList();
    expect(ids.toSet(), hasLength(ids.length));
  });

  test('every layer draws from a source of the style', () {
    final sources = (style['sources']! as Map).keys;
    for (final layer in layers.where((l) => l['type'] != 'background')) {
      expect(sources, contains(layer['source']), reason: '${layer['id']}');
    }
  });

  test('vegetation is drawn from the world view on', () {
    final overview = layers.where(
      (l) => (l['id']! as String).startsWith('overview-'),
    );
    expect(overview, isNotEmpty);
    expect(overview.where((l) => l.containsKey('minzoom')), isEmpty);
  });

  test('every POI icon exists in both sprite resolutions', () {
    final wanted = {
      for (final MapEntry(key: category, value: icons) in poiIcons.entries)
        for (final icon in icons.values) pinName(category, icon),
    };
    for (final file in ['sprite.json', 'sprite@2x.json']) {
      expect(wanted.difference(spriteNames(file)), isEmpty, reason: file);
    }
  });

  test('landmark classes all have an icon', () {
    final known = poiIcons.values.expand((icons) => icons.keys).toSet();
    expect(landmarkPoiClasses.toSet().difference(known), isEmpty);
  });

  test('every font used by the style is bundled', () {
    final fonts = {
      for (final layer in layers)
        if ((layer['layout'] as Map?)?['text-font'] case final List f)
          ...f.cast<String>(),
    };
    expect(fonts, isNotEmpty);
    for (final font in fonts) {
      expect(File('assets/map/fonts/$font/0-255.pbf').existsSync(), isTrue);
    }
  });

  test('mixColors blends hex strings inside expressions', () {
    expect(mixColors('#000000', '#ffffff', 0.5), '#808080');
    expect(mixColors(['step', 5, '#000000'], '#ffffff', 1), [
      'step',
      5,
      '#ffffff',
    ]);
  });
}
