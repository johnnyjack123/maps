import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_strings_de.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppStrings
/// returned by `AppStrings.of(context)`.
///
/// Applications need to include `AppStrings.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_strings.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppStrings.localizationsDelegates,
///   supportedLocales: AppStrings.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppStrings.supportedLocales
/// property.
abstract class AppStrings {
  AppStrings(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppStrings of(BuildContext context) {
    return Localizations.of<AppStrings>(context, AppStrings)!;
  }

  static const LocalizationsDelegate<AppStrings> delegate =
      _AppStringsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('de')];

  /// No description provided for @appTitle.
  ///
  /// In de, this message translates to:
  /// **'Maps'**
  String get appTitle;

  /// No description provided for @searchHint.
  ///
  /// In de, this message translates to:
  /// **'Orte und Adressen suchen'**
  String get searchHint;

  /// No description provided for @searchClear.
  ///
  /// In de, this message translates to:
  /// **'Eingabe löschen'**
  String get searchClear;

  /// No description provided for @searchTypeMore.
  ///
  /// In de, this message translates to:
  /// **'Tippe mindestens 3 Zeichen.'**
  String get searchTypeMore;

  /// No description provided for @searchLoading.
  ///
  /// In de, this message translates to:
  /// **'Suche läuft'**
  String get searchLoading;

  /// No description provided for @searchEmpty.
  ///
  /// In de, this message translates to:
  /// **'Nichts gefunden für „{query}“. Prüfe die Schreibweise oder ergänze den Ort.'**
  String searchEmpty(String query);

  /// No description provided for @searchStart.
  ///
  /// In de, this message translates to:
  /// **'Orte und Adressen findest du über Namen, Straße oder Postleitzahl.'**
  String get searchStart;

  /// No description provided for @fieldOnMapHint.
  ///
  /// In de, this message translates to:
  /// **'Du kannst den Punkt auch auf der Karte antippen.'**
  String get fieldOnMapHint;

  /// No description provided for @fieldPickOnMap.
  ///
  /// In de, this message translates to:
  /// **'Auf der Karte wählen'**
  String get fieldPickOnMap;

  /// No description provided for @fieldPickHint.
  ///
  /// In de, this message translates to:
  /// **'Tippe auf die Stelle, die du meinst.'**
  String get fieldPickHint;

  /// No description provided for @myLocation.
  ///
  /// In de, this message translates to:
  /// **'Mein Standort'**
  String get myLocation;

  /// No description provided for @unknownPlace.
  ///
  /// In de, this message translates to:
  /// **'Ausgewählter Punkt'**
  String get unknownPlace;

  /// No description provided for @back.
  ///
  /// In de, this message translates to:
  /// **'Zurück'**
  String get back;

  /// No description provided for @close.
  ///
  /// In de, this message translates to:
  /// **'Schließen'**
  String get close;

  /// No description provided for @retry.
  ///
  /// In de, this message translates to:
  /// **'Erneut versuchen'**
  String get retry;

  /// No description provided for @copyFailed.
  ///
  /// In de, this message translates to:
  /// **'Kopieren hat nicht geklappt. Erlaube den Zugriff auf die Zwischenablage.'**
  String get copyFailed;

  /// No description provided for @placeRoute.
  ///
  /// In de, this message translates to:
  /// **'Route'**
  String get placeRoute;

  /// No description provided for @placeCopyCoordinates.
  ///
  /// In de, this message translates to:
  /// **'Koordinaten kopieren'**
  String get placeCopyCoordinates;

  /// No description provided for @placeCopied.
  ///
  /// In de, this message translates to:
  /// **'Koordinaten kopiert'**
  String get placeCopied;

  /// No description provided for @placeNoAddress.
  ///
  /// In de, this message translates to:
  /// **'Keine Adresse bekannt'**
  String get placeNoAddress;

