import 'color_mix.dart';
import 'map_palette.dart';
import 'poi_catalog.dart';

typedef Json = Map<String, Object?>;

const _source = 'openmaptiles';

/// The OpenFreeMap tiles hold no vegetation below zoom 7 and only part of it up
/// to zoom 9, so the overview takes its colours from satellite land cover.
const _overviewSource = 'landcover-overview';

/// Sources that start empty; the app fills them with GeoJSON.
///
/// [routeSource] holds the lines of a route, with the properties `option`
/// (its index), `selected` and `mode`. [pinSource] holds points whose `type`
/// is `start` or `pin`.
const routeSource = 'route';
const pinSource = 'pin';

/// The layers of routes that are not selected, for taps on them.
const routeAlternativeLayers = ['route-alternative-casing'];

/// Builds the complete MapLibre style for [palette].
///
/// [assetBase] is the URL prefix for fonts and icons. The app uses the Flutter
/// asset scheme; the preview tool passes an http URL instead.
///
/// All zoom levels are MapLibre zooms, which are one lower than the zoom level
/// Google Maps shows for the same scale (512 px instead of 256 px tiles).
Json buildMapStyle(
  MapPalette palette, {
  String assetBase = 'asset://assets/map',
}) => {
  'version': 8,
  'name': 'maps',
  'glyphs': '$assetBase/fonts/{fontstack}/{range}.pbf',
  'sprite': '$assetBase/sprite/sprite',
  'sources': {
    _source: {'type': 'vector', 'url': 'https://tiles.openfreemap.org/planet'},
    _overviewSource: {
      'type': 'vector',
      'tiles': [
        'https://tiles.versatiles.org/tiles/landcover-vector/{z}/{x}/{y}',
      ],
      'minzoom': 0,
      'maxzoom': 9,
      // The short form that VersaTiles puts into the tileset itself; the
      // licence page of the app has the full notice.
      'attribution':
          '<a href="https://esa-worldcover.org/en/data-access">'
          '© ESA WorldCover 2021</a>',
    },
    for (final id in [routeSource, pinSource])
      id: {
        'type': 'geojson',
        'data': {'type': 'FeatureCollection', 'features': <Object>[]},
      },
  },
  'layers': [
    ..._ground(palette),
    ..._roads(palette, _Level.tunnel),
    ..._buildings(palette),
    ..._roads(palette, _Level.surface),
    ..._rails(palette),
    ..._roads(palette, _Level.bridge),
    ..._borders(palette),
    ..._routes(palette),
    ..._roadLabels(palette),
    ..._waterLabels(palette),
    ..._pois(palette),
    ..._transit(palette),
    ..._places(palette),
    ..._pins(palette),
  ],
};

Json _layer(
  String id,
  String type,
  String sourceLayer, {
  String source = _source,
  Object? filter,
  double? minzoom,
  double? maxzoom,
  Json? layout,
  Json? paint,
}) => {
  'id': id,
  'type': type,
  'source': source,
  'source-layer': sourceLayer,
  'filter': ?filter,
  'minzoom': ?minzoom,
  'maxzoom': ?maxzoom,
  'layout': ?layout,
  'paint': ?paint,
};

List<Object> _get(String key) => ['get', key];
List<Object> _is(String key, Object value) => ['==', _get(key), value];
List<Object> _in(String key, List<Object> values) => [
  'match',
  _get(key),
  values,
  true,
  false,
];
List<Object> _not(Object expression) => ['!', expression];
List<Object> _all(List<Object> conditions) => ['all', ...conditions];

/// Interpolates over zoom; [stops] alternates zoom and value.
List<Object> _zoom(List<Object> stops, {double base = 1}) => [
  'interpolate',
  base == 1 ? ['linear'] : ['exponential', base],
  ['zoom'],
  ...stops,
];

