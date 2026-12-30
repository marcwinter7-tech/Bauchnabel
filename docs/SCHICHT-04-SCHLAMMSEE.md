# Schicht 4: Der Schlammsee

Bauvorlage. Alle Zahlen stehen in `daten/balancing.json` (Block `schichten`, Nr. 4, Upgrades mit `"schicht": 4`, Blöcke `schlammsee` und `kitzelrausch`) und gelten dort. Weicht dieser Text ab, gilt die Datei.
Gerechnete Dauer: **40 Minuten**, Beginn bei etwa **1:17 Stunden**, kurz nach dem ersten Nieser. Danach geht es ohne Nieser weiter in Schicht 5.

**Was der Spieler sagen soll:** "Ich hab dem Schlamm nur gezeigt, wo er hin soll, und dann ist er von selbst losgelaufen. Und da unten liegt eine ENTE!"

## 1. Kurzfassung
Ein dunkler, blubbernder See aus zähem Schlamm. Der Sauger verschluckt sich daran. Erst **Schaum** macht den Schlamm flüssig, dann fließt er von selbst bergab in den See, und den See saugt man leer. Der **Spiegel sinkt sichtbar um 12 Meter** und gibt nach und nach ein Wrack frei: eine riesige Badeente. Ganz unten steckt der Badewannenstöpsel. Hier kommen auch das erste Boot, das erste große Fahrzeug, der erste Helfer (Schrubbi) und der erste Kitzelrausch.

## 2. Was sich anders anfühlt als bisher

| Schicht | Tätigkeit | Tempo | Man denkt |
|---|---|---|---|
| 1 | Schneiden und aufsammeln | viele kleine Schnitte | "Noch eins" |
| 2 | Ziehen, bis der Hang kommt | Spannung, dann Lawine | "Gleich kommt er" |
| 3 | Den richtigen Riss treffen | hart und genau | "Wo ist die Schwachstelle?" |
| **4** | **Fließen lassen: einschäumen, Weg vorgeben, umdrehen, etwas anderes tun** | **ruhig, alles läuft gleichzeitig** | **"Wo soll es hinfließen?"** |

Drei Regeln, die das tragen:
1. **Schaum wirkt nach.** Man muss nicht danebenstehen. Wer drei Inseln einschäumt, hört hinter sich drei Bäche loslaufen.
2. **Der Spiegel ist die Fortschrittsanzeige.** Kein Balken ist so gut wie eine Ente, die aus dem Schlamm wächst.
3. **Zum ersten Mal arbeitet jemand mit.** Nach acht Minuten ist man nicht mehr allein, auch wenn man allein spielt.

## 3. Ort
- Gleicher runder Nabel wie bisher (Radius 19,4 m), Boden bei -56 m, also ein Wandring (14 m) tiefer als der Krümelbruch.
- **See:** eine waagerechte Fläche. Start bei -38 m, am Ende der Schicht -50 m. Vier **Terrassen** aus festem Grund laufen als Ringe um die Wand (-38, -42, -46, -50 m, je 3 bis 5 m breit, dazwischen Schrägen, die man hochlaufen kann). Je tiefer der Spiegel, desto mehr davon taucht nass glänzend auf. Der Seegrund liegt in der Mitte bei -50,5 m. Unter dem Stöpsel führt der Abfluss weiter bis -56 m.
- **Schlamminseln** (die großen, festen Stücke): Hügel wie halb geschmolzene Schokolade. Einige schwimmen, einige kleben auf den Terrassen, einige hängen als dicke Kleckse an der Wand. Etwa 30 schauen gleichzeitig heraus, die anderen kommen mit sinkendem Spiegel zum Vorschein.
- **Licht:** dunkler und kühler als Schicht 2 und 3. Petrolfarbene Schatten, Dampf über der Fläche, der Lichtstrahl von oben spiegelt sich im See. Warm sind nur einzelne Lampen: Trichter, Boot, Schrubbis Auge, Kicherpunkte.
- Der Trichter mit dem Trinkhalm steht auf der ersten Terrasse und sinkt wie bisher mit.
- **Ankunft:** Man rutscht vom geborstenen Chip auf die oberste Terrasse. Ein erster Schritt in den See: Man sinkt bis zum Bauch ein, "Blubb", und schwimmt langsam zurück.
- Der Schnabel der Ente schaut von Anfang an heraus. Niemand sagt, was es ist.

