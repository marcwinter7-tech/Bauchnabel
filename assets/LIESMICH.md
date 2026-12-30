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

## Dichtes Fell (ersetzt HaarBand mit Look.material("flaum") im Spielfeld)
Ein Netz ist ein ganzes Büschel, das zusammen gemäht wird. Netze per Code: `Look.bueschel("deck")` (11 lange Halme), `"deck_fern"` (5 breitere), `"unter"` (22 kurze, dunkle Unterwolle), `"unter_fern"`. Material: `Look.material("fell")` für deck, `Look.material("unterwolle")` für unter.
- MultiMesh mit use_colors und use_custom_data. Instanz: Basis entlang der Bodennormale mal Größe, keine Drehung um Y. Farbe (1,1,1,1). Custom = Biegung x, Biegung z (Länge 0,85 bis 1,5), Zufall 0..1, Länge nach dem Schnitt (1 = ganz, 0,06 = Stoppel).
- Richtwerte: Raster 0,34 m für deck (Größe 0,85 bis 1,35, mit großen Wirbeln), 0,40 m für unter (Größe 0,38 bis 0,62). Bis 17 m das nahe Netz, dahinter "_fern". Nur deck nah wirft Schatten.
- `Look.fell_maske_setzen(ImageTexture)`: L8, 400 x 400, 0,25 m je Bildpunkt, Mitte = Nabel, weiß = Fell. Darunter wird die Haut dunkel und stoppelig. Beim Mähen den Bildpunkt auf 0 setzen und die Textur aktualisieren.
- Frei bleiben: Mühle (Radius 4,4), Hütte 5,2, Tafel und Feuer 5,2 um (6,8 32,2), Zelt 3,4 um (12,2 34,8), Weg vom Start. Beispiel mit Übergang: schau.gd, Funktionen dichte und _wiese.

## Basislager
Je Datei Ursprung am Boden, Front +Z: huette.glb (11, 29), tafel.glb (6,5 30), feuer.glb (7, 34), zelt.glb (12,2 34,6), jeweils um y so drehen, dass die Front zum Start (-4, 36) zeigt, 0,12 m einsinken. lager.glb (Lichterkette, Wäscheleine, Knopfpfad, Kisten) hat Weltlage: ohne Versatz an den Ursprung.
- `Look.einkleiden(x)` und `Look.lampen(x)` (warme Lampen an allen Markern Licht_...). Flammen bewegen sich von selbst (Material Flamme).
- Käufe in der Hütte: kauf_tank_1..4, kauf_motor_1..4, kauf_rasierer, kauf_klinge_1..3, kauf_schuhe_1..2, kauf_duese_breit, kauf_duese_lang, kauf_grosses_maul, kauf_haarkatapult. Auf der Tafel näht jeder Kauf einen Knopf an: kauf_<id> oder kauf_<id>_<stufe> für alle 13 Käufe.
- Marker: Theke (Kaufort), Rauch, Funken, Mitte (Tafelmitte).

## Zum Vorwärmen (aufwaermen.gd)
Materialnamen: haut, tal, fussel, nest, schlamm, honig, kruemel, haar, haar_dick, flaum, fell, unterwolle. Dazu alle Look.stoff-Namen aus STOFFE sowie Flamme, Glas, Lampe.

## Grafikstufen
`Look.FELL_STUFEN[stufe]` mit niedrig, mittel, hoch: Raster für deck und unter, Grenze nah/fern, Schatten ja oder nein, Anteil des Haarwalds ringsum (HAAR_DICHTE). Bei niedrig bleibt das Fell geschlossen, weil die Haut darunter über die Fellmaske dunkel ist. Wenn das nicht reicht: Glow und SSAO in licht_aufbauen, dann Schattenweite 110 auf 60 m.

## Tiefe Schichten (Fusseltal, Krümelbruch und tiefer)
- **Licht je Tiefe:** `Look.tiefe_setzen(schicht)` stellt alle Materialien auf die neue Bodenhöhe ein (Werte in `Look.TIEFEN`). Mit dem zweiten Wert lässt sich der Boden weich überblenden: `Look.tiefe_setzen(2, lerp(-15.0, -28.0, t))`.
- **Lampen:** `Look.nabel_licht(eltern, schicht)` baut Lichtkegel mit wanderndem Staub und fünf warme Lichter. Rückgabe strahl, kegel, laternen. Für das Atmen den Strahl langsam um 1 bis 2 Grad drehen, der Kegel hängt daran.
- **Wände:** `Look.wand_bauen(eltern, y_oben, y_unten, schicht)` stapelt Ringe von 14 m (wand.glb, oben und unten passend, Innenradius 16,6 bis 19,3 m), dazu klebende Fussel oder Kekse und hängende Fäden. Damit muss die Haut nicht gestreckt werden. Gelände für Körper: `create_trimesh_collision()` am Ring.
- **Böden:** `Look.material("fussel_boden")` und `Look.material("keks_boden")` ersetzen masse.gdshader. Gleiche Werte: `hoehen` (Höhentextur), `halb`, `schritt`. Farben in `Look.BODEN`. Ohne Höhentextur `hoehenfeld = false`.
- **Brocken:** gestein_keks.glb, gestein_zwieback.glb, gestein_chips.glb, gestein_kristall.glb. Je vier Formen (0 bis 3) und drei Feinheiten: KeksNah0 (2.600 Dreiecke), KeksMittel0 (620), KeksFern0 (150), Chips und Kristall weniger. Größe etwa 2 m, mit der Instanz skalieren. Material für Nah: `Look.material("keks")`, für Mittel und Fern `Look.material("keks_fern")`, genauso zwieback, chips, kristall. MultiMesh mit Farbe (Tönung, sonst Weiß) und Zusatzwert: r = Risse 0 bis 1 (Stufen 0,25 / 0,5 / 0,75 / 1), g = Glut 0 bis 1 (Zuckerader, Feuerring), a = Zufall.
- Die großen Bilder sind im Import auf Grafikspeicher-Kompression gestellt (die .import-Dateien mitnehmen).
- Aufbau zum Nachsehen: grube.gd im Quellenordner.

