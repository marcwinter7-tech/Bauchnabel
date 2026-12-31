# Schicht 7: Die Milbenstadt, mit dem dritten Großen Nieser

Bauvorlage. Alle Zahlen stehen in `daten/balancing.json` (Block `schichten`, Nr. 7, Upgrades mit `"schicht": 7`, Blöcke `milben`, `milbenstadt`, `beifussel` und `umbauten`) und gelten dort. Weicht dieser Text ab, gilt die Datei.
Gerechnete Dauer: **43 Minuten**, Beginn bei etwa **3:14 Stunden**, danach der dritte Große Nieser bei etwa **3:58 Stunden**.

**Was der Spieler sagen soll:** "Ich hab gepfiffen, und dreihundert kleine Leute haben sich gleichzeitig umgedreht!"

## 1. Kurzfassung
Unter dem Münzboden liegt eine ganze Stadt, begraben unter verkrustetem Staub. Ihre Bewohner sind freundliche Milben mit großen Augen und Hüten. Man putzt Häuser frei: Die Kruste fällt ab, im Fenster geht Licht an, eine Familie zieht ein. So wird aus einer dunklen Ruine eine leuchtende Stadt, und das Volk wächst von 30 auf über 300. Mit der **Milbenpfeife** dirigiert man es. Neu sind Zünfte, Aufträge, Reitmilben und eine Seilbahn. Am Ende führt man eine Polonaise durch alle Straßen, und die Königin übergibt den Schlüssel zum Keller.

## 2. Was sich anders anfühlt als bisher

| Schicht | Tätigkeit | Tempo | Man denkt |
|---|---|---|---|
| 5 | Aufbauen, dann mit einem Schlag auslösen | leise, leise, KLIRR | "Was hängt alles daran?" |
| 6 | Nachsehen, herausziehen, mitnehmen | neugierig, dann im Laufschritt | "Was ist da drin?" |
| **7** | **Freilegen und dirigieren** | **geschäftig, freundlich, es wimmelt** | **"Wem helfe ich als Nächstes?"** |

Drei Regeln, die das tragen:
1. **Hier wird nichts zerstört.** Bisher war am Ende alles leer. Hier ist am Ende alles da: Wo man war, stehen saubere, erleuchtete Häuser.
2. **Zum ersten Mal ist man nicht allein.** Bis hier halfen ein, zwei Roboter. Jetzt arbeiten Hunderte sichtbar mit, und sie antworten.
3. **Alle alten Werkzeuge sind gleich gut.** Kein neues Lösewerkzeug, die Kruste gibt jedem nach. Man nimmt das liebste oder das, was sich ein Auftrag wünscht.

## 3. Ort
- Gleicher Nabel (Radius 19,4 m), Marktplatz bei -98 m. Die Stadt steigt in drei Ringen an der Wand hoch (-94, -90, -86 m), verbunden durch Treppen, Leitern und Rampen.
- **Häuser** aus Hautschuppen, Knöpfen, Fingerhüten, Pflastern und Bonbonpapier, 2 bis 4 m hoch, also etwa so groß wie ein Gartenhaus. Man kann hineinschauen, aber nicht hineingehen.
- **Kruste:** grauer, harter Staub mit Fusselschichten. Am Anfang sieht man nur Höcker, hier eine Laterne, dort ein halbes Schild.
- **Marktplatz** in der Mitte, Radius 6 m, mit verstopftem Brunnen aus einem Kronkorken und dem Balkon der Königin.
- **Licht:** am Anfang so dunkel wie noch nie, nur ein paar Laternen brennen. Jedes Haus bringt ein warmes Fenster. Bei 55 % leuchtet die Stadt wie ein Weihnachtsmarkt. Das ist der Fortschrittsbalken, den man nie nachlesen muss.
- **Ankunft:** Man fällt mit dem Münzregen auf den Marktplatz. Hundert Milben klappen Schirme aus Knopfhälften auf. Stille. Eine tippt einem ans Knie und zeigt auf ein verschüttetes Haus, aus dem es klopft. Das ist die ganze Erklärung.
- Vorschau: Aus dem Gully am Marktplatz kommt ab und zu ein warmes, sehr verdächtiges "Pfft".

## 4. Sachen zum Wegräumen

| Ding | Anzahl | Besteht aus | Verhalten |
|---|---|---|---|
| Staubflusen | 3.200 | 1 Teil | Lose, auf Straßen und Treppen |
| Müllbündel | 400 | 12 Teile | Lose, von Milben mit Schleife vor die Tür gestellt. Platzt im Sog auf |
| Verschüttetes Haus | 109 | 110 Teile Kruste | Fest. Kruste mit irgendeinem Werkzeug lösen, das Haus bleibt stehen |

Ein Teil zählt hier 664.000 Fusseln. Nötig sind 7,3 Mrd. Fusseln (55 %), also etwa 60 befreite Häuser und rund 11.000 sichtbare Teile.

**Was Müll ist, sagen die Milben:** An allem, was weg darf, steckt ein rotes Fähnchen. Zielt man auf etwas ohne Fähnchen, schüttelt die nächste Milbe streng den Kopf, und der Sauger nimmt es einfach nicht. Man kann nichts falsch machen.