## 4. See, Schlamm und Spiegel (so rechnet es)
- **Spiegel:** `Höhe = Start - (Start - Ende) × (Fortschritt / 0,55) ^ 0,8`, Werte in `schlammsee`. Die Höhe folgt also nur aus dem, was schon in Mühle oder Trichter ist. Sie muss weder gespeichert noch übertragen werden, steigt nie und ist bei allen Mitspielern gleich. Weich nachziehen, höchstens 0,4 m je Sekunde, jeder Meter mit Gluckern.
- **Brei:** Was lose ist, schwimmt als Batzen auf dem See. Seine Menge ist ein einfacher Vorrat. Gelöste Inseln füllen ihn auf, Saugen leert ihn. Viel Brei: dicke, träge Fläche voller Batzen. Wenig Brei: dunkles, dünnes Wasser. So sieht man, wann neuer Schlamm her muss.
- Eine Insel aufzulösen hebt den Spiegel nicht, wie Eis in einem Glas.
- Am Anfang liegt Brei für etwa ein Viertel der Schicht bereit, der Rest steckt in den Inseln (`fest_anteil`).

| Ding | Anzahl | Besteht aus | Verhalten |
|---|---|---|---|
| Batzen | 2.000 | 1 Teil | Schwimmt, sofort saugbar |
| Klumpen | 250 | 12 Teile | Schwimmt träge, dreht sich, zerfällt beim Ansaugen |
| Schlamminsel | 136 | 110 Teile | Fest. Erst mit Schaum lösen |

Ein Teil zählt hier 1.730 Fusseln. Nötig sind 19 Mio. Fusseln (55 %), rund 11.000 sichtbare Teile.

Mit einem anderen Werkzeug als Schaum geht es auch, nur mühsam: Die Kraft vor der Schaumkanone ist ein Sechstel. Wer eine trockene Insel ansaugt, dessen Schlauch bläht sich, spuckt und sagt "Blörb". Das ist die Erklärung, warum man Schaum braucht. Es kostet nichts.

## 5. Schaum und Rinnen (die Tätigkeit dieser Schicht)
**Schaumkanone:** linke Taste halten, Strahl bis 9 m.
- Zeit zum Lösen wie immer: `Fusseln × haerte / (loesekraft × 2,2)`. Eine Insel braucht mit der neuen Kanone etwa 1:40 min, nach den ersten Klingenstufen 48 s, nach zehn Minuten 21 s, am Ende 10 s.
- Damit das nie Warten ist: Der Schaum **wirkt 3 s nach**, und es geht in Schüben wie in Schicht 2. Nach spätestens 2 s läuft der erste Faden Schlamm herunter.
- Sichtbar in vier Stufen: Schaum liegt auf, wird braun, die Insel sackt zusammen, fließt weg.

**Rinnen:** Gelöster Schlamm fließt als Bach dahin, wo es am steilsten hinuntergeht, und gräbt dabei eine Rinne, die bleibt. Der nächste Bach nimmt sie gern wieder.
- Wer Schaum vor die Spitze des Bachs sprüht, **lenkt** ihn. Das ist der ganze Trick, mehr muss man nicht wissen.
- Führt eine Rinne näher als 3 m am Trichter vorbei, läuft ein Viertel des Bachs direkt hinein (`rinne.direkt_anteil`). Das zahlt sofort, aber ungepresst und ohne Schwung. Selbst saugen und pressen bringt 2,5-mal so viel. Faul sein geht also, Mitmachen lohnt sich mehr. In der Rechnung ändert das die Dauer um weniger als eine Minute.
- Der Rest platscht in den See und wird Brei.
- Der Trichter lässt sich wie bisher mit T umstellen, also auch genau in eine Rinne.

**Entweder-oder an der Schaumkanone** (kostenlos umtauschbar). Beide sind insgesamt gleich stark (Kraft × 1,5):
- *Dicker Schaum:* klebt auch an der Wand. Zwei Drittel wirken sofort, ein Drittel frisst noch 60 s weiter. Für Leute, die viel auf einmal anfangen.
- *Flutschaum:* 2,5 s aufladen, dann rollt eine 8 m breite Schaumwelle 14 m weit und verteilt ihre Kraft auf alles, was sie trifft. Für Leute, die gern zielen.

## 6. Werkzeuge, Fahrzeuge, Helfer

**Tauchpumpe.** R wirft sie bis 14 m weit in den See, R holt sie zurück. Solange sie im Brei liegt und man höchstens 18 m entfernt ist, zieht linke Taste den Brei über den Schlauch in den Tank, **ohne zu zielen**. Der Schlauch pumpt sichtbar in Schlucken. Man kann dabei laufen, umschauen, fahren.

