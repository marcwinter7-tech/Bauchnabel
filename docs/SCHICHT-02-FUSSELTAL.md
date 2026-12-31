# Schicht 2: Das Fusseltal

Bauvorlage. Alle Zahlen stehen in `daten/balancing.json` (Block `schichten`, Nr. 2, und Upgrades mit `"schicht": 2`) und gelten dort.
Gerechnete Dauer: **27 Minuten**, allein wie zu viert ähnlich. Gemessen im Spiel mit dem automatischen Spieler: 21:35 Minuten, längste Pause ohne Kauf 146 s (30.12.2026).

**Was der Spieler sagen soll:** "Ich hab dem Berg den Fuß weggezogen, und dann kam ALLES runter!"

## 1. Kurzfassung
Ein tiefes, rundes Tal voller blauer, weicher Fusselberge. Hier geht es nur um eins: **Masse wegsaugen.** Neu sind der Rucksacksauger, Lawinen und die Fusion (100 Fusseln werden ein Knäuel). Am Ende rollt der **Große Knoten** los und reißt ein Loch in den Boden, darunter liegt der Krümelbruch.

## 2. Ort
- Rund, 40 m Durchmesser am Rand, unten 55 m (der Nabel weitet sich wie eine Höhle). Höhe vom Rand bis zum Boden 35 m. Wände weich und rund, orange-rosa Haut mit Falten als Simse.
- Der Hang vom Haarpfropf-Loch führt als breite **Fusselrutsche** hinunter. Man landet weich.
- Füllung: acht Berge, 8 bis 18 m hoch, dazwischen Täler. Farben wie im gewählten Bild: Blau, Petrol, Dunkelblau, einzelne rote, gelbe und beige Ballen.
- Licht: ein warmer Strahl von oben, der mit dem Atmen wandert. Unten schimmert es orange zwischen den Fusseln.
- Vorschau aufs nächste Ziel: Aus dem Boden ragt schon die Spitze eines riesigen Chips.

## 3. Hoch, runter, und wo das Geld entsteht
**Der Trinkhalm.** Ein durchsichtiger, geringelter Trinkhalm mit Knick reicht vom Lager bis auf den Talboden. Unten hängt ein **Fangtrichter** (Radius 2,5 m).
- Alles, was in den Trichter geschossen wird, saust sichtbar durch den Halm nach oben in die Mühle. **Die Gutschrift kommt beim Treffer in den Trichter**, Schwung und Spieluhr laufen genauso weiter, der Klang kommt durch den Halm.
- Der Halm hat alle 12 m eine Klappe, der Trichter lässt sich mit E an die nächste Klappe hängen. Er sinkt außerdem von selbst mit, wenn der Boden tiefer kommt. Schussweite wie bisher 14 m, dazu wächst sie um 1 m je Stufe Druckkessel, höchstens auf 30 m.
- **Spieler reisen mit:** E am Trichter, man wird hochgeschlürft und fliegt nach 3 s im Lager aus dem Halm (Zylinder auf, "Plopp"). Zurück geht es über die Rutsche, etwa 4 s.
- Alles kaufen geht weiterhin auch unten über Tab. Ins Lager muss man nie, man will es.

## 4. Sachen zum Wegräumen

| Ding | Anzahl | Besteht aus | Verhalten |
|---|---|---|---|
| Flocke | 4.000 | 1 Flocke | Lose, sofort saugbar, rollt nach |
| Ballen | 600 | 12 Flocken | Mit "Großes Maul" am Stück, sonst zupft der Sauger einzelne Flocken heraus |
| Bergballen | 80 | 110 Flocken | Fest verfilzt. Zupfen geht nicht, erst lösen (Harke, Lawine). Ab "Hamsterbacken" (Schicht 3) am Stück |

Eine sichtbare Flocke zählt hier 8,72 Fusseln (`flocke_fussel`). Das ist die Regel fürs ganze Spiel: **Es fliegen immer ungefähr gleich viele Teile, nur jedes zählt mehr.** So bleibt das Saugen satt und der Computer ruhig. Höchstens 150 Teile fliegen gleichzeitig sichtbar, darüber hinaus werden sie zusammengefasst.

Nachrutschen: Wird unten etwas weggesaugt, rutscht der Hang darüber nach (Ballen als Körper, Flocken als einfache Teilchen). Stehende Berge schlafen und kosten keine Rechenzeit.

Fortschritt wie in Schicht 1: 55 % der Menge reichen, das sind 96.000 Fusseln.

