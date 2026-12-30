# Angepasste Fremdpakete

## maplibre_native 0.5.0

Unveränderte Kopie von [pub.dev](https://pub.dev/packages/maplibre_native/versions/0.5.0)
(ohne `example/` und `test/`), bis auf die mit `LOCAL PATCH` markierten Stellen in
`lib/src/desktop/`, `desktop/include/` und die zugehörige Funktion in `windows/`.

**Warum:** Der Vulkan-Treiber von Snapdragon-Notebooks (Adreno X1-85) kann seine
Bilder nicht direkt an Flutter weitergeben:

- Ältere Treiber bieten es nicht an. Das Paket kopiert dann jedes Bild über den
  Arbeitsspeicher, und die Karte schafft beim Schwenken nur etwa 25 Bilder pro
  Sekunde.
- Treiber 31.0.187.1 (Dezember 2026) bietet es an, liefert aber leere Bilder. Die
  Karte bleibt ohne Fehlermeldung weiß.

**Was:** Auf Grafikchips von Qualcomm zeichnet die Karte immer mit Direct3D 12.
Alle anderen Geräte nutzen Vulkan, und Direct3D 12 nur dann, wenn Vulkan die
Weitergabe nicht anbietet.

**Beim Aktualisieren von `maplibre`:** Zuerst den Eintrag `dependency_overrides` in
`pubspec.yaml` entfernen und das Schwenken unter Windows messen:

    flutter run --profile -d windows -t tool/pan_benchmark.dart

Dabei auch hinsehen: Die Messung meldet 60 Bilder pro Sekunde, selbst wenn das
Fenster weiß bleibt. Ist es weiß oder meldet die Konsole
`falling back to CPU readback`, wird die Anpassung noch gebraucht: neue Version
hierher kopieren und die markierten Stellen übertragen.
Sonst kann dieser Ordner weg.

Nach jedem Aktualisieren in der App unten rechts „Lizenzen“ öffnen: Version 0.5.0 wird mit
Windows-Zeilenenden ausgeliefert, und das Paket kann seine eigenen Lizenzdateien so nicht lesen. Hier im
Repository sind sie umgewandelt.