**Kronkorken-Boot.** Zwei Sitze. W und S paddeln, A und D drehen, Umschalt gibt Schub. Es schleudert auf dem Schlamm wie ein Teller. Wer eine Insel mit Schwung rammt, löst so viel wie 4 s Schaum. Der Beifahrer saugt oder schäumt. Es kippt nie um, es dreht sich höchstens.

**Saugmobil.** Vier Plätze: einer lenkt, drei bedienen Schläuche. Allein übernimmt der Fahrer den vorderen Rüssel mit. Fährt auf Terrassen und schwimmt mit aufgeblasenen Reifen. Der Rüssel nimmt alles in 80 Grad vor sich, Zielen unnötig. Die dreifache Größe aus dem Kauf gilt immer, auch zu Fuß. Das Fahrzeug selbst bringt Breite, Tempo und Spaß, keine zusätzliche Kraft. Es wartet am Trichter und in der Garage im Lager, Ruf mit E am Trichter.

**Schrubbi.** Blechdose mit einem großen Auge, drei Bürstenbeinen und Schwimmring.
- Sammelt selbst Batzen vom See, bringt sie in kleinen Paketen zum Trichter, freut sich über jede Gutschrift. Leistung: `helfer_anteil × helfer_tempo × eure Saugkraft`, also mit jedem eurer Käufe mit.
- Redet mit sich selbst in Piepsern und kurzen Zetteln über dem Kopf: "Blubb. Eklig. Schön.", "Das war MEIN Batzen.", "Ich hatte mal einen Deckel." Höchstens ein Satz je 40 s, nie derselbe zweimal hintereinander.
- Etwa alle 4 Minuten liegt er auf dem Rücken und strampelt. Wer ihn mit E umdreht, bekommt 30 s lang einen doppelt so schnellen Schrubbi. Nach 10 s schafft er es selbst. Es ist nie eine Pflicht.
- E, wenn er steht: streicheln.
- **Schrubbine** kommt später, ist schneller, trägt eine Schleife aus einem Fadenrest und gewinnt die meisten Rennen. Alle paar Minuten fahren die beiden um die Wette zum Trichter, wer zuschaut und E drückt, feuert an.

**Fusselangel.** Werkzeug zum Wechseln mit dem Mausrad. Auswerfen, 3 bis 8 s warten, der Schwimmer taucht ab, klicken. Große Fänge wehren sich 4 bis 8 s: ziehen, wenn die Schnur grün ist, nachgeben, wenn sie rot wird. Ein Fang zählt wie ein normaler Fund und geht höchstens einmal je Minute. Reißt die Schnur, kommt ein kleinerer Fund hoch, nie nichts.

**Seifenblasen.** 15 % von allem, was sich löst, steigt in Blasen auf, treibt 6 s lang zum Trichter und platzt darüber.

**Schlammkugeln.** Der Schlamm trocknet im Tank zu Kugeln. Sie schlagen in den Trichter ein wie Kanonenkugeln, voller Mühlenschwung bringt 25 Prozentpunkte mehr.

## 7. Der Kitzelrausch
Die **Kitzelfeder** ist ein Werkzeug (Mausrad). Damit streicht man über Haut, also über jede freie Wand.

| Womit | Füllt die Anzeige (100) |
|---|---|
| Feder irgendwo auf Haut | 4 je Sekunde |
| Feder auf einem **Kicherpunkt** (Knopf, drei glühende Stellen, wandern nach jedem Rausch) | 12 je Sekunde |
| Voller Mühlenschwung | 0,5 je Sekunde, nebenbei |

- Voll: "Q: Kitzeln!" Dann lacht Bruno 20 s lang. Der Boden hüpft, alles Lose fliegt hoch und schwebt, Geld × 3, Saugen × 1,8. Der See wird zu Fontänen.
- Danach ist Bruno 240 s lang erschöpft und nichts füllt sich, mit Kicherpunkten nur 180 s. Er atmet dann schwer, das ist zu hören.
- Der Rausch gilt ab jetzt im ganzen Spiel. Das Wackeln der Kamera lässt sich in den Einstellungen abschalten.

## 8. Käufe