## 5. Lawinen (die Tätigkeit dieser Schicht)
- **Fusselharke:** Haken in den Fuß eines Bergs schlagen, gedrückt halten und rückwärts laufen. Der Berg knarzt, lehnt sich, dann kommt der Hang.
- Zeit zum Lösen: `Sekunden = gelöste Fusseln × haerte / (loesekraft × 2,2)`. Ein Bergballen (960 Fusseln) braucht mit der neuen Harke etwa 44 s, mit den ersten Klingenstufen 12 bis 20 s, am Ende der Schicht 8 s. Zeiten mehrerer Bergballen addieren sich.
- Damit das Warten nie leer ist, kommt der Hang **in Schüben**: Alle 2 bis 4 s löst sich ein Stück und rutscht herunter, jeder Schub größer als der vorige. Der letzte Schub ist die richtige Lawine. Loslassen geht jederzeit, was gelöst ist, bleibt gelöst.
- Eine Lawine schadet nicht, sie trägt Spieler als weiche Welle mit. Man kann auf ihr surfen und dabei saugen.
- Bergballen zerfallen beim Aufprall in Ballen und Flocken.

## 6. Fusion (Handpresse)
- F halten, 1,5 s: Der Inhalt des Tanks wird gepresst. Je 100 Fusseln werden ein **Knäuel**. Reste unter 100 bleiben Fusseln.
- `Wert = Wert der Fusseln × 2,5` je Stufe der Fusion. Knäuel fliegen 1,3-mal so schnell aus dem Rohr und schlagen in den Trichter ein wie kleine Kanonenkugeln: ein tiefer Paukenton zusätzlich zur Spieluhr.
- Im Glastank sieht man, wie der Inhalt zusammengequetscht wird und leuchtet. Gepresstes nimmt gleich viel Platz ein.
- Schwung: Ein Knäuel gibt so viel Schwung wie 100 Fusseln, damit Pressen nie ein Nachteil ist.
- Spätere Stufen (Superfussel, Megafussel, Glutkern, Fusselstern) folgen derselben Regel mit je 100 Stück der vorigen. Die Presse nimmt immer die höchste Stufe, für die der Tank reicht.
- "Mühlenschwung" ab Schicht 2: Voll ist der Schwung nach 60 % eines Tanks (`rechenmodell.schwung_tank_anteil`), nicht mehr nach einer festen Zahl. So bleibt er bei jeder Saugergröße gleich spürbar. "Schwerer Schwung" (Schicht 3) halbiert das.

## 7. Käufe

| Name | Zweig | Art | Preis | Stufen | Wirkung |
|---|---|---|---|---|---|
| Fusselharke | Werkzeuge | Neues Können | 2.100 € | 1 | Zieht den Fuß eines Fusselbergs weg, bis der ganze Hang als Lawine herunterkommt. |
| Rucksacksauger | Sauger | Neues Können | 3.200 € | 1 | Der Sauger wandert auf den Rücken: Saugkraft, Tank und Schusstempo vierfach. |
| Saugerklasse | Sauger | Mehr Kraft | 1.100 € | 6, +6 je Schicht | Alles am Sauger wächst: +12 % Saugkraft, Tank und Schusstempo je Stufe. |
| Druckkessel | Sauger | Mehr Kraft | 2.800 € | 4, +2 je Schicht | +12 % Schusstempo je Stufe. |
| Handpresse | Mühle und Fusion | Neues Können | 11.000 € | 1 | Taste halten: Je 100 Fusseln im Tank werden ein Knäuel. Es ist 2,5-mal so viel wert und trifft die Mühle mit Wucht. |
| Wollsocken | Bewegung | Neues Können | 24.000 € | 1 | Rutscht auf Fusselhängen bergab wie auf Skiern, dabei saugt ihr einfach weiter. |
| Goldene Fusseln | Glück und Funde | Neues Können | 25.000 € | 1 | Einer von 300 Fusseln ist aus Gold und 50-mal so viel wert. Man hört ihn klingeln. |
| Zweiter Fangtrichter | Mühle und Fusion | Neues Können | 39.000 € | 1 | Stellt einen zweiten Trichter auf, wo ihr wollt. Weniger laufen, mehr schießen. |
| Haarliane | Bewegung | Neues Können | 42.000 € | 1 | Greift abgeschnittene Haare und schwingt daran quer durch den Nabel. |
| Gegenstrom | Sauger | Andere Spielweise | 62.000 € | 1 | Saugen und Schießen gehen gleichzeitig. |
| Spürnase | Glück und Funde | Neues Können | 81.000 € | 1 | Verborgene Funde leuchten schwach durch den Fusselberg. |
| Zweite Stimme | Mühle und Fusion | Andere Spielweise | 89.000 € | 1 | Bei vollem Schwung spielt die Mühle zweistimmig, und der Schwung hält 3 Sekunden länger. |
| Sogschweif | Sauger | Andere Spielweise | 96.000 € | 1 | Beim Laufen zieht ihr einen Fusselschweif hinter euch her, der von selbst im Tank landet. |
| Hungriger Bauch | Der Riese | Andere Spielweise | 100.000 € | 1 | Magenknurren wirft dreimal so viele Fusseln ab und wird 10 Sekunden vorher angekündigt. |
| Lawinenspalter | Werkzeuge | Andere Spielweise | 110.000 € | 1 | Lawinen zerreißen Klumpen in passende Stücke. |