## 5. Häuser freilegen (die Tätigkeit dieser Schicht)
- Zeit wie immer `Fusseln × haerte / (loesekraft × 2,2)`: ein Haus anfangs 60 s, nach vier Minuten 38 s, mit den Gräbern 21 s, ab der dreißigsten Minute 14 s.
- **Vier Schübe, vier Bilder:** Erst schaut das Dach heraus, dann Fenster, dann die Tür, zuletzt der Vorgarten. Bei jedem Schub fällt eine Platte Kruste und zerbröselt.
- **Der schönste Moment der Schicht:** Beim letzten Schub schüttelt sich das Haus wie ein nasser Hund. Eine Sekunde nichts. Dann: *klick*, Licht an, die Tür geht auf, zwei bis vier Milben schauen heraus, winken, hängen ein Schild auf ("Bäckerei", "Zimmer frei", "Bitte nicht saugen"). Der Schornstein raucht.
- Jedes befreite Haus gibt **für immer** 4 % mehr Platz für Milben (`milben.platz_je_haus`, höchstens 60 Häuser), auch nach dem Nieser.
- Die Straße gehört dazu: Wo gesaugt ist, glänzt Pflaster aus Pailletten.

**Womit?** Jedes Werkzeug tut etwas Eigenes, alle gleich schnell: Der Hammer klopft Platten ab, Schaum weicht auf, Frost sprengt, der Magnet zieht rostige Nägel und die Kruste kommt mit. Milben kommentieren es mit Schildern von eins bis zehn.

## 6. Das Milbenvolk
**So sehen sie aus:** 60 cm groß, runder Fusselkörper in Creme, Rosa, Mint oder Hellblau, acht kurze Beine, zwei sehr große Augen, ein Hut. Sie reden eine Murmelsprache, mit dem Mund aufgenommen.

**So rechnet es** (Block `milben`):
- Start mit 30, das Volk verdoppelt sich etwa jede Minute bis zur Zahl der Plätze. Plätze: 100 durch die Milbenpfeife, je befreitem Haus 4 % mehr, je Stufe Milbenhäuser × 1,5. Am Ende der Schicht rund 340.
- Alle Helfer zusammen, auch die Schrubbis, ab dieser Schicht: `Fusseln je s = 0,33 × Tank^0,8 × Milben^0,1926 × milben_leistung^0,5 × (1 + helfer_anteil × helfer_tempo)`. Tank ist die volle Größe (`tank × groesse`). Vorher, in Schicht 4 bis 6, gilt weiter `helfer_anteil × helfer_tempo × Saugkraft`.
- Viele Milben sehen gewaltig aus, bleiben aber Helfer: Sie räumen etwa die Hälfte der Menge und bringen 25 bis 35 % des Geldes. Das Volk wächst mit euch, aber etwas langsamer. Wer Zünfte und Häuser kauft, holt es wieder heran.
- Später werden daraus Tausende (Schicht 8), Zehntausende (10), Millionen (14) und am Ende Milliarden. Gezeichnet werden nie mehr als 300, dazu Gewusel als Fläche.

**Milbenpfeife.** Ein Werkzeug (Mausrad), drei Pfiffe:

| Pfiff | Taste | Was passiert |
|---|---|---|
| Kurz | Links tippen | Alle drehen den Kopf, antworten im Chor und laufen dorthin, wohin man zeigt (bis 30 m). Dort lösen und tragen sie. Gilt 60 s |
| Lang | Links halten | "Mir nach!" Sie folgen in einer langen Schlange und tragen über dem Kopf, was sie finden |
| Triller | Rechts | Alle werfen die Hüte hoch. Nützt nichts. Muss trotzdem sein |

Ohne Pfiff suchen sie sich selbst Arbeit und sind genauso fleißig. Der Pfiff entscheidet nur, **wo** sie arbeiten, also welches Haus als nächstes leuchtet. Mehrere Spieler: Jeder dirigiert die Milben im Umkreis seines Zeigens, der letzte Pfiff gilt.

**Drei Zünfte.** Mit dem Kauf setzt ein Teil des Volkes neue Hüte auf und arbeitet sichtbar anders:

| Zunft | Hut | Was man sieht | Wirkung |
|---|---|---|---|
| Träger | Nussschale | Eimerketten vom Haufen zum Trichter, singend | Milben × 1,35 |
| Gräber | Erbsenhelm mit Lampe | Klopfen Kruste ab, kurz bevor man selbst ankommt | Kraft × 1,8, wirkt an dem Haus, an dem man gerade steht |
| Händler | Knopfzylinder | Stände am Markt, feilschen mit Händen und Füßen | Geld × 1,2 |

**Feilschen** (Händler): Beim Verkauf eines Fundes darf man klatschen, wenn der Zeiger im grünen Feld ist: 1,25-facher Preis, sonst 0,85-facher. Wer nicht mitmacht, bekommt den normalen.