## Schicht 4 Schlammsee
- Aufbau: `Look.tiefe_setzen(4)`, `Look.wand_bauen(eltern, -14 oder tiefer, -56, 4)`, `Look.nabel_licht(eltern, 4)`, `var see := Look.see_bauen(eltern, spiegel)`. Der See ist eine Fläche mit Kind `Dampf` (keine Teilchen mehr, der Shader bewegt die Schwaden), zum Senken nur `see.position.y` ändern.
- **Korklaternen** (gehören zum Licht, ohne sie ist es zu dunkel): `var l := Look.korklaternen(eltern, spiegel)` gibt 5 Knoten zurück. Je Bild `y = max(spiegel, Boden darunter + 0.28)` setzen: Sie schwimmen, sinken mit und bleiben auf den Terrassen stehen. Leichtes Wiegen gern im Code. Wenn sie sich bewegen, ab und zu `Look.dampf_lampen([Orte + 0.9 hoch])` aufrufen, dann leuchtet der Dampf warm.
- Unter der Ente braucht das Höhenfeld einen Absatz von etwa 9 x 7 m auf y = -46,6 (bei uns um x = -6, z = -4,6), Ente 0,55 m tief einsinken lassen.
- Seewerte (`see.material_override`): `brei` 0..1, `strudel` 0..1, `schwappen` (Richtung mal Stärke), `beben` 0..1 (heißt in der Vorlage `rausch`), `maske` (Schaumkarte 40 x 40 m, r = Schaumhöhe, g = Schaumfarbe).
- Beim Senken jedes Mal `Look.schlammrand(-38.0, spiegel)`: nasser Rand an Wand und Brocken.
- Boden: Material `schlamm_boden` auf dem Höhenfeld, `spiegel` = heutiger Stand, `nass_bis` = bis hier noch feucht (läuft dem Spiegel in etwa 12 s nach), darüber trocken mit Rissen.
- Inseln und Batzen: `schlamminsel.glb` (Netze InselNah0..3, InselMittel, InselFern, Material `insel`/`insel_fern`) und `schlammbatzen.glb` (BatzenNah0..3 usw., Material `batzen`/`batzen_fern`). Zusatzwert r = zusammengesackt 0..1, g = Schaum 0..1, a = Zufall. Inseln am schönsten flach und sparsam: Höhe 0,34 bis 0,55 der Breite, etwa 15 Stück, Batzen in Grüppchen statt gleichmäßig verteilt.
- Bach: `Look.bach_netz(punkte, breite, bodenhoehe)` (dritter Wert: Funktion (x, z) -> Höhe, damit er sich anschmiegt; Punkte alle 0,1 bis 0,2 m) mit Material `schlamm_bach`, Wert `voll`. Schaumfleck: `Look.schaumfleck_netz()` mit Material `schaum_fleck`, Zusatzwert r = Größe, g = Alter (wird braun), a = Zufall.
- `badeente.glb`: 9,5 m lang, 5,7 breit, 8,3 hoch mit Mütze. Ursprung = Kiel unten Mitte, Schnabel nach +Z. Innen hohl mit Boden etwa 1,1 m über dem Kiel, Loch in der linken Flanke (+X-Seite, Marker `Loch`). `Kollision` ist ein einfaches Netz (1300 Dreiecke), bitte verstecken und als feste Form nehmen. Marker `Kopf`, `Loch`, `Kettenauge`, `Schatz_0..4`. Animation `quietschen` 0,5 s: drückt den Körper zusammen, federt nach, die Mütze hüpft.
- Achtung: Wird alles in einem einzigen Bild aufgebaut, können sich Godots vier Hintergrundarbeiter beim ersten Übersetzen der Materialien gegenseitig blockieren (bei uns auf einem Rechner mit vier Kernen, Bild bleibt stehen). Große Teile wie die Ente zwei bis drei Bilder später einhängen.

### Nachtrag Schlammsee (30.12., 08:55)
- Schaum besteht jetzt aus Blasenkugeln in drei Größen (schaum.gdshaderinc, wirkt auf See, Inseln und Schaumflecken). Nichts umzustellen.
- Dampf: `Look.dampf_legen(dampfknoten, spiegel, boden)` legt die Schwaden auch auf den Schlammboden. `boden` ist eine Funktion (x, z) → Höhe. Einmal nach dem Aufbau und nach jeder Schleusenstufe aufrufen. Ohne den Aufruf liegt der Dampf nur über dem Wasser. Der Knoten heißt "Dampf" und hängt am See.
- brocken.gdshader enthält jetzt eure Poren für große Felsen ("fein", ab Maßstab 1,6).

## Kratzfinger (finger.glb)
- Spitze im Ursprung, Hand nach oben (+Y), Nagel nach -Z, Fingerbeere nach +Z. 7 m dick, 25 m lang, 45.000 Dreiecke. Netze Haut, Nagel, Pflaster.
- `Look.einkleiden(finger)` genügt. Schön zu sehen ist der Nagel, wenn der Finger etwa 3,3 rad um Y gedreht und -0,35 rad um X gekippt ist.
- Bewegung macht das Spiel: Ausholen (0,4 s langsam hoch), kratzen in 3 bis 4 Zügen von 0,35 s, dabei 2 bis 3 m seitlich, kurz nachfedern, dann weich hinaus.

## Lager wächst nach Schicht 4: garage.glb, hundehuette.glb, badeteich.glb
- Ursprung am Boden, Front +Z. Vorschlag für die Plätze (x, z): Garage (18,8 33,0), Hundehütte (15,4 37,4), Badeteich (8,0 41,5). Fell dort freihalten, Radius 6,0 / 2,6 / 5,6 m.
- Der Bauch ist rund: Diese drei nach der Bodenneigung kippen, sonst versinkt der Teich auf einer Seite. Vorlage: `_lager()` in bauchnabel-quellen/schau.gd.
- `Look.einkleiden(x)`, `Look.lampen(x)`. Marker: Garage `Stellplatz` (Saugmobil, Front nach +Z), Hundehütte `Schlafplatz` (Schrubbi), Badeteich `Ente` (Wasserhöhe, Platz für eine kleine Ente, höchstens 1,6 m lang).
- Seifenblasen steigen von selbst (Material Seifenblase), das Teichwasser bewegt sich von selbst (Material Teich).
- Stand 30.12. morgens: huette, lager, tafel, feuer, zelt, muehle, sauger, haende, badeente, korklaterne neu gebaut. Namen, Maße und Animationen sind gleich geblieben, nur Schläuche, Seile, Drähte und Lampenschirme zeigen jetzt ihre Außenseite.

## Schicht 5: Kaugummihöhle (Bilder 30 bis 35)
**Aufbau** (Reihenfolge wie in quellen/grube.gd, Funktion `hoehle()`): `Look.tiefe_setzen(5)`, `Look.wand_bauen(self, -42, -70, 5)`, `var li := Look.nabel_licht(self, 5)`, dann `Look.kaugummi_licht(orte, Vector3(0, -56.2, 0))`. `orte` sind die Positionen der Laternen aus `li.laternen`. Daraus kommt das Licht, das durch den Kaugummi scheint. Wer eine Laterne versetzt oder aufhängt, ruft `kaugummi_licht` neu auf (höchstens 7 Lampen).
**Neue Teile später dazu:** Boden, Decke und Klumpen nicht im selben Bild erzeugen, sondern je 2 bis 3 Bilder versetzt, sonst kann Godot beim Vorbereiten der Stoffe hängen bleiben.

- **Decke** `kaugummi_decke.glb`: Netz `Decke` (sichtbar) und `Kollision` (nur für die Form, unsichtbar lassen). Ursprung liegt auf Höhe -56, das Loch in der Mitte hat 2,2 m Radius. Schattenwurf auf "beidseitig" stellen, sonst scheint die Sonne durch.
- **Klumpen** `gestein_klumpen.glb`, vier Formen, Stoff `klumpen` (nah) und `klumpen_fern`. **Kugeln** `gestein_kugel.glb`, vier Formen (nicht fünf), Stoff `kugel` und `kugel_fern`. Farbe je Stück: `Look.kaugummi_farbe(zufall)` als Instanzfarbe. INSTANCE_CUSTOM: r = Risse 0 bis 1, g = Frost 0 bis 1, b = 1, wenn ein Fund darin steckt (dunkler Umriss), a = Zufall 0 bis 1.
- **Fäden**: `Look.faden_netz(von, nach, dick, durchhang, mitte, saat)` mit Stoff `kaugummi_faden`. Je Faden als Instanzwert: `ton`, `frost`, `schwingen` (1 beim Trampolinsprung, dann in 1 s auf 0), `risse`.
- **Eissplitter** `eissplitter.glb`, Netze `Splitter0` bis `Splitter5`, 8 bis 16 Dreiecke, Stoff `eissplitter`. Größe 0,18 bis 0,6 sieht gut aus.
- **Riesenblase**: einfache Kugel (96 x 48 Teile) mit Stoff `kaugummi_blase`. `Look.blase_stellen(duenn, beben)`: duenn 0 = dick und rosa, 1 = fast klar und schillernd; beben 0 bis 1 kurz vor dem Platzen. Sie besteht aus zwei Durchgängen, deshalb die Werte nie einzeln am Stoff setzen.
- **T-Shirt-Nacht**: `Look.hoehle_nacht(n, li, orte)` mit n von 0 auf 1 in rund 2 s. Stellt Licht, Boden, Kaugummi und Lampen gemeinsam um, das Eis schimmert dann blau.
- **Boden** Stoff `kaugummi_boden` (wie die anderen Böden mit `hoehen`). Bonbonpapier, Kugeln und Zahnabdrücke sind schon im Bild.
- Die Sonne ist ab Schicht 5 unter -50 m in Haut, Boden und Kaugummi abgeschaltet.