  /// No description provided for @placeAddressFailed.
  ///
  /// In de, this message translates to:
  /// **'Adresse nicht geladen'**
  String get placeAddressFailed;

  /// No description provided for @share.
  ///
  /// In de, this message translates to:
  /// **'Teilen'**
  String get share;

  /// No description provided for @shareCopied.
  ///
  /// In de, this message translates to:
  /// **'Link kopiert'**
  String get shareCopied;

  /// No description provided for @shareRoute.
  ///
  /// In de, this message translates to:
  /// **'Route von {start} nach {destination}'**
  String shareRoute(String start, String destination);

  /// No description provided for @shareRouteFrom.
  ///
  /// In de, this message translates to:
  /// **'Route von {start}'**
  String shareRouteFrom(String start);

  /// No description provided for @shareRouteTo.
  ///
  /// In de, this message translates to:
  /// **'Route nach {destination}'**
  String shareRouteTo(String destination);

  /// No description provided for @linkInvalid.
  ///
  /// In de, this message translates to:
  /// **'Dieser Link ist unvollständig oder braucht eine neuere Version der App.'**
  String get linkInvalid;

  /// No description provided for @routePlan.
  ///
  /// In de, this message translates to:
  /// **'Route planen'**
  String get routePlan;

  /// No description provided for @routeStart.
  ///
  /// In de, this message translates to:
  /// **'Start'**
  String get routeStart;

  /// No description provided for @routeDestination.
  ///
  /// In de, this message translates to:
  /// **'Ziel'**
  String get routeDestination;

  /// No description provided for @routeStartHint.
  ///
  /// In de, this message translates to:
  /// **'Start wählen'**
  String get routeStartHint;

  /// No description provided for @routeDestinationHint.
  ///
  /// In de, this message translates to:
  /// **'Ziel wählen'**
  String get routeDestinationHint;

  /// No description provided for @routeShare.
  ///
  /// In de, this message translates to:
  /// **'Route teilen'**
  String get routeShare;

  /// No description provided for @routeSwap.
  ///
  /// In de, this message translates to:
  /// **'Start und Ziel tauschen'**
  String get routeSwap;

  /// No description provided for @routeIncomplete.
  ///
  /// In de, this message translates to:
  /// **'Wähle Start und Ziel, dann erscheint hier die Route.'**
  String get routeIncomplete;

  /// No description provided for @routeLoading.
  ///
  /// In de, this message translates to:
  /// **'Route wird berechnet'**
  String get routeLoading;

  /// No description provided for @routeVia.
  ///
  /// In de, this message translates to:
  /// **'über {roads}'**
  String routeVia(String roads);

  /// No description provided for @routeViaTwo.
  ///
  /// In de, this message translates to:
  /// **'{first} und {second}'**
  String routeViaTwo(String first, String second);

  /// No description provided for @routeFastest.
  ///
  /// In de, this message translates to:
  /// **'Schnellste Route'**
  String get routeFastest;

  /// No description provided for @routeAlternative.
  ///
  /// In de, this message translates to:
  /// **'Alternative'**
  String get routeAlternative;

  /// No description provided for @routeSteps.
  ///
  /// In de, this message translates to:
  /// **'Wegbeschreibung'**
  String get routeSteps;

  /// No description provided for @routeNoTraffic.
  ///
  /// In de, this message translates to:
  /// **'Fahrzeit ohne aktuellen Verkehr'**
  String get routeNoTraffic;

  /// No description provided for @routeCredit.
  ///
  /// In de, this message translates to:
  /// **'Route: Valhalla, Server von FOSSGIS'**
  String get routeCredit;

  /// No description provided for @reportMapError.
  ///
  /// In de, this message translates to:
  /// **'Kartenfehler melden'**
  String get reportMapError;

  /// No description provided for @navigationStart.
  ///
  /// In de, this message translates to:
  /// **'Starten'**
  String get navigationStart;

