# Maps

Kartendienst auf Basis offener Daten, gebaut mit Flutter und MapLibre.
Kann bisher: Karte in einem hellen, an Google Maps angelehnten Stil, Suche nach Orten und Adressen,
Ortskarte, Routen mit Auto, Fahrrad und zu Fuß, Navigation mit Ansagen am Handy, eigener Standort,
[teilbare Links](docs/links.md). Ein eigener Server ist nicht nötig.

## Installieren

Die neueste Version liegt unter [Releases](https://github.com/johnnyjack123/maps/releases/latest):
Setup-Dateien für Windows (ARM und Intel/AMD) und eine APK für Android.

## Kontakt

Fragen, Fehler und Hinweise, auch von Betreibern der genutzten Dienste:
[maps-kontakt.limelight137@aleeas.com](mailto:maps-kontakt.limelight137@aleeas.com) oder als
[Issue](https://github.com/johnnyjack123/maps/issues).

## Aus dem Quellcode starten

    flutter run -d chrome
    flutter run -d windows

## Dienste

| Aufgabe | Dienst | Regeln |
|---|---|---|
| Suche | [Photon](https://github.com/komoot/photon), Server von Komoot | nur sehr wenige Anfragen, sonst eigener Server |
| Routen | [Valhalla](https://valhalla.github.io/valhalla/), Server von [FOSSGIS](https://www.fossgis.de/arbeitsgruppen/osm-server/nutzungsbedingungen/) | im Schnitt höchstens 10 Anfragen pro Minute, über alle Nutzer zusammen |

Jedes Gerät fragt die Dienste direkt ab. FOSSGIS zählt trotzdem alle Nutzer der App zusammen, deshalb
braucht die App eigene oder bezahlte Server, sobald sie viele Leute nutzen. Andere Adressen gehen ohne
Codeänderung:

    flutter run -d chrome --dart-define=SEARCH_URL=https://… --dart-define=ROUTING_URL=https://…

`CLIENT_ID` legt genauso fest, mit welchem Namen sich die App bei den Diensten meldet.

## Aufbau

Was wo auf der Seite steht und warum: [`docs/ui-plan.md`](docs/ui-plan.md).

| Datei | Inhalt |
|---|---|
| `lib/app/maps_session.dart` | Zustand der Seite: Suche, Ort, Route |
| `lib/ui/` | Suchleiste, Ortskarte, Routenliste, Kartenknöpfe |
| `lib/design/` | Farben, Abstände und Theme der Oberfläche |
| `lib/l10n/app_de.arb` | alle Texte; `flutter gen-l10n` erzeugt den Code dazu |
| `lib/places/`, `lib/routing/` | Anbindung von Photon und Valhalla |
| `lib/location/` | Standort des Geräts |
| `lib/navigation/` | Verfolgen der Route, Ansagen, neue Route nach dem Abkommen |
| `lib/links/map_link.dart` | teilbare Links, Aufbau in [`docs/links.md`](docs/links.md) |
| `lib/map/map_view.dart` | Karte mit Route, Nadel und Standort |
| `lib/map/map_palette.dart` | alle Kartenfarben |
| `lib/map/map_style.dart` | Straßenbreiten, Ebenen und Beschriftungen |
| `lib/map/poi_catalog.dart` | welche Orte mit welchem Pin erscheinen |
| `tool/sprite/` | erzeugt Pins und Straßenschilder (`npm install && npm run build`) |
| `windows/installer/` | Setup für Windows |
| `tool/pan_benchmark.dart` | misst, wie flüssig die Karte beim Schwenken läuft |
| `third_party/` | angepasstes Kartenpaket, siehe `third_party/README.md` |
| `tool/export_style.dart` | gibt den Stil als JSON aus, etwa für den Editor Maputnik |

## Releases

Jeder Push auf `main` läuft durch `.github/workflows/release.yml`: Tests, Builds für Windows ARM64,
Windows x64 und Android ARM64, danach ein Release `0.1.<Nummer>`. Änderungen nur an Markdown-Dateien
oder in `docs/` lösen keines aus. Die Windows-Setups werden dabei installiert und mit zwei Links geprüft;
die Screenshots davon hängen am Lauf der Action.

Android nimmt ein Update nur an, wenn es mit demselben Schlüssel signiert ist. Einmalig einrichten:

    powershell -ExecutionPolicy Bypass -File tool\android-signing-key.ps1

„Android check“ im Reiter Actions startet die App bei Bedarf in einem Emulator, öffnet dort Links und
fährt eine Navigation ab.

## Quellen und Lizenzen

Der Code steht unter der [MIT-Lizenz](LICENSE). Ausgenommen ist das Kartenpaket in
`third_party/maplibre_native`, es behält [seine eigene](third_party/maplibre_native/LICENSE).

In der App führt der Link „Lizenzen“ unten rechts auf der Karte zu allen Angaben.

- Kartendaten: © OpenStreetMap-Mitwirkende (ODbL), Schema © OpenMapTiles, Kacheln von OpenFreeMap
- Landschaftsfarben bis Zoom 12: Kacheln von VersaTiles (ODbL, CC BY 4.0), © OpenStreetMap-Mitwirkende,
  © ESA WorldCover project 2021 / Contains modified Copernicus Sentinel data (2021) processed by ESA WorldCover consortium.
  VersaTiles möchte per E-Mail Bescheid bekommen, wenn eine App die Server nutzt
  ([Bedingungen](https://versatiles.org/terms/)).
- Schrift: Roboto (Apache 2.0), als Kartenschrift aufbereitet von VersaTiles
- Suche und Routen: © OpenStreetMap-Mitwirkende (ODbL)
- Symbole: Maki von Mapbox (CC0)