**Milbenmühle.** Eine zweite, kleine Mühle aus einer Pillendose neben der großen. Sie mahlt nur für die Milben und hat einen eigenen Schwung, der nie ganz ausgeht. Milben × 1,3.
**Milbenkinder.** Vermehren sich doppelt so schnell. Handtellergroße Kugeln kullern im Weg herum, juchzen beim Überrollen und wollen noch einmal.
**Nachtschicht.** Milben × 1,25. In der T-Shirt-Nacht leuchten sie wie Glühwürmchen, und alles an ihnen läuft doppelt so schnell.
**Kitzelchor.** Dreißig Milben sitzen an der Wand und kitzeln Bruno im Kanon. Die Anzeige füllt sich um 0,25 je Sekunde von selbst.

## 7. Aufträge, Reitmilbe, Bahn
**Schwarzes Brett.** Hängt am Markt und im Lager, immer drei Zettel, höchstens alle 5 min ein neuer. Lohn: 1 Perlmuttknopf und die Einnahmen von 15 s. Jeder dauert 1 bis 3 min, keiner läuft ab, jeden darf man umhängen. Zwölf Arten:

| Zettel | Was zu tun ist |
|---|---|
| "Brunnen verstopft" | Mit C durchpusten, die Fontäne hebt einen hoch |
| "Oma Krümels Dach" | Ein Haus nur mit dem gewünschten Werkzeug freilegen |
| "Berta ist weg" | Eine Haustier-Assel fangen, die sich als Fussel tarnt |
| "Hochzeit!" | 40 Staubflusen in der Luft über dem Brautpaar platzen lassen, als Konfetti |
| "Die Schule braucht Licht" | Einen Goldfussel bringen |
| "Wettsaugen" | Gegen die Feuerwehr: mehr in 45 s |
| "Laternen anzünden" | Zwölf Laternen in einem Zug abreiten |
| "Wir ziehen um!" | Ein Klavier mit vierzig Milben ins Lager lotsen |
| "Fotograf" | Alle Spieler stehen still und winken. Das Foto hängt danach im Lager |
| "Pssst" | Ein Haus freilegen, während nebenan das Baby schläft: keine Schläge, nur Weiches |
| "Brücke gesucht" | Schleimrutsche oder Schaum über eine Lücke legen |
| "Konzert" | Acht Schüsse im Takt der Milbenband in den Trichter |

Aufträge nehmen nur Können, das jeder Spielstand hier sicher hat. Sonst wird ein anderer gezogen.

**Reitmilbe.** N pfeift sie herbei: ein flauschiger Riese von 2 m mit Sattel. 11 m/s, klettert Wände mit 7 m/s, frisst Loses im Umkreis von 2,5 m und spuckt es in den Tank. Saugen und Pfeifen gehen vom Sattel aus. Jeder Spieler hat eine eigene, darf ihr einen Namen und einen Hut geben. Absteigen mit H, sie wartet und schaut einem nach.

**Milbenbahn.** Baut sich von selbst: eine Seilbahn aus Garn vom Marktplatz bis ins Lager. Alle 6 s ein Korb voller Fusseln, Milben winken heraus. Mit E steigt man ein und fährt mit, der schönste Weg nach oben. Milben × 1,3.

**Laufrad-Motor.** Sieben Milben rennen im Laufrad hinten am Sauger. Größe des Saugers (Kraft, Tank, Tempo) `× (1 + 0,6 × Milben ÷ Plätze)`, bei vollem Haus also × 1,6. Saugt man, rennen sie schneller. Danach hecheln sie.

**Basar.** Drei doppelte Funde gegen einen Perlmuttknopf, dazu ein Angebot, das alle 10 min wechselt: ein Fund, der einem im Album noch fehlt, ein neuer Hut für Schrubbi, eine Farbe für die Hütte.

**Umbau Milben-Mineure** (Milbenpfeife und Sprengbrause, 5 Perlmuttknöpfe, man hat bis hier sicher acht). Fünf Milben tragen die Brause wie einen Baumstamm in die Ritze, zünden sie, rennen kreischend weg, 3 s später "FUMP". 7 m Umkreis, 1,4-fache Kraft, 5 s Laden. Häuser wackeln nur. Eine kommt immer rußig zurück und will noch einmal.

## 8. Käufe