/// German name first, then any Latin transcription, then the local name.
const List<Object> _name = [
  'coalesce',
  ['get', 'name:de'],
  ['get', 'name_de'],
  ['get', 'name:latin'],
  ['get', 'name'],
];

List<Json> _ground(MapPalette p) => [
  {
    'id': 'land',
    'type': 'background',
    'paint': {'background-color': p.land},
  },
  for (final (kinds, color) in [
    (['farmland'], p.farmland),
    (['grassland', 'marsh', 'swamp'], p.grass),
    (['scrub', 'heath'], p.scrub),
    (['forest'], p.wood),
    (['bare_rock'], p.desert),
    (['glacier'], p.ice),
  ])
    _layer(
      'overview-${kinds.first}',
      'fill',
      'landcover',
      source: _overviewSource,
      filter: _in('kind', kinds),
      maxzoom: 12,
      paint: {
        'fill-color': color,
        'fill-antialias': false,
        'fill-opacity': _zoom([9, 1, 12, 0]),
      },
    ),
  _layer(
    'built-up',
    'fill',
    'landuse',
    filter: _in('class', ['residential', 'suburb', 'neighbourhood']),
    maxzoom: 12.5,
    paint: {
      'fill-color': p.builtUp,
      'fill-opacity': _zoom([5, 0.9, 10, 0.8, 12.5, 0]),
    },
  ),
  for (final (classes, color) in [
    (['commercial', 'retail'], p.commercial),
    (['industrial', 'railway', 'quarry'], p.industrial),
    (['hospital'], p.hospital),
    (['school', 'university', 'college', 'kindergarten', 'library'], p.campus),
  ])
    _layer(
      'landuse-${classes.first}',
      'fill',
      'landuse',
      filter: _in('class', classes),
      minzoom: 9,
      paint: {'fill-color': color},
    ),
  for (final (landcover, color) in [
    ('wood', p.wood),
    ('grass', p.grass),
    ('wetland', p.grass),
    ('sand', p.sand),
    ('ice', p.ice),
  ])
    _layer(
      'landcover-$landcover',
      'fill',
      'landcover',
      filter: _is('class', landcover),
      paint: {'fill-color': color, 'fill-antialias': false},
    ),
  _layer(
    'nature-reserve',
    'fill',
    'park',
    filter: _in('class', ['national_park', 'nature_reserve']),
    paint: {
      'fill-color': p.wood,
      'fill-opacity': _zoom([5, 0.6, 12, 0.45]),
    },
  ),
  _layer(
    'city-park',
    'fill',
    'landcover',
    filter: _in('subclass', [
      'park',
      'garden',
      'village_green',
      'recreation_ground',
      'golf_course',
      'allotments',
    ]),
    paint: {'fill-color': p.park},
  ),
  _layer(
    'cemetery',
    'fill',
    'landuse',
    filter: _is('class', 'cemetery'),
    paint: {'fill-color': p.cemetery},
  ),
  _layer(
    'pitch',
    'fill',
    'landuse',
    filter: _in('class', ['pitch', 'track', 'stadium', 'playground']),
    minzoom: 13,
    paint: {'fill-color': p.pitch, 'fill-outline-color': p.pitchOutline},
  ),
  _layer(
    'airport-ground',
    'fill',
    'aeroway',
    filter: [
      '==',
      ['geometry-type'],
      'Polygon',
    ],
    paint: {
      'fill-color': [
        'match',
        _get('class'),
        ['runway', 'taxiway', 'apron', 'helipad'],
        p.runway,
        p.airport,
      ],
    },
  ),
  _layer(
    'airport-runway',
    'line',
    'aeroway',
    filter: _in('class', ['runway', 'taxiway']),
    paint: {
      'line-color': p.runway,
      'line-width': _zoom([
        11,
        [
          'match',
          _get('class'),
          ['runway'],
          2,
          0.5,
        ],
        15,
        [
          'match',
          _get('class'),
          ['runway'],
          22,
          6,
        ],
      ], base: 1.5),
    },
  ),
  _layer(
    'waterway',
    'line',
    'waterway',
    filter: ['!=', _get('brunnel'), 'tunnel'],
    minzoom: 7,
    layout: {'line-cap': 'round', 'line-join': 'round'},
    paint: {
      'line-color': p.water,
      'line-width': _zoom([
        8,
        [
          'match',
          _get('class'),
          ['river'],
          0.8,
          0,
        ],
        13,
        [
          'match',
          _get('class'),
          ['river'],
          2.4,
          1,
        ],
        18,
        [
          'match',
          _get('class'),
          ['river'],
          12,
          5,
        ],
      ], base: 1.4),
    },
  ),
  _layer(
    'water',
    'fill',
    'water',
    filter: ['!=', _get('brunnel'), 'tunnel'],
    paint: {'fill-color': p.water},
  ),
  _layer(
    'plaza',
    'fill',
    'transportation',
    filter: _all([
      [
        '==',
        ['geometry-type'],
        'Polygon',
      ],
      _is('class', 'path'),
    ]),
    minzoom: 13,
    paint: {'fill-color': p.plaza},
  ),
  _layer(
    'pier',
    'fill',
    'transportation',
    filter: _all([
      [
        '==',
        ['geometry-type'],
        'Polygon',
      ],
      _is('class', 'pier'),
    ]),
    paint: {'fill-color': p.land},
  ),
];