**Stufenknöpfe** (Motor, Tank, Klinge, Mahlwerk, Saugerklasse, Druckkessel): Mit jeder neuen Schicht steigt die Obergrenze um `stufen_je_schicht`. Darüber kostet jede Stufe zusätzlich das Vierfache (`ueberstufen`), verboten ist sie nie. Jede zehnte Stufe Saugerklasse und Klinge wirkt zusätzlich 1,4-fach und verändert das Werkzeug sichtbar (`meilensteine`). Preis ab der vierten bis sechsten Stufe: siehe `preis_faktor_spaet`.

`Preis = preis × preis_faktor ^ min(n, stufen - 1) × preis_faktor_spaet ^ max(0, n - stufen + 1)`, n = schon gekaufte Stufen.

**Mürbe Schicht:** Sind alle Knöpfe, die es bis hierher gibt, schon angenäht, und 3 Minuten lang kam nichts Neues, wird die Schicht mürbe (`muerbe`): Risse laufen durch den Boden, es knirscht, und alles Geräumte zählt für den Durchbruch jede Minute doppelt so viel. Das Geld bleibt gleich. Gilt nur in der tiefsten Schicht.

**Sonderangebot:** Wurde 3 Minuten lang kein neuer Knopf angenäht, fallen die Preise aller offenen Knöpfe alle 30 Sekunden auf die Hälfte (`angebot`). Am Lagerfeuer hängt dann ein Schild "Heute billiger!". So kann niemand feststecken.

`wirkung` ist die echte Wirkung im Spiel. `modell` ist nur der geschätzte Durchschnitt für die Rechnung und zeigt, wie viel ein Knopf ungefähr bringen soll.

### Was die neuen Knöpfe genau tun
| Knopf | Genau |
|---|---|
| Wollsocken | Umschalt halten auf Fusselhang: rutschen bis 14 m/s, lenken mit der Maus, saugen geht dabei. Auf flachem Boden schlittert man aus. |
| Goldene Fusseln | Jede 300. Flocke ist golden, 50-facher Wert, klingelt leise in 12 m Umkreis. |
| Zweiter Fangtrichter | T stellt ihn an jeder Klappe oder Hautfalte auf. |
| Haarliane | An acht Stellen hängen abgeschnittene Haare. Anspringen, schwingen, loslassen. |
| Gegenstrom | Beide Maustasten zugleich. |
| Spürnase | Funde leuchten durch bis zu 6 m Fusseln. |
| Sogschweif | Im Laufen zieht man Flocken in 3 m Umkreis hinter sich her, sie wandern nach und nach in den Tank. |
| Hungriger Bauch | Magenknurren alle 4 bis 6 min, 3-fache Menge, 10 s vorher zittert die Zielanzeige. |
| Lawinenspalter | Bergballen zerfallen sofort in Flocken statt in Ballen. |

## 8. Zeitplan (gerechnet, normaler Spieler, allein)
| Minute | Neu |
|---|---|
| 0:20 | Fusselharke und direkt danach Rucksacksauger: vierfache Kraft gleich zu Beginn |
| 3:40 | Handpresse |
| 6:00 | Wollsocken |
| 7:30 | Goldene Fusseln |
| 10:00 | Zweiter Fangtrichter |
| 12 bis 25 | Alle 2 Minuten ein weiterer Knopf, dazwischen 13 Stufen |
| 28:00 | Der Große Knoten |

Eine Runde aus Saugen und Schießen dauert 20 bis 40 s. Bleibt sie dauerhaft über 60 s oder unter 10 s, stimmt etwas nicht.

## 9. Ereignisse und Funde
- **Magenknurren** wie in Schicht 1, hier rutschen dabei zwei Hänge von selbst.
- **Der Finger:** einmal in der Mitte der Schicht (ab 45 % Fortschritt). Es wird dunkel, ein riesiger Finger kommt 6 s sichtbar näher und kratzt quer durchs Tal. Wer im Weg steht, wird sanft zur Seite geschoben. Danach liegt eine Furche mit 3.000 losen Fusseln offen.
- **Funde (5):** Sockenfaden, Hemdknopf, Pflasterrest, Lego-ähnlicher Stein ohne Markennamen, Wattestäbchen. Etwa alle 110 s taucht einer auf, auch doppelte. Jeder bringt `18 s × funde_bonus × aktuelle Einnahmen je Sekunde × Zufall` (Block `funde`, hier also etwa 2 s Einnahmen mal Zufall) (40 % ×3, 35 % ×6, 20 % ×9,5, 5 % ×20), kein Fund ist leer. Sie stehen später im Fundbüro.
- 3 **Perlmuttknöpfe** beim ersten Durchbruch (Währung für Umbauten ab Schicht 5). Vorher ohne Erklärung in einem Glas an der Werkstatt.