| Name | Zweig | Art | Preis | Stufen | Wirkung |
|---|---|---|---|---|---|
| Schaumkanone | Werkzeuge | Neues Können | 4 Mio. € | 1 | Schaum macht zähen Schlamm flüssig, dann fließt er von selbst bergab. |
| Tauchpumpe | Sauger | Neues Können | 8 Mio. € | 1 | Ein dicker Schlauch, den ihr in den See werft. Der Spiegel sinkt sichtbar. |
| Schrubbi | Helfer und Milben | Neues Können | 18 Mio. € | 1 | Ein kleiner Roboter aus einer Blechdose saugt neben euch her und redet mit sich selbst. |
| Kronkorken-Boot | Bewegung | Neues Können | 64 Mio. € | 1 | Paddelt, schleudert und rammt Schlamminseln. |
| Kitzelfeder | Der Riese | Neues Können | 94 Mio. € | 1 | Kitzelt Bruno, bis er lacht: 20 Sekunden fliegen alle Fusseln hoch und zahlen dreifach. |
| Dicker Schaum (Entweder-oder) | Werkzeuge | Andere Spielweise | 110 Mio. € | 1 | Der Schaum haftet an Wänden und frisst sich minutenlang weiter. |
| Flutschaum (Entweder-oder) | Werkzeuge | Andere Spielweise | 110 Mio. € | 1 | Eine Schaumwelle reißt alles auf einmal mit. |
| Robotertakt | Helfer und Milben | Mehr Kraft | 42 Mio. € | 2, +1 je Schicht | Alle Helfer arbeiten 10 % schneller je Stufe. |
| Fusselangel | Glück und Funde | Neues Können | 190 Mio. € | 1 | Angelt im Schlamm nach Funden. Große Brocken wehren sich. |
| Saugmobil | Sauger | Neues Können | 200 Mio. € | 1 | Ein Fahrzeug mit riesigem Rüssel. Einer lenkt, drei bedienen die Schläuche. |
| Rasierhobel | Werkzeuge | Neues Können | 38 Mio. € | 1 | Schäumt den Bauch ein und zieht spiegelglatte Bahnen, ganz ohne Stoppeln. Jedes glatte Stück Haut bringt extra Geld. |
| Kicherpunkte | Der Riese | Neues Können | 570 Mio. € | 1 | Kitzlige Stellen glühen. Wer sie trifft, füllt die Kitzelanzeige dreimal so schnell. |
| Seifenblasen | Werkzeuge | Andere Spielweise | 610 Mio. € | 1 | Brocken steigen in Blasen auf und platzen über dem Trichter. |
| Schlammkugeln | Mühle und Fusion | Andere Spielweise | 640 Mio. € | 1 | Getrocknete Schlammkugeln treffen wie Kanonenkugeln und halten den Schwung. |
| Schrubbine | Helfer und Milben | Neues Können | 680 Mio. € | 1 | Ein zweiter Roboter mit eigenem Kopf. Die beiden machen Wettrennen. |

## 9. Zeitplan und Zielzeiten zum Nachmessen
Gerechnet ist ein Mensch, der alles zum ersten Mal sieht. Der automatische Spieler war in Schicht 1 und 2 rund ein Viertel schneller als gerechnet (7:46 statt 9,9 und 21:31 statt 28 min). Dieselbe Quote ist hier das Ziel.

| Moment | Gerechnet | Automatischer Spieler soll |
|---|---|---|
| Schaumkanone | 1:00 | 0:40 bis 1:30 |
| Tauchpumpe | 3:05 | 2 bis 4 min |
| Schrubbi | 5:10 | 4 bis 6 min |
| Rasierhobel (siehe `GLATTE-HAUT.md`) | 7:10 | 5 bis 9 min |
| Kronkorken-Boot | 10:35, wer nicht rasiert: 9:10 | 7 bis 12 min |
| Kitzelfeder | 11:00 | 8 bis 12 min |
| Schaumwahl | 14:00 | 10 bis 15 min |
| Fusselangel | 17:45 | 13 bis 19 min |
| Saugmobil | 21:30 | 16 bis 23 min |
| Kicherpunkte | 25:40 | 19 bis 27 min |
| Seifenblasen | 29:20 | 22 bis 31 min |
| Schlammkugeln | 33:10 | 25 bis 35 min |
| Schrubbine | 36:55 | 28 bis 38 min |
| **Durchbruch** | **39:30** | **28 bis 36 min, längste Pause ohne Kauf unter 5 min** |

Dazu 19 Stufenkäufe. Außerdem messen und melden:

| Was | Soll |
|---|---|
| Eine Runde (saugen, lösen, schießen) | 15 bis 20 s, in den ersten zwei Minuten bis 35 s |
| Zeit für eine Insel | 1:40 min mit der neuen Kanone, 21 s nach 10 min, 10 s am Ende |
| Anteil der Helfer am Geld | 25 bis 35 %, ganz am Ende bis 50 % |
| Anteil aus Rinnen am Geld | 3 bis 10 %. Darüber: `rinne.direkt_anteil` senken |
| Kitzelrausch | alle 4 bis 5 min, 15 bis 30 % mehr Geld im Schnitt |
| Geld je Minute | etwa 33 Mio. nach 10 min, 170 Mio. nach 29 min, 300 Mio. am Ende |

