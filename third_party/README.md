# Angepasste Fremdpakete

## maplibre_native 0.5.0

Unveränderte Kopie von [pub.dev](https://pub.dev/packages/maplibre_native/versions/0.5.0)
(ohne `example/` und `test/`), bis auf `lib/src/desktop/desktop_target.dart`.

**Warum:** Manche Vulkan-Treiber unter Windows, zum Beispiel der von
Snapdragon-Notebooks (Adreno X1-85), können ihre Bilder nicht direkt an Flutter
weitergeben. Das Paket kopiert dann jedes Bild über den Arbeitsspeicher, und die
Karte schafft beim Schwenken nur etwa 25 Bilder pro Sekunde.

**Was:** In diesem Fall zeichnet die Karte mit Direct3D 12. Alle anderen Geräte
nutzen weiter Vulkan. Die Stelle ist mit `LOCAL PATCH` markiert.

**Beim Aktualisieren von `maplibre`:** Zuerst den Eintrag `dependency_overrides` in
`pubspec.yaml` entfernen und das Schwenken unter Windows messen:

    flutter run --profile -d windows -t tool/pan_benchmark.dart

Meldet die Konsole `falling back to CPU readback`, wird die Anpassung noch
gebraucht: neue Version hierher kopieren und die markierte Stelle übertragen.
Sonst kann dieser Ordner weg.