## Brunos Nase beim Großen Nieser
`src/welt/gesicht.gdshader` blendet mit dem Wert `fluegel` in `assets/texturen/nase_auf.webp` über: dieselbe Kamera wie das Rundbild, aber geblähte Nase mit echten Löchern und Haaren. Quelle: gesicht.py mit `nase=auf`. Das Bild ins Vorwärmen aufnehmen.

## Lager wächst nach Schicht 5: umbaubank_dach.glb, trampolin.glb, lampions.glb
Alle drei mit Ursprung am Boden und Front nach +Z. Auf dem runden Bauch schräg stellen wie Garage und Badeteich.
- **umbaubank_dach** gehört genau auf dieselbe Stelle wie `umbaubank.glb`, das Loch sitzt über dem Schornstein.
- **trampolin**: `Matte` ist einzeln, beim Landen `Look.trampolin_federn(matte, wucht)` aufrufen. Durchmesser 3,9 m, Sprungtuch auf 0,92 m Höhe, Bücher als Tritt vorne.
- **lampions**: 8 m breit, 3,4 m hoch, `Lampion1` bis `Lampion7` mit `Schein1` bis `Schein7`. Jedes Bild `Look.lampions_wiegen(wurzel, zeit, wind)`. Drei Marker `Licht_0` bis `Licht_2` für `Look.lampen`.
- Beispielplätze im Prüfstand (x, z): Umbaubank (-9.6, 28.6), Trampolin (-10.2, 38.2), Lampions (-13.4, 33.6).

## Schicht 6: Fundgrube (Bilder 37 bis 41)
**Zuerst in project.godot:** Abschnitt `[threading]` mit `worker_pool/max_threads=16`. Ohne das blieb Godot 4.8 auf vier Kernen beim Laden oft für immer stehen.

**Aufbau** (Reihenfolge wie in quellen/grube.gd, Funktion `fundgrube()`): `Look.tiefe_setzen(6)`, `Look.wand_bauen(self, -56, -84, 6)`, `Look.nabel_licht(self, 6)`, `Look.wand_fundgrube(true)` (Münzabdrücke und wandernde Goldflecken; beim Verlassen der Schicht mit `false` aufrufen).
- **Boden** Stoff `fundgrube_boden` mit `hoehen`, `halb`, `schritt` wie die anderen Böden. Schön sind wenige lange Dünen mit flachem Anstieg und steiler Seite, nicht viele kleine Spitzen.
- **Gerümpelhaufen** `gestein_geruempel.glb`: GeruempelNah0 bis 3, Mittel, Fern. Stoff `geruempel` für Nah, `geruempel_fern` für Mittel und Fern. INSTANCE_CUSTOM: r = Lücken 0 bis 1 (ganze Teile fallen weg, darunter sitzt ein glatter Kern aus altem Pfefferminzbonbon; er steckt schon im selben Netz), g = aufgestellt 0 bis 1, b = Inhalt aus `Look.INHALT` (krempel, metall, fund, feder), a = Zufall.
- **Aufgerichtetes Metall** `metallstachel.glb`, Netze Metall0 bis 3, Stoff `metallstachel`: ein zweites MultiMesh mit denselben Lagen und Zusatzwerten wie die Haufen, nur solange ein Magnet in der Nähe ist (6.300 Dreiecke je Haufen). Bei g > 0 blendet der Haufen einen Teil seines Metalls von selbst aus, Kunststoff und Perlen bleiben liegen. `Look.magnet_setzen(Weltlage der Pole)` jedes Bild, ohne Magnet `Vector3(0, -999, 0)`. Beim Einschalten g in 0,4 bis 0,6 s von 0 auf 1.
- **Kleinkram** `gestein_kleinkram.glb`: 0 Münze, 1 Schraube, 2 Perle, 3 Knopf, 4 Glöckchen, 5 Bauklotz. Stoffe `kleinkram` (Nah) und `kleinkram_fern`. Nah-Netze nie mit dem Fern-Stoff verwenden, die Bilder passen nicht zueinander. Größe 0,12 bis 0,34, Perlen halb so groß. Instanzfarbe tönt: Münze Color(.95, 1.15, 1.9) wird silbern, Color(.92, .62, .62) kupfern.
- **Röntgenbrille** `Look.roentgen_setzen(0 bis 1)`, weich in 0,3 s. Die Zeichen in den Haufen: QuadMesh 2 x 2 m als MultiMesh mit denselben Lagen und Zusatzwerten, Stoff `roentgen_inhalt`, nur sichtbar mit Brille. Würfel = Krempel, Hufeisen = Metall, Stern = Fund, Feder = Springfeder.
- **Hüpfen** `Look.huepfen_setzen(0 bis 1)` für Trommel und Magenknurren.
- **Ketten** an der Wand baut `wand_bauen` selbst. Haufen an der Wand: Lage mit `Look.wandstelle(ort)` holen, um 0,75 x Größe nach innen rücken, dann `var k := Look.haufen_kette(eltern, ort, radius)`. Fällt der Haufen, `k.queue_free()`. Eigene Ketten: `Look.kette_bauen(eltern, von, bis, durchhang, gliedlänge)`; sie weichen den Hautfalten aus.

## Lager wächst nach Schicht 6: fundbuero.glb, fundregal.glb, muenzpflaster.glb
Ursprung am Boden, Front +Z, wie die anderen nach dem Boden kippen, `Look.einkleiden`, `Look.lampen`.
- **fundbuero**: Bonbondose, 5 m breit, 3,7 m hoch, Vordach reicht 3 m nach vorn. Marker `Licht_0`, `Zettel_0` bis `Zettel_5` (Gebotszettel an der Leine), `Pult` (Platz fürs Auktionspult links), `Kunde` (wo man steht).
- **fundregal**: 5,1 m breit, 4 m hoch. Marker `Fach_00` bis `Fach_39`, oben links beginnend, zeilenweise. Ein Fach ist innen 0,57 breit, 0,57 hoch, 0,55 tief: Funde (1,2 m) auf etwa 0,4 verkleinern. Leere Fächer zeigen von selbst einen sauberen Abdruck im Staub.
- **muenzpflaster**: nicht selbst einhängen, sondern `Look.pflaster_legen(eltern, [Vector2(x, z), ...], boden)`, ein Punkt alle rund 2 m, `boden(x, z)` = Höhe. Die Platten kippen mit dem Bauch und atmen mit. Fell auf dem Weg freihalten (Radius 1,9 m).
- Beispielplätze im Prüfstand (x, z): Fundbüro (-2.2, 43.9), Fundregal (-7.7, 42.9), Weg (3.0, 36.0) (2.2, 38.0) (1.0, 39.8) (-0.6, 41.2). Fell frei: Radius 5,6 um (-2.2, 44.4) und 5,2 um (-7.9, 43.8). Ein einzelnes dickes Haar bei etwa (-1, 41) steht vor dem Büro und darf dort weg.