Weicht die Dauer mehr als 20 % vom Ziel des automatischen Spielers ab, bitte die Tabelle an den Plan-Thread schicken. Werte ändert nur er, sonst passt Schicht 5 nicht mehr.

## 10. Das Wrack und andere Entdeckungen
Die Ente ist 9 m lang, liegt schief auf der dritten Terrasse und taucht mit dem Spiegel auf (Anteil am Ziel, `wrack_ab`):

| Ab | Zu sehen | Was man damit macht |
|---|---|---|
| 0 % | Orange Schnabelspitze | Rätseln |
| 25 % | Kopf mit Kapitänsmütze aus einem Kronkorken | Draufspringen: Sie quietscht und wirft einen hoch |
| 55 % | Rumpf mit Loch | Hineinklettern: fünf Goldfusseln, ein Fund, innen quietscht jeder Schritt |
| 80 % | Kugelkette, die unter der Ente verschwindet | Ihr folgen |

**Funde (6):** Badesalzkugel, Schwammrest, Haargummi, Quietscheentchen im Kleinen, Seifenstück mit Abdruck, Büroklammer-Anker. Verteilung wie in Schicht 2.
**Pegellatte:** ein Wattestäbchen mit Strichen an der Wand, je Strich ein Meter. Beim Sinken bleibt an der Wand ein nasser Rand.
3 Perlmuttknöpfe beim ersten Durchbruch, wie immer.

## 11. Ereignisse
Nie zwei zugleich, immer 5 bis 10 s vorher angekündigt.
- **Magenknurren:** Der See schwappt hin und her, Boote schaukeln, Batzen landen auf den Terrassen.
- **Schweißregen** (neu, etwa alle 9 min, 25 s): Bruno rennt im Traum. Dicke Tropfen klatschen herunter, jede sichtbare Insel wird wie von 6 s Schaum angelöst, Terrassen werden rutschig (mit Wollsocken herrlich). Kleine Papierschirmchen klappen am Helm auf.
- **Der Finger** (einmal, bei 45 % Fortschritt): taucht ein und rührt den See um wie Kakao. Ein Strudel zieht alle im Kreis, drei Inseln brechen auf.

## 12. Durchbruch: Der Stöpsel
1. Bei 55 % liegt der Grund frei. In der Mitte steckt ein **roter Badewannenstöpsel**, 4 m breit, daran die Kugelkette.
2. Alle greifen die Kette (E halten) und gehen rückwärts. Drei Züge von je 5 s, jeder lauter: "Hau", "Ruck", "HAU RUCK". Allein geht es genauso schnell. Wer Boot oder Saugmobil hat, darf die Kette einhängen, das sieht nur besser aus.
3. **PLOPP.** Eine Sekunde Stille. Dann ein Strudel. Alles dreht sich hinein: Rest, Boot, Ente, Schrubbi mit erhobenen Bürsten, zuletzt die Spieler.
4. Gluck, gluck, gluck, dann ein gewaltiger Rülpser aus dem Abfluss.
5. Man fällt durch rosa Licht und landet federnd in klebrigen Fäden: **"Schicht 5: Die Kaugummihöhle."**

Boot, Saugmobil und Schrubbi stehen danach heil am Trichter. Kein Nieser an dieser Stelle, der Niesreiz ist erst nach Schicht 5 wieder voll.

**Nach späteren Niesern:** Der See ist wieder da, aber mit 30 % der Menge, fast ohne feste Inseln, und in unter fünf Minuten leer. Die Ente schwimmt dann obenauf.

## 13. Das Lager wächst
Garage aus einer aufgeschnittenen Shampooflasche für das Saugmobil, daneben Schrubbis Hundehütte (Streichholzschachtel mit seinem Namen), ein kleiner Badeteich mit Seifenblasen. Die Ente bekommt nach dem ersten Durchbruch einen Platz am Teich.

## 14. Wer baut was
Nur diese Liste gilt. Was nicht hier steht, bitte erst fragen. Dateinamen und Knoten wie in `MODELL-VORGABEN.md` (1 Einheit = 1 m, +Y oben, Käufe als `kauf_<id>`).

**Schon da, nicht neu bauen:** `schaumkanone.glb` mit `kauf_dicker_schaum` und `kauf_flut` (der Kauf heißt `flutschaum`: Der Werkzeug-Thread benennt den Knoten in `kauf_flutschaum` um, sonst erscheint er nicht von selbst; außerdem fehlt der Stoff "Schaum" noch in `look.gd`), Sauger und Rucksacksauger, Fangtrichter, Trinkhalm, Wandringe, Lichtstrahl, Staub, Kleckse von `schlamm.glb`, Perlmuttknopf, Finger (im Code), Mitspieler.