| Name | Zweig | Art | Preis | Stufen | Wirkung |
|---|---|---|---|---|---|
| Milbenpfeife | Helfer und Milben | Neues Können | 420 Mrd. € | 1 | Ein Pfiff, und die Milben räumen, wohin ihr zeigt. |
| Milbenhäuser | Helfer und Milben | Mehr Kraft | 1,1 Bio. € | 2, +2 je Schicht | Platz für 50 % mehr Milben je Stufe. |
| Zunft der Träger | Helfer und Milben | Neues Können | 2,3 Bio. € | 1 | Träger bilden Ketten und bringen Haufen allein zum Trichter. |
| Aufträge | Helfer und Milben | Neues Können | 2,4 Bio. € | 1 | Am Schwarzen Brett hängen Wünsche der Milben. Belohnung: Knöpfe für Umbauten. |
| Zunft der Gräber | Helfer und Milben | Neues Können | 2,8 Bio. € | 1 | Gräber lösen festes Zeug vor euch, damit ihr nur noch saugen müsst. |
| Reitmilbe | Bewegung | Neues Können | 3,2 Bio. € | 1 | Sattelt eine große Milbe. Sie klettert Wände hoch und frisst unterwegs Fusseln. |
| Milbenbahn | Helfer und Milben | Neues Können | 2,4 Bio. € | 1 | Eine Seilbahn voller Fusselkörbe fährt vom tiefsten Punkt bis ins Lager. |
| Zunft der Händler | Helfer und Milben | Neues Können | 3 Bio. € | 1 | Händler verkaufen besser und feilschen um eure Funde. |
| Laufrad-Motor | Sauger | Andere Spielweise | 3,2 Bio. € | 1 | Milben rennen im Laufrad eures Saugers. Je voller das Volk, desto stärker, bis +60 %. |
| Milbenmühle | Mühle und Fusion | Neues Können | 4,9 Bio. € | 1 | Eine zweite Mühle, die nur für die Milben mahlt, mit eigenem Schwung. |
| Milbenkinder | Helfer und Milben | Andere Spielweise | 7 Bio. € | 1 | Milben vermehren sich doppelt so schnell. Die Kleinen kullern im Weg herum. |
| Basar | Glück und Funde | Neues Können | 7,4 Bio. € | 1 | Tauscht doppelte Funde gegen Knöpfe und Seltenes. |
| Kitzelchor | Der Riese | Neues Können | 6,6 Bio. € | 1 | Ein Milbenchor kitzelt nebenbei, die Anzeige füllt sich langsam von selbst. |
| Nachtschicht | Helfer und Milben | Andere Spielweise | 7,2 Bio. € | 1 | Unter dem T-Shirt wird es Nacht: Milben leuchten und arbeiten doppelt. |
| Milbenarche (nach dem 3. Nieser) | Helfer und Milben | Neues Können | 12 Mrd. € | 1 | Vor dem Nieser klettern die Milben in eine Nussschale und landen gemeinsam wieder. Unterwegs angeln sie Fusseln. |
| Flugpost (nach dem 3. Nieser) | Glück und Funde | Neues Können | 12 Bio. € | 1 | Der Nieser hat Funde über den Bauch verstreut. Leuchtraketen zeigen, wo sie gelandet sind. |

## 9. Zeitplan und Zielzeiten zum Nachmessen
Gerechnet ist ein Mensch beim ersten Mal. Der automatische Spieler war in Schicht 1 bis 3 rund ein Viertel schneller, das ist hier eingerechnet.

| Moment | Gerechnet | Automatischer Spieler soll |
|---|---|---|
| Milbenpfeife | 1:15 | unter 2 min |
| Zunft der Träger | 5:55 | 3 bis 7 min |
| Aufträge | 9:50 | 6 bis 10 min |
| Milbenbahn | 13:25 | 8 bis 13 min |
| Zunft der Gräber | 17:00 | 12 bis 19 min |
| Zunft der Händler | 20:20 | 14 bis 22 min |
| Reitmilbe | 23:35 | 14 bis 22 min |
| Laufrad-Motor | 26:10 | 15 bis 24 min |
| Milbenmühle | 29:10 | 17 bis 27 min |
| Milbenkinder | 31:55 | 20 bis 30 min |
| Basar | 34:50 | 22 bis 34 min |
| Kitzelchor | 37:40 | 25 bis 37 min |
| Nachtschicht | 40:35 | 28 bis 40 min |
| **Durchbruch** | **42:50** | **30 bis 38 min, längste Pause ohne Kauf unter 5 min** |

Dazu 15 Stufenkäufe. Außerdem messen und melden:

| Was | Soll |
|---|---|
| Eine Runde | 25 bis 30 s |
| Zeit für ein Haus | 60 s am Anfang, 38 s nach 4 min, 21 s nach 20 min, 14 s ab 30 min |
| Befreite Häuser je Minute | im Schnitt 1,5 (Mensch), 2 (automatisch) |
| Milben | 100 nach 3 min, rund 340 am Ende |
| Helfer | 50 bis 65 % der Menge, 30 bis 40 % des Geldes |
| Geld je Minute | etwa 720 Mrd. nach 4 min, 1,1 Bio. nach 20 min, 3,2 Bio. am Ende |
| Aufträge | 4 bis 8 je Durchgang |
| Bildrate mit 300 Milben und Festbeleuchtung | nicht unter dem Wert aus Schicht 2 |

Mehr als 20 % daneben: Tabelle an den Plan-Thread schicken, er ändert die Werte.