List<Json> _buildings(MapPalette p) => [
  _layer(
    'building',
    'fill',
    'building',
    minzoom: 15,
    paint: {
      'fill-color': p.building,
      'fill-outline-color': p.buildingOutline,
      'fill-opacity': _zoom([15, 0, 16, 1]),
    },
  ),
];

enum _Level { tunnel, surface, bridge }

/// Widths follow the reference screenshots: at zoom 15 a street is 4 px, a
/// collector 11 px and a motorway carriageway 14 px wide, casing included.
class _Road {
  const _Road(
    this.id,
    this.classes,
    this.color,
    this.widths, {
    this.casing,
    this.minzoom = 4,
    this.casingFrom = 12,
  });

  final String id;
  final List<String> classes;
  final Object color;
  final List<double> widths;
  final String? casing;
  final double minzoom;
  final double casingFrom;
}

/// Ordered from least to most important, which is also the drawing order.
List<_Road> _roadClasses(MapPalette p) => [
  _Road(
    'service',
    ['service', 'track'],
    p.streetFar,
    [
      13.5, 0.4, 15, 1.8, 17, 6, 20, 24, //
    ],
    minzoom: 13.5,
  ),
  _Road(
    'street',
    ['minor', 'busway', 'bus_guideway', 'raceway'],
    _zoom([12, p.streetFar, 14.5, p.street, 17, p.collector]),
    [11.5, 0.4, 12, 0.9, 13, 1.6, 15, 4, 17, 12, 20, 56],
    casing: p.collectorCasing,
    minzoom: 11.5,
    casingFrom: 16,
  ),
  _Road(
    'collector',
    ['secondary', 'tertiary'],
    _zoom([12, p.collectorFar, 14, p.collector]),
    [8, 0.4, 10, 0.9, 12, 2, 13, 3.4, 15, 9, 17, 20, 20, 80],
    casing: p.collectorCasing,
    minzoom: 8,
    casingFrom: 13.5,
  ),
  _Road(
    'primary',
    ['primary'],
    p.primary,
    [7, 0.5, 10, 1.3, 12, 2.6, 13, 4, 15, 11, 17, 23, 20, 90],
    casing: p.primaryCasing,
    minzoom: 7,
    casingFrom: 13,
  ),
  _Road(
    'trunk',
    ['trunk'],
    _zoom([7, p.trunkFar, 11, p.trunk]),
    [6.5, 0.4, 8, 0.9, 10, 1.6, 12, 3, 13, 4.6, 15, 13, 17, 26, 20, 96],
    casing: p.trunkCasing,
    minzoom: 6.5,
  ),
  _Road(
    'motorway',
    ['motorway'],
    _zoom([5, p.motorwayFar, 8, p.motorway]),
    [4, 0.4, 5, 0.7, 7, 1.3, 9, 1.8, 12, 3, 13, 4.4, 15, 12, 17, 26, 20, 100],
    casing: p.motorwayCasing,
    casingFrom: 10,
  ),
];