### Look-Thread: alles, was Landschaft ist
| Was | Datei oder Name | Vorgabe |
|---|---|---|
| See | Material `schlamm_see` | Eine waagerechte Fläche mit Radius 19,4 m. Werte von außen: `brei` 0 bis 1 (dünn und dunkel bis dick und träge), `strudel` 0 bis 1, `schwappen` (Richtung), `rausch` 0 bis 1. Blasen im Shader |
| Grund mit Terrassen | Material `schlamm_boden` | Wie `keks_boden` auf das Höhenfeld. Wert `spiegel`: darunter nass, darüber trocknet es in 12 s ab |
| Nasser Rand an der Wand | in `wand_bauen` | Wert `spiegel` und höchster früherer Stand |
| Schlamminsel | `schlamminsel.glb` | 4 Formen in Nah, Mittel, Fern wie `gestein_*`, etwa 2 m. Zusatzwert r = aufgelöst 0 bis 1 (sackt zusammen), g = Schaum 0 bis 1 |
| Batzen | `schlammbatzen.glb` | 5 Formen in Nah, Mittel, Fern, 1 m, unter 600 Dreiecke im Fernbild, 4.000 Stück |
| Bach und Rinne | Material `schlamm_bach` | Band entlang einer Linie, das der Code legt. Wert `voll` 0 bis 1, Fließen im Shader |
| Schaumflecken | Material `schaum_fleck` | Flache Haufen, wachsen und werden braun, höchstens 40 zugleich |
| Badeente | `badeente.glb` | 9 m lang, liegt schief, Loch im Rumpf, innen begehbar. Einfaches Kollisionsnetz `Kollision`, Marker `Kopf`, `Loch`, `Schatz_0..4`, `Kettenauge`. Animation `quietschen` 0,5 s |
| Licht und Dampf | `Look.TIEFEN[4]` | Boden -56, dunkel und kühl, einzelne warme Lampen, Dampf wird mit sinkendem Spiegel dünner |
| Lager | `garage.glb`, `hundehuette.glb`, `badeteich.glb` | Ursprung am Boden, Front +Z, Platz neben dem Zelt |

### Werkzeug-Thread: alles, was man hält, fährt oder anfasst
| Datei | Maße und Knoten | Animationen |
|---|---|---|
| `tauchpumpe` | 1,2 m, Tauchglocke aus einem Fingerhut mit Gummisaugnapf. Marker `Schlauch` | `ruhe`, `pumpen` Schleife 0,8 s |
| `schrubbi` | 1,1 m, Konservendose, ein großes Auge (`Auge`, einzeln drehbar), drei Bürstenbeine, Schwimmring `Ring`. `Schleife` macht ihn zu Schrubbine, Farbe über Stoff `SchrubbiDose`. Eiskratzer als `kauf_eiskratzer_fuer_schrubbi` (für Schicht 5) | `ruhe`, `laufen` Schleife 0,5 s, `schwimmen` Schleife, `saugen` Schleife, `abgeben` 0,6 s, `freuen` 1,0 s, `umgekippt` Schleife, `aufstehen` 0,8 s, `reden` Schleife |
| `boot` | Kronkorken, 3 m breit, gezackter Rand, zwei Sitze aus Hemdknöpfen, Paddel aus Eisstielen. Marker `Sitz_1..2`, `Bug` | `paddeln` Schleife, `rammen` 0,5 s |
| `saugmobil` | 5 m lang, 2,6 m breit: Seifenschale auf vier Garnrollen, Kessel wie der Rucksacksauger, Rüssel vorn, drei Schläuche. Marker `Sitz_1..4`, `Muendung_1..4`, `Auswurf`. `Rad_1..4` dreht der Code um x, `Reifen` bläst sich auf (Skalierung 0 bis 1), `Fuellung_00..23` | `anwerfen` 1,0 s, `benutzen` Schleife, `stopp` 0,6 s, `stoss` 0,25 s |
| `kitzelfeder` | Daunenfeder am Bleistiftstummel, in der Hand wie die Harke. Marker `Muendung` | wie Harke, `benutzen` Schleife 0,6 s, die Feder biegt sich mit |
| `fusselangel` | Zahnstocher mit Garnrolle, Schwimmer als eigenes Netz `Schwimmer`. Marker `Spitze`. Die Schnur zeichnet der Code | `ziehen`, `ruhe`, `auswerfen` 0,7 s (Schnur los bei 0,35 s), `biss`, `drill` Schleife, `einholen` 0,6 s, `wegstecken` |
| `stoepsel` | Roter Gummistöpsel, 4 m breit, 1,2 m dick, Öse oben | `wackeln` 5 s, lauter werdend |
| `kettenglied` | Metallkugel mit Steg, 0,5 m, bis 60 Stück als Kette, die Lage rechnet der Code | |
| `pegellatte` | Wattestäbchen mit Strichen, 14 m, stapelbar | |
| `kicherpunkt` | Rosige Beule in der Haut, 1,2 m, glüht | `ruhe` Schleife, `kichern` Schleife 0,4 s |
| `funde_4` | 6 Funde, je etwa 1,2 m: `Fund_badesalz`, `Fund_schwamm`, `Fund_haargummi`, `Fund_entchen`, `Fund_seife`, `Fund_anker` | |
| `papierschirm` | 1 m, sitzt am Helm | `aufklappen` 0,4 s |

