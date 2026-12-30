# Die ersten 10 Minuten (Schicht 1: Haardschungel)

Bauvorlage für Phase 3. Alle Zahlen stehen in `daten/balancing.json` und gelten dort; hier stehen sie nur zur Erklärung.
Nachrechnen: `python3 tests/simulation_start.py daten/balancing.json`

**Was der Spieler nach 10 Minuten sagen soll:** "Eben habe ich noch einzeln aufgesammelt, jetzt rasiere ich ganze Bahnen und sauge Nester am Stück weg. Und da unten liegt ein ganzes TAL davon!"

## 1. Kurzfassung
- Ihr seid ein winziger Putztrupp auf dem Bauch von **Bruno**, dem Bräutigam. Er schläft im Bett. Heute ist seine Hochzeit, der Ehering steckt ganz unten im Bauchnabel.
- Haare fällen, Fusseln und Haare einsaugen, alles in hohem Bogen in die **Fusselmühle** schießen, Geld ausgeben, schneller werden.
- Der **Handsauger kommt nach etwa 45 Sekunden**. Danach vergehen nie mehr als etwa 40 Sekunden bis zum nächsten Kauf.
- Am Ende ploppt der **Haarpfropf** aus dem Nabel, und man blickt ins Fusseltal.

## 2. Ablauf (berechnet, normaler Spieler, allein)

| Zeit | Was passiert | Gefühl |
|---|---|---|
| 0:00 | Aufwachen im Haar, Bruno atmet, der Boden hebt und senkt sich. Vor den Füßen liegt ein Fussel, 6 m weiter dreht sich die Mühle. | Wo bin ich? Haha! |
| 0:25 | Die ersten Fusseln per Hand in die Mühle geworfen, 1 € je Stück. | Verstanden. |
| 0:43 | **Handsauger** (12 €). Neben der Mühle liegt absichtlich ein Haufen aus 40 Fusseln. | JA. |
| 0:55 bis 1:40 | Motor, Tank, Mahlwerk. Jeder Kauf ist sofort sicht- und hörbar. | Es geht schnell. |
| 1:55 | **Schwungrad**: Treffer drehen die Mühle schneller, sie zahlt mehr. | Ganzen Tank am Stück schießen! |
| 3:10 | **Magenknurren**: Der Bauch bebt, 60 Fusseln fallen aus den Haaren. | Der Riese lebt. |
| 3:35 | **Rasierer**: Im Laufen fallen die dünnen Haare in ganzen Bahnen. | Neue Art zu räumen. |
| 4:00 | **Roter Knopf** unter dem vierten dicken Haar, +10 % Geld. | Hier ist was versteckt! |
| 5:05 | **Haarkatapult**: auf ein gebogenes Haar springen und durch die Luft fliegen. | Neue Bewegung. |
| 6:00 | **Großes Maul**: Ganze Fusselnester (40 Fusseln) verschwinden mit einem Schluck. | Was groß war, ist jetzt klein. |
| 6:30 | **Schnarcher**: Windstoß, 80 Fusseln rieseln herunter. | Kleine Pause, Geschenk. |
| 7:25 | **Düsenwahl**: Trichter (breit) oder Rüssel (weit). | Erste echte Entscheidung. |
| 8:50 | **Haarpfropf ziehen**, alles rutscht, Blick ins Fusseltal. | Gänsehaut. |
| ab 9:00 | Kostprobe: 1.800 Fusseln am Hang, frei wegsaugen. | Weiterspielen wollen. |

| Spielertyp | Bis zum Durchbruch | Längste Kaufpause |
|---|---|---|
| Normal | 8,9 min | 38 s |
| Langsam, zum ersten Mal | 13,2 min | 56 s |
| Geübt | 7,1 min | 31 s |
| Nur Sauger / nur Mühle / nur Werkzeuge zuerst | 10,4 / 10,6 / 8,7 min | 52 bis 65 s |
| Zu viert | 7,4 min | 33 s |

Keine Reihenfolge ist ein Fehler, keine macht die anderen sinnlos. Die Zeiten sind berechnet, nicht gespielt.