## Grelle Blitzpunkte (30.12., 10:20)
Haare, Haut und mehrere andere Shader konnten in seltenen Bildpunkten durch null teilen, das gab einen schwarzen Punkt mit weißem Hof. Behoben in haar, haar_farbe, haut, fell, flaum, boden, brocken, honig, kaugummi, schlammsee. Suchen lässt sich so etwas mit bauchnabel-quellen/nanpruef.py an Bildern.

## Wichtig: rausch3d.res austauschen (30.12., 11:30)
`assets/texturen/rausch3d.res` war bis eben leer, Godot hat dafür still ein grobes Schachbrett eingesetzt. Jetzt steckt echtes Rauschen darin (64 x 64 x 64, mit Verkleinerungsstufen). Fast alle Stoffe lesen diese Datei, also unbedingt mit übernehmen. Neu erzeugen nur mit Grafik (nie `--headless`, sonst wird sie wieder leer): rausch_stufen.py und rausch.gd in den Quellen.
Außerdem: `haut.gdshader` begrenzt jetzt sein Ergebnis. An winzigen, schräg gesehenen Dreiecken wurde ein Bildpunkt negativ, und die Hautstreuung hat daraus einen schwarzen Fleck gemacht.

## Schicht 4: kleine Schlammbatzen neu (30.12., 11:30)
`gestein_batzen.glb` und `schlammbatzen.glb` samt der vier Bilder `gestein_batzen_*.png`: flache, runde Tropfen, zwei davon ineinandergelaufen. Namen, Ursprung (Unterseite bei -0,57), Zusatzwerte und Stoffe sind gleich. Höhe ist schon 0,4 der Breite, deshalb **in alle Richtungen gleich skalieren** und nicht noch einmal flach drücken. Etwa 0,1 x Größe in den Boden einsinken lassen.

## Schicht 7: Milbenstadt (Bilder 49 bis 53)
**Aufbau** (Reihenfolge wie in quellen/grube.gd, Funktion `milbenstadt()`): `Look.tiefe_setzen(7)`, `Look.wand_bauen(self, -70, -98, 7)`, `Look.nabel_licht(self, 7)` (Rückgabe `li` merken), `Look.stadt_grund_bauen(self)`, `Look.stadt_ausstatten(self, licht, girlanden, staub)`.
- **Boden und Stufen**: Netz `Stadtgrund`, Höhe an jeder Stelle `Look.stadt_hoehe(x, z)` (auch für Kollision und Laufen). Drei Stufen bei Radius 9,7, 13,4 und 17,0, je 4 m hoch, Treppen laut `Look.RAMPEN`. Sauber gemachte Stellen: Bild 160 x 160 im Rot-Kanal, deckt 40 x 40 m ab, als Wert `sauber` am Stoff `milben_boden`. 0 = Staub, 1 = Knopfpflaster und bunte Wände.
- **Häuser**: `Look.stadtplan()` liefert 109 Plätze `[Transform3D, Form 0 bis 5, Zufall, hängt an der Wand]`. Netze `HausNah0..5`, `HausMittel`, `HausFern` aus `milbenhaus.glb`, Stoff `milbenhaus`, INSTANCE_CUSTOM r = Licht 0 bis 1, g = Staub, a = Zufall (Farbe). Marker `Tuer`, `Schild`, `Rauch` je Form.
- **Kruste**: `milbenkruste.glb`, vier Teile je Haus: `KrusteDach`, `KrusteFenster`, `KrusteTuer`, `KrusteGarten`, jeweils `Nah` und `Fern` plus Form. Gleiche Lage wie das Haus, Stoff `milbenkruste`, INSTANCE_CUSTOM r = 0 fest bis 1 kurz vorm Abfallen. Schönste Reihenfolge: Dach, Fenster, Tür, Garten. Teile als Ganzes abfallen lassen.
- **Licht**: `Look.stadt_licht([[ort, stärke], ...])` einmal mit allen Lichtern, danach je befreitem Haus `Look.stadt_licht_dazu(Look.licht_vor(lage), 1.0)`. Das ist nur ein kleines Bild und kostet keine echten Lampen. `Look.stadt_setzen(0 bis 1, li)` weich mit dem Fortschritt mitziehen: kalt und blau wird warm.
- **Milben**: bis etwa 20 echte (`milbe.glb`), dahinter `milbe_fern.glb` als MultiMesh mit Stoff `milbe_fern`: INSTANCE_CUSTOM r = Gang (0 steht und schaut, 1 läuft, 2 trägt, 3 jubelt), g = Tempo, b = Zufall, a = Farbe. Für ganz viele `Look.gewusel_bauen(eltern, punkte, breite, boden, dichte)`, Dichte 0,3 sieht am ruhigsten aus.
- **Flusen**: `staubfluse.glb`, Netze `FluseNah0..4`, `BuendelNah0..1` (auch Mittel und Fern), Stoff `fluse`, dazu `Faehnchen` als Zeichen der Milben.
- **Feste Stücke**: `milbenstadt_teile.glb`, stellt `stadt_ausstatten` selbst auf. Marker `Koenigin` (Platz auf dem Balkon) und `Wasser` (Brunnenspiegel).

## Lager wächst nach Schicht 7: milbenviertel.glb (Bild 54)
Zelte, Kochstelle, Bühne mit Rutsche und die Bergstation der Seilbahn auf einem Filzteppich. Beispielplatz (x, z) = (-17.6, 40.2), 0,22 m angehoben. `Look.einkleiden`. Marker `Seil` (Ende der Seilbahn), `Feuer`, `Haengematte`, `Platz_0` bis `Platz_7` für Milben.

## Lager satt auf der Haut (anschmiegen.py)
Alle 18 Lagerteile sind fuer genau ihren Ort im Spiel an die gewoelbte Haut angepasst: kleine Stuecke rutschen als Ganzes auf die Haut, bei grossen reichen Fuesse und Waende bis hinunter. Das steckt fest in den glb, im Spiel kostet es nichts, Code muss sich nicht aendern.
- Orte, Drehung, Kippung und Einsinktiefe stehen in der Tabelle `ORTE` in quellen/anschmiegen.py und sind aus lager.gd, lagerausbau.gd, umbaubank.gd, waescheleine.gd, nieswurzbeet.gd, pfefferkanone.gd und muehle.gd uebernommen. **Wird dort ein Ort geaendert, hier mit aendern und neu laufen lassen**, sonst passt das Teil nicht mehr.
- Haarfreie Kreise: das Milbenviertel braucht Radius 6,2 m (die Filzmatte ist 4,8 m gross, Haare neigen sich darueber).
- Die flachen Vorlagen liegen in quellen/modelle_eben. Fuer fundbuero, fundregal und milbenviertel gelten die Orte (-2.2, 43.9), (-7.7, 42.9), (-17.6, 40.2), alle gekippt wie in lagerausbau.gd, 0,12 m tief (milbenviertel 0,22 m hoeher).
- Unterkanten stecken mindestens 3 cm in der Haut, das reicht fuer den Unterschied beim Atmen ueber die Breite eines Teils.

- Knoten `Kontakt` in jedem glb: weicher Schatten auf der Haut, Stoff "Kontakt" (Look.einkleiden macht ihn richtig, wirft selbst keinen Schatten). Knoten `Bodenflicken0..`: Boden aus demselben Stoff, der sich ueber die gewoelbte Haut legt.
- Die Teile muessen wie bisher als Ganzes mit `Gelaende.versatz()` atmen, der Pruefstand macht es jetzt genauso.