List<Json> _roads(MapPalette p, _Level level) {
  final onLevel = switch (level) {
    _Level.tunnel => _is('brunnel', 'tunnel'),
    _Level.bridge => _is('brunnel', 'bridge'),
    _Level.surface => _not(_in('brunnel', ['tunnel', 'bridge'])),
  };

  Object filterFor(List<String> classes) => _all([
    _in('class', classes),
    onLevel,
    // Indoor corridors would draw streets across railway stations and malls.
    ['!=', _get('indoor'), 1],
    [
      '!=',
      ['geometry-type'],
      'Polygon',
    ],
  ]);

  // Slip roads share the class of their main road but are far narrower.
  List<Object> width(_Road road, {double extra = 0}) => _zoom([
    for (var i = 0; i < road.widths.length; i += 2) ...[
      road.widths[i],
      [
        'case',
        _is('ramp', 1),
        road.widths[i + 1] * 0.45 + extra,
        road.widths[i + 1] + extra,
      ],
    ],
  ], base: 1.4);

  final roads = _roadClasses(p);
  // Fading with opacity would show dark blobs wherever tunnel segments overlap.
  Object tint(Object color) =>
      level == _Level.tunnel ? mixColors(color, p.land, 0.6) : color;
  return [
    _layer(
      '${level.name}-footpath',
      'line',
      'transportation',
      filter: _all([
        _is('class', 'path'),
        ['!=', _get('subclass'), 'pedestrian'],
        onLevel,
        ['!=', _get('indoor'), 1],
      ]),
      minzoom: 14.5,
      layout: {'line-cap': 'round', 'line-join': 'round'},
      paint: {
        'line-color': tint(p.footpath),
        'line-opacity': _zoom([14.5, 0, 15.5, 1]),
        'line-width': _zoom([15, 1, 17, 2.4, 20, 9], base: 1.4),
      },
    ),
    _layer(
      '${level.name}-pedestrian',
      'line',
      'transportation',
      filter: _all([
        _is('class', 'path'),
        _is('subclass', 'pedestrian'),
        onLevel,
        [
          '!=',
          ['geometry-type'],
          'Polygon',
        ],
      ]),
      minzoom: 13,
      layout: {'line-cap': 'round', 'line-join': 'round'},
      paint: {
        'line-color': tint(p.pedestrian),
        'line-width': _zoom([13, 0.8, 15, 3.4, 17, 9, 20, 40], base: 1.4),
      },
    ),
    for (final road in roads)
      if (road.casing case final casing?)
        _layer(
          '${level.name}-${road.id}-casing',
          'line',
          'transportation',
          filter: filterFor(road.classes),
          minzoom: road.casingFrom,
          layout: {
            // Round caps would paint the casing across the road where a
            // bridge ends.
            'line-cap': level == _Level.surface ? 'round' : 'butt',
            'line-join': 'round',
          },
          paint: {
            'line-color': tint(casing),
            'line-opacity': _zoom([
              road.casingFrom,
              0,
              road.casingFrom + 0.8,
              1,
            ]),
            'line-width': width(road, extra: 2),
          },
        ),
    for (final road in roads)
      _layer(
        '${level.name}-${road.id}',
        'line',
        'transportation',
        filter: filterFor(road.classes),
        minzoom: road.minzoom,
        layout: {'line-cap': 'round', 'line-join': 'round'},
        paint: {'line-color': tint(road.color), 'line-width': width(road)},
      ),
  ];
}