## 10. Ereignisse und Funde
Nie zwei zugleich, immer 5 bis 10 s vorher angekündigt.
- **Bruno seufzt** (neu, alle 7 min, 15 s): Ein warmer Wind fegt durch die Gassen. Alle Milben halten sich an Laternen fest und flattern waagerecht wie Fähnchen. Danach liegt frischer Staub in den Ecken.
- **Feierabendglocke** (neu, alle 10 min): 20 s lang Tanz auf dem Platz. Wer mittanzt (E), dem hüpfen drei Milben auf den Kopf und bleiben, bis man springt.
- **Der Finger** (einmal, bei 45 %): Die Sirene heult, alle verschwinden. Er kommt, mit der Büroklammer aus Schicht 6 am Nagel, tippt ganz vorsichtig auf ein Dach und streicht es glatt. Eine Pause. Dann jubelt die Stadt, und wo er war, steht ab jetzt ein kleines Denkmal.
- **Einzug:** Nach 10, 30 und 50 Häusern zieht eine Familie mit Koffern ins Lager. Man sieht sie dort wieder.
- T-Shirt-Nacht, Kitzelrausch (die Milben hüpfen mit und kreischen vor Freude), Spielzeug und Überraschungskugel gelten weiter.
- **Funde (6):** Milbenzeitung, Geige aus einer Erdnussschale, Briefmarke mit der Königin, Pokal im Kullern, Fernrohr aus einer Nudel, Liebesbrief ohne Namen.
- 3 Perlmuttknöpfe beim ersten Durchbruch.

## 11. Durchbruch: Straßenfest und Polonaise
1. Bei 55 % gehen alle Laternen auf einmal an. Girlanden fallen von den Dächern, die Milbenband stellt sich auf und spielt eure Mühlenmelodie.
2. Auf dem Balkon erscheint die **Königin**: rund, alt, Krone aus einem Zahnrad, Brille. Sie hebt einen Finger und zeigt auf euch.
3. **Polonaise:** Ein langer Pfiff, und die Ersten legen einem die Hände auf die Hüften. In acht Gassen warten Gruppen. Wer an ihnen vorbeitanzt, nimmt sie mit. Die Schlange wächst auf 300, die Musik mit jeder Gruppe um ein Instrument. Etwa 45 s. Mehrere Spieler führen mehrere Schlangen, die sich am Ende verbinden.
4. Am Balkon hält alles an. Vierzig Milben tragen den Schlüssel heran, 3 m lang. Die Königin sagt den einzigen verständlichen Satz der ganzen Stadt: **"Bitte lüften."**
5. Schlüssel in die Luke, E halten, alle zusammen drehen. Es knarzt. Alle Milben setzen gleichzeitig Wäscheklammern auf die Nase und reichen einem auch eine.
6. Die Luke fliegt auf. Eine warme, grüne Bö pustet dreihundert Hüte in die Luft. Man fällt. **"Schicht 8: Die Pupsschlote."** Die Zielanzeige wechselt auf "Bruno in der Nase kitzeln".

Wer nach 90 s noch nicht am Balkon ist, dem kommen die restlichen Gruppen entgegen.

## 12. Der dritte Große Nieser
Ablauf und Regeln wie in `SCHICHT-03-KRUEMELBRUCH.md`, Abschnitt 9. Neu ist:
- Er bringt etwa 24 Hatschis, zusammen rund 51. Damit wird der Nieswurzknoten **Offene Falten** möglich: Schon geräumte Schichten öffnen sich bei 40 statt 55 %.
- **Die Stadt bleibt stehen.** Nach dem Nieser liegt neuer Staub auf den Häusern, aber die Fenster leuchten. Befreite Häuser zählen weiter als Platz. Die Hälfte der Milben bleibt da, die anderen kommen nach und nach mit Koffern zurück.
- Zwei neue Nieserknöpfe:
  - **Milbenarche:** Vor dem Nieser klettern die Milben in eine Nussschale. Die fliegt durch den Rotzbogen, unterwegs angeln sie Fusseln, dann landet sie mit Fallschirm aus einem Taschentuch im Lager. Milben × 1,25.
  - **Flugpost:** Der Nieser verstreut Funde auf dem Bauch. Leuchtraketen in drei Farben zeigen 3 min lang, wo. Es sind dieselben Funde, die sonst in den ersten Minuten kämen, man holt sie nur woanders.

## 13. Das Lager wächst: das Milbenviertel
Zelte aus Pflastern, das Schwarze Brett, der Basar, die Bergstation der Bahn, eine Bühne für die Band. Die Milben kochen, winken, streiten um die Hängematte und feiern jeden Knopf, den man annäht. Schrubbi ist erst eifersüchtig, dann ist er ihr Bus.

## 14. Wer baut was
Nur diese Liste gilt. Dateinamen und Knoten wie in `MODELL-VORGABEN.md`. Handwerkzeuge über 40.000 Dreiecke brauchen eine einfache Fassung `<name>_fern`.

**Schon da oder früher bestellt, nicht neu bauen:** `sprengbrause`, `schrubbi`, `muenze`, `perlmuttknopf`, `rucksacksauger`, `muehle`, `fangtrichter`, Halm, Wandringe, `pfefferkanone`, `nieswurz`, `hatschi`, Fundregal und Auktionspult (Schicht 6). Schwarzes Brett, Zettel und Feilsch-Zeiger zeichnet der Spiel-Thread im Stil der Knopftafel.