## Glatte Haut (docs/GLATTE-HAUT.md)
- `Look.glatt_maske_setzen(bild)`: RG8, 576 x 288, 0,125 m je Punkt, Rot = glatt, Gruen = Schaum, x -36..36, z 10..46. `null` schaltet alles ab, dann rechnet nichts mit. Bild weiterverwenden und mit `ImageTexture.update()` auffrischen, nicht jedes Mal neu anlegen.
- Kante: Die Bahn beginnt bei Rot 0,5. Am schoensten wird sie, wenn das Bild ueber zwei Punkte weich ausläuft. Flaum verschwindet ab 0,42 von selbst.
- `Look.schaumdecke_bauen(eltern)`: legt die Schaumdecke an (bis 40 cm dick mit runden Hauben, 91.600 Dreiecke, ein Aufruf). `visible = false`, solange kein Schaum liegt.
- Stoppeln: in stoppel.gdshader `#include "res://assets/shader/glatthaut.gdshaderinc"` und die Groesse in vertex() mit `glatt_haar(MODEL_MATRIX[3].xz)` malnehmen, dann einmal `Look.glatt_anmelden(material)`.
- `Look.glanzlauf_setzen(0..1)`: Lichtstreifen ueber den Bauch, etwa 1,6 s weich von 0 nach 1 fuehren.
- Pruefstand: schau.gd mit `glatt=1` (Bahnen und Schaum) oder `glatt=ganz lauf=.45`.

## Titelbild und Symbol
texturen/titelbild.webp (3840 x 2160), texturen/titelbild_vorn.webp (vorderste Haare, durchsichtig), texturen/schriftzug.webp (durchsichtig), symbol.ico (16 bis 256), symbol.png (1024). Quellen: titel.py, titel_szene.py, schriftzug.py, symbol.py, symbol_bild.py. Anderer Name: `schriftzug.py text=Neuername`.

## Schicht 8: Pupsschlote (Bilder 70, 72, 73)
**Aufbau** (Reihenfolge wie in quellen/grube.gd, Funktion `schlote()`): `Look.tiefe_setzen(8)`, `Look.wand_bauen(self, -84, -112, 8)`, `Look.nabel_licht(self, 8)`, `Look.schlot_decke(self)`, Boden, Krusten, Ruß, `Look.schlote_bauen(self, boden)`.
- **Schlote**: `Look.schlote_bauen(eltern, boden, kollision)` ersetzt das geplante `schlot.glb`. `boden(x, z)` liefert die Bodenhöhe. Ergebnis: fünf Knoten `Schlot_0..4` an den Plätzen `Look.SCHLOTE` (tiefster Ton zuerst), jeder mit Marker `Oeffnung`, drei Fernstufen und einfachem Körper `Kollision`. Der Boden soll rund um jeden Schlot auf 2,2 m eben sein, die Formel steht in grube.gd. Rund 3 m um die Mitte keine Krusten legen. Dazu stellt die Funktion von selbst kleine Schlote als Kulisse vor die Wand (`SCHLOTE_FERN`, ohne Kollision).
- **Druck**: `Look.schlot_druck(schlot, 0..1)` bläht den Schlot auf und lässt die Risse grün glimmen. Werte weich führen.
- **Krusten**: `gestein_kruste.glb` (`KrusteNah0..3`, Mittel, Fern), Stoffe `kruste` und `kruste_fern` (für Mittel und Fern). INSTANCE_CUSTOM r = Risse, g = angehoben, a = Zufall. Als Ganzes anheben und kippen.
- **Ruß**: `gestein_russ.glb` (`RussNah0..4`), 0 bis 2 Klumpen, 3 und 4 flache Flocken, Stoffe `russ` und `russ_fern`.
- **Boden**: Stoff `schlot_boden`, Werte `hoehen`, `halb`, `schritt` wie bei den anderen Schichten, `sauber` = Bild 160 x 160 für 40 x 40 m, 1 = frische rosige Haut. `Look.glut_setzen(0..1)` für die Risse: 0,5 in Ruhe, 1 bei Hochdruck. Tief in den Ritzen glimmt es unabhängig davon warm.
- **Wind**: `Look.wind_setzen(richtung, staerke 0..1,4)` treibt Bänder und Gas zusammen. Bänder an der Wand mit `Look.windplatz` und `Look.windbaender`.
- **Gas**: `Look.gaswolken(eltern, anzahl)`, ein MultiMesh für alle. Lage = Mitte, Größe = Radius in m. INSTANCE_CUSTOM r = Zufall, g = Dichte, b = rosa (Lachgas), a = Glimmen vor dem Zünden. Dazu dieselben Werte für alle am Stoff `gas`: `dichte`, `rosa`, `glimmen`. Die Kamera darf mitten hineinlaufen. Viele Wolken direkt vor den Augen kosten am meisten. Auf einer echten Grafikkarte ist das noch nicht gemessen, bitte mit etwa 25 gleichzeitig anfangen.
- **Schein des Gases**: einmal `var l := Look.gasschein_bauen(self)` (sechs Lichter ohne Schatten), danach etwa zehnmal je Sekunde `Look.gasschein_setzen(l, [[ort, radius, dichte], ...])` mit allen Wolken. Die größten sechs leuchten Boden, Kruste und Wand grün an.
- **Orgelakkord**: einmal `var s := Look.saeulen_bauen(self, schlote)`, danach `Look.saeulen_setzen(s, kraft, [e0..e4])`. `kraft` 0 bis 1 weich führen, die Liste ist freiwillig und lässt die Säulen nacheinander kommen. Bei 0 sind sie unsichtbar und kosten nichts. Unter der Decke stauen sich dazu dicke Ballen, und fünf Lichter tauchen die ganze Höhle in Grün.
- **Bruno lächelt**: neue Fassungen von `src/welt/gesicht.gdshader` und `src/welt/brunos_gesicht.gd` liegen in den Quellen unter `quellen/gesicht/`. Aufruf: `pose("laecheln")`, zurück mit `pose("ruhe")`, beides läuft in 2 s weich. Dazu gehören `laecheln_auf.webp` und `laecheln_fluss.png` in assets/texturen, bitte ins Vorwärmen aufnehmen. `laecheln_fluss.png` muss verlustfrei und ohne Verkleinerungsstufen eingelesen werden (compress/mode=0, mipmaps/generate=false, detect_3d/compress_to=0).

## Lager wächst nach Schicht 8: gasometer.glb, gaslaterne.glb (Bild 74)
- **Gasometer**: Platz (x, z) = (19.6, 25.4), gekippt wie in lagerausbau.gd, 0,12 m tief, haarfrei im Umkreis von 4,7 m (dort sitzen die Saugnäpfe der Schläuche). Er ist mit anschmiegen.py genau an diesen Ort angepasst. Eigenes Netz `Ballon` (Ursprung am Ventil, einfach in alle Richtungen gleich skalieren, 1 = voll), `Ventilrad` und `Zeiger` drehbar, Marker `Licht_0`, `Schlauch_0`, `Schlauch_1`.
- **Gaslaterne**: Netz `Perle` leuchtet, `Zug` ist die Glocke zum Ziehen, Marker `Licht_0` und `Schlauch`. Beispielplätze (x, z): (14.7, 30.6), (16.2, 27.0), (4.0, 38.4), (-5.0, 40.0), (-12.4, 36.4), (-11.6, 30.6).

## Seltener weißer Lichtfleck (30.12., 15:10)
`stoff`, `garn`, `fussel` und `pelz` sind abgesichert: ungültige Flächenrichtungen werden ersetzt und Farben begrenzt, sehr blanke Metalle können nicht mehr über den darstellbaren Wert hinaus blitzen. Taucht der Fleck trotzdem wieder auf, bitte Ort und Blickrichtung melden, dann kommt er von einem anderen Stoff. `quellen/fleck.py` findet solche Flecken in Bildern von selbst.