  /// No description provided for @navigationEnd.
  ///
  /// In de, this message translates to:
  /// **'Beenden'**
  String get navigationEnd;

  /// No description provided for @navigationDone.
  ///
  /// In de, this message translates to:
  /// **'Fertig'**
  String get navigationDone;

  /// No description provided for @navigationArrived.
  ///
  /// In de, this message translates to:
  /// **'Du hast dein Ziel erreicht.'**
  String get navigationArrived;

  /// No description provided for @navigationWaiting.
  ///
  /// In de, this message translates to:
  /// **'Warte auf ein genaues GPS-Signal. Bleibt das so, erlaube der App den genauen Standort.'**
  String get navigationWaiting;

  /// No description provided for @navigationRerouting.
  ///
  /// In de, this message translates to:
  /// **'Neue Route wird berechnet'**
  String get navigationRerouting;

  /// No description provided for @navigationRerouteFailed.
  ///
  /// In de, this message translates to:
  /// **'Keine neue Route geladen. Der nächste Versuch läuft automatisch.'**
  String get navigationRerouteFailed;

  /// No description provided for @navigationNow.
  ///
  /// In de, this message translates to:
  /// **'Jetzt'**
  String get navigationNow;

  /// No description provided for @navigationThen.
  ///
  /// In de, this message translates to:
  /// **'Danach'**
  String get navigationThen;

  /// No description provided for @navigationArrivalTime.
  ///
  /// In de, this message translates to:
  /// **'{distance} · Ankunft {time}'**
  String navigationArrivalTime(String distance, String time);

  /// No description provided for @navigationMute.
  ///
  /// In de, this message translates to:
  /// **'Ansagen ausschalten'**
  String get navigationMute;

  /// No description provided for @navigationUnmute.
  ///
  /// In de, this message translates to:
  /// **'Ansagen einschalten'**
  String get navigationUnmute;

  /// No description provided for @navigationNoVoice.
  ///
  /// In de, this message translates to:
  /// **'Für Ansagen fehlt eine deutsche Stimme. Installiere sie in den Einstellungen deines Handys unter „Sprachausgabe“.'**
  String get navigationNoVoice;

  /// No description provided for @navigationCenter.
  ///
  /// In de, this message translates to:
  /// **'Zentrieren'**
  String get navigationCenter;

  /// No description provided for @navigationNotice.
  ///
  /// In de, this message translates to:
  /// **'Navigation läuft'**
  String get navigationNotice;

  /// No description provided for @navigationNoticeText.
  ///
  /// In de, this message translates to:
  /// **'Tippe, um die Karte zu öffnen.'**
  String get navigationNoticeText;

  /// No description provided for @speakAhead.
  ///
  /// In de, this message translates to:
  /// **'In {distance}: {instruction}'**
  String speakAhead(String distance, String instruction);

  /// No description provided for @speakMeters.
  ///
  /// In de, this message translates to:
  /// **'{meters} Metern'**
  String speakMeters(int meters);

  /// No description provided for @speakKilometers.
  ///
  /// In de, this message translates to:
  /// **'{halves, plural, =2{einem Kilometer} other{{kilometers} Kilometern}}'**
  String speakKilometers(int halves, String kilometers);

  /// No description provided for @mapCredits.
  ///
  /// In de, this message translates to:
  /// **'Quellen der Karte'**
  String get mapCredits;

  /// No description provided for @licenses.
  ///
  /// In de, this message translates to:
  /// **'Lizenzen'**
  String get licenses;