### Look-Thread: alles, was Landschaft und Stadt ist
| Was | Datei oder Name | Vorgabe |
|---|---|---|
| Häuser | `milbenhaus.glb` | 6 Formen in Nah, Mittel, Fern, 2 bis 4 m, Ursprung am Boden, Tür nach +Z. Zusatzwert r = Licht im Fenster 0 bis 1, g = Staub 0 bis 1, a = Zufall (Farbe, Schornstein, Fahnen). Marker `Tuer`, `Schild`, `Rauch`. Nah unter 8.000 Dreiecke, Fern unter 400 |
| Kruste | `milbenkruste.glb` | Passend zu jeder Hausform vier Platten: `Dach`, `Fenster`, `Tuer`, `Garten`, in Nah und Fern. Zusatzwert r = Risse 0 bis 1 |
| Loses | `staubfluse.glb` | 5 Formen Flusen und 2 Bündel mit Schleife, in Nah, Mittel, Fern, 1 m, Fernbild unter 300 Dreiecke. Fähnchen als eigenes Netz `Faehnchen` |
| Boden und Straßen | Material `milben_boden` | Auf das Höhenfeld: Staub, darunter Pflaster aus Pailletten. Wert `sauber` 0 bis 1 aus einer Karte 40 × 40 m wie beim Schaum |
| Stadtteile | `milbenstadt_teile.glb` | Laterne (`Licht` 0 bis 1), Treppe, Leiter, Geländer, Girlande, Brunnen, Balkon der Königin, Denkmal, Marktstand, Bühne. Einzelne Netze, je unter 3.000 Dreiecke |
| Milben von weitem | Material `milbe` | Beine, Wippen und Kopfdrehen macht der Shader, gesteuert über Zusatzwerte je Milbe: Gang 0 bis 3 (stehen, laufen, tragen, jubeln), Tempo, Zufall, Farbe. Nachts leuchtend |
| Gewusel | Material `milben_gewusel` | Kleine Punkte auf dem Boden, die in eine Richtung strömen, für alles über 300 |
| Wände und Licht | `wand_bauen`, `Look.TIEFEN[7]` | Boden -98. Kühl und dunkel am Anfang, Wert `stadt` 0 bis 1 macht es warm |
| Lager | `milbenviertel.glb` | Drei Zelte aus Pflastern, Bühne, Kochstelle, Bergstation. Ursprung am Boden, Front +Z |

### Werkzeug-Thread: alles, was lebt, was man hält oder anfasst
| Datei | Maße und Knoten | Animationen |
|---|---|---|
| `milbe` | 0,6 m, Fusselkörper, acht Beine, große Augen mit Lidern. Hüte einzeln schaltbar: `Hut_nuss`, `Hut_erbse`, `Hut_zylinder`, `Hut_schirm`, `Hut_party`. `Klammer` für die Nase, `Koffer`. Marker `Traegt`. Bis 6.000 Dreiecke | `ruhe`, `laufen` Schleife 0,4 s, `tragen` Schleife, `klopfen` Schleife 0,5 s, `kopfdrehen` 0,3 s, `jubeln` 1,0 s, `winken`, `festhalten` Schleife (flattert), `tanzen` Schleife 0,96 s, `rennen` Schleife 0,25 s |
| `milbe_fern` | Dieselbe Figur, höchstens 500 Dreiecke, ein Netz, Hüte als 4 Fassungen. Beine in Eckpunktfarbe Rot (Phase), Kopf in Grün, damit der Shader des Look-Threads sie bewegen kann | keine |
| `milbenpfeife` | Trillerpfeife aus einer Reiskornhülse mit Schnur, HandR. Marker `Muendung`. `Erbse` innen dreht der Code | `ziehen` 0,5 s, `ruhe`, `kurz` 0,35 s (**Ton bei 0,12 s**), `lang` Schleife mit `start` 0,25 s und `stopp` 0,3 s, `triller` 0,9 s, `wegstecken` 0,3 s |
| `milben_mineure` | Umbau: Sprengbrause mit Tragegurten und fünf Griffen, Pfeife daran gebunden. In der Hand und als Weltteil | `ziehen`, `ruhe`, `losschicken` 0,5 s, `wegstecken` |
| `reitmilbe` | 2 m hoch, zottig, Sattel aus einem Fingerhut, Zügel aus Garn. Marker `Sitz`, `Maul`, `Hut` | `ruhe`, `laufen` Schleife 0,5 s, `klettern` Schleife, `fressen` 0,4 s, `kommen` 0,8 s, `kuscheln` 1,5 s, `springen` 0,5 s |
| `koenigin` | 1,6 m, rund, Krone aus einem Zahnrad, Brille, Umhang aus Spitze. Marker `Hand` | `ruhe`, `erscheinen` 1,5 s, `zeigen` 0,8 s, `sprechen` Schleife, `nicken` 0,6 s |
| `milbenbahn` | Korb aus einem Eierbecher (`Korb`, Marker `Sitz_1..2`, `Fuellung`), Mast aus einem Streichholz (`Mast`), Rolle (`Rolle`). Seil zeichnet der Code | `Korb`: `schaukeln` Schleife |
| `laufrad` | Anbau am Rucksacksauger, `Rad` dreht der Code, 7 Marker `Platz_1..7` | |
| `milbenmuehle` | 1,8 m, Pillendose mit Kurbel, zwei Marker für kurbelnde Milben | `mahlen` Schleife 0,8 s, `treffer` 0,3 s |
| `kellerschluessel`, `kellerluke` | Schlüssel 3,2 m, Bart in Form eines Nasenprofils. Luke 5 m, Gullydeckel aus einem Mantelknopf. Marker `Schloss`, `Griff_1..4` | Luke: `drehen` 2,0 s, `auffliegen` 0,6 s |
| `milbenkind` | 0,25 m, Kugel mit Augen, unter 400 Dreiecke | `kullern` macht der Code, `juchzen` 0,4 s |
| `assel` | 0,8 m, Haustier Berta, tarnt sich mit Fusseln | `ruhe`, `laufen` Schleife, `zusammenrollen` 0,5 s |
| `funde_7` | 6 Funde, je etwa 1,2 m: `Fund_zeitung`, `Fund_geige`, `Fund_briefmarke`, `Fund_pokal`, `Fund_fernrohr`, `Fund_liebesbrief` | |
| `milbenarche` | Walnussschale mit Mast und Taschentuch-Segel, 4 m. Marker `Platz_00..19`, `Fallschirm` als eigenes Netz | `schaukeln` Schleife, `aufklappen` 0,8 s |
| `klavier` | 2,5 m, aus Streichholzschachteln, für den Umzug | |

