# UI-Plan

Stand: erste Version mit Suche, Ortskarte und Routenplanung.
Jede spätere UI-Änderung wird zuerst hier eingeordnet.

## Ziele

Reihenfolge nach Häufigkeit:

1. Einen Ort oder eine Adresse finden.
2. Wissen, was an einer Stelle auf der Karte ist.
3. Eine Route mit Auto, Rad oder zu Fuß planen und vergleichen.
4. Sehen, wo ich gerade bin.

## Grundgerüst

Es gibt eine einzige Seite: die Karte, bildschirmfüllend. Darüber liegen drei feste Bereiche.

| Bereich | Breit (ab 840 px) | Schmal (Handy) |
|---|---|---|
| **Kopf**: Suchfeld oder Routenfelder | Spalte oben links, 400 px | oben, volle Breite |
| **Inhalt**: genau ein Inhalt zur Zeit | in derselben Spalte unter dem Kopf | ziehbares Blatt von unten |
| **Kartenknöpfe** | unten rechts | unten rechts, über dem Blatt |

Der Quellenhinweis steht unten rechts. Am Handy klappt er in seinen Infoknopf ein, sobald sich die
Karte bewegt.

## Zustände der Seite

| Zustand | Kopf | Inhalt | Weiter mit |
|---|---|---|---|
| Start | Suchfeld | – | tippen, Ort antippen, lange drücken |
| Suchen | Suchfeld | Vorschläge, am Handy bildschirmfüllend | Vorschlag wählen, Enter, Esc/Zurück |
| Ort | Suchfeld mit Ortsname | Ortskarte | Route, Schließen |
| Route | Start, Ziel, Verkehrsmittel | Routen und Wegbeschreibung | Verkehrsmittel, Alternative, Schließen |
| Route, Feld aktiv | dieselben Felder | Vorschläge | Vorschlag wählen, Karte antippen |

„Zurück“ (Android), Esc und das Schließen-Kreuz führen immer eine Stufe zurück:
Vorschläge → vorheriger Inhalt, Route → Ort (falls von dort geöffnet) → Start.

## Wo was hingehört

Jede Sache hat genau einen Platz.

| Sache | Platz |
|---|---|
| Ort suchen | Suchfeld im Kopf |
| „Mein Standort“ als Start oder Ziel | erster Vorschlag im Routenfeld |
| Eigenen Standort zeigen | Kartenknopf |
| Punkt auf der Karte als Start oder Ziel | breit: einfach antippen; Handy: Vorschlag „Auf der Karte wählen“ macht die Karte frei |
| Zoomen | Kartenknöpfe, nur mit Maus (breit); am Handy zwei Finger |
| Nach Norden drehen | Kompassknopf, nur sichtbar, wenn die Karte gedreht ist |
| Name, Art, Adresse, Koordinaten eines Ortes | Ortskarte |
| Route starten | Ortskarte (Ort wird Ziel); Knopf im Suchfeld (leere Route) |
| Start und Ziel ändern, tauschen | Routenfelder im Kopf |
| Auto, Rad, zu Fuß | Leiste unter den Routenfeldern |
| Alternativen | Liste im Inhalt; Antippen der grauen Linie wählt dieselbe Alternative |
| Wegbeschreibung | unter der gewählten Route |
| Ort teilen | Ortskarte, neben „Route“ |
| Route teilen | Knopf in der Zeile „Wegbeschreibung“ |
| Geteilten Link öffnen | anklicken oder ins Suchfeld einfügen, siehe [`links.md`](links.md) |
| Hinweis „ohne aktuellen Verkehr“, Herkunft der Route, Kartenfehler melden | Fußzeile der Routenliste |
| Vollständige Quellenangaben, Lizenzen der Software | eigene Seite, Link „Lizenzen“ im Quellenhinweis |

## Gesten auf der Karte

| Geste | Start / Ort | Route |
|---|---|---|
| Tippen auf Ort oder Beschriftung | Ortskarte | füllt das aktive Feld |
| Tippen auf graue Route | – | wählt die Alternative |
| Tippen ins Leere | schließt die Ortskarte | nichts, außer ein Feld ist aktiv |
| Lange drücken, Rechtsklick | Nadel setzen, Ortskarte mit Adresse | füllt das aktive Feld |

## Fälle, die jeder Bereich zeigen muss

- **Vorschläge:** zu wenig Text, lädt, Treffer, keine Treffer, kein Netz, Dienst überlastet
- **Ortskarte:** Name bekannt und Adresse lädt, Adresse da, keine Adresse gefunden
- **Route:** Feld fehlt, lädt, Ergebnis, zu weit für das Verkehrsmittel, kein Weg, kein Netz, Dienst überlastet
- **Standort:** aus, sucht, an, nicht erlaubt, am Gerät ausgeschaltet
- **Geteilter Link:** Ort, vollständige Route, Route ohne bekannten Start (fragt danach), nicht lesbar

Jeder Fehler nennt den nächsten Schritt: „Erneut versuchen“ oder was zu ändern ist.

## Wörter

| Begriff | Bedeutung |
|---|---|
| Ort | alles, was man suchen oder antippen kann, auch eine Adresse |
| Mein Standort | die Position des Geräts |
| Route | Weg von Start nach Ziel |
| Alternative | weitere Route für dieselben Felder |

Auto, Fahrrad, Zu Fuß heißen überall so.

## Platz für später

| Funktion | Platz | Umbau nötig? |
|---|---|---|
| Letzte Suchen, Favoriten | Vorschläge bei leerem Suchfeld | nein |
| Öffnungszeiten, Telefon, Website | weitere Zeilen der Ortskarte | nein |
| Zwischenziele | weitere Zeilen zwischen Start und Ziel | nein, Felder sind eine Liste |
| Bus und Bahn | viertes Verkehrsmittel | nein |
| Navigation mit Ansagen | Knopf „Start“ an der gewählten Route, eigene Vollbildansicht | nein |
| Dunkle Karte, Satellit | Kartenknopf „Ebenen“ | nein |
| Offline-Gebiete, Einstellungen | Menüknopf links im Suchfeld (statt der Lupe) | nein |

## Entscheidungen

- **Wenig Anfragen.** Die öffentlichen Server erlauben nur sehr leichte Nutzung. Vorschläge kommen
  erst ab 3 Zeichen und nach einer kurzen Tipppause, Antworten werden gemerkt, und geroutet wird
  nur das gewählte Verkehrsmittel.
- **Blatt und Tastatur** sind am Handy nie gleichzeitig zu sehen.
- **Start und Ziel sind eine Liste von Stopps**, damit Zwischenziele später nur weitere Zeilen sind.
- **Ein Ort merkt sich seine OpenStreetMap-Kennung**, falls bekannt. Favoriten und Links brauchen sie.
- **Teilen:** Handys zeigen ihr Teilen-Menü, Computer kopieren den Link.
- **Links haben ein eigenes Schema** (`jjmaps://`) statt einer Webadresse, weil es keine Website gibt.
  Gibt es später eine, kann sie dieselben Angaben in ihrer Adresse verwenden.

## Herkunft der bisherigen Teile

| Vorher | Jetzt |
|---|---|
| Vollbildkarte | unverändert, Grundlage der Seite |
| Quellenhinweis unten rechts | bleibt, rückt am Handy über das Blatt, führt zu den Lizenzen |