  /// No description provided for @licensesData.
  ///
  /// In de, this message translates to:
  /// **'© 2026 johnnyjack123, MIT-Lizenz\n\nKartendaten, Suche und Routen: © OpenStreetMap-Mitwirkende, Open Database License (openstreetmap.org/copyright)\n\nKartenkacheln: OpenFreeMap, Schema © OpenMapTiles\n\nLandschaftsfarben: VersaTiles Landcover Vectors, Open Database License 1.0, © OpenStreetMap contributors, © ESA WorldCover project 2021 / Contains modified Copernicus Sentinel data (2021) processed by ESA WorldCover consortium (CC BY 4.0)\n\nSuche: Photon, Server von komoot\nRouten: Valhalla, Server von FOSSGIS\nSymbole: Maki von Mapbox (CC0)'**
  String get licensesData;

  /// No description provided for @modeCar.
  ///
  /// In de, this message translates to:
  /// **'Auto'**
  String get modeCar;

  /// No description provided for @modeBicycle.
  ///
  /// In de, this message translates to:
  /// **'Fahrrad'**
  String get modeBicycle;

  /// No description provided for @modeFoot.
  ///
  /// In de, this message translates to:
  /// **'Zu Fuß'**
  String get modeFoot;

  /// No description provided for @durationMinutes.
  ///
  /// In de, this message translates to:
  /// **'{minutes} Min.'**
  String durationMinutes(int minutes);

  /// No description provided for @durationHours.
  ///
  /// In de, this message translates to:
  /// **'{hours} Std. {minutes} Min.'**
  String durationHours(int hours, int minutes);

  /// No description provided for @distanceMeters.
  ///
  /// In de, this message translates to:
  /// **'{meters} m'**
  String distanceMeters(int meters);

  /// No description provided for @distanceKilometers.
  ///
  /// In de, this message translates to:
  /// **'{kilometers} km'**
  String distanceKilometers(String kilometers);

  /// No description provided for @mapLocate.
  ///
  /// In de, this message translates to:
  /// **'Meinen Standort zeigen'**
  String get mapLocate;

  /// No description provided for @mapZoomIn.
  ///
  /// In de, this message translates to:
  /// **'Vergrößern'**
  String get mapZoomIn;

  /// No description provided for @mapZoomOut.
  ///
  /// In de, this message translates to:
  /// **'Verkleinern'**
  String get mapZoomOut;

  /// No description provided for @mapNorth.
  ///
  /// In de, this message translates to:
  /// **'Nach Norden ausrichten'**
  String get mapNorth;

  /// No description provided for @failureOffline.
  ///
  /// In de, this message translates to:
  /// **'Keine Verbindung. Prüfe dein Internet.'**
  String get failureOffline;

  /// No description provided for @failureBusy.
  ///
  /// In de, this message translates to:
  /// **'Der Dienst ist gerade überlastet. Versuche es gleich noch einmal.'**
  String get failureBusy;

  /// No description provided for @failureUnexpected.
  ///
  /// In de, this message translates to:
  /// **'Der Dienst hat unerwartet geantwortet.'**
  String get failureUnexpected;

  /// No description provided for @failureTooFar.
  ///
  /// In de, this message translates to:
  /// **'Diese Strecke ist zu lang für {mode, select, car{eine Route mit dem Auto} bicycle{eine Route mit dem Fahrrad} other{eine Route zu Fuß}}. Wähle ein anderes Verkehrsmittel oder ein näheres Ziel.'**
  String failureTooFar(String mode);

  /// No description provided for @failureNoRoute.
  ///
  /// In de, this message translates to:
  /// **'Zwischen diesen Punkten gibt es keinen Weg. Verschiebe Start oder Ziel.'**
  String get failureNoRoute;

  /// No description provided for @locationDenied.
  ///
  /// In de, this message translates to:
  /// **'Der Standort ist nicht freigegeben. Erlaube ihn in den Einstellungen deines Geräts oder Browsers.'**
  String get locationDenied;

  /// No description provided for @locationDisabled.
  ///
  /// In de, this message translates to:
  /// **'Der Standort ist auf diesem Gerät ausgeschaltet.'**
  String get locationDisabled;

  /// No description provided for @locationUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Dein Standort ließ sich nicht bestimmen.'**
  String get locationUnavailable;

