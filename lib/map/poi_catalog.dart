import 'map_palette.dart';

/// Groups points of interest that share a pin colour.
///
/// The pin colours themselves are baked into the sprite by
/// `tool/sprite/build.mjs`; a test checks that every icon named here exists.
enum PoiCategory { food, shopping, culture, nature, civic, health, lodging }

extension PoiCategoryStyle on PoiCategory {
  String textColor(MapPalette p) => switch (this) {
    PoiCategory.food => p.foodText,
    PoiCategory.shopping => p.shoppingText,
    PoiCategory.culture => p.cultureText,
    PoiCategory.nature => p.natureText,
    PoiCategory.civic => p.civicText,
    PoiCategory.health => p.healthText,
    PoiCategory.lodging => p.lodgingText,
  };
}

/// OpenMapTiles `poi.class` values shown on the map, with their sprite icon.
///
/// Classes missing here (waste baskets, gates, toilets …) stay hidden on
/// purpose: showing everything is what makes many OSM maps look cluttered.
const Map<PoiCategory, Map<String, String>> poiIcons = {
  PoiCategory.food: {
    'restaurant': 'restaurant',
    'fast_food': 'fast-food',
    'cafe': 'cafe',
    'bar': 'bar',
    'beer': 'beer',
    'ice_cream': 'ice-cream',
    'bakery': 'bakery',
  },
  PoiCategory.shopping: {
    'shop': 'shop',
    'grocery': 'grocery',
    'clothing_store': 'clothing-store',
    'alcohol_shop': 'alcohol-shop',
    'butcher': 'shop',
    'hairdresser': 'hairdresser',
    'laundry': 'laundry',
    'music': 'music',
    'fuel': 'fuel',
    'car': 'car',
    'bank': 'bank',
  },
  PoiCategory.culture: {
    'museum': 'museum',
    'attraction': 'attraction',
    'castle': 'castle',
    'monument': 'monument',
    'art_gallery': 'art-gallery',
    'theatre': 'theatre',
    'cinema': 'cinema',
    'zoo': 'zoo',
    'aquarium': 'aquarium',
  },
  PoiCategory.nature: {
    'park': 'park',
    'garden': 'garden',
    'golf': 'golf',
    'campsite': 'campsite',
    'stadium': 'stadium',
    'swimming': 'swimming',
    'playground': 'playground',
  },
  PoiCategory.civic: {
    'town_hall': 'town-hall',
    'college': 'college',
    'school': 'school',
    'library': 'library',
    'police': 'police',
    'fire_station': 'fire-station',
    'post': 'post',
    'place_of_worship': 'place-of-worship',
    'cemetery': 'cemetery',
    'embassy': 'embassy',
    'harbor': 'harbor',
  },
  PoiCategory.health: {
    'hospital': 'hospital',
    'pharmacy': 'pharmacy',
    'doctors': 'doctor',
    'dentist': 'dentist',
    'veterinary': 'veterinary',
  },
  PoiCategory.lodging: {'lodging': 'lodging'},
};

/// Classes that identify a place on their own and therefore show up earliest.
const landmarkPoiClasses = [
  'museum',
  'attraction',
  'castle',
  'zoo',
  'aquarium',
  'stadium',
  'hospital',
  'college',
  'theatre',
  'town_hall',
];

String pinName(PoiCategory category, String icon) =>
    'pin-${category.name}-$icon';
