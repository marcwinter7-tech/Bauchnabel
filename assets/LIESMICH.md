# Modelle, Texturen, Shader (gehört dem Stil-Thread)
Alles Aussehen steht zentral in `look.gd`. Diese Ordner werden immer als Ganzes ersetzt, also hier nichts von Hand ändern.
Quellen (Blender-Skripte): `/mnt/project-files/bauchnabel-quellen/`

## In project.godot nötig (shader_globals)
`boden_welle` vec4, `wind_richtung` vec2 (0.86, 0.5), `wind_staerke` float (0.35), `wind_zeit` float (jedes Bild += delta × Tempo),
`haar_wurzel`, `haar_mitte`, `haar_spitze` als `color`. Dazu die Werte unter `[rendering]` aus `assets/projekt_vorlage.godot`.

## Aufruf
- `Look.licht_aufbauen(node)` Sonne, Umgebung, Farbkurve, Schliff. Gibt {sonne, umgebung, schliff} zurück.
- `Look.landschaft_bauen(node, tal)` Bauch + Fusseltal + dichtes Haar ringsum (87.000). Nur Netz "Haut" und "Tal" fürs Höhenbild nehmen.
- `Look.material("fussel" | "nest" | "haar" | "haar_dick" | "flaum" | "haut" | "tal")`, `Look.netz(datei, name)`, `Look.einkleiden(node, werkzeug)`, `Look.fussel_farbe(zufall)`.

## Bausteine (alle für MultiMesh mit Farben und Custom-Daten)
| Datei | Netze | Hinweis |
|---|---|---|
| fussel.glb | FusselNah0..4 (Kern, 4 Faserschalen, 340 lose Fäden), FusselFern0..4 | Durchmesser 1 m, Mitte im Ursprung. INSTANCE_COLOR = Farbe aus Look.fussel_farbe. Nah nur bis etwa 14 m benutzen. |
| nest.glb | Nest0Nah, Nest1Nah, Nest0Fern, Nest1Fern | 2,5 m, Ursprung am Boden, Farben eingebaut, INSTANCE_COLOR weiß |
| haar.glb | HaarNah (232 Dreiecke), HaarFern (52), HaarBand (11, für Flaum) | gerade +Y, Länge 1, Wurzel im Ursprung, UV.y 1 an der Wurzel, 0 an der Spitze |

Haar-Instanzen: gleichmäßig mit der Länge skalieren, nicht um Y drehen. INSTANCE_CUSTOM = (Krümmung x, Krümmung z, Zufall 0..1, Länge nach dem Schnitt 0..1), INSTANCE_COLOR.a = Dicke. Beim Schnitt a kleiner setzen: bleibt als Stoppel mit heller Schnittfläche stehen.
Krümmung: dünn 0,6 bis 1,5, dick 0,3 bis 0,9. Eigene Shader: `haar_biegen.gdshaderinc`, `haar_farbe.gdshaderinc` einbinden.

## Nachtrag 04:20
- `Look.landschaft_bauen(node, true)` baut jetzt auch den Fusselberg (830 Fussel), den Schlamm mit 660 Krümeln und den Honig. Zum Draufstellen: Netz "Tal" (Fusselberg, liegt etwas unter den Kuppen), "Grund" (Schlamm), "Honig".
- fussel.glb hat neu `FusselMittel0..4` (3.300 Dreiecke) für 14 bis 35 m. Nah 7.200, Fern 1.440.
- `kruemel.glb` Kruemel0..4 (160 Dreiecke), `Look.material("kruemel")`, `Look.keks_farbe(0..1)`.
- Schlafzimmer mit Gesicht: `texturen/zimmer.webp`, wird von `Look.licht_aufbauen` geladen. Zurzeit kleine Auflösung, die große kommt.
- Flaum schöner verteilen: 60 % einzelne Halme, 40 % in Büscheln von 2 bis 7 mit fast gleicher Neigung, Länge 0,5 bis 1,1 m, jedes siebte Büschel 1,9-mal so lang. Beispiel: `_wiese()` in bauchnabel-quellen/schau.gd.

## Sauger (fertig, mit Händen und Animationen)
`var s := Look.werkzeug_laden("sauger")`, an die Kamera hängen, kein Versatz. Look setzt Stoffe, 55 Grad Sichtfeld, kein Durchstechen und die Schleifen.
- Animationen: `ziehen` 0,75 s, `ruhe` (Schleife 4 s), `start` 0,35 s, `benutzen` (Schleife 1 s), `stopp` 0,65 s, `stoss` 0,24 s (Rückstoß je Schuss, sonst danach zurück zu ruhe), `wegstecken` 0,36 s. Überblenden mit 0,08 s sieht am besten aus.
- Ein- und ausblenden: `Duese_normal`, `Duese_breit` (Trichterdüse), `Duese_lang` (Rüsseldüse), `Grosses_maul` (zusätzlich zur normalen Düse), `Motor_1` bis `Motor_4`.
- `Tank`: Drehpunkt unten, für Tankstufen in der Höhe skalieren (y 1,0 bis 1,5). `Fuellung_00` bis `Fuellung_23`: von unten nach oben sortiert, so viele zeigen wie der Tank voll ist.
- `Zeiger`: Drehung um y, -2,0 = leer, +2,0 = voll (die Animationen bewegen ihn mit). `Muendung` und `Auswurf` sind Marker, -Z der Kamera ist vorn.

## Leere Hände (haende.glb)
`Look.werkzeug_laden("haende")`, wie der Sauger an die Kamera. Animationen: `ziehen` 0,5 s, `ruhe` (Schleife), `aufheben` 0,62 s (Zugriff bei 0,24 s, dann den Fussel aus der Welt nehmen), `halten` (Schleife), `werfen` 0,62 s (Fussel verlässt die Hand bei 0,20 s), `wegstecken` 0,3 s.
Fussel in der Hand: `var f := Look.fussel_in_hand(haende, sorte, farbe)`, beim Wurf `f.queue_free()` und den echten Fussel ab `Halt` losfliegen lassen.

## Fusselmühle (muehle.glb)
`load(...).instantiate()` und `Look.einkleiden(m)`. Ursprung am Boden, 0,12 m einsinken lassen, Front zeigt nach +Z. Trichterrand 5,1 m hoch, Öffnung 2,4 m Radius.
- Drehen per Code um die eigene z-Achse: `Rad_1` (22 Zähne), `Rad_2` (12, Gegenrichtung, 1,83-fach), `Rad_3` (9), `kauf_mahlwerk_1` (17, Gegenrichtung, 1,29-fach), `Kurbel`, `kauf_schwung` (Schwungrad, die Gewichte hängen daran). Um die x-Achse: `Walze_1` und `Walze_2` gegenläufig, `Spieluhr`.
- `Zeiger`: Drehung um z, +2,2 = kein Schwung, -2,1 = voller Schwung.
- Käufe: `kauf_schwung` (dann `Kurbel` ausblenden), `kauf_schwungmasse_1/_2`, `kauf_mahlwerk_1` (Zusatzrad), `_2` (Kupferrohr), `_3` (Auspuffpfeifen), `_4` (goldene Krone am Trichter).
- Marker: `Einwurf` (Mitte der Trichteröffnung), `Muenzauswurf`, `Anzeige` (Mitte der Emailletafel 2,3 x 0,7 m, dort die Zahl hinschreiben, Blickrichtung +Z, leicht geneigt).
- Animation `treffer` 0,7 s: Trichter staucht sich und federt nach, Münzen hüpfen, Wimpel wackelt.
- Einzelne Münze zum Fliegen: muenze.glb, Radius 0,17 m.