List<Json> _rails(MapPalette p) => [
  _layer(
    'rail',
    'line',
    'transportation',
    filter: _all([
      _in('class', ['rail', 'transit']),
      ['!=', _get('brunnel'), 'tunnel'],
    ]),
    minzoom: 10,
    paint: {
      'line-color': p.rail,
      'line-width': _zoom([10, 0.5, 14, 0.9, 17, 1.6]),
    },
  ),
];

List<Json> _borders(MapPalette p) => [
  _layer(
    'state-border',
    'line',
    'boundary',
    filter: _all([
      _is('admin_level', 4),
      ['!=', _get('maritime'), 1],
    ]),
    minzoom: 4,
    paint: {
      'line-color': p.stateBorder,
      'line-width': _zoom([4, 0.6, 10, 1.2]),
      'line-dasharray': [4, 2],
    },
  ),
  _layer(
    'country-border',
    'line',
    'boundary',
    filter: _all([
      _is('admin_level', 2),
      ['!=', _get('maritime'), 1],
    ]),
    layout: {'line-join': 'round'},
    paint: {
      'line-color': p.countryBorder,
      'line-width': _zoom([1, 0.5, 5, 1, 10, 1.8]),
    },
  ),
];

Json _text(
  Object size, {
  Object field = _name,
  String font = MapPalette.fontMedium,
  double maxWidth = 8,
}) => {
  'text-field': field,
  'text-font': [font],
  'text-size': size,
  'text-max-width': maxWidth,
};

Json _ink(String color, MapPalette p, {double halo = 1.4}) => {
  'text-color': color,
  'text-halo-color': p.halo,
  'text-halo-width': halo,
};

/// Routes lie above the roads but below every label.
List<Json> _routes(MapPalette p) {
  final width = _zoom([5, 3.5, 12, 5, 16, 8, 19, 14]);
  final casingWidth = _zoom([5, 5.5, 12, 7.5, 16, 11, 19, 18]);
  Json line(
    String id,
    Object color,
    Object width, {
    required bool selected,
    Object? filter,
    List<double>? dashes,
  }) => {
    'id': id,
    'type': 'line',
    'source': routeSource,
    'filter': _all([_is('selected', selected), ?filter]),
    'layout': {'line-cap': 'round', 'line-join': 'round'},
    'paint': {
      'line-color': color,
      'line-width': width,
      'line-dasharray': ?dashes,
    },
  };
  final onFoot = _is('mode', 'foot');
  return [
    line(
      'route-alternative-casing',
      p.routeAlternativeCasing,
      casingWidth,
      selected: false,
    ),
    line('route-alternative', p.routeAlternative, width, selected: false),
    line(
      'route-casing',
      p.routeCasing,
      casingWidth,
      selected: true,
      filter: _not(onFoot),
    ),
    line('route', p.route, width, selected: true, filter: _not(onFoot)),
    // Walking routes are dotted, so the way of travel shows without colour.
    // The light line below keeps alternatives from filling the gaps.
    line(
      'route-foot-casing',
      p.halo,
      casingWidth,
      selected: true,
      filter: onFoot,
    ),
    line(
      'route-foot',
      p.route,
      width,
      selected: true,
      filter: onFoot,
      dashes: [0, 1.7],
    ),
  ];
}

/// The start and the pin cover every label.
List<Json> _pins(MapPalette p) => [
  {
    'id': 'pin-start',
    'type': 'circle',
    'source': pinSource,
    'filter': _is('type', 'start'),
    'paint': {
      'circle-radius': 6,
      'circle-color': p.halo,
      'circle-stroke-color': p.placeText,
      'circle-stroke-width': 3,
    },
  },
  {
    'id': 'pin',
    'type': 'symbol',
    'source': pinSource,
    'filter': _is('type', 'pin'),
    'layout': {
      'icon-image': 'pin-selected',
      'icon-anchor': 'bottom',
      'icon-allow-overlap': true,
    },
  },
];