## 3. Ort
- Spielerhöhe 1,7 m (Spielmaß). Nabelrand 40 m Durchmesser, rund und weich wie im gewählten Bild. Spielfläche: Hautring von 20 bis 45 m um die Mitte.
- Die Mitte ist mit dem **Haarpfropf** verschlossen, einem verfilzten Knäuel. Durch Ritzen sieht man es unten blau schimmern (Fernziel).
- Die Mühle steht am Rand, Werkbank daneben. Bei mehr als 14 m Abstand muss man näher heran; so entstehen kurze Laufwege.
- Dichte steigt nach außen: nahe der Mühle lose Fusseln und dünne Haare, weiter weg dicke Haare und Nester.
- Außen begrenzt dichtes Haar das Feld (kein unsichtbarer Zaun mitten auf der Haut).
- Hintergrund: Brunos Gesicht, Kissen, Fenster. Er atmet alle 5 s, der Boden bewegt sich dabei 0,3 m, sanft und ohne die Kamera zu kippen.

## 4. Sachen zum Wegräumen

| Ding | Anzahl | Menge | Wert | Verhalten |
|---|---|---|---|---|
| Loser Fussel (40 davon als Haufen neben der Mühle) | 250 | 1 | 1 € | Rollt, hüpft, hakt sich leicht an Haaren fest |
| Dünnes Haar | 90 | 4 | 7 € | 3 Schnitte, fällt, wirft 4 Fusseln ab |
| Dickes Haar | 30 | 12 | 30 € | 14 Schnitte, fällt langsam wie ein Baum, wirft 10 Fusseln ab |
| Fusselnest | 10 | 40 | 56 € | Erst mit "Großes Maul" am Stück; vorher mit der Hand oder Schere in Einzelteile zupfen |

**Haare werden wie Spaghetti eingesaugt:** Das Haar wird an einem Ende gepackt, flutscht der Länge nach durch die Luft in die Düse und peitscht am Schluss kurz. Das ist der Hingucker der ersten Minuten und braucht am meisten Feinschliff.

**Nichts muss gesucht werden.** Fortschritt = weggeräumte Menge. Bei 80 % ist die Schicht geschafft, die letzten Reste sind freiwillig.

## 5. Steuerung
| Taste | Wirkung |
|---|---|
| WASD, Maus, Leertaste | Laufen (zügige 6 m/s, kein eigenes Rennen nötig), schauen, springen |
| Linke Maustaste halten | Saugen (vor dem Kauf: aufheben und werfen) |
| Rechte Maustaste halten | Ausschießen |
| 1 / 2 | Sauger / Schere, später Rasierer |
| E | Benutzen, ziehen, kaufen |
| Tab | Upgrade-Tafel, überall erreichbar |

Kein Fallschaden, kein Tod, kein Zeitdruck. Wer in den Nabel oder über den Rand fällt, landet nach 1 s weich neben der Mühle und behält den Tank.

## 6. Regeln

**Sauger.** Kegel 28 Grad, 4 m weit, 7 Fusseln je Sekunde. Näheres zuerst. Teile beschleunigen auf die Düse zu, werden beim Eintritt klein und landen sichtbar im Glastank. Tank 30 Fusseln. Ist er voll, saugt er nicht mehr: "Pfft" und roter Ring um den Tank. Ein Haar passt immer noch hinein, wenn mindestens 1 Platz frei ist.

**Schießen.** 20 Fusseln je Sekunde im Bogen, bis 14 m. Trichterradius 2,5 m, dazu leichte Zielhilfe: Flugbahnen, die weniger als 1 m daneben gehen würden, werden hineingelenkt. Was danebengeht, bleibt liegen und kann neu eingesaugt werden.

**Mühlenschwung** (ab Schwungrad). Schwung geht von 0 bis 1. Jede getroffene Fussel-Menge gibt +0,012. Nach 2 s ohne Treffer sinkt er um 0,20 je Sekunde. Er endet also nie schlagartig.

`Gutschrift = Wert × preis × (1 + schwung × schwung_bonus_max)`

Die Zahl über der Mühle ist **immer genau** die Zahl, die aufs Konto geht. Runden erst bei der Anzeige.

**Kaufen.** `Preis = preis × preis_faktor ^ gekaufte Stufen`, gerundet auf ganze Euro. Wirkung sofort.

**Düsenwahl.** Entweder oder. Umtausch ist jederzeit an der Werkbank kostenlos möglich, man kann sich also nicht verkaufen.

**Koop.** Geld, Käufe und Fortschritt sind gemeinsam, Tank und Düsenwahl hat jeder selbst. Menge × (1 + 1,0 je Zusatzspieler), Preise × (1 + 0,9 je Zusatzspieler), der Schwung gilt für die Mühle, alle füttern ihn zusammen. Kommt jemand später dazu, gilt der neue Faktor erst ab der nächsten Schicht; Preise zählen ab dem nächsten Kauf. Der Gastgeber speichert.

## 7. Die 13 Käufe