## 10. Durchbruch: Der Große Knoten
1. In der Mitte des Tals liegt ab Beginn eine Kugel aus drei dicken Fäden, 9 m hoch.
2. Ab 55 % glühen die drei Fadenenden an drei Stellen des Tals. Jedes Ende einsaugen und rückwärts ziehen (je 4 s, allein nacheinander, zu mehreren gleichzeitig).
3. Der Knoten dreht sich, rollt los, wird immer schneller, schleudert Fusseln weg, knallt gegen die Wand, springt hoch und **bricht durch den Boden**.
4. Geldregen (15 % des in dieser Schicht Verdienten), alles rutscht nach unten nach, Blick auf goldbraune Felsen: **"Schicht 3: Der Krümelbruch"**.

## 11. Das Lager wächst
Neu: die **Fusselpresse** (eine Nussknackerzange), der **Trinkhalm-Aufzug** und ein blauer Fusselteppich vor der Hütte. Der Bau steht beim nächsten Besuch im Lager und klappt mit Werkgeräuschen auf, wenn man hinsieht.

## 12. Geräusche und Animation
| Moment | Animation | Geräusch |
|---|---|---|
| Rucksacksauger | Gurte ziehen sich fest, Kessel bläht sich, Schlauch über der Schulter; Kamera sinkt beim Anwerfen kurz ein | Alter Staubsauger plus Didgeridoo, viel tiefer als der Handsauger |
| Harke | Ausholen, Einhaken, Berg lehnt sich mit | Klettverschluss, sehr groß und langsam |
| Lawine | Riss von unten nach oben, dann rollt sie, Fusseln hüpfen voraus | Kissenschlacht, dann dumpfes Rauschen, das im ganzen Tal nachhallt |
| Presse | Zange quetscht, Tank leuchtet, Dampf | Quietschen, "Mmmpf-PLOPP" |
| Knäuel im Trichter | Trichter wackelt, Beule läuft den Halm hinauf | Pauke, dann "Fffump" den Halm hoch |
| Halmfahrt | Beine zuerst, Gesicht wird breit gezogen, Windlinien | Strohhalm am Glasboden |
| Rutschen | Knie gebeugt, Fusselgischt | Wolle auf Wolle, wird höher mit dem Tempo |
| Goldfussel | Funkelt, fliegt in einer Extraschleife | Klares Glöckchen |
| Melodie der Mühle | | Neue, ruhigere Melodie in derselben Tonart; ab "Zweite Stimme" zweistimmig |

## 13. Speichern
Zusätzlich: Zustand jedes Ballens und Bergballens (da, gelöst, weg), Zahl der losen Flocken, Trichterplätze, gepresster Tankinhalt, Funde, Perlmuttknöpfe, gezogene Fadenenden, Zeitpunkt des letzten Knopfs (Sonderangebot).

## 14. Sonderfälle
- Verschüttet: Nach 2 s unter Fusseln hebt es den Spieler an die Oberfläche.
- Trichter verschüttet: Er schwebt von selbst nach oben.
- Zwei ziehen am selben Berg: Ihre Lösekraft addiert sich.
- Presse mit weniger als 100 Fusseln: "Zu wenig zum Pressen", nichts geht verloren.
- Tank wird während des Pressens geschossen: Pressen bricht ab, Inhalt bleibt.
- Zurück in den Haardschungel: jederzeit möglich, Reste zahlen normal weiter.

## 15. Fertig, wenn
- [ ] Beim Saugen fliegen 15 bis 40 Teile je Sekunde sichtbar in den Tank.
- [ ] Der Rucksacksauger fühlt sich sofort viermal so stark an.
- [ ] Die erste Lawine entlockt ein "Wow", auch beim zehnten Mal rutscht sie anders.
- [ ] Gutschrift am Trichter und Kontostand stimmen im Test überein, gepresst und ungepresst.
- [ ] Ein automatischer Lauf braucht 18 bis 25 min und hat nie mehr als 4 min ohne Kauf.
- [ ] Speichern mitten in einer Lawine und Laden führt zu einem stabilen Hang.
- [ ] Zu viert flüssig, während zwei Lawinen laufen.