List<Json> _roadLabels(MapPalette p) => [
  _layer(
    'oneway',
    'symbol',
    'transportation',
    filter: _all([
      _in('oneway', [1, -1]),
      _in('class', ['minor', 'tertiary', 'secondary', 'primary', 'trunk']),
    ]),
    minzoom: 16,
    layout: {
      'symbol-placement': 'line',
      'symbol-spacing': 120,
      'icon-image': 'oneway',
      'icon-rotate': ['case', _is('oneway', -1), 180, 0],
      'icon-rotation-alignment': 'map',
      'icon-padding': 4,
    },
  ),
  _layer(
    'house-number',
    'symbol',
    'housenumber',
    minzoom: 17,
    layout: _text(10, field: _get('housenumber'), font: MapPalette.fontRegular),
    paint: _ink(p.houseNumberText, p, halo: 1),
  ),
  for (final (id, classes, minzoom, size, color) in [
    ('path', ['path', 'track', 'service'], 16.0, 11.0, p.roadText),
    ('street', ['minor'], 14.0, 12.0, p.roadText),
    ('collector', ['tertiary', 'secondary'], 12.0, 12.5, p.roadText),
    ('main', ['primary', 'trunk', 'motorway'], 12.0, 13.0, p.motorwayText),
  ])
    _layer(
      'road-name-$id',
      'symbol',
      'transportation_name',
      filter: _in('class', classes),
      minzoom: minzoom,
      layout: {
        ..._text(_zoom([minzoom, size - 1, 17, size + 1])),
        'symbol-placement': 'line',
        'symbol-spacing': 320,
        'text-letter-spacing': 0.02,
        'text-rotation-alignment': 'map',
        'text-max-angle': 30,
        'text-padding': 6,
      },
      paint: _ink(color, p),
    ),
  _layer(
    'road-shield',
    'symbol',
    'transportation_name',
    filter: _all([
      ['has', 'ref'],
      ['<=', _get('ref_length'), 6],
      _in('class', ['motorway', 'trunk', 'primary']),
    ]),
    minzoom: 7,
    layout: {
      ..._text(10.5, field: ['to-string', _get('ref')]),
      'symbol-placement': [
        'step',
        ['zoom'],
        'point',
        10,
        'line',
      ],
      'symbol-spacing': 420,
      'text-rotation-alignment': 'viewport',
      'icon-rotation-alignment': 'viewport',
      'icon-image': [
        'case',
        _all([_is('class', 'motorway'), _refStartsWith('A')]),
        'shield-blue',
        _refStartsWith('B'),
        'shield-yellow',
        'shield-default',
      ],
      'icon-text-fit': 'both',
      'text-padding': 12,
    },
    paint: {
      'text-color': [
        'case',
        _all([_is('class', 'motorway'), _refStartsWith('A')]),
        p.shieldTextOnBlue,
        p.shieldText,
      ],
    },
  ),
];

/// German road numbers carry their class as a prefix ("A 4", "B 170").
List<Object> _refStartsWith(String letter) => [
  '==',
  [
    'slice',
    ['to-string', _get('ref')],
    0,
    1,
  ],
  letter,
];

List<Json> _waterLabels(MapPalette p) => [
  _layer(
    'waterway-name',
    'symbol',
    'waterway',
    filter: _in('class', ['river', 'canal']),
    minzoom: 12,
    layout: {
      ..._text(_zoom([12, 12, 16, 14]), font: MapPalette.fontRegular),
      'symbol-placement': 'line',
      'symbol-spacing': 420,
      'text-letter-spacing': 0.04,
    },
    paint: {'text-color': p.waterText},
  ),
  for (final (id, placement, geometry) in [
    ('line', 'line', 'LineString'),
    ('point', 'point', 'Point'),
  ])
    _layer(
      'water-name-$id',
      'symbol',
      'water_name',
      filter: [
        '==',
        ['geometry-type'],
        geometry,
      ],
      layout: {
        ..._text(
          _zoom([
            2,
            [
              'match',
              _get('class'),
              ['ocean'],
              13,
              11,
            ],
            12,
            13,
            14,
            11.5,
          ]),
          font: MapPalette.fontRegular,
          maxWidth: 8,
        ),
        'symbol-placement': placement,
        'text-letter-spacing': 0.02,
      },
      paint: {'text-color': p.waterText},
    ),
];