## Schicht 9: Salzkristalle (Bilder 75 bis 81)
**Aufbau** (Reihenfolge wie in quellen/grube.gd, Funktion `kathedrale()`): `Look.tiefe_setzen(9)`, `Look.wand_bauen(self, -98, -126, 9)`, `var l := Look.nabel_licht(self, 9)`, Boden, `Look.salzplan()`, Kristalle, Körner, `Look.salz_karte_setzen(plan)`, `Look.lichtflecken_bauen(self)`.
- **Kristalle**: `gestein_salz.glb` mit `SalzNah0..4`, `SalzMittel0..4`, `SalzFern0..4` (0 Säule, 1 Orgelpfeifen, 2 Bogen, 3 Nadelbüschel, 4 Klotz). Jedes Netz ist 1 m hoch und breit und wird in alle Richtungen gestreckt. Stoff `salz` nur für Nah, `salz_fern` für Mittel und Fern. `Look.salzplan(anzahl, saat)` liefert fertige Plätze als `[{t, form, farbe, zufall, hoehe}]`, die Bodenhöhe steht in `Look.salz_hoehe(x, z)`.
- **INSTANCE_CUSTOM immer mit** `Look.salz_wert(angeschnitten, licht, farbe, zufall, unten := 0, oben_ab := 0)` **bauen.** Die Farbe (0 bis 6: Rosa, Bernstein, Blassgelb, Mint, Eisblau, Flieder, Klar) steckt dort mit drin, nicht in COLOR. `angeschnitten` 0..1 lässt eine helle Linie von oben nach unten wandern, `licht` 0..1 ist Laserlicht im Kristall. `unten` und `oben_ab` sind ganze Zahlen und zählen Viertel der Höhe (0 bis 3), die Schnitte sind schräg. Fällt das oberste Viertel ab, bekommt die Spitze `unten` = 3 und der Rest `oben_ab` = 1. Stücke als Ganzes fallen lassen.
- **Warum nicht als normales Glas**: Der Stoff verfolgt den Blick im Kristall und malt selbst, was dahinter liegt. Dadurch ist er für die Grafikkarte undurchsichtig, nichts muss sortiert werden, Schatten und Nebel stimmen. Er braucht die Datei `assets/modelle/salz_ebenen.gd` und rechnet beim Nah-Stoff viel. Auf einer echten Grafikkarte ist das nicht gemessen. Wenn es eng wird: Nah nur unter 8 m statt 12 m.
- **Körner**: `gestein_salzkorn.glb` (`SalzkornNah0..4`, `SalzkornFern0..4`), Stoffe `salzkorn` und `salzkorn_fern`, gleiche Werte.
- **Boden**: Stoff `salz_boden`, Wert `hoehen` = Bild 81 x 81 über 40 x 40 m mit `Look.salz_hoehe`, `schatten` = Vector4(x, z, Radius, Stärke) für den Schatten unter dem Eis. Nach jedem größeren Kristall, der fällt, `Look.salz_karte_setzen(plan, rest)` rufen (rest je Kristall 0..1), sonst spiegelt sich, was nicht mehr steht. Höchstens einmal je Sekunde.
- **Laser**: kein Rohr, sondern Bänder, die sich zur Kamera drehen. Einmal `var s := Look.strahlen_bauen(self, 160)`, dann bei jeder Änderung `Look.strahlen_setzen(s, [[von, nach, farbe, kraft, flackern], ...])` mit Orten in der Welt. Heller Kern, weicher Hof, glitzernder Staub und der Lichtpunkt am Ende sind dabei. `Look.salz_lichter([[ort, kraft, farbe], ...], nacht)` meldet den Kristallen und dem Boden die vier hellsten Stellen.
- **Nacht**: `Look.kathedrale_nacht(an, l)` mit dem Ergebnis von `nabel_licht`: 0 Tag, 1 Shirt-Nacht, 2 fast ganz schwarz (nach dem Regenbogenschnitt). Weich führen.
- **Lichtflecken**: `Look.lichtflecken_bauen(self)`, Stärke am Stoff `lichtfleck`, Wert `kraft` (1.5 am Tag, 0 in der Nacht). Sie liegen auf allem, was im Weg steht, auch auf Leuten.
- **Regenbogen**: `Look.regenbogen_bauen(self, ort, radius)`, am Stoff des Knotens `kraft` 0..1, `flaeche` 0..1 (Lichtvorhang darunter), `schneide` 0..1 (weiße Glut am Boden). Ganzen Knoten um y drehen.
- **Augen**: `urfussel_augen.glb`, je Auge ein Knoten mit eigenen Lidern. Abläufe `aufgehen` 1,8 s, `blinzeln` 0,6 s, `zugehen` 1,2 s, `schauen` 5 s in Schleife. Instanzwert `leuchten` an `Auge_L` und `Auge_R` (0.25 passt im Dunkeln).
- **Wand**: Salzreif und Wandkristalle kommen mit `wand_bauen(..., 9)` von selbst. Neu für alle Schichten: Der feine Spalt, wo zwei Wandstücke übereinander stehen, ist geschlossen.

## Lager wächst nach Schicht 9: sternwarte.glb (Bilder 79 bis 81)
- **Platz** (x, z) = (20.6, 38.9), gekippt wie die Garage, 0,12 m tief, haarfrei im Umkreis von 4,6 m. Sie steht am Rand vom Haarwald, dort lässt `Look.HAARWALD_FREI` jetzt 4 m frei. Mit anschmiegen.py genau an diesen Ort angepasst.
- **Knoten**: `Rohr` (das Fernrohr, Ursprung am Lager, schwenkbar), `Kuppel` (drehbar, ein Feld ist offen), Marker `Fernrohr` (Auge am Okular, Blick entlang -Z) und `Licht_0` (leuchtender Kristall).
- **Blick hindurch**: `var f := Look.fernrohr_bauen(ebene, stunde)` legt das Bild als Vollbild über alles. Werte am Stoff `f.material`: `blick` (0..1, 0..1, wohin man schaut, guter Anfang .66, .62), `zoom` 1 bis 3, `scharf` 0..1 (beim Drehen am Ring), `auf` 0..1 (öffnet sich wie eine Blende), `uhrzeit` in Stunden. Der Wecker zeichnet seine Zeiger selbst, bitte `uhrzeit` jedes Bild setzen, damit der Sekundenzeiger tickt.
- **Regenbögen am Tag**: `Look.lager_regenbogen(self, Vector2(20.6, 38.9), hoehe)`, `hoehe(x, z)` liefert die Höhe der Haut. In der Nacht unsichtbar schalten.
- Neue Bilddatei: `assets/texturen/fernrohr.webp`, bitte ins Vorwärmen aufnehmen.