  /// No description provided for @placeKind.
  ///
  /// In de, this message translates to:
  /// **'{kind, select, address{Adresse} street{Straße} city{Stadt} town{Stadt} village{Dorf} hamlet{Weiler} suburb{Stadtteil} quarter{Stadtviertel} neighbourhood{Nachbarschaft} borough{Stadtbezirk} state{Bundesland} province{Provinz} country{Land} county{Landkreis} administrative{Gebiet} island{Insel} restaurant{Restaurant} fast_food{Imbiss} food_court{Imbiss} cafe{Café} bar{Bar} pub{Kneipe} beer{Biergarten} biergarten{Biergarten} ice_cream{Eisdiele} bakery{Bäckerei} butcher{Metzgerei} supermarket{Supermarkt} grocery{Lebensmittel} convenience{Kiosk} kiosk{Kiosk} mall{Einkaufszentrum} department_store{Kaufhaus} clothes{Modegeschäft} clothing_store{Modegeschäft} shoes{Schuhgeschäft} books{Buchhandlung} electronics{Elektronikmarkt} furniture{Möbelhaus} doityourself{Baumarkt} hardware{Baumarkt} chemist{Drogerie} florist{Blumenladen} bicycle{Fahrradladen} car{Autohaus} car_repair{Autowerkstatt} hairdresser{Friseur} laundry{Wäscherei} shop{Geschäft} fuel{Tankstelle} charging_station{Ladestation} parking{Parkplatz} bank{Bank} atm{Geldautomat} post{Post} post_office{Post} museum{Museum} gallery{Galerie} art_gallery{Galerie} attraction{Sehenswürdigkeit} viewpoint{Aussichtspunkt} monument{Denkmal} memorial{Denkmal} castle{Schloss} ruins{Ruine} theatre{Theater} cinema{Kino} zoo{Zoo} aquarium{Aquarium} stadium{Stadion} sports_centre{Sportzentrum} swimming{Schwimmbad} swimming_pool{Schwimmbad} playground{Spielplatz} park{Park} garden{Garten} nature_reserve{Naturschutzgebiet} forest{Wald} wood{Wald} peak{Berg} water{Gewässer} river{Fluss} beach{Strand} golf{Golfplatz} campsite{Campingplatz} camp_site{Campingplatz} hotel{Hotel} lodging{Unterkunft} hostel{Hostel} guest_house{Pension} hospital{Krankenhaus} clinic{Klinik} doctors{Arztpraxis} dentist{Zahnarztpraxis} pharmacy{Apotheke} veterinary{Tierarztpraxis} school{Schule} kindergarten{Kindergarten} college{Hochschule} university{Universität} library{Bibliothek} town_hall{Rathaus} townhall{Rathaus} police{Polizei} fire_station{Feuerwehr} embassy{Botschaft} place_of_worship{Gotteshaus} church{Kirche} cemetery{Friedhof} grave_yard{Friedhof} station{Bahnhof} railway_station{Bahnhof} halt{Haltepunkt} subway{U-Bahn-Station} tram_stop{Straßenbahnhaltestelle} bus_stop{Bushaltestelle} bus_station{Busbahnhof} ferry_terminal{Fähranleger} harbor{Hafen} aerodrome{Flughafen} airport{Flughafen} company{Firma} office{Büro} industrial{Gewerbegebiet} commercial{Gewerbegebiet} residential{Wohngebiet} other{}}'**
  String placeKind(String kind);
}

class _AppStringsDelegate extends LocalizationsDelegate<AppStrings> {
  const _AppStringsDelegate();

  @override
  Future<AppStrings> load(Locale locale) {
    return SynchronousFuture<AppStrings>(lookupAppStrings(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppStringsDelegate old) => false;
}

AppStrings lookupAppStrings(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppStringsDe();
  }

  throw FlutterError(
    'AppStrings.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