Reihenfolge: Milbe mit Fernfassung, Milbenpfeife, Reitmilbe, Königin, Schlüssel mit Luke, Milben-Mineure, Bahn, Laufrad, Milbenmühle, dann der Rest. **Die Milbe zuerst allein zeigen**: Sie kommt bis zum Ende des Spiels vor.

### Spiel-Thread: Regeln, Effekte, Klänge
- Regeln dieser Vorlage, Verhalten des Volkes, Aufträge, Schwarzes Brett.
- Effekte aus Teilchen: Krustenbrösel, Schornsteinrauch, Konfetti, Hüte in der Luft, grüne Bö.
- Klänge, Namen wie bisher in `assets/klaenge`:

| Datei | Klang |
|---|---|
| `pfiff_kurz_0..2`, `pfiff_lang` (Schleife), `pfiff_triller` | Drei Tonhöhen, in der Tonart der Mühle; mit rollender Erbse |
| `chor_antwort_0..4`, `chor_jubel_0..2` | Viele kleine Stimmen im Chor, "Hujuuu", mit dem Mund gemacht und hochgestimmt |
| `milbe_murmelt_0..11`, `milbe_nein`, `milbe_kichert_0..3` | Murmelsprache; strenges "Nt-nt" |
| `trappeln` (Schleife), `trappeln_viele` (Schleife) | Fingerspitzen auf Holz; Regen auf einem Zelt |
| `kruste_klopf_0..4`, `kruste_faellt_0..2` | Trockener Lehm, warm; Blumentopf auf Teppich |
| `haus_schuettelt`, `haus_licht`, `haus_tuer_0..2` | Nasser Hund; Lichtschalter; kleine Tür mit Glöckchen, **jede einen Ton höher als die vorige, nach acht wieder von vorn** |
| `eimerkette` (Schleife) | Arbeitslied ohne Worte |
| `feilschen_0..2`, `handschlag` | Zahlen in Murmelsprache; klatsch |
| `reitmilbe_kommt`, `reitmilbe_trab` (Schleife), `reitmilbe_frisst_0..2`, `reitmilbe_schnurrt` | Tapsen auf Watte; Schmatzen; tiefes Schnurren |
| `bahn_laeuft` (Schleife), `laufrad` (Schleife), `muehle_klein` (Schleife) | Nähmaschine; Hamsterrad; Pfeffermühle |
| `mineure_kreischen`, `mineure_fump` | Begeistertes Kreischen, das sich entfernt; dumpfes "Fump" mit Staub |
| `seufzer`, `flattern` (Schleife) | Bruno atmet aus; dreihundert Fähnchen |
| `glocke`, `sirene` | Fingerhut an Löffel; Milbe, die durch ein Rohr heult |
| `band_0..7` (Schleifen, gleich lang) | Acht Instrumente aus Alltagskram, einzeln zuschaltbar: Kamm, Glas, Gummi, Dose, Löffel, Flasche, Säge, Pauke |
| `koenigin_spricht`, `schluessel_dreht`, `luke_auf` | "Bitte lüften."; rostiges Knarzen; Korken und warmer Wind |

Musik: Die Schicht beginnt fast stumm mit einem einzelnen Kamm. Alle acht befreiten Häuser kommt ein Instrument von `band_*` dazu, beim Straßenfest spielen alle.

