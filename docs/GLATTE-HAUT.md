# Glatte Haut: den Bauch ganz glatt rasieren

Bauvorlage, kurz. Marcs Wunsch vom 30.12.: Die kleinen Stümmel auf dem Bauch sollen später ganz wegkönnen, für extra Geld, bis die Haut einfach glatt ist.
Alle Zahlen stehen in `daten/balancing.json` (Block `glattrasur`, Knopf `rasierhobel`) und gelten dort.

**Was der Spieler sagen soll:** "Eine Bahn noch. Okay, noch eine."

## 1. Kurzfassung
- **Wann:** Knopf **Rasierhobel** in Schicht 4 (etwa 1:20 Stunden, nach dem ersten Nieser). Er braucht die Schaumkanone, denn mit ihr wird eingeschäumt. Preis 38 Mio. €, das liegt zwischen Schrubbi und Boot.
- **Wo:** Nur oben auf dem Bauch, auf der ganzen begehbaren Fläche rund ums Lager (rund 1.260 m²). Ganz freiwillig, zählt nie als Fortschritt.
- **Was es bringt:** Jedes glatte Stück Haut zahlt. Der ganze Bauch bringt beim ersten Mal so viel wie **7 Minuten** der besten Einnahmen, die ihr je hattet, und dauert allein gut **3 Minuten**.

## 2. So geht es
1. **Einschäumen:** Schaumkanone auf die Haut halten. Weißer, dicker Schaum legt sich als 7 m breite Bahn hin.
2. **Glattziehen:** Rasierhobel (Mausrad), linke Taste halten und laufen. Er zieht eine 3 m breite Bahn durch das Weiß, dahinter glänzt **spiegelglatte, saubere Haut**. Tempo höchstens 7 m/s, egal wie schnell die Schuhe sind, sonst ist es kein Genuss.
3. **Wegsaugen:** Vor der Klinge rollt sich der Schaum mit den Stoppeln zu **Schaumröllchen** (eines je 4 m²). Die saugt man ein und schießt sie in die Mühle, die ja gleich daneben steht. 80 Röllchen füllen einen Tank, egal wie groß der Tank ist.

- **Ohne Schaum** geht es auch, aber mit halbem Tempo und es kratzt. Bruno zuckt. Eine trockene Bahn zahlt nur **60 %** (`trocken_wert_mal`), weil die Röllchen klein und krümelig sind. Der ganze Bauch bringt trocken 300 s statt 420 s Einnahmen, der Abschluss bleibt gleich. Beim ersten trockenen Hobeln steht einmal klein über der Bahn: "Mit Schaum gibt es mehr."
- **Haare, die noch stehen**, nimmt der Hobel gleich mit, auch Baumhaare. Man muss also nicht vorher mähen.
- Zu zweit geht es am schönsten: Einer schäumt, einer zieht.

## 3. Geld
`Wert eines Röllchens = beste_einnahmen_je_s × sekunden_wert × (4 m² ÷ Gesamtfläche)`

- `beste_einnahmen_je_s` ist die höchste Einnahme, **die ihr je hattet** (auch in früheren Runden), im Mittel von 60 Sekunden, **ohne** Kitzelrausch und ohne die Glattrasur selbst. Nicht die gerade laufende: Die sinkt, während man rasiert, und ist direkt nach einem Nieser winzig. So muss niemand auf den besten Zeitpunkt warten.
- Der Wert steht fest, sobald das Röllchen entsteht. Schwung, Pressen, Kitzelrausch und Hatschis ändern ihn nicht mehr, sonst zählte alles doppelt. Die Zahl an der Mühle ist genau dieser Wert.
- Röllchen zählen nicht als Fusseln für Schicht 1 und füllen den Schwung nicht.
- **Ganz glatt** (ab 95 %, der Rest löst sich von selbst): einmal je Runde noch `sekunden_abschluss` = 2 Minuten Einnahmen obendrauf.

**Warum das nicht zu stark ist:** Man bekommt mehr Geld als unten, aber in der Zeit keinen Fortschritt. Und es geht je Runde nur einmal, die Haut ist dann ja glatt. Durchgerechnet habe ich vier Fälle: nie rasieren, gleich nach dem Nieser, erst später und erst ganz spät. Das ganze Spiel dauert immer 14,9 bis 15,0 Stunden, die Hatschis bleiben gleich. Wer es nie macht, verliert nichts. Wer es macht, kommt in Schicht 4 etwa eine bis zwei Minuten früher durch.

## 4. Der Moment "Ganz glatt"
Der letzte Schaum rutscht weg. Ein Lichtstreifen wandert einmal über den ganzen Bauch wie über eine polierte Kugel. "Ping." Bruno seufzt im Schlaf zufrieden, der Boden hebt sich sanft. Einblendung: **"Spiegelglatt!"** und die Summe. Dauer 4 s, die Steuerung bleibt.

Fortschritt zeigt eine kleine Zeile, nur solange man Hobel oder Schaum oben in der Hand hat: "Glatt: 64 %". Unter 10 % Rest glitzern die übrigen Stellen, damit man nichts suchen muss.