/// Label to the right or left of an icon of [radius] ems.
Json _besideIcon(double radius) => {
  'text-variable-anchor': ['left', 'right'],
  'text-radial-offset': radius,
  'text-justify': 'auto',
};

List<Json> _pois(MapPalette p) {
  final icon = <Object>['match', _get('class')];
  final color = <Object>['match', _get('class')];
  final classes = <String>[];
  for (final MapEntry(key: category, value: icons) in poiIcons.entries) {
    for (final MapEntry(key: poiClass, value: name) in icons.entries) {
      icon.addAll([poiClass, pinName(category, name)]);
      classes.add(poiClass);
    }
    color.addAll([icons.keys.toList(), category.textColor(p)]);
  }
  icon.add('');
  color.add(p.civicText);

  final others = [
    for (final c in classes)
      if (!landmarkPoiClasses.contains(c)) c,
  ];

  Json tier(String id, double minzoom, List<Object> conditions) => _layer(
    'poi-$id',
    'symbol',
    'poi',
    filter: _all([
      ['has', 'name'],
      ...conditions,
    ]),
    minzoom: minzoom,
    layout: {
      ..._text(_zoom([13, 12, 17, 13.5]), maxWidth: 9),
      ..._besideIcon(1.25),
      'icon-image': icon,
      'symbol-sort-key': _get('rank'),
      'text-line-height': 1.15,
      'icon-padding': 6,
      'text-padding': 4,
    },
    paint: _ink('', p)..['text-color'] = color,
  );

  // The data ranks places within a small grid cell, 1 being the most relevant.
  // Later layers win label collisions, so the most important tier comes last.
  return [
    tier('all', 16.5, [
      _in('class', others),
      ['>=', _get('rank'), 25],
    ]),
    tier('common', 15.5, [
      _in('class', others),
      ['>=', _get('rank'), 7],
      ['<', _get('rank'), 25],
    ]),
    tier('notable', 14.5, [
      _in('class', others),
      ['<', _get('rank'), 7],
    ]),
    tier('landmark-minor', 14.5, [
      _in('class', landmarkPoiClasses),
      ['>=', _get('rank'), 7],
    ]),
    tier('landmark', 12.5, [
      _in('class', landmarkPoiClasses),
      ['<', _get('rank'), 7],
    ]),
  ];
}

List<Json> _transit(MapPalette p) {
  Json stop(String id, double minzoom, Object icon, Object filter) => _layer(
    'transit-$id',
    'symbol',
    'poi',
    filter: filter,
    minzoom: minzoom,
    layout: {
      ..._text(_zoom([12, 11.5, 17, 13]), maxWidth: 9),
      ..._besideIcon(0.95),
      'icon-image': icon,
      'text-optional': true,
      'symbol-sort-key': _get('rank'),
      'icon-padding': 4,
    },
    paint: _ink(p.transitText, p),
  );

  return [
    stop('bus', 16, 'transit-bus', _is('class', 'bus')),
    stop(
      'tram',
      15,
      'transit-tram',
      _all([_is('class', 'railway'), _is('subclass', 'tram_stop')]),
    ),
    stop('ferry', 13, 'transit-ferry', _is('class', 'ferry_terminal')),
    stop(
      'metro',
      13.5,
      'transit-metro',
      _all([_is('class', 'railway'), _is('subclass', 'subway')]),
    ),
    stop(
      'station',
      12,
      'transit-rail',
      _all([
        _is('class', 'railway'),
        _in('subclass', ['station', 'halt']),
      ]),
    ),
    _layer(
      'airport-name',
      'symbol',
      'aerodrome_label',
      filter: ['has', 'iata'],
      minzoom: 9,
      layout: {
        ..._text(_zoom([9, 11, 14, 14]), maxWidth: 9),
        ..._besideIcon(1),
        'icon-image': 'transit-airport',
      },
      paint: _ink(p.transitText, p),
    ),
  ];
}