Reihenfolge: Schrubbi, Boot, Tauchpumpe, Kitzelfeder, Stöpsel mit Kette, Saugmobil, Angel, Rest. Danach ist der Frostsprüher für Schicht 5 dran.

### Spiel-Thread: Regeln, Effekte, Klänge
- Regeln aus dieser Vorlage, Anzeige für Kitzeln (füllt sich als Lachfalte unter dem Fadenkreuz) und Schrubbis Zettel.
- Effekte aus Teilchen: Schaumstrahl, Spritzer, Seifenblasen, Fontänen im Rausch, Regentropfen, Tropfen am Rand des Visiers (nie in der Bildmitte).
- Alle Klänge, Namen wie bisher in `assets/klaenge`, je drei bis fünf Fassungen, wo eine Zahl steht:

| Datei | Klang |
|---|---|
| `schaum_start`, `schaum_lauf` (Schleife), `schaum_stopp` | "Pffffrrt", dickes Sprudeln, Nachtropfen |
| `schaum_frisst` (Schleife) | Feines Knistern wie Badeschaum am Ohr |
| `schlamm_blase_0..4` | Tiefe, träge Blubber, jeder etwas anders gestimmt, passend zur Melodie |
| `schlamm_bach` (Schleife), `insel_sackt_0..2` | Zähes Gluckern; langes "Schhhlurp" mit Seufzer |
| `schlamm_schritt_0..4`, `schlamm_eintauchen` | Gummistiefel im Matsch; "Blubb" |
| `sauger_verschluckt_0..2` | "Blörb" |
| `pumpe_wurf`, `pumpe_lauf` (Schleife) | Platscher; Herzschlag aus Schlucken |
| `schrubbi_piep_0..7`, `schrubbi_freut`, `schrubbi_hilfe`, `buersten` (Schleife) | Aus dem Mund gepfiffen, nicht elektronisch |
| `boot_paddel_0..2`, `boot_rammt_0..2`, `mobil_motor` (Schleife), `mobil_hupe` | Blech auf Matsch; tiefer Bruder des Rucksacksaugers; Hupe quakt |
| `feder_0..3`, `bruno_kichert_0..3`, `bruno_lacht` (20 s), `bruno_erschoepft` | Streichen; Bruno mit geschlossenem Mund, dann aus voller Brust |
| `angel_wurf`, `angel_biss`, `angel_schnur` (Schleife) | Garnrolle; "Pling"; Schnur singt höher bei Spannung |
| `ente_quietscht_0..2` | Sehr große Quietscheente, tief und lang |
| `regen` (Schleife), `spiegel_sinkt` | Tropfen auf den Helm; Gluckern im Abfluss |
| `stoepsel_ruck_0..2`, `stoepsel_plopp`, `strudel` (Schleife), `abfluss_ruelps` | Gummi quietscht; der Plopp ist der trockenste Knall der Schicht |

Musik: die Melodie der Schicht in derselben Tonart, langsamer, mit Blubbern als Schlagzeug.

