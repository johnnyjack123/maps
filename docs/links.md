# Teilbare Links

Ein Link enthält alles, was die App braucht, um einen Ort oder eine Route zu zeigen. Es gibt keinen
Server dazwischen: Jedes Gerät liest den Link selbst und holt Adresse und Route bei den
[Diensten der App](../README.md#dienste).

    jjmaps://place?at=51.05196,13.74162,Frauenkirche&kind=place_of_worship&osm=W123
    jjmaps://route?by=car&stop=&stop=51.16625,13.47144,Dom%20zu%20Mei%C3%9Fen

## Ort: `jjmaps://place`

| Teil | Bedeutung | Pflicht |
|---|---|---|
| `at` | Breite, Länge und Name, mit Komma getrennt; der Name darf fehlen | ja |
| `kind` | Art des Ortes als OpenStreetMap-Wert | nein |
| `osm` | OpenStreetMap-Objekt: `N`, `W` oder `R` und die Nummer | nein |
| `box` | Ausdehnung bei Städten und Straßen: West, Süd, Ost, Nord | nein |

## Route: `jjmaps://route`

| Teil | Bedeutung | Pflicht |
|---|---|---|
| `stop` | zweimal, Start und Ziel, aufgebaut wie `at` | ja |
| `by` | `car`, `bicycle` oder `foot`; ohne Angabe Auto | nein |

Ein leerer `stop` heißt „mein Standort“ und meint den Standort dessen, der den Link **öffnet**. Wer
eine Route ab dem eigenen Standort teilt, verrät also nicht, wo er gerade ist.

## Öffnen

- **Windows:** Das Setup meldet `jjmaps` beim Betriebssystem an. Läuft die App schon, öffnet sich der
  Link im vorhandenen Fenster.
- **Android:** Die App meldet `jjmaps` bei der Installation an.
- **Überall:** Link ins Suchfeld einfügen, auch mitsamt dem Text drumherum. Das hilft bei Messengern,
  die nur `https`-Adressen anklickbar machen, und auf der Website.

## Regeln für Änderungen

- Unbekannte Teile ignoriert die App, neue Teile sind also erlaubt.
- `jjmaps` und die Bedeutung vorhandener Teile bleiben, sonst funktionieren verschickte Links nicht mehr.
- Jeder kann einen Link schreiben. Die App prüft deshalb jeden Teil (`lib/links/map_link.dart`).