## 5. Nach dem Großen Nieser
- **Was einmal glatt war, bleibt glatt.** Die alten Stümmel kommen nie wieder.
- Für Schicht 1 wachsen neue Haare nur auf 30 % der Fläche nach (`nachwuchs`, dieselbe Zahl wie `alt_menge`), in 6 bis 8 zusammenhängenden Inseln. Dazwischen ist blanke Haut. Das reicht für den Durchbruch.
- Diese Inseln kann man wieder glatt ziehen: gut 1 Minute Arbeit für 2 Minuten Einnahmen. Die Fläche in der Formel bleibt die ganze, also gibt es 30 % des Geldes und 30 % des Abschlusses.
- War nur ein Teil glatt, gilt das je Stelle: Auf glatter Haut wächst nur auf 30 % etwas nach, überall sonst alles wie bisher.
- Wer den Hobel nie benutzt, merkt vom Ganzen nichts.
- Gilt nur für Bruno. Rockos Bauch ist von Anfang an glatt, dort hängt der Rasierhobel gerahmt im Lager (Vorlage 11).

## 6. Kauf

| Name | Zweig | Art | Preis | Wirkung |
|---|---|---|---|---|
| Rasierhobel | Werkzeuge | Neues Können | 38 Mio. € | Schäumt den Bauch ein und zieht spiegelglatte Bahnen, ganz ohne Stoppeln. Jedes glatte Stück Haut bringt extra Geld. |

Beim Kauf ein Satz: "Oben auf dem Bauch: einschäumen, dann glatt ziehen."

## 7. Wer baut was
**Schon da:** Schaumkanone, Haarmaske (`Look.fell_maske_setzen`), Mühle, Bruno, der Sauger.

**Look-Thread**
| Was | Vorgabe |
|---|---|
| Glatte Haut | Dritter Zustand der Bauchhaut neben Fell und gemäht: keine Stoppeln, keine dunklen Punkte, etwas heller, weich glänzend wie frisch eingecremt, nicht wie Plastik. Als zweiter Kanal der Haarmaske (Grün = glatt 0 bis 1). Der Übergang an der Bahnkante muss sauber sein, das ist der Genuss |
| Schaum auf Haut | Weiße Decke, 15 cm dick, weiche Ränder, einzelne Bläschen. Dritter Kanal (Blau = Schaum 0 bis 1) |
| Lichtstreifen | Wert `glanzlauf` 0 bis 1 für den Moment aus Abschnitt 4 |

**Werkzeug-Thread**
| Datei | Vorgabe |
|---|---|
| `rasierhobel` | Klassischer Nassrasierer aus Messing und Creme, für uns groß wie ein Schneeschieber: Kopf 3 m breit, langer Griff für beide Hände (HandR, HandL), Marker `Klinge_L`, `Klinge_R`. Animationen `ziehen` 0,4 s, `ruhe`, `ansetzen` 0,2 s, `schieben` Schleife 0,8 s, `abheben` 0,25 s, `wegstecken`. Dazu `rasierhobel_fern` |
| `schaumroellchen` | 3 Formen, etwa 0,5 m, eingerollter Schaum mit feinen roten Stoppeln, nah und fern (unter 150 Dreiecke) |
| Knopfbild | Rasierhobel für die Tafel, wie die anderen (`knoepfe` und `kreide`) |

**Spiel-Thread:** Regeln dieser Seite, dazu Klänge `hobel` (Schleife, langes weiches "Schhhhk", je glatter die Bahn, desto heller), `hobel_trocken` (Kratzen), `roellchen_0..2` (feuchtes "Fft"), `glatt_ping`, `bruno_seufzt`.

## 8. Technik
- Zustand je Feld von 0,5 m: Fell, gemäht, Schaum, glatt. Aus der vorhandenen Maske ableiten, Stümmel (`_mm_stoppel` und der kurze Flaum) auf glatten Feldern ausblenden.
- Gesamtfläche beim Weltaufbau einmal zählen: alles Begehbare, wo Haare oder Flaum wachsen können, ohne Lager und Mühle.
- Netz: Bahnen als Strecke mit Breite senden, der Gastgeber zählt die Felder und erzeugt die Röllchen, so zahlt kein Feld zweimal.
- Speichern: glatte Felder als Bits, Geld je Runde schon erhalten, bestes 60-Sekunden-Mittel überhaupt, Abschluss dieser Runde ja oder nein. Alte Spielstände: nichts ist glatt.

## 9. Sonderfälle
- Kitzelrausch läuft: Der Schaum bleibt liegen, Röllchen hüpfen, Wert unverändert.
- Alter Spielstand ohne gemerkte beste Einnahme: Es zählt die aktuelle, bis eine Minute gemessen ist.
- Röllchen bleiben liegen: nach 60 s rollen sie von selbst zur Mühle, damit nichts verloren geht.
- Sauger voll mit anderem: Röllchen kommen dazu, solange ein Platz frei ist, wie Haare.
- Nieser, während noch Röllchen liegen: werden vorher gutgeschrieben.

## 10. Fertig, wenn
- [ ] Eine Bahn sieht aus einem Meter Abstand glatt aus, kein einziger Punkt bleibt stehen.
- [ ] Der ganze Bauch dauert allein 3 bis 4 min, danach 60 bis 90 s je Runde (messen und melden).
- [ ] Summe aller Röllchen plus Abschluss = 420 s mal beste Einnahmen mit Schaum und 300 s ganz ohne, auf 2 % genau (Test).
- [ ] Zweimal über dieselbe Stelle zahlt nur einmal, auch zu zweit und nach dem Laden (Test).
- [ ] Nach dem Nieser ist Schicht 1 mit nur 30 % Haaren zu schaffen (Test).
- [ ] Ohne den Knopf ist alles wie bisher.
