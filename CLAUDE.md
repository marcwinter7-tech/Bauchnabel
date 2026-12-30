# Bauchnabel-Spiel (Godot 4.8, GDScript)

Start: `godot --path .` · Tests: `godot --headless --path . res://tests/alle.tscn` · nach neuen Dateien einmal `godot --headless --path . --import`

- `daten/balancing.json` alle Zahlen und Upgrades, einzige Quelle
- `src/logik` Regeln ohne Anzeige; `spiel.gd` (Autoload Spiel) ist die einzige Stelle, die den Stand ändert
- `src/speichern` Spielstände mit Version und Umwandlung, Einstellungen
- `src/welt` 3D-Welt: Boden, Haare, Fusseln, Spieler, Werkzeuge
- `src/oberflaeche` Anzeige, Menüs, Klang
- `src/netz` Mitspielen
- `assets` Modelle, Texturen, Shader, Klänge, Schriften (Modelle entstehen in Blender, siehe assets/LIESMICH.md)
- `tests` Regel-Tests, automatischer Spieler, Rechenmodell
- `docs` SPIELPLAN.md, Bauvorlagen je Schicht, IDEEN.md, ENTSCHEIDUNGEN.md
- `werkzeuge` Hilfsskripte (Abgleich mit dem Projektordner, Bilder, Bauen)

Stolperfallen
- `main` nur nach Marcs „A“, sonst auf `entwicklung` arbeiten.
- Alles auf dem Bauch wird in Ruhehöhe gerechnet; Atmen und Knurren addiert erst der Shader (`boden_versatz`) bzw. `Gelaende.versatz()`.
- Bilder ohne Grafikkarte: `werkzeuge/bild.sh`, dauert einige Sekunden pro Bild.