## 15. Technik
- `Schichtwelt`, `Thema`, `Masse` und `Brocken` weiterbenutzen. Ein Brocken ist hier die Kruste eines Hauses auf fester Stelle mit vier Schüben zu je einem Viertel. Das Haus selbst ist nur Bild und einfache Kollision.
- **Milben zeichnen:** ein `MultiMesh` mit `milbe_fern` für alle, bis zu 12 echte Figuren (`milbe`) im Umkreis von 6 m. Mehr als 300 nie.
- **Milben bewegen:** Jeder Rechner lässt seine eigenen laufen, sie müssen nicht an derselben Stelle stehen. Über das Netz gehen nur Zahl, Ziele der Pfiffe und welches Haus gerade bearbeitet wird. Geld und Menge rechnet der Gastgeber aus der Formel, nie aus einzelnen Figuren.
- **Wege:** Kein Wegesuchen je Milbe. Aus dem Höhenfeld ein Richtungsfeld zu jedem der höchstens fünf Ziele rechnen (81 × 81, alle 2 s, über mehrere Bilder verteilt), die Milben folgen ihm und weichen einander nicht genau aus.
- Hausklang und Bandinstrumente hängen nur an der Zahl befreiter Häuser, so klingt es bei allen gleich.
- Licht: Fenster und Laternen leuchten nur im Stoff. Höchstens acht echte Lampen, sie wandern zu den Spielern.
- Aufträge sind kleine Zustände beim Gastgeber (Art, Ort, Fortschritt), alle dürfen mitmachen.
- Eine neue Taste: N für die Reitmilbe (H gehört seit Schicht 6 zum Versteigern). In Einstellungen und Tastenliste eintragen.
- Bremsen nach Reihenfolge, wenn es ruckelt: Rauch, Zahl der gezeichneten Milben (300, 200, 120), echte Lampen.

## 16. Speichern
Zusätzlich: Milbenzahl, befreite Häuser (für immer) und Rest jeder Kruste, Karte der sauberen Straßen, drei Aufträge mit Fortschritt und Zeit bis zum nächsten, Reitmilbe je Spieler mit Name und Hut, Basarangebot mit Restzeit, Denkmal, eingezogene Familien, Fotos (nur die letzten drei, klein), Zeiten der Ereignisse.
Ältere Spielstände ohne diese Felder: 0 Häuser, 30 Milben, falls die Pfeife schon gekauft ist.

## 17. Sonderfälle
- Milbe im Sog: geht nicht. Sie hält sich am Düsenrand fest, wird langgezogen, schnalzt zurück und schimpft.
- Milbe unter Fuß, Fahrzeug oder Murmel: rollt sich zur Kugel und hüpft weg. Es kommt nie eine zu Schaden, bei keinem Ereignis.
- Zwei Spieler pfeifen gleichzeitig an verschiedene Orte: Jede Milbe nimmt das nähere Ziel.
- Ziel liegt in der Luft oder an der Decke: Sie bilden eine wackelige Räuberleiter, schauen einen an und zucken mit den Schultern.
- Kruste liegt auf einem Haus, in dessen Tür ein Spieler steht: Er wird sanft zur Seite geschoben.
- Auftrag wird unmöglich (alle Häuser frei): Zettel tauscht sich ohne Kosten aus.
- Jemand verlässt das Spiel mitten in der Polonaise: Seine Schlange schließt sich der nächsten an, sonst wartet sie auf dem Platz.
- Alle 109 Häuser frei vor dem Fest: geht nicht, das Fest beginnt bei 55 %. Wer danach zurückkommt, kann den Rest befreien, Platz gibt es für höchstens 60.
- Bahnkorb und Spieler verlassen das Lager: Der Korb hält an, solange jemand einsteigt.

## 18. Fertig, wenn
- [ ] Auf einen Pfiff drehen sich alle sichtbaren Milben innerhalb von 0,3 s um, und man muss grinsen.
- [ ] Ein Haus geht von Kruste bis Licht an, ohne dass man einen Text liest, und die Reihenfolge Schütteln, Stille, Licht, Tür stimmt.
- [ ] Bild von oben bei 0, 25 und 55 %: Man erkennt den Fortschritt allein an den Lichtern.
- [ ] 300 Milben und volle Beleuchtung halten die Bildrate aus Schicht 2.
- [ ] Geld der Helfer hängt nur an der Formel: Milben in eine Ecke gesperrt ergibt dasselbe (Test).
- [ ] Häuserplatz bleibt nach dem Nieser, die Milben sind genau halbiert (Test).
- [ ] Alle zwölf Aufträge einmal allein und einmal zu zweit erledigt, jeder bringt genau einen Perlmuttknopf.
- [ ] Zwei Fenster nebeneinander: dieselben Häuser, Aufträge und Milbenzahl.
- [ ] Der automatische Spieler liegt in den Zielzeiten aus Abschnitt 9, dritter Nieser bei ihm zwischen 2:55 und 3:35 Stunden.
- [ ] Nach dem Nieser: Stadt steht noch, Weg zurück bis Schicht 8 in 7 bis 12 min.
- [ ] Laden mitten in der Schicht stellt alles wieder her, ältere Spielstände laden ohne Verlust.
- [ ] Kein pinkes Teil, kein Klang fehlt, die Liste in Abschnitt 14 ist abgehakt.