## Schicht 10: Nest des Urfussels und Finale (Bilder ab 82)
- **Nest:** `Look.nest_hoehe(x, z)` ist die Bodenhöhe (Kessel, Ringwall bei etwa 11,5 m, Rinne dahinter). Material `nest_boden`: Shaderwert `hoehen` ist eine Höhentextur, Beispiel in grube.gd `nest()`. `Look.nest_filz()` = plattes Fell [Lage, Form, Zusatz] für `gestein_urfell`, `Look.nest_reste()` = Fundstücke im Wall [Datei, Netz mit %s, Stoff, Lagen, Farben, Zusatz]. Beides nur Schmuck.
- **Licht in drei Akten:** `Look.nest_schein(an, ort)` mit an 0..1 (Akt 1 etwa .15, Akt 2 .5, Akt 3 1) und ort = Mitte des Rings. Stellt Fell, Boden, Ring, Wände und Nebel zusammen. Nach `tiefe_setzen` erneut rufen.
- **Fell des Urfussels:** `gestein_urfell.glb`, Netze `UrfellNah0..3`, `UrfellMittel0..3`, `UrfellFern0..3`, Material `urfell`. Lage je Marker `Fell_00..59`: `Look.urfell_lage(marker.global_transform, groesse_in_m, zufall, hinten)`. Fusselkinder und Nestknäuel: `gestein_urfluse.glb`, `UrfluseNah0..7` und so weiter (5 bis 7 mit Wolle), gleiches Material. Beide brauchen die mitgelieferte .import (keine LODs, keine Kompression).
- **Ring:** `ehering.glb`, Stoffe `Ehering` (Shaderwerte `warm`, `gravur_licht`). Der Text sitzt jetzt als Gravur im Shader (gravur.png), der modellierte Text ist aus dem Modell entfernt. Gravur innen bei -Z.
- **Fahrt nach oben:** `var k := Look.rueckblick(eltern, n)` baut Schicht n (1 bis 9) als einen Node3D in Weltkoordinaten: Boden bei -14 n, Decke bei -14 (n - 1), Loch in der Mitte mit Radius `Look.RUECK_LOCH` = 6,6 m. k muss auf (0,0,0) bleiben. Jedes Bild `Look.rueckblick_bewegen(k, t, zeit)`: t 0..1 = wie weit der Ring durch das Geschoss ist, zeit in s. `Look.rueckblick_licht(y)` mit y = Höhe des Rings blendet Nebel und Farben. Zum Aufräumen k.queue_free(). Beispiel: grube.gd `fahrt(y)`.
- **Hemd:** `hemd.glb`, Ursprung = Mitte des Spalts, 104 x 92 m, senkrecht, draußen ist -Z. Netze `Bahn_L`, `Bahn_R`, leere Knoten `Knopf_0` (y -19) und `Knopf_1` (y +19). Der Spalt klafft dazwischen, in der Mitte rund 8,5 m breit, und ist fest geformt. Licht: `Look.material("hemdstoff").set_shader_parameter("licht", 0..1)`, dazu `licht_farbe`, `atem` (m, wie weit es sich mit dem Atem hebt) und `wandern` (Tempo der Falten).
- **Hochzeitsbild:** `Look.rundbild_bauen(eltern, "hochzeit", abstand_m, breite_grad)`: ein Bogen in Richtung -Z um den Ursprung des Knotens. Shaderwerte an `material_override`: `hell`, `leben` (Bewegung), `nah` 0..1 (vorn kommt näher), `takt` (nur fürs Bühnenlicht). Geprüft mit 70 m und 110 Grad. Das Zimmer dahinter ausblenden, sonst schaut es am Rand hervor. Dasselbe später mit "rocko_band".
- **Brunos offene Augen:** Neue Fassung in bauchnabel-quellen/gesicht (gesicht.gdshader und brunos_gesicht.gd, beide zusammen nach src/welt) und `assets/texturen/augen_auf.webp`. Posen `auge_auf`, `staunt`, `ruft`, `gluecklich`, `weint`. `blick` (Vector2 in Grad, 0,0 = zu den Spielern) und `blinzeln()` von außen, Blinzeln kommt sonst von selbst (`blinzeln_an`).
- **Lager danach:** `ringplatz.glb` bei x 16.0, z 48.0 und `dankesbrief.glb` bei x 4.6, z 51.0, Drehung wie bei den anderen Lagerteilen (Blick zum Startplatz -4, 36, also rotation.y -2.111 und -2.621) und wie die Sternwarte nach dem Hang gekippt, an den Bauch angeschmiegt (Ringplatz .06 m tief, siehe LAGER und LAGER_TIEF in schau.gd). Lichter `Licht_0..3` und `Licht_0`. Der Platz im Haarwald ist in `HAARWALD_FREI` schon frei.

## Schicht 10, Nachbesserung (Brunos Finale)
- **Bruno lacht neu:** `gesicht.gdshader` und `brunos_gesicht.gd` (bauchnabel-quellen/gesicht, beide zusammen nach src/welt) ersetzen die alte Fassung. Aufruf bleibt gleich: `pose("gluecklich")` = gehobene Wangen, Lachfalten, offener Mund; `pose("weint")` = dasselbe Lachen mit nassen Augen und dicken Tränen. Beim Wechsel ins Lachen (0,7 s) kneift er von selbst kurz die Augen zu, dahinter wechselt das Bild. Neu: `augen_zu` 0..1 kneift die Augen beim Lachen ganz zu, zum Beispiel kurz im Takt der Lacher. Alle wachen Posen haben jetzt matte Haut.
- **Neue Bilder ins Vorwärmen:** `lachen_auf.webp`, `lachen_zu.webp`, `ruhe_matt.webp`, `lachen_fluss.png` (verlustfrei, ohne Verkleinerungsstufen). Die `.import`-Dateien unbedingt mitnehmen: `augen_auf` und `lachen_auf` brauchen `process/fix_alpha_border=false`, sonst entstehen Klötzchen am Lidrand.
- **Hochzeitsbild:** gleicher Aufruf, nur die drei Bilder tauschen. `hochzeit_vorn.webp` ist jetzt 3072x1728.
- **Zweites Fundregal:** `fundregal_2.glb`, Marker `Fach_00` bis `Fach_39` wie beim ersten, ab Schicht 8 bei x=-21.6, z=31.2 (dort angepasst, `HAARWALD_FREI` lässt den Platz frei). (21.8, 36.6) geht nicht, da steht die Sternwarte.
- `Look.stoff("Honig")` gibt es jetzt.

## Schicht 11: Rocko (Gesicht, Raum, Bühne)
- `Look.riese_setzen("rocko", Rückgabe von licht_aufbauen)` stellt Haut, Licht und das Rundbild `backstage.webp` um (Sofa, Garderobe, Schminkspiegel, Bühnentür). `Look.takt_setzen(0..1)` für das Bühnenlicht. Der alte Platzhalter `backstage.gdshader` und das gebaute Sofa fallen damit weg.
- Gesicht: `bauchnabel-quellen/gesicht/rockos_gesicht.gd`, `rockos_gesicht.gdshader`, `rockos_gitarre.gdshader` nach `src/welt` kopieren. `RockosGesicht.new()` als Kind der Welt, folgt der Kamera von selbst.
  - `pose(name, haerte)`: schlaeft, zuckt, grinst, singt, nase_auf, greift_gitarre, haa, haaa, niest, schlaeft_ohne. `setzen(name)` ohne Übergang (nach dem Laden).
  - `zucken(staerke)`, `schlag(staerke)` auf jeden Takt (Kopf wippt, Stacheln federn), `takt` 0..1.
  - `niesen()` spielt den ganzen Großen Nieser (9 s). Signal `nieser(teil)`: 1 "Haaa" mit Akkord (2,0 s), 2 "HAAAA" (3,7 s), 3 "TSCHIIII!" (5,4 s, Sonnenbrille fliegt über uns hinweg), 4 schläft wieder (9,0 s). Danach steht er ohne Brille da (`schlaeft_ohne`), bis `setzen("schlaeft")` kommt.
- Erster Blick durch den Hemdspalt: `Look.rundbild_bauen(eltern, "rocko_band")`, drei Ebenen wie bei `hochzeit`.
- Jacke `lederjacke.glb`, Lager `friseursalon.glb`, Fahnen `rockofahnen.glb`, Frisuren `tolle.glb`, `gestein_stachelhaar.glb`.