| Name | Art | Preis | Stufen | Wirkung |
|---|---|---|---|---|
| Handsauger | Neues Können | 12 € | 1 | Saugt Fusseln und gefällte Haare ein und schießt sie wieder aus. |
| Stärkerer Motor | Mehr Kraft | 18 €, dann × 1,9 | 4 | +30 % Saugkraft je Stufe. |
| Größerer Tank | Mehr Kraft | 25 €, dann × 1,9 | 4 | +40 % Platz im Tank je Stufe. |
| Großes Maul | Neues Können | 300 € | 1 | Der Sauger schluckt jetzt ganze Fusselnester am Stück. |
| Trichterdüse | Andere Spielweise | 560 € | 1 | Viel breiterer Sog und +25 % Saugkraft, ideal für Teppiche aus Fusseln. |
| Rüsseldüse | Andere Spielweise | 560 € | 1 | Doppelte Reichweite und +25 % Saugkraft, holt Haare aus der Ferne wie Spaghetti. |
| Rasierer | Neues Können | 120 € | 1 | Mäht dünne Haare in ganzen Bahnen, solange du läufst. |
| Scharfe Klinge | Mehr Kraft | 90 €, dann × 1,9 | 3 | +50 % Schnittkraft je Stufe. |
| Feineres Mahlwerk | Mehr Kraft | 35 €, dann × 1,9 | 4 | +15 % Geld für alles je Stufe. |
| Schwungrad | Neues Können | 60 € | 1 | Jeder Treffer dreht die Mühle schneller. Volles Tempo zahlt +50 %. |
| Schwere Schwungscheibe | Mehr Kraft | 240 €, dann × 2,0 | 2 | Volles Tempo zahlt weitere +25 % je Stufe. |
| Flinke Sohlen | Mehr Kraft | 45 €, dann × 2,0 | 2 | +12 % Lauftempo je Stufe. |
| Haarkatapult | Neues Können | 210 € | 1 | Spring auf ein gebogenes Haar und lass dich durch die Luft schleudern. |

Die Tafel zeigt nur Käufe, deren Voraussetzung erfüllt ist, und einen Schritt weiter als "???".

## 8. Durchbruch
1. Bei 80 % fällt Licht auf den Haarpfropf, ein einzelnes dickes Wurzelhaar steht ab. Zielanzeige: "Zieht am Wurzelhaar!"
2. Taste halten oder mit dem Sauger packen: 6 s ziehen, bei mehreren Ziehern kürzer (mindestens 2,5 s). Der Boden spannt sich, das Bild zieht leicht auf, der Ton steigt an.
3. **PLOPP.** Der Pfropf schießt hoch in den Himmel, überall regnen Fusseln, ein warmer Lichtstrahl fällt in den Nabel.
4. Geldregen: 15 % des bisher Verdienten, mindestens 300 €.
5. Blick frei ins Fusseltal: blaue, weiche Berge, unten verschwindet alles im Dunkeln. Einblendung: **"Schicht 2: Das Fusseltal"**, darunter klein: "Bis zum Ring: noch 9 Schichten".
6. Kostprobe: der Hang mit 1.800 Fusseln, frei wegsaugbar. Danach Tafel "Hier geht es bald weiter" mit Spielzeit, Fusselzahl, Geld.

## 9. Anzeige
- Oben links: Geld, darunter **€ pro Minute** (Mittel der letzten 60 s).
- Oben Mitte: Schichtname und Fortschrittsbalken bis 80 %, Marke beim Haarpfropf.
- Unten rechts: Tank als Glas mit echtem Füllstand. Unter dem Fadenkreuz nur ein dünner Ring für den Tank.
- Links: nächstes Ziel in einem Satz ("Noch 34 € bis zum Rasierer").
- Wenn etwas bezahlbar wird: Die Werkbank klingelt einmal, ein Knopf in der Ecke wackelt. Kein Dauerblinken.
- Kamerawackeln und Atembewegung lassen sich abschalten.

## 10. Geräusche und Animation

**Klangidee fürs ganze Spiel: Der Riese ist das Instrument, die Mühle ist eine Spieluhr.** Jeder Treffer spielt den nächsten Ton einer kleinen Melodie. Je mehr Schwung, desto schneller läuft sie, bei vollem Schwung kommt eine zweite Stimme dazu. Beim Saugen passen die Plopps zur gleichen Tonleiter. So klingt gutes Spielen automatisch gut.