List<Json> _places(MapPalette p) => [
  _layer(
    'district-name',
    'symbol',
    'place',
    filter: _in('class', ['suburb', 'quarter', 'neighbourhood', 'borough']),
    minzoom: 11,
    maxzoom: 16,
    layout: {
      ..._text(_zoom([11, 10, 15, 12.5])),
      'text-transform': 'uppercase',
      'text-letter-spacing': 0.1,
      'symbol-sort-key': _get('rank'),
      'text-padding': 10,
    },
    paint: _ink(p.placeText, p),
  ),
  _layer(
    'village-name',
    'symbol',
    'place',
    filter: _in('class', ['village', 'hamlet', 'isolated_dwelling']),
    minzoom: 10,
    maxzoom: 16,
    layout: {
      ..._text(_zoom([10, 11, 15, 15])),
      'symbol-sort-key': _get('rank'),
      'text-padding': 6,
    },
    paint: _ink(p.placeText, p),
  ),
  for (final (id, placeClass, minzoom, size) in [
    ('town', 'town', 7.0, _zoom([7, 11, 11, 14, 15, 20])),
    (
      'city',
      'city',
      3.0,
      _zoom([
        3,
        11,
        7,
        [
          'case',
          ['<=', _get('rank'), 6],
          16,
          12.5,
        ],
        11,
        [
          'case',
          ['<=', _get('rank'), 6],
          21,
          18,
        ],
      ]),
    ),
  ])
    _layer(
      '$id-name',
      'symbol',
      'place',
      filter: _is('class', placeClass),
      minzoom: minzoom,
      maxzoom: placeClass == 'city' ? 13.5 : 14.5,
      layout: {
        ..._text(size),
        // Overview zooms mark the exact spot with a dot, like a paper atlas.
        'icon-image': [
          'step',
          ['zoom'],
          'city-dot',
          8,
          '',
        ],
        'text-variable-anchor': [
          'step',
          ['zoom'],
          [
            'literal',
            ['bottom', 'top', 'left', 'right'],
          ],
          8,
          [
            'literal',
            ['center'],
          ],
        ],
        'text-radial-offset': [
          'step',
          ['zoom'],
          0.4,
          8,
          0,
        ],
        'text-justify': 'auto',
        'symbol-sort-key': _get('rank'),
      },
      paint: _ink(p.placeText, p, halo: 1.6),
    ),
  _layer(
    'state-name',
    'symbol',
    'place',
    filter: _in('class', ['state', 'province']),
    minzoom: 4.5,
    maxzoom: 8,
    layout: {
      ..._text(_zoom([4.5, 9.5, 8, 13])),
      'text-transform': 'uppercase',
      'text-letter-spacing': 0.12,
      'symbol-sort-key': _get('rank'),
    },
    paint: _ink(p.regionText, p),
  ),
  _layer(
    'country-name',
    'symbol',
    'place',
    filter: _is('class', 'country'),
    minzoom: 1,
    maxzoom: 8,
    layout: {
      ..._text(
        _zoom([
          1,
          [
            'case',
            ['<=', _get('rank'), 2],
            11,
            9,
          ],
          6,
          [
            'case',
            ['<=', _get('rank'), 2],
            19,
            15,
          ],
        ]),
        maxWidth: 7,
      ),
      'symbol-sort-key': _get('rank'),
    },
    paint: _ink(p.placeText, p, halo: 1.6),
  ),
];
