// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_strings.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppStringsDe extends AppStrings {
  AppStringsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Maps';

  @override
  String get searchHint => 'Orte und Adressen suchen';

  @override
  String get searchClear => 'Eingabe löschen';

  @override
  String get searchTypeMore => 'Tippe mindestens 3 Zeichen.';

  @override
  String get searchLoading => 'Suche läuft';

  @override
  String searchEmpty(String query) {
    return 'Nichts gefunden für „$query“. Prüfe die Schreibweise oder ergänze den Ort.';
  }

  @override
  String get searchStart =>
      'Orte und Adressen findest du über Namen, Straße oder Postleitzahl.';

  @override
  String get fieldOnMapHint =>
      'Du kannst den Punkt auch auf der Karte antippen.';

  @override
  String get fieldPickOnMap => 'Auf der Karte wählen';

  @override
  String get fieldPickHint => 'Tippe auf die Stelle, die du meinst.';

  @override
  String get myLocation => 'Mein Standort';

  @override
  String get unknownPlace => 'Ausgewählter Punkt';

  @override
  String get back => 'Zurück';

  @override
  String get close => 'Schließen';

  @override
  String get retry => 'Erneut versuchen';

  @override
  String get copyFailed =>
      'Kopieren hat nicht geklappt. Erlaube den Zugriff auf die Zwischenablage.';

  @override
  String get placeRoute => 'Route';

  @override
  String get placeCopyCoordinates => 'Koordinaten kopieren';

  @override
  String get placeCopied => 'Koordinaten kopiert';

  @override
  String get placeNoAddress => 'Keine Adresse bekannt';

  @override
  String get placeAddressFailed => 'Adresse nicht geladen';

  @override
  String get share => 'Teilen';

  @override
  String get shareCopied => 'Link kopiert';

  @override
  String shareRoute(String start, String destination) {
    return 'Route von $start nach $destination';
  }

  @override
  String shareRouteFrom(String start) {
    return 'Route von $start';
  }

  @override
  String shareRouteTo(String destination) {
    return 'Route nach $destination';
  }

  @override
  String get linkInvalid =>
      'Dieser Link ist unvollständig oder braucht eine neuere Version der App.';

  @override
  String get routePlan => 'Route planen';

  @override
  String get routeStart => 'Start';

  @override
  String get routeDestination => 'Ziel';

  @override
  String get routeStartHint => 'Start wählen';

  @override
  String get routeDestinationHint => 'Ziel wählen';

  @override
  String get routeShare => 'Route teilen';

  @override
  String get routeSwap => 'Start und Ziel tauschen';

  @override
  String get routeIncomplete =>
      'Wähle Start und Ziel, dann erscheint hier die Route.';

  @override
  String get routeLoading => 'Route wird berechnet';

  @override
  String routeVia(String roads) {
    return 'über $roads';
  }

  @override
  String routeViaTwo(String first, String second) {
    return '$first und $second';
  }

  @override
  String get routeFastest => 'Schnellste Route';

  @override
  String get routeAlternative => 'Alternative';

  @override
  String get routeSteps => 'Wegbeschreibung';

  @override
  String get routeNoTraffic => 'Fahrzeit ohne aktuellen Verkehr';

  @override
  String get routeCredit => 'Route: Valhalla, Server von FOSSGIS';

  @override
  String get reportMapError => 'Kartenfehler melden';

  @override
  String get navigationStart => 'Starten';

  @override
  String get navigationEnd => 'Beenden';

  @override
  String get navigationDone => 'Fertig';

  @override
  String get navigationArrived => 'Du hast dein Ziel erreicht.';

  @override
  String get navigationWaiting =>
      'Warte auf ein genaues GPS-Signal. Bleibt das so, erlaube der App den genauen Standort.';

  @override
  String get navigationRerouting => 'Neue Route wird berechnet';

  @override
  String get navigationRerouteFailed =>
      'Keine neue Route geladen. Der nächste Versuch läuft automatisch.';

  @override
  String get navigationNow => 'Jetzt';

  @override
  String get navigationThen => 'Danach';

  @override
  String navigationArrivalTime(String distance, String time) {
    return '$distance · Ankunft $time';
  }

  @override
  String get navigationMute => 'Ansagen ausschalten';

  @override
  String get navigationUnmute => 'Ansagen einschalten';

  @override
  String get navigationNoVoice =>
      'Für Ansagen fehlt eine deutsche Stimme. Installiere sie in den Einstellungen deines Handys unter „Sprachausgabe“.';

  @override
  String get navigationCenter => 'Zentrieren';

  @override
  String get navigationNotice => 'Navigation läuft';

  @override
  String get navigationNoticeText => 'Tippe, um die Karte zu öffnen.';

  @override
  String speakAhead(String distance, String instruction) {
    return 'In $distance: $instruction';
  }

  @override
  String speakMeters(int meters) {
    return '$meters Metern';
  }

  @override
  String speakKilometers(int halves, String kilometers) {
    String _temp0 = intl.Intl.pluralLogic(
      halves,
      locale: localeName,
      other: '$kilometers Kilometern',
      two: 'einem Kilometer',
    );
    return '$_temp0';
  }

  @override
  String get mapCredits => 'Quellen der Karte';

  @override
  String get licenses => 'Lizenzen';

  @override
  String get licensesData =>
      '© 2026 johnnyjack123, MIT-Lizenz\n\nKartendaten, Suche und Routen: © OpenStreetMap-Mitwirkende, Open Database License (openstreetmap.org/copyright)\n\nKartenkacheln: OpenFreeMap, Schema © OpenMapTiles\n\nLandschaftsfarben: VersaTiles Landcover Vectors, Open Database License 1.0, © OpenStreetMap contributors, © ESA WorldCover project 2021 / Contains modified Copernicus Sentinel data (2021) processed by ESA WorldCover consortium (CC BY 4.0)\n\nSuche: Photon, Server von komoot\nRouten: Valhalla, Server von FOSSGIS\nSymbole: Maki von Mapbox (CC0)';

  @override
  String get modeCar => 'Auto';

  @override
  String get modeBicycle => 'Fahrrad';

  @override
  String get modeFoot => 'Zu Fuß';

  @override
  String durationMinutes(int minutes) {
    return '$minutes Min.';
  }

  @override
  String durationHours(int hours, int minutes) {
    return '$hours Std. $minutes Min.';
  }

  @override
  String distanceMeters(int meters) {
    final intl.NumberFormat metersNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String metersString = metersNumberFormat.format(meters);

    return '$metersString m';
  }

  @override
  String distanceKilometers(String kilometers) {
    return '$kilometers km';
  }

  @override
  String get mapLocate => 'Meinen Standort zeigen';

  @override
  String get mapZoomIn => 'Vergrößern';

  @override
  String get mapZoomOut => 'Verkleinern';

  @override
  String get mapNorth => 'Nach Norden ausrichten';

  @override
  String get failureOffline => 'Keine Verbindung. Prüfe dein Internet.';

  @override
  String get failureBusy =>
      'Der Dienst ist gerade überlastet. Versuche es gleich noch einmal.';

  @override
  String get failureUnexpected => 'Der Dienst hat unerwartet geantwortet.';

  @override
  String failureTooFar(String mode) {
    String _temp0 = intl.Intl.selectLogic(mode, {
      'car': 'eine Route mit dem Auto',
      'bicycle': 'eine Route mit dem Fahrrad',
      'other': 'eine Route zu Fuß',
    });
    return 'Diese Strecke ist zu lang für $_temp0. Wähle ein anderes Verkehrsmittel oder ein näheres Ziel.';
  }

  @override
  String get failureNoRoute =>
      'Zwischen diesen Punkten gibt es keinen Weg. Verschiebe Start oder Ziel.';

  @override
  String get locationDenied =>
      'Der Standort ist nicht freigegeben. Erlaube ihn in den Einstellungen deines Geräts oder Browsers.';

  @override
  String get locationDisabled =>
      'Der Standort ist auf diesem Gerät ausgeschaltet.';

  @override
  String get locationUnavailable => 'Dein Standort ließ sich nicht bestimmen.';

  @override
  String placeKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'address': 'Adresse',
      'street': 'Straße',
      'city': 'Stadt',
      'town': 'Stadt',
      'village': 'Dorf',
      'hamlet': 'Weiler',
      'suburb': 'Stadtteil',
      'quarter': 'Stadtviertel',
      'neighbourhood': 'Nachbarschaft',
      'borough': 'Stadtbezirk',
      'state': 'Bundesland',
      'province': 'Provinz',
      'country': 'Land',
      'county': 'Landkreis',
      'administrative': 'Gebiet',
      'island': 'Insel',
      'restaurant': 'Restaurant',
      'fast_food': 'Imbiss',
      'food_court': 'Imbiss',
      'cafe': 'Café',
      'bar': 'Bar',
      'pub': 'Kneipe',
      'beer': 'Biergarten',
      'biergarten': 'Biergarten',
      'ice_cream': 'Eisdiele',
      'bakery': 'Bäckerei',
      'butcher': 'Metzgerei',
      'supermarket': 'Supermarkt',
      'grocery': 'Lebensmittel',
      'convenience': 'Kiosk',
      'kiosk': 'Kiosk',
      'mall': 'Einkaufszentrum',
      'department_store': 'Kaufhaus',
      'clothes': 'Modegeschäft',
      'clothing_store': 'Modegeschäft',
      'shoes': 'Schuhgeschäft',
      'books': 'Buchhandlung',
      'electronics': 'Elektronikmarkt',
      'furniture': 'Möbelhaus',
      'doityourself': 'Baumarkt',
      'hardware': 'Baumarkt',
      'chemist': 'Drogerie',
      'florist': 'Blumenladen',
      'bicycle': 'Fahrradladen',
      'car': 'Autohaus',
      'car_repair': 'Autowerkstatt',
      'hairdresser': 'Friseur',
      'laundry': 'Wäscherei',
      'shop': 'Geschäft',
      'fuel': 'Tankstelle',
      'charging_station': 'Ladestation',
      'parking': 'Parkplatz',
      'bank': 'Bank',
      'atm': 'Geldautomat',
      'post': 'Post',
      'post_office': 'Post',
      'museum': 'Museum',
      'gallery': 'Galerie',
      'art_gallery': 'Galerie',
      'attraction': 'Sehenswürdigkeit',
      'viewpoint': 'Aussichtspunkt',
      'monument': 'Denkmal',
      'memorial': 'Denkmal',
      'castle': 'Schloss',
      'ruins': 'Ruine',
      'theatre': 'Theater',
      'cinema': 'Kino',
      'zoo': 'Zoo',
      'aquarium': 'Aquarium',
      'stadium': 'Stadion',
      'sports_centre': 'Sportzentrum',
      'swimming': 'Schwimmbad',
      'swimming_pool': 'Schwimmbad',
      'playground': 'Spielplatz',
      'park': 'Park',
      'garden': 'Garten',
      'nature_reserve': 'Naturschutzgebiet',
      'forest': 'Wald',
      'wood': 'Wald',
      'peak': 'Berg',
      'water': 'Gewässer',
      'river': 'Fluss',
      'beach': 'Strand',
      'golf': 'Golfplatz',
      'campsite': 'Campingplatz',
      'camp_site': 'Campingplatz',
      'hotel': 'Hotel',
      'lodging': 'Unterkunft',
      'hostel': 'Hostel',
      'guest_house': 'Pension',
      'hospital': 'Krankenhaus',
      'clinic': 'Klinik',
      'doctors': 'Arztpraxis',
      'dentist': 'Zahnarztpraxis',
      'pharmacy': 'Apotheke',
      'veterinary': 'Tierarztpraxis',
      'school': 'Schule',
      'kindergarten': 'Kindergarten',
      'college': 'Hochschule',
      'university': 'Universität',
      'library': 'Bibliothek',
      'town_hall': 'Rathaus',
      'townhall': 'Rathaus',
      'police': 'Polizei',
      'fire_station': 'Feuerwehr',
      'embassy': 'Botschaft',
      'place_of_worship': 'Gotteshaus',
      'church': 'Kirche',
      'cemetery': 'Friedhof',
      'grave_yard': 'Friedhof',
      'station': 'Bahnhof',
      'railway_station': 'Bahnhof',
      'halt': 'Haltepunkt',
      'subway': 'U-Bahn-Station',
      'tram_stop': 'Straßenbahnhaltestelle',
      'bus_stop': 'Bushaltestelle',
      'bus_station': 'Busbahnhof',
      'ferry_terminal': 'Fähranleger',
      'harbor': 'Hafen',
      'aerodrome': 'Flughafen',
      'airport': 'Flughafen',
      'company': 'Firma',
      'office': 'Büro',
      'industrial': 'Gewerbegebiet',
      'commercial': 'Gewerbegebiet',
      'residential': 'Wohngebiet',
      'other': '',
    });
    return '$_temp0';
  }
}