| Moment | Animation | Geräusch |
|---|---|---|
| Fussel aufheben und werfen | Hand greift vor, Fussel federt nach | Weiches "Fmp", Stoff |
| Schere | Beide Klingen schließen, kleiner Rückstoß, 0,35 s je Schnitt | Trockenes, großes "Schnipp", Metall klingt nach |
| Haar fällt | Knick, 0,3 s Zögern, dann Fall mit Nachfedern, Fusseln spritzen | Knarzen wie Holz, "Wuuusch", dumpfer Aufschlag |
| Sauger an / läuft / aus | Düse zittert, Schlauch pumpt, Zeiger am Tank steigt; Anlauf 0,25 s, Auslauf 0,5 s | Motor mit Summen wie eine Stimme, wird höher je voller |
| Fussel eingesaugt | Wird lang gezogen, dann klein, Tank hüpft | Kurzer Plopp, Ton aus der Tonleiter, höchstens 12 je Sekunde |
| Haar eingesaugt | Spaghetti: flutscht durch, Ende peitscht, Sauger ruckt | "Schlüüürf-pt!" |
| Tank voll | Deckel klappert, kleine Staubwolke | "Pfft", Motor würgt |
| Schießen | Rückstoß im Takt, Schlauch bläht sich, Fusseln ziehen Fäden | "Pop-pop-pop", schneller Lauf |
| Treffer in der Mühle | Räder drehen schneller, Trichter staucht sich, Münzen springen | Spieluhr-Ton, Münzklimpern |
| Rasierer | Kopf vibriert, Haare kippen nacheinander wie Dominosteine | Tiefes Brummen, "Rrrratsch" je Haar |
| Haarkatapult | Haar biegt sich, 0,4 s Spannung, Schleuder | Gummi dehnt sich, "Boing" |
| Kauf | Faden näht den Knopf auf der Tafel fest | Nadelstich, warmer Akkord |
| Magenknurren | Boden wellt sich vom Magen her, Haare schwingen | Sehr tiefes Grollen, von unten |
| Schnarcher | Alle Haare legen sich in eine Richtung | Einatmen, Pause, Windstoß |
| PLOPP | Pfropf fliegt, kurze Zeitlupe 0,4 s | Riesiger Korken, dann Stille, dann Musik |

Regeln für gute Animation: Ausholen, Wucht, Nachfedern. Nichts startet oder stoppt schlagartig, nichts bewegt sich gleichförmig. Jedes Werkzeug hat Ziehen, Ruhehaltung, Benutzen, Leerlauf und Wegstecken.

## 11. Speichern
Automatisch alle 30 s, bei jedem Kauf und beim Beenden. Inhalt: Versionsnummer, Spielzeit, Geld, verdientes Geld, gekaufte Stufen, Düsenwahl je Spieler, weggeräumte Menge, Zustand jedes Haars und Nests, Knopf gefunden, ausgelöste Ereignisse, Durchbruch ja/nein. Lose Fusseln werden nur als Anzahl gespeichert und neu verteilt.

## 12. Sonderfälle
- Kein Geld und nichts mehr da: kann nicht passieren, weil Bruno alle 60 s 15 Fusseln aus dem Haar rieseln lässt, solange weniger als 20 lose Fusseln daliegen und noch Haare stehen.
- Nur noch dicke Haare, aber kein Rasierer: Die Schere schafft sie auch, nur langsamer.
- Tank voll beim Durchbruch: Inhalt bleibt.
- Haar fällt auf einen Spieler: Er wird weich zur Seite geschubst.
- Zwei saugen am selben Teil: Es geht an den näheren; Haare reißen nicht.
- Teile in Hautfalten oder außerhalb: nach 5 s zurück auf die Fläche.

## 13. Fertig, wenn
- [ ] Der Ablauf aus Abschnitt 2 lässt sich ohne Erklärung durchspielen, der Sauger ist in unter 75 s da.
- [ ] Saugen fühlt sich schon mit Stufe 0 gut an: Teile fliegen sichtbar, Ton und Tank reagieren.
- [ ] Alle 13 Käufe wirken spürbar, beide Düsen sind verschieden.
- [ ] Mühlenanzeige und Gutschrift sind in einem Test gleich.
- [ ] Speichern und Laden mitten in der Schicht, auch mit gefällten Haaren.
- [ ] 2 bis 4 Spieler: gleicher Kontostand und gleicher Fortschritt bei allen.
- [ ] Flüssig mit 1.000 losen Teilen.
- [ ] Look passt zu den gewählten Bildern (siehe Stil-Thread).

**Noch nicht bauen:** Fusion, Milben, Kitzelrausch, Nieser. Aber einplanen: Käufe und Wirkungen kommen vollständig aus der Datei, neue Werte dürfen keinen Umbau brauchen.
