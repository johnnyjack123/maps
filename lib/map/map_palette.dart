/// Every colour and font the base map uses.
///
/// The `Far` variants of a road colour apply when zoomed out.
///
/// Values are CSS hex strings because they go straight into the style JSON.
/// This file stays free of Flutter imports so that `tool/export_style.dart`
/// can run on the plain Dart VM.
class MapPalette {
  const MapPalette({
    required this.land,
    required this.builtUp,
    required this.commercial,
    required this.industrial,
    required this.hospital,
    required this.campus,
    required this.airport,
    required this.runway,
    required this.sand,
    required this.ice,
    required this.wood,
    required this.grass,
    required this.farmland,
    required this.scrub,
    required this.desert,
    required this.park,
    required this.pitch,
    required this.pitchOutline,
    required this.cemetery,
    required this.water,
    required this.building,
    required this.buildingOutline,
    required this.motorway,
    required this.motorwayFar,
    required this.motorwayCasing,
    required this.trunk,
    required this.trunkFar,
    required this.trunkCasing,
    required this.primary,
    required this.primaryCasing,
    required this.collector,
    required this.collectorFar,
    required this.collectorCasing,
    required this.street,
    required this.streetFar,
    required this.pedestrian,
    required this.plaza,
    required this.footpath,
    required this.rail,
    required this.countryBorder,
    required this.stateBorder,
    required this.placeText,
    required this.regionText,
    required this.roadText,
    required this.motorwayText,
    required this.waterText,
    required this.transitText,
    required this.houseNumberText,
    required this.shieldText,
    required this.shieldTextOnBlue,
    required this.halo,
    required this.foodText,
    required this.shoppingText,
    required this.cultureText,
    required this.natureText,
    required this.civicText,
    required this.healthText,
    required this.lodgingText,
    required this.route,
    required this.routeCasing,
    required this.routeAlternative,
    required this.routeAlternativeCasing,
  });

  /// Light palette, sampled from the reference screenshots in Google's public
  /// map styling documentation.
  static const light = MapPalette(
    land: '#f6f5f5',
    builtUp: '#ececeb',
    commercial: '#f8f0de',
    industrial: '#f1efea',
    hospital: '#fce8e6',
    campus: '#eceef1',
    airport: '#e6eaf0',
    runway: '#cfd8e3',
    sand: '#f7eccf',
    ice: '#ffffff',
    wood: '#d3f8e2',
    grass: '#e2f8eb',
    farmland: '#ecf8ef',
    scrub: '#e6f5e4',
    desert: '#f6f0e2',
    park: '#c3f1d5',
    pitch: '#b4e9ca',
    pitchOutline: '#a3dfbc',
    cemetery: '#d5ecdd',
    water: '#90daee',
    building: '#e8e9ed',
    buildingOutline: '#d8dbe0',
    motorway: '#8ba5c1',
    motorwayFar: '#b3c4d6',
    motorwayCasing: '#7695b5',
    trunk: '#9bb1cc',
    trunkFar: '#c3d0dd',
    trunkCasing: '#839dbb',
    primary: '#c0cdda',
    primaryCasing: '#abbbcb',
    collector: '#d8e0e7',
    collectorFar: '#d2dae1',
    collectorCasing: '#c1ccd4',
    street: '#ccd7e0',
    streetFar: '#e3e8ec',
    pedestrian: '#e3e8ec',
    plaza: '#f0f1f3',
    footpath: '#dde3e8',
    rail: '#d0d4d9',
    countryBorder: '#8e9299',
    stateBorder: '#b9bdc4',
    placeText: '#2f3034',
    regionText: '#70757a',
    roadText: '#415163',
    motorwayText: '#263754',
    waterText: '#0a8699',
    transitText: '#3b5162',
    houseNumberText: '#8a9099',
    shieldText: '#3c4043',
    shieldTextOnBlue: '#ffffff',
    halo: '#ffffff',
    foodText: '#d65900',
    shoppingText: '#1a73e8',
    cultureText: '#8242d3',
    natureText: '#19865f',
    civicText: '#546e7a',
    healthText: '#c5362f',
    lodgingText: '#c2337a',
    route: '#2f6bff',
    routeCasing: '#1a45c4',
    routeAlternative: '#a9c0f5',
    routeAlternativeCasing: '#7492d6',
  );

  static const fontRegular = 'roboto_regular';
  static const fontMedium = 'roboto_medium';

  final String land;
  final String builtUp;
  final String commercial;
  final String industrial;
  final String hospital;
  final String campus;
  final String airport;
  final String runway;
  final String sand;
  final String ice;
  final String wood;
  final String grass;
  final String farmland;
  final String scrub;
  final String desert;
  final String park;
  final String pitch;
  final String pitchOutline;
  final String cemetery;
  final String water;
  final String building;
  final String buildingOutline;
  final String motorway;
  final String motorwayFar;
  final String motorwayCasing;
  final String trunk;
  final String trunkFar;
  final String trunkCasing;
  final String primary;
  final String primaryCasing;

  final String collector;
  final String collectorFar;
  final String collectorCasing;
  final String street;
  final String streetFar;
  final String pedestrian;
  final String plaza;
  final String footpath;
  final String rail;
  final String countryBorder;
  final String stateBorder;
  final String placeText;
  final String regionText;
  final String roadText;
  final String motorwayText;
  final String waterText;
  final String transitText;
  final String houseNumberText;
  final String shieldText;
  final String shieldTextOnBlue;
  final String halo;
  final String foodText;
  final String shoppingText;
  final String cultureText;
  final String natureText;
  final String civicText;
  final String healthText;
  final String lodgingText;
  final String route;
  final String routeCasing;
  final String routeAlternative;
  final String routeAlternativeCasing;
}