## 15. Technik
- `Schichtwelt` und `Thema` weiterbenutzen. Das Höhenfeld (`Masse`) ist hier der **feste Grund** mit Terrassen und Rinnen, der See liegt als Fläche darüber. Inseln laufen über `Brocken`: Ihre Unterlage ist der höhere Wert aus Spiegel und Grund.
- Brei ist eine Zahl beim Gastgeber (Teile), in der Welt gezeigt als Batzen auf dem See, wie heute die Decke.
- Bach: Aus dem Höhenfeld den steilsten Weg bis zum See suchen (höchstens 60 Schritte zu 0,5 m), Rinne 0,3 m eintiefen, Band darüberlegen. Höchstens 6 Bäche zugleich, weitere hängen sich an.
- Schaum zählt beim Sprühen als Arbeit und wird erst 3 s später angerechnet. Der Gastgeber entscheidet.
- Über das Netz gehen: Arbeit an Inseln, Bachstart mit Ziel, Lage von Boot, Mobil, Schrubbi und Pumpe, Brei alle 2 s, Rauschbeginn. Schaumflecken und Blasen rechnet jeder selbst.
- **Gepresstes bündeln** (gilt ab hier für alle Schichten): Ein sichtbares Teil zählt jetzt 1.730 Fusseln, ein Knäuel nur 100. Ohne Änderung würden aus 31 Teilen im Tank über 500 Knäuel, und alle flögen einzeln. Deshalb fasst die Presse zusammen: `Stück = 100^Stufe × aufgerundet(flocke_fussel / 100^Stufe)`. Menge und Wert bleiben genau gleich, es fliegt nie mehr, als eingesaugt wurde.
- **Satter Sog** (gilt ab hier für alle Schichten): Der Tank fasst ab jetzt weniger, dafür wertvollere Teile. Damit es trotzdem nach immer mehr aussieht, reißt jedes eingesaugte Teil kleine Fusseln mit, wie es `beifussel.gd` schon kann. Die Zahl steht je Schicht in `balancing.json`, Block `beifussel` (hier 8), statt fest 2 oder 6 im Code. Nur Bild und Klang, gerechnet wird ein Teil.
- Bremsen nach Reihenfolge, wenn es ruckelt: Dampf, Spiegelung des Lichtstrahls, Zahl der Batzen.

## 16. Speichern
Zusätzlich: Brei, Rest jeder Insel, Rinnen (Höhenfeld wie bisher), Stelle von Trichter, Boot, Mobil und Pumpe, Schrubbis Zustand, Kitzelanzeige und Pause, Lage der Kicherpunkte, geleerter Schatz der Ente, gelöste Züge am Stöpsel, Finger schon gewesen, Funde.

## 17. Sonderfälle
- Trichter oder Fahrzeug steht im Weg eines Bachs: Er fließt darum herum, nichts wird weggeschwemmt.
- Boot oder Mobil liegt nach dem Sinken auf einer Terrasse fest: E drückt es ins Wasser. Weiter als 25 m weg oder festgeklemmt: erscheint nach 10 s am Trichter.
- Jemand steht auf einer Insel, die sich auflöst: Er rutscht mit ins Wasser und schwimmt.
- Im See kann man nicht ertrinken und nicht feststecken. Springen am Rand hebt einen heraus.
- Kein Brei und keine sichtbare Insel, aber das Ziel ist nicht erreicht: Die nächste Insel taucht sofort auf.
- Kitzelrausch während Finger, Regen oder Durchbruch: Die Taste wartet, bis das Ereignis vorbei ist, die volle Anzeige bleibt.
- Verlässt der Fahrer das Spiel, rückt der nächste Mitfahrer nach.
- Pumpe liegt auf Trockenem: Sie hustet, die Anzeige sagt "R: neu werfen".

## 18. Fertig, wenn
- [ ] Nach spätestens 2 s Schaum fließt sichtbar Schlamm.
- [ ] Ein Bach lässt sich mit Schaum in den Trichter lenken, ohne dass es jemand erklärt.
- [ ] Zwei Bilder von derselben Stelle, Anfang und Ende, zeigen den Spiegel 12 m tiefer, nasse Ränder und die Ente.
- [ ] Die Schicht ist auf einen Blick von Schicht 2 und 3 zu unterscheiden (dunkel, kühl, spiegelnd).
- [ ] Pressen macht aus einem vollen Tank nie mehr Teile als vorher, der Wert steigt genau um 2,5 (Test).
- [ ] Schrubbi bringt sichtbar Teile zum Trichter und seine Einnahmen stimmen mit der Formel überein (Test).
- [ ] Zwei Fenster nebeneinander: Spiegel, Inseln, Boot und Schrubbi sind bei beiden gleich.
- [ ] Der automatische Spieler liegt in den Zielzeiten aus Abschnitt 9.
- [ ] Laden mitten in der Schicht: Spiegel, Rinnen, Fahrzeuge und Brei sind wie vorher. Ältere Spielstände laden ohne Verlust.
- [ ] Kein pinkes Teil, kein Klang fehlt, die Liste in Abschnitt 14 ist abgehakt.