## Schicht 12: Glitzermoor
- `Look.tiefe_setzen(12)`, `Look.wand_bauen(..., 12)`: violette Wände, acht `Haken_0..7` (Marker `Oese` für die Kugeln) und alte Lamettagirlanden kommen von selbst. Neue Girlande: `Look.girlande_bauen(eltern, a, b, durchhang)`.
- Boden: `Look.moor_bauen(eltern, y, karte, farben, hoehen, 20.0)`, Material `moor_boden`. ACHTUNG, das alte Material `glitzermoor` (Variante vom Schlammsee) bleibt nur für den Platzhalter.
  - `karte` r = trocken je Punkt über ±20 m. 0 nass, dann Puder mit Rissen, dann runde Platten, ab 1 fertiger Tanzboden. Weich verlaufend malen, dann wächst der Boden von selbst.
  - `farben` rgb = Farbe der Platte, a = leuchtet. Platten sind 1,5 m groß, gelesen wird in der Plattenmitte. `welle` = Zeit in Takten, `schwappen` 0..1.
- `Look.moor_hell(0..1)`: Durchbruch, Wände, Boden, Klumpen und Bogen werden zusammen hell.
- Klumpen `gestein_glitzerklumpen.glb`: GlitzerklumpenNah|Mittel|Fern0..4, Ursprung in der MITTE, Radius etwa 1, Fuß bei y = -1. Material `glitzerklumpen` (Nah) und `glitzerklumpen_fern`. Zusatzwert r = trocken, g = Schub 0..1 (vier Schübe von oben nach unten), a = Zufall.
- Pailletten `gestein_paillette.glb`: PailletteNah|Mittel|Fern0..4 (Durchmesser 1,8, liegt flach) und PaillettehaufenNah|Mittel|Fern0..2 (Radius 1, Fuß y = 0), Material `paillette`. Einzelne färbt die Instanzfarbe (`Look.PAILLETTEN`), Haufen färben sich selbst.
- Rostiger Bogen `rostbogen.glb`, Netz `Bogen`, Material `rostbogen`, Scheitel = Ursprung bei y -36, liegt entlang x. Ersetzt den braunen Hügel. `trocken` 0..1 trocknet den Guss mit.
- Einzelne Tanzplatte: Material `tanzplatte`, Instanzwerte `an`, `ton`.
- Nebel: `Look.glitzerwolke_bauen(eltern, ort, masse, dicht, wuchs, regen)`. Bombe: masse 8, `wuchs` 0 auf 1, am Ende `dicht` auf 0. Regen: flach und breit, `regen` 1. Lichtstrahlen darin: `Look.glitzerstrahlen(kugel, [Vector4(Ziel, Stärke)])`, höchstens 24.
- Lager: `discozelt.glb` bei (-6 | 51,5), genau dort angepasst. Marker `Kugel`, Platten `Platte_0..7`.

## Schicht 13: Piercingring (Bilder ab 102)
- `Look.tiefe_setzen(13)`, `Look.wand_bauen(..., 13)`. Boden der Schicht -56, Ringmitte (0, -50, 0), Scheitel -36 (Außenkante).
- **Ring:** `var ring := Look.ring_bauen(eltern)`, Knoten in der Ringmitte, zum Riesenrad um z drehen. Netze `Teil_00..23` (15 Grad je Teil, 00 oben, im Uhrzeigersinn von +z gesehen), Material `ringmetall`. Der Ring liegt auf der Sichtebene 1024, damit sein eigenes Licht ihn nicht ausbleicht: bitte in Kameras und Lampen nicht wegmaskieren.
  - `Look.ring_karte_setzen(textur)`: 512 x 128, r = sauber 0..1. u = Winkel um den Ring ab Scheitel im Uhrzeigersinn, v = Winkel um das Rohr (0 außen, 0,5 innen). Weich verlaufend malen, die schuppige scharfe Kante macht der Stoff selbst. 1 Meter = 1/75,4 in u und 1/12,6 in v.
  - `Look.ring_lage(u, v, hoch)`: Lage auf der Oberfläche in Ringkoordinaten, y zeigt vom Metall weg. Damit Platten, Schuppen und Ansatzpunkte setzen.
  - `Look.ring_muster([Vector4(u, v, Form 0..7, Stärke 0..1)])`, höchstens 8, etwa 3,6 m Radius. Stärke langsam auf 1 fahren, dann ordnet sich der Rost.
  - Shaderwerte: `sauber_ueberall`, `welle` (Sekunden seit dem Glockenschlag, -1 = aus) mit `welle_ort` (u), `beben` 0..1, `gravur_licht` 0..1.
  - Gravur FÜR⚡IMMER⚡LAUT läuft über den oberen Bogen, auf der vorderen Innenseite, damit man sie vom Boden aus liest (von +z her). Die Mitte jedes der 12 Buchstaben steht in `Look.LAUT_ORTE` (u) und `Look.LAUT_V` (v). Sie wird von selbst sichtbar, wo die Karte sauber ist. Zum Schluss muss der Ring wieder auf Drehung 0 stehen, sonst steht die Schrift schräg.
- **Licht:** `Look.ring_silber(0..1)` ist der eine Regler. 0 = dunkel und rot, 1 = der Ring ist die Lampe der Schicht (Wände, Ringlicht, Bögen an der Wand). Nach `tiefe_setzen` erneut rufen. `Look.ring_schein_bauen(eltern)` einmal bauen (18 Lichtbögen an Wand und Boden), `Look.ring_schwung(Meter)` lässt sie mitschaukeln.
- **Rostplatten** `gestein_rostplatte.glb`: RostplatteNah|Mittel|Fern0..4 (2,7 m, Unterseite folgt dem Rohr, x längs am Ring) und RostfelsNah|Mittel|Fern0..2 (Radius 1,35, Fuß y = 0), Materialien `rostplatte` und `rostfels`. Zusatzwert r = Risse, g = Surren 0..1, b = Abtrag 0..1 (blättert von außen nach innen ab, für die vier Schübe z. B. .25, .5, .75, 1), a = Zufall (bestimmt auch den Farbton).
- **Loses** `gestein_rostkrume.glb`: RostkrumeNah|Mittel|Fern0..4 (Radius 0,5) Material `rostkrume`, RostschuppeNah|Mittel|Fern0..2 (dünnes Laub, 1 m) Material `rostschuppe`.
- **Boden:** Material `rost_boden`, Werte `hoehen`, `halb`, `schritt` wie bei den anderen Höhenböden, Beispiel in grube.gd `ringraum()`. `Look.boden_figuren([Vector4(x, z, Form, Stärke)])`, höchstens 6, Radius `figur_mass` = 6 m. `stern` 0..1 für den Durchbruch: ab 0 ordnet sich der ganze Staub zum Stern, ab 0,62 reißt der Rand auf und leuchtet.
- **Klangformen** 0..7: Kreise, Stern 5, Gitter, Gitter fein, Stern 8, Blüte, Karo, Strahlenkranz. Ring und Boden benutzen dieselben (klangmuster.gdshaderinc).
- **Lager:** `glockenturm.glb` bei (-4,7 | 28,6) neben der Mühle, genau dort angepasst, gekippt wie das Discozelt. Marker `Seil` (Griff) und `Klang`. Bewegungen `laeuten` (6 s, Schläge bei 0,3 s, 1,5 s und 2,8 s) und `schwingen` (6 s, Schleife, Wind).
- Zum Vorwärmen: `gravur_laut.png`. Neu seit Schicht 12: `rundbild` kennt `nebel` (bei rocko_band schon gesetzt), `haut` kennt `wandrest` (kommt aus TIEFEN, bei Schicht 1 bis 11 null).
