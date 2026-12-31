# Spielplan: Arbeitstitel "Nabelschau"

Stand 30.12.2026, Phase 2. Bestätigt von Marc: Plan 2 (15 Stunden, 10 Schichten, 3 Riesen, rund 200 Upgrades), Look der Blender-Bilder mit rundem Nabel, Nabellager, dichtes Haar.

| Datei | Inhalt |
|---|---|
| `daten/balancing.json` | Alle Zahlen. Gilt immer, wenn ein Text etwas anderes sagt |
| `docs/UPGRADES.md` | Alle 263 Upgrades mit Preis und Wirkung |
| `docs/ERSTE-10-MINUTEN.md`, `docs/SCHICHT-02…` bis `docs/SCHICHT-21…` | Bauvorlagen für alle 21 Schichten, das Ende und den Endlosmodus (steht in 21, nicht verraten) |
| `tests/simulation.py` | Rechnet das ganze Spiel durch |
| `tests/kalibrieren.py` | Stimmt Preise und Mengen neu ab, wenn sich etwas ändert |
| `docs/GLATTE-HAUT.md` | Bauvorlage für das Glattrasieren |
| `docs/IDEEN.md`, `docs/ENTSCHEIDUNGEN.md` | Ideen für später, Entscheidungen mit Grund |

## 1. Das Spiel in fünf Sätzen
Ihr seid ein winziger Putztrupp, 1 bis 4 Leute, auf dem Bauch eines wirklich riesigen schlafenden Menschen. Ihr räumt seinen tiefen Bauchnabel Schicht für Schicht leer, denn ganz unten steckt sein Ehering, und heute ist Hochzeit. Alles, was ihr einsaugt, schießt ihr in hohem Bogen in die Fusselmühle und verdient Geld. Damit wird aus der Nagelschere erst ein Sauger, dann ein Fahrzeug, ein laufender Roboter und am Ende ein schwarzes Loch im Beutel. Und dann stellt sich heraus: Euer Riese liegt selbst im Bauchnabel eines noch viel größeren.

**Das Gefühl:** Was gestern ein Berg war, ist heute ein Krümel.

## 2. Kernschleife
**Lösen → saugen → schießen → Geld → stärker werden → tiefer kommen.**

1. **Lösen:** Festes erst locker machen. In jeder Schicht geht das völlig anders (mähen, Lawine, sprengen, fluten, einfrieren ...).
2. **Saugen:** Alles fliegt sichtbar in den Glastank. Das ist das Herz des Spiels.
3. **Schießen:** In die Mühle oben oder in den Fangtrichter am Trinkhalm. Ohne Pause treffen dreht die Mühle schneller (Mühlenschwung) und spielt eine Melodie.
4. **Kaufen:** Im Nabellager oder überall mit Tab.
5. **Durchbruch:** Jede Schicht endet mit einem großen Moment, der den Boden öffnet.

### Eiserne Regeln (gelten für jede Schicht)
| Regel | Warum |
|---|---|
| Eine Runde aus Lösen, Saugen und Schießen dauert meist 15 bis 45 Sekunden, vom Anfang bis zum Ende des Spiels. Nur bevor das neue Werkzeug da ist, darf es zäher sein | Sonst schießt man irgendwann nie mehr oder nur noch |
| Es fliegen immer ungefähr gleich viele Teile (15 bis 40 je Sekunde), nur zählt jedes mehr | Bleibt satt, läuft flüssig |
| 55 % räumen reicht, nichts muss gesucht werden | Keine zähe Suche nach letzten Resten |
| Jede Schicht bringt eine neue Tätigkeit, nicht nur neue Farben | Lehre aus Leons Zimmer |
| Die angezeigte Zahl ist genau die gutgeschriebene | Störte Marc in Leons Zimmer |
| Niemand stirbt, nichts geht verloren, nichts wird sortiert | Entspannt bleiben |
| Selbst räumen bleibt immer stärker als die Helfer (Helfer etwa ein Viertel) | Das Saugen ist der Spaß |

## 3. Währungen
Jede kommt erst, wenn die vorige sitzt.

| Was | Ab | Wofür | Beim Nieser |
|---|---|---|---|
| **Geld (€)** | Start | Knöpfe und Stufen | weg |
| **Perlmuttknöpfe** | Schicht 5 (gesammelt ab 2) | Umbauten. 3 je neuer Schicht, 1 je Milbenauftrag | bleibt |
| **Hatschis** | erster Nieser | +10 % Geld je Stück für immer, dazu der Nieswurz | bleibt |
| **Milben** | Schicht 7 | Volk, das mitarbeitet und sich vermehrt | Hälfte bleibt |
| **Andenken** | nach jedem Riesen | Einer von drei mächtigen Dauerboni | bleibt |

Geld reicht von 1 € bis in die Sextilliarden (eine 1 mit 39 Nullen). Anzeige: bis 999.999 ausgeschrieben, danach drei Ziffern mit Mio., Mrd., Bio., Brd. und so weiter, in den Einstellungen auch als 1,23e15. Immer sichtbar: € pro Minute, getrennt nach "ihr" und "Helfer".

## 4. Die Riesen und ihre Schichten

| Nr. | Schicht | Beginnt bei | Dauer | Neu | Geld je Minute am Ende |
|---|---|---|---|---|---|
| 1 | Haardschungel | 0:00 | 10 min | Rasierer | 2.600 € (gemessen) |
| 2 | Fusseltal | 0:10 | 27 min | Rucksacksauger, Fusion | 67.366 € |
| 3 | Krümelbruch | 0:37 | 28 min | Hammer, Sprengbrause, Nieser | 1,42 Mio. € |
| 4 | Schlammsee | 1:13 | 33 min | Schaumkanone, Saugmobil, Kitzelrausch | 297 Mio. € |
| 5 | Kaugummihöhle | 1:45 | 34 min | Frost, Umbauten | 7,93 Mrd. € |
| 6 | Fundgrube | 2:29 | 36 min | Magnet, Röntgenbrille | 422 Mrd. € |
| 7 | Milbenstadt | 3:05 | 40 min | Milben | 3,2 Bio. € |
| 8 | Pupsschlote | 3:55 | 31 min | Gas, Laufsauger | 1,22 Brd. € |
| 9 | Salzkristalle | 4:26 | 42 min | Laser und Spiegel | 26 Brd. € |
| 10 | Nest des Urfussels | 5:21 | 42 min | Wirbelsturm, Finale | 1,61 Trio. € |
| 11 | Haarspraywald | 6:04 | 31 min | Haarspray-Fackel | 27,5 Trio. € |
| 12 | Glitzermoor | 6:35 | 24 min | Discokugel | 2,61 Trd. € |
| 13 | Piercingring | 7:05 | 32 min | Stimmgabel | 83,5 Trd. € |
| 14 | Boxengraben | 7:37 | 29 min | Basskanone, Taktmühle | 1,42 Quadrio. € |
| 15 | Milben-Festival | 8:13 | 37 min | Mottenlampe, Fanclub | 108 Quadrio. € |
| 16 | Höhle des Ohrwurms | 8:50 | 33 min | Gegenmelodie, Finale | 10,5 Quadrd. € |
| 17 | Brunos Schlafzimmer | 9:24 | 37 min | Schwarzes Loch | 286 Quadrd. € |
| 18 | Kleinstadt | 10:02 | 31 min | Riesenhand, Fusselstern | 15,2 Quintio. € |
| 19 | Wolkenwolle | 10:41 | 34 min | Blitze, Fliegen | 5,45 Quintrd. € |
| 20 | Sternstaub | 11:15 | 36 min | Schwerkraftlasso | 223 Quintrd. € |
| 21 | Der Ur-Knoten | 12:00 | 41 min | Goldene Nagelschere, Ende | 332 Sextio. € |

Große Nieser bei 1:06, 2:21, 3:46, 5:09, 6:04, 7:00, 8:07, 9:24, 10:34, 11:53. Wechsel zum nächsten Riesen beim fünften und achten. Ende bei 12:40. Zwischen den neuen Schichten liegen die schnellen Wiederholungen.

### Riese 1: Bruno, der Bräutigam (6,7 Stunden)
Rote Haare, Bart, schläft im Bett. Seine Hochzeit ist heute. Gemütlich und warm.

**1. Haardschungel.** Mähen, Haare fallen wie Bäume und werden wie Spaghetti eingesaugt. *Durchbruch:* Haarpfropf ziehen, PLOPP.

**2. Fusseltal.** Berge untergraben, Lawinen auslösen, Massen wegsaugen, Fusseln zu Knäueln pressen. *Durchbruch:* Der Große Knoten rollt durch den Boden.

**3. Krümelbruch.** Felsen aus Chips und Keks hämmern, sprengen, Zuckeradern zünden. *Durchbruch:* Der riesige Chip-Deckel bricht. Danach der erste Große Nieser.

**4. Schlammsee.** Zäher Schlamm, in dem jeder andere Sauger verstopft. Mit Schaum verflüssigen, Rinnen graben, Tauchpumpe hineinwerfen: Der Spiegel sinkt sichtbar und legt ein Wrack aus einer Badeente frei. Fahren mit dem Kronkorken-Boot, später mit dem Saugmobil. Erster Helfer: Schrubbi. *Durchbruch:* Alle ziehen am Badewannenstöpsel, ein Strudel leert den Rest.

**5. Kaugummihöhle.** Rosa Fäden spannen sich durch die ganze Höhle. Weich sind sie Trampolin und Schleuder, gefroren zerspringen sie und reißen alles Verbundene mit. Die Kunst: erst springen, dann frieren. *Durchbruch:* Eine Riesenblase mit dem rückwärts laufenden Sauger aufpumpen, bis sie platzt.

**6. Fundgrube.** Dünen aus Münzen, Perlen und Spielzeug. Die Röntgenbrille zeigt, was sich lohnt, der Magnet zieht klirrende Schwärme. Große Dinge (Murmel, Spielzeugritter, Taschenuhr) bergen alle gemeinsam. Hier wird das Lager zum Museum. *Durchbruch:* Die Riesenmurmel in ihr Schloss rollen.

**7. Milbenstadt.** Ein kleines Volk lebt hier in Häusern aus Hautschuppen und Knöpfen. Sie wollen geputzte Straßen, geben Aufträge, handeln und ziehen ins Lager. Ab jetzt räumt ihr zu Hunderten. Hier wird nichts zerstört: Man räumt, was die Milben als Müll markieren. *Durchbruch:* Straßenfest, die Königin übergibt den Schlüssel zum Keller.

**8. Pupsschlote.** Schwarze Kruste, aus Schloten zischt grünes Gas. Einfangen, treiben lassen, anzünden, Kettenexplosion. Auf den Böen kann man surfen. *Durchbruch:* Alle fünf Schlote gleichzeitig zünden. Bruno lächelt im Schlaf.

**9. Salzkristalle.** Eine stille Kathedrale aus Salz. Laser und Spiegel: Jeder Kristall teilt den Strahl weiter auf, aus einem werden hundert. Jeder zerspringende Kristall ist ein Ton. *Durchbruch:* Alle Lichter auf einen Punkt, ein Regenbogen schneidet den Boden auf.

**10. Das Nest des Urfussels.** Dunkel, nur eure Lampen. In der Mitte atmet der uralte Urfussel und hält den Ring fest. Endkampf ohne Lebensbalken: Man saugt ihm Schicht für Schicht das Fell weg.
- *Phase 1:* Er wirft Fussel-Junge, die zurücklaufen wollen. Wegsaugen, bevor sie ankommen.
- *Phase 2:* Er rollt sich ein. Mit jedem Werkzeug aus einer früheren Schicht eine Kruste knacken.
- *Phase 3:* Der Wirbelsturm im Glas zieht an ihm, alle halten den Ring und ziehen dagegen.
- *Ende:* Er ist ohne Fell winzig, friert und bekommt ein Mützchen. Er zieht ins Lager.

**Finale (rund 7 Minuten, zum Mitspielen).** Auf dem Ring geht es durch alle zehn Schichten hinauf, jede winkt und legt ein Instrument auf eure Mühlenmelodie. Oben rollt ihr den Ring den Bauch hinunter und fädelt ihn auf den Finger, der euch das ganze Spiel gejagt hat: Pling. Bruno wacht auf, wird rechtzeitig fertig, ihr seht die Hochzeit als riesige Schatten und saugt Reis. Der Sänger der Band ist Rocko. Bruno umarmt ihn, muss vor Glück niesen, und der fünfte Große Nieser schießt euer ganzes Lager in den nächsten Nabel.

### Riese 2: Rocko, der Rockstar (4,3 Stunden)
Schläft nach dem Konzert auf dem Sofa hinter der Bühne. Alles glitzert, und **der Boden bebt im Takt.** Neu für alle Schichten: Treffer und Schritte im Takt sind stärker.

**11. Haarspraywald.** Steinharte Stachelhaare. Im richtigen Moment treffen, und die ganze Reihe zerspringt wie Glas.
**12. Glitzermoor.** Schlamm voller Glitzer. Discokugel aufhängen, Strahlen tanzen lassen.
**13. Der Piercingring.** Ein haushoher, rostiger Ring. Mit Magnetschuhen kopfüber darauf laufen, mit der Stimmgabel zum Schwingen bringen, am Ende läutet er wie eine Glocke.
**14. Boxengraben.** Alles hüpft auf jeden Schlag. Die Basskanone fegt den Graben leer, und jede entstaubte Box spielt danach mit und schiebt den Kram zum Trichter. Am Ende dreht man den Regler auf elf.
**15. Milben-Festival.** Tausende Fanmilben feiern, ihr surft auf der La Ola. Diebische Motten folgen eurer Lampe und tragen ihre Beute dorthin, wo ihr das Licht ausmacht.
**16. Höhle des Ohrwurms.** Ein riesiger, freundlicher, furchtbar nerviger Wurm singt immer dieselbe Melodie. Jede Phase bekommt er ein Instrument dazu. Mit einer Spieluhr spielt ihr sie ihm rückwärts vor, dann kriecht er rückwärts und schrubbt die Wände. *Ende:* Er verknotet sich, die Luft geht ihm aus, und rückwärts ist es Muttis altes Schlaflied. Er zieht ins Lager und singt dort leise.

**Finale (rund 7 Minuten, zum Mitspielen).** Rocko ruft nachts seine Mutti an und fährt zu ihr. Sie entdeckt euch im Nabel und verrät nichts. Am Küchentisch spielt er das Schlaflied, ihr seid die Band. Dann war Pfeffer im Kartoffelsalat: Der achte Nieser wirbelt euch aus dem Fenster, hoch über die Stadt: Der Horizont ist Haut. Die Wälder sind Haare. **Rockos Stadt und Brunos Haus liegen im Bauchnabel eines noch viel größeren Riesen.**

### Riese 3: Der Riese aller Riesen (3,9 Stunden)
Jetzt verschwinden die Orte, die ihr kennt. Alle Bewohner sind vorher ausgezogen und winken aus Heißluftballons.

**17. Brunos Schlafzimmer.** Der erste Schauplatz, jetzt als Fussel im Nabel: Schränke, Betten und ganze Wände falten sich in einen Teebeutel mit einem kleinen schwarzen Loch. Er ist auf Hochzeitsreise.
**18. Kleinstadt.** Häuser sind Krümel, Straßen saugt ihr ein wie Spaghetti, so wie früher die Haare. Mit Juckpulver ruft ihr die Riesenhand, die euch einst gejagt hat. Niemand verliert sein Zuhause: Die Stadt zieht um, auf den Südhang am Nabelrand.
**19. Wolkenwolle.** Wolken aufwickeln, Blitze im Tank tragen, endlich frei fliegen.
**20. Sternstaub.** Planeten aus dem Material der alten Schichten als Murmeln. Schwerkraftlasso, Umlaufbahnen, Zusammenstöße. Zum Schluss stößt einer gegen den Nachthimmel, und der ist aus Stoff.
**21. Der Ur-Knoten.** Der Knoten, an dem alles hängt. Die goldene Nagelschere vom Anfang schneidet ihn auf, und das ganze Bild wird an einem einzigen Faden wie ein Spaghetti eingesaugt.

**Der Schluss (rund 8 Minuten, zum Mitspielen):** Weiß. Dann öffnet ihr die Augen, durch ein Visier. **Der größte Riese seid ihr selbst**, in der Mittagspause. An eurem Hemd fehlt ein Knopf, darunter leuchtet winzig die Stadt, die ihr gerettet habt. Dann kitzelt es in der Nase, und zum ersten Mal **haltet ihr den Nieser an**. Ihr näht den roten Knopf aus Minute 4 an, steht auf, und vor euch atmet der nächste, noch größere Bauch. Ein grauer Fussel rollt euch vor die Füße, wie in der ersten Sekunde.
**Endlosmodus:** Jeder neue Nabel mischt fünf Schichten aus allen 21, mit zwei Sonderregeln je Runde, immer passend zu eurer Stärke. Rund eine Stunde je Runde, ohne Ende.

## 5. Werkzeuge
17 große Werkzeuge. Bei jedem, das hier zwei Richtungen hat, wählt jeder Spieler selbst eine, Umtausch kostenlos. Im Team entstehen so Rollen. Alle Modelle entstehen in Blender im Stil des Saugers aus den Stilbildern: Creme, Petrol, Messing, Koralle, kantige Grundform mit weichen Kanten, sichtbare Schrauben und Schläuche, jedes aus einem erkennbaren Alltagsding.

| Schicht | Werkzeug | Woraus | Zwei Richtungen | Animation | Geräusch |
|---|---|---|---|---|---|
| 1 | Nagelschere, Rasierer | Nagelschere, Einwegrasierer mit Motor | | Schnappen mit Rückstoß; Kopf vibriert, Haare kippen wie Dominosteine | Großes "Schnipp"; Brummen und "Rrrratsch" |
| 1 bis 21 | Sauger | Wächst siebenmal, siehe unten | Trichter / Rüssel | Düse zittert, Schlauch pumpt, Tank füllt sich sichtbar | Motor wie eine summende Stimme, höher je voller |
| 2 | Fusselharke | Haarkamm am Stiel | | Einhaken, zurücklehnen, nachgeben | Riesiger Klettverschluss |
| 3 | Presslufthammer, Sprengbrause | Zahnstocher in einem Feuerzeuggehäuse, Brausetütchen | Breit / Spitz | Vibriert durch den ganzen Körper, Visier klappert | Knuspern wird zum Rattern; Knistern, Rums |
| 4 | Schaumkanone | Rasierschaumdose | Dicker Schaum / Flut | Kolben pumpt, Schaum quillt und wächst nach | "Pffffrrt", Blubbern, Quietscheentchen |
| 5 | Frostsprüher | Eisspraydose | Nebel / Lanze | Hände bekommen Reif, Eisblumen wachsen über die Fläche | Zischen, dann knisterndes Einfrieren, Glasbruch |
| 6 | Magnet, Röntgenbrille | Kühlschrankmagnet, Pappbrille | Greifstrahl / Magnetsturm | Metallteile richten sich erst auf, dann fliegen sie | Tiefes Summen, Besteckschublade |
| 7 | Milbenpfeife | Trillerpfeife aus einer Reiskornhülse | | Backen aufblasen, Milben drehen alle gleichzeitig den Kopf | Pfiff in drei Tonhöhen, Trappeln, Antwort im Chor |
| 8 | Gasballon, Zünder | Luftballon, Streichholzrad | Rums / Knallfrösche | Ballon beult, zerrt an der Schnur; Druckwelle biegt die Luft | Quietschender Ballon, "Wuuusch", tiefer Pups-Donner |
| 9 | Laserpointer, Taschenspiegel | Schlüsselanhänger, Schminkspiegel | Prisma / Brennglas | Strahl wandert mit Trägheit, Staub glitzert darin | Singendes Glas, jeder Kristall ein Ton |
| 10 | Wirbelsturm im Glas | Marmeladenglas | Zwillinge / Riesenrüssel | Deckel klappert, Glas zerrt, Wirbel tanzt und verbeugt sich | Heulen, das sich zur Melodie sortiert |
| 13 | Stimmgabel | Kuchengabel | Tief / Hoch | Zinken verschwimmen, Boden zeigt Klangmuster | Reiner Ton, alles klirrt mit |
| 14 | Basskanone | Ohrstöpsel auf Rädern | | Membran holt Luft, Druckwelle als Ring | Bass, den man im Bauch spürt |
| 15 | Mottenlampe | Taschenlampe mit Schirm | | Schein flackert, Motten taumeln in Spiralen | Summen, samtiges Flattern |
| 16 | Gegenmelodie | Spieluhr | Solo / Duett | Kurbel dreht rückwärts, der Ohrwurm parkt rückwärts ein | Verstimmte Spieluhr |
| 17 | Schwarzes Loch im Beutel | Teebeutel | | Beutel atmet, Dinge biegen und falten sich hinein | Rückwärts gespieltes Ploppen, dann ein kleiner Rülpser |
| 18 | Riesenhand | Salzstreuer mit Juckpulver | Schnipsen / Kratzen | Es kribbelt, ein Schatten kommt, die Hand kratzt genau dort | Das alte Pfeifen, Handschuhstoff, Fensterläden |
| 20 | Schwerkraftlasso | Haargummi | Umlaufbahn / Schleuder | Schlinge dehnt sich, Planet folgt verzögert | Gummi, dann ein tiefes Orgeln |

Dazu kleinere Geräte (Fusselangel, Angelhaken, Deo-Rakete, Kitzelfeder und andere) in `UPGRADES.md`.

**Animationsregeln:** Jedes Werkzeug hat Ziehen, Ruhehaltung, Benutzen, Leerlauf und Wegstecken. Immer ausholen, Wucht, nachfedern. Schweres braucht Zeit zum Anlaufen. Nichts bewegt sich gleichförmig, nichts stoppt schlagartig. Abgenommen wird ein Werkzeug erst, wenn es auch ohne Ton gut aussieht und auch ohne Bild gut klingt.

### Der Sauger wächst mit
| Ab | Form | Schluckt am Stück |
|---|---|---|
| 0:01 | Handsauger | Fusseln, Haare |
| 0:06 | mit Großem Maul | Fusselnester |
| 0:10 | Rucksacksauger | |
| 0:45 | mit Hamsterbacken | Felsen |
| 1:40 | Saugmobil, 4 Plätze | |
| 2:55 | mit Walfischmaul | Spielzeugautos |
| 4:25 | Laufsauger, ein Roboter so groß wie ein Haus | |
| 5:10 | mit Schlund | Kristalltürme |
| 10:10 | Beutel ohne Boden | |
| 11:00 | Schwarzes Loch im Beutel | Möbel |
| 14:20 | Allesschlucker | den Himmel |

Zu Fuß saugen bleibt immer möglich. Fahrzeuge sind stark, Handarbeit ist genauer.

### Umbauten (ab Schicht 5, für Perlmuttknöpfe)
Zwei Werkzeuge werden an der Umbaubank zu einem neuen. Man trägt zwei Werkzeuge und einen Umbau.

| Umbau | Aus | Ab | Kosten | Wirkung |
|---|---|---|---|---|
| Eislawine | Schaumkanone + Frostsprüher | 5 | 3 | Schaum gefriert im Rutschen und nimmt alles mit, was im Weg liegt. |
| Splitterschlag | Presslufthammer + Frostsprüher | 6 | 4 | Ein Schlag lässt eine ganze gefrorene Wand zerspringen. |
| Milben-Mineure | Milbenpfeife + Sprengbrause | 7 | 5 | Milben tragen Sprengbrause in jede Ritze und rennen kreischend weg. |
| Blubberbombe | Schaumkanone + Gasballon | 8 | 5 | Gasgefüllte Seifenblasen schweben davon und platzen reihenweise. |
| Lichtsense | Rasierer + Laserpointer | 9 | 6 | Ein breiter Lichtstreifen mäht alles auf einer Höhe ab. |
| Schatztornado | Magnet + Wirbelsturm im Glas | 10 | 6 | Der Wirbel sortiert von selbst: Funde nach innen, Fusseln in die Mühle. |
| Haarhurrikan | Haarspray-Fackel + Wirbelsturm im Glas | 11 | 7 | Brennende Stachelhaare fliegen im Kreis. |
| Discolaser | Discokugel + Laserpointer | 12 | 7 | Hunderte bewegliche Strahlen, die der Musik folgen. |
| Klangprisma | Stimmgabel + Taschenspiegel | 13 | 8 | Töne wandern über Spiegel und treffen mehrmals. |
| Donnerwolke | Basskanone + Gasballon | 14 | 8 | Der Bass zündet das Gas genau im Takt. |
| Mottenschwarm | Mottenlampe + Milbenpfeife | 15 | 9 | Milben reiten auf Motten und sammeln in der Luft. |
| Zuckerwattenmaschine | Wirbelsturm im Glas + Schwarzes Loch im Beutel | 17 | 10 | Wickelt alles zu einer einzigen Riesenwatte auf. |
| Fingerfarben | Riesenhand + Schaumkanone | 18 | 10 | Der Riesenfinger malt Schaumspuren, alles darunter löst sich. |
| Urknall | Schwerkraftlasso + Zünder | 20 | 12 | Zwei Planeten, ein Funke. Danach ist erst mal Stille. |

## 6. Fusion
100 Fusseln → **Knäuel** → 100 Knäuel → **Superfussel** → **Megafussel** → **Glutkern** → **Fusselstern**. Jede Stufe ist 2,5-mal so viel wert, schlägt härter ein und klingt tiefer. Stufen kommen in Schicht 2, 5, 8, 15 und 18. Anfangs presst man selbst, ab Schicht 5 geht es nebenbei. Der erste Fusselstern leuchtet die ganze Schicht aus und bekommt einen Platz über dem Lagerfeuer.

## 7. Helfer und Milben
- **Schrubbi und Schrubbine** (Schicht 4): zwei Blechdosen-Roboter mit eigenem Kopf. Jeder saugt mit rund 10 % eurer Saugkraft.
- **Milben** (Schicht 7): Volk vermehrt sich von selbst bis zur Zahl der Plätze (verdoppelt sich etwa jede Minute). Träger, Gräber, Händler. Ab Schicht 10 stürmen sie als Armee, bei Rocko als Fanclub, am Ende als Staat mit Raketen.
- `Leistung aller Helfer ab Schicht 7 = 0,33 × Tank^0,8 × Milben^0,1926 × milben_leistung^0,5 × (1 + helfer_anteil × helfer_tempo)`. Sie wachsen also mit euch, überholen euch aber nie. Rund 340 am Ende von Schicht 7, 50.000 in Schicht 10, Millionen bei Rocko, Milliarden am Schluss. Gerechneter Anteil am Geld: etwa 24 %.
- Gezeichnet werden höchstens 300 Milben auf einmal, der Rest als Gewusel.

## 8. Der Riese macht mit
| Ereignis | Ab | Was passiert | Häufigkeit |
|---|---|---|---|
| Magenknurren | 1 | Alles rutscht, Extrafusseln | 4 bis 6 min |
| Schnarcher | 1 | Windstoß, Haare legen sich, Fusseln rieseln | 5 bis 8 min |
| Der Finger | 2 | Schatten, dann Kratzen: Furche mit losem Zeug | einmal je Schicht |
| Bruno isst | 3 | Essen fällt herunter | selten |
| Schweißregen | 4 | Löst Festes, macht rutschig, Schirm ist ein Papierschirmchen | nach dem Rennen im Traum |
| Kitzelrausch | 4 | 20 s fliegt alles hoch und zahlt dreifach | selbst ausgelöst |
| T-Shirt-Nacht | 5 | Dunkel, Goldfusseln und Milben leuchten | 90 s, etwa alle 20 min |
| Der Takt | 11 | Boden bebt, Treffer und Schritte auf den Schlag sind etwas stärker | immer bei Rocko |
| Bassdrop, Zugabe | 11 | Alles springt im Takt | jede Minute angekündigt |
| Träume | 17 | Wetter wechselt | wählbar ab "Wettermacher" |

Jedes Ereignis ist ein Geschenk oder eine Gelegenheit, keine Strafe. Es kündigt sich 5 bis 10 s vorher an. Nie zwei gleichzeitig.

**Kitzelrausch:** Kitzeln mit der Feder, an leuchtenden Kicherpunkten oder durch gute Serien füllt die Anzeige. Voll: Knopf drücken, Lachen, 20 s Chaos. Dann etwa 4 min Pause.

### Glatte Haut (ab Schicht 4, Marcs Wunsch)
Oben auf dem Bauch bleiben nach dem Mähen Stümmel stehen. Mit dem **Rasierhobel** schäumt man die Haut ein und zieht spiegelglatte Bahnen. Der ganze Bauch bringt beim ersten Mal so viel wie 7 Minuten der besten Einnahmen und dauert gut 3 Minuten. Freiwillig, zählt nicht als Fortschritt, je Runde nur einmal. Was glatt war, bleibt auch nach dem Nieser glatt, nur auf 30 % der Fläche wächst neues Haar. Bauvorlage: `docs/GLATTE-HAUT.md`.

## 9. Großer Nieser und nächster Riese
**Nieser** (zehnmal im Spiel, alle 60 bis 110 Minuten): Pfefferkanone, TSCHIIII, neu eingestaubt. **"Angenäht ist angenäht. Nur die Stufen fallen ab."** Alles Können bleibt, Geld und Stufen beginnen neu, dafür gibt es Hatschis. Einmal erreichte Stufen kosten danach 2 %. Alte Schichten fliegen in Sekunden bis wenigen Minuten vorbei. Genaue Regeln: `SCHICHT-03-KRUEMELBRUCH.md`, Abschnitt 9.

Jeder Nieser ändert die nächste Runde:
- **Nieserknöpfe:** Mit jedem Nieser fliegen zwei neue Knöpfe aus der Nase und landen im Lager. Es sind Fähigkeiten, die es nur so gibt, zum Beispiel die Rotzrakete. Den ersten kann man sich nach knapp zwei Minuten leisten, den zweiten noch in den alten Schichten (`nach_nieser`).
- **Nieswurz:** 24 Knoten in drei Ästen. *Wurzel* macht den Wiederaufstieg schneller, *Blüte* macht stärker, *Samen* verändert die Runde.
- **Nachwirkung:** Ab dem Knoten "Nachwirkung" wählt ihr eine von drei gezogenen Regeln für die Runde:

| Nachwirkung | Regel |
|---|---|
| Goldstaub | Alle Haare sind vergoldet und dreimal so viel wert. |
| Zuckerguss | Alles klebt zusammen und kommt in Riesenbrocken herunter. |
| Federleicht | Niedrige Schwerkraft, alles schwebt langsam. |
| Kribbeln | Die Kitzelanzeige füllt sich doppelt so schnell, aber der Finger kratzt öfter. |
| Echo | Jeder Schuss zählt zwei Sekunden später noch einmal halb. |
| Knopfregen | Diese Runde fallen doppelt so viele Knöpfe. |
| Kopfüber | Alte Schichten kommen in umgekehrter Reihenfolge. |
| Riesenbabys | Milben sind dreimal so groß und dreimal so stark, aber halb so viele. |
| Stille Nacht | Es bleibt dunkel, dafür leuchten alle Funde. |

**Nächster Riese:** Nach dem Ende eines Riesen wie ein Nieser, dazu zwei Entscheidungen:
- **Andenken:** eins von dreien, für immer.

| Riese | Andenken | Wirkung |
|---|---|---|
| Bruno | Ehering-Abdruck | Geld ×3 und jeder Treffer mit voller Ladung klingelt wie eine Hochzeitsglocke. |
| Bruno | Bartlocke | Alles Lose fliegt von selbst auf euch zu, auch ohne Sauger. |
| Bruno | Brautstrauß | Zwei Kitzelräusche mehr je Runde, und jeder dauert doppelt so lange. |
| Rocko | Goldenes Plektrum | Der Takt zieht mit um: Auch beim größten Riesen zählt jeder Schuss auf den Schlag doppelt. |
| Rocko | Ohrwurm im Glas | Er summt eure Lieblingsmelodie, der Schwung sinkt nie mehr. |
| Rocko | Tourplakat | Das Milbenvolk ist doppelt so groß und trägt Bandshirts. |
| Riese aller Riesen | Eigener Helm | Im Endlosmodus zahlt jede Runde das Anderthalbfache, und ihr sucht euch ihre Regeln selbst aus. |
| Riese aller Riesen | Erster Fussel | Der allererste Fussel wird zum Begleiter und wächst mit jeder Runde. |
| Riese aller Riesen | Nagelschere | Neue Reihe von vorn, aber mit allen Umbauten von Anfang an. |

- **Umzugsgeld:** Jede Runde bei Rocko beginnt mit einem Umschlag von Bruno (`umzugsgeld`), denn dort sind schon die kleinsten Teile größer als ein leerer Tank ohne Stufen. Er zählt nicht für Hatschis.

- **Meisterwerkzeug:** Euer Lieblingswerkzeug bekommt eine goldene Form, wirkt anderthalbfach und behält seine Stufen beim Nieser.

## 10. Der Skilltree: die Knopftafel
Kein üblicher Baum mit Kästchen und Linien, sondern **ein Stück Filz, auf das ihr Knöpfe näht**. Von oben gesehen ist es ein Bauchnabel: außen der Haardschungel, innen die tiefste Schicht, in der Mitte liegt der Ring. Sieben Fäden laufen wie Haare von außen zur Mitte, für jeden Zweig einer. Man sieht also auf einen Blick, wie nah man am Ziel ist.

| Zweig | Farbe | Knöpfe | Ort im Lager |
|---|---|---|---|
| Sauger | Petrol | 41 | Werkstatt |
| Werkzeuge | Koralle | 65 | Werkzeugwand, Umbaubank |
| Mühle und Fusion | Messing | 37 | Mühle, Presse |
| Bewegung | Himmelblau | 31 | Sprungturm aus Zahnstochern |
| Helfer und Milben | Lila | 33 | Milbenviertel |
| Der Riese | Rosa | 26 | Federwarte |
| Glück und Funde | Grün | 30 | Fundbüro |

- **Drei Filzstücke**, eins je Riese (145, 64, 54 Knöpfe). Sie hängen nebeneinander an einer Wäscheleine.
- **Zustände:** angenäht (glänzt, Kreuzstich), bezahlbar (Nadel steckt schon im Loch und wippt), bekannt (Kreideumriss mit Namen und Preis), verdeckt (liegt unter Fusseln, "???"). Beim Durchbruch in eine neue Schicht saugt man die Fusseln vom nächsten Ring der Tafel weg.
- **Kaufen:** halten, die Nadel näht in 0,4 s vier Stiche, der Faden zieht sich fest, der Filz gibt nach. Der Ton passt zur Melodie der Mühle.
- **Stufenknöpfe** sind größer und bekommen für jede Stufe einen Stich am Rand, jede zehnte Stufe wird golden. Käufe: 1, 10, alle.
- **Entweder-oder** sind zwei Hälften eines Knopfs.
- Jeder Knopf zeigt ein kleines bewegtes Bild und die echte Wirkung in Zahlen ("Saugkraft 120 → 156 je Sekunde"). Eine Seite listet alle Werte.
- Für den Bau: Lage jedes Knopfs in `tafel` (Brett, x, y, Knopfabstand mindestens 1,7), sichtbarer Faden in `faden_zu`, Voraussetzung in `braucht`. Grobe Skizze: `docs/tafel-aufbau.png` (nur die Lage, nicht das Aussehen). Die Tafel passt ohne Zoom nicht ganz auf den Schirm, deshalb Mausrad und Ziehen, Start immer beim nächsten bezahlbaren Knopf.
- **Im Lager** führt jeder Ort direkt zu seinem Zweig derselben Tafel. Tab öffnet sie überall.

**Verhältnis:** Von 263 Knöpfen bringen 174 etwas Neues und 75 verändern die Spielweise. Nur 14 erhöhen einfach Zahlen, die meisten davon mit vielen Stufen.

## 11. Das Nabellager
Das Zuhause am Nabelrand, gebaut aus Alltagsdingen. Hinuntergehen über die Rutsche, hoch durch den Trinkhalm. Es wächst mit jeder Schicht, ein Nieser zerstört es nie. Abends (T-Shirt-Nacht) brennen Lichter, die Bewohner sitzen am Feuer und reden über das, was ihr zuletzt getan habt.

| Schicht | Neuer Bau | Schmuck |
|---|---|---|
| 1 | Lagerfeuer, Streichholzhütte, Fusselmühle | Knöpfe als Hocker, Werkzeugwand |
| 2 | Fusselpresse und Trinkhalm-Aufzug | Teppich und Kissen aus blauem Fussel |
| 3 | Backofen aus Keksstein, Pfefferkanone | Wege aus Krümelkies |
| 4 | Garage aus einer Shampooflasche, Schrubbis Hundehütte | Badeteich mit Seifenblasen |
| 5 | Umbaubank unter einem Kaugummidach | Rosa Lampions, Trampolin |
| 6 | Fundbüro in einer Bonbondose | Boden aus Münzen, Regal mit allen Funden |
| 7 | Milbenviertel: Zelte aus Pflastern, Schwarzes Brett, Basar | Milben ziehen ein, kochen, winken, feiern |
| 8 | Gasometer aus einem Luftballon | Straßenlaternen, abends warmes Licht |
| 9 | Sternwarte aus Salzkristall | Kristalle werfen Regenbögen über das Lager |
| 10 | Ringplatz: der Ehering als Springbrunnen | Hochzeitsgirlande, Brunos Dankesbrief |
| 11 | Friseursalon aus einer Haarspraydose | Rocko-Fahnen |
| 12 | Discozelt | Glitzerwege |
| 13 | Glockenturm mit einem Piercingring | Läutet bei jedem Meilenstein |
| 14 | Kleine Bühne, die Milbenband spielt eure Mühlenmelodie | Boxen als Bänke |
| 15 | Fanmeile und Mottenstall | Doppelt so viele Bewohner |
| 16 | Plattenladen | Der Ohrwurm wohnt im Einmachglas |
| 17 | Alles steht jetzt auf Brunos Nachttisch | Seine Lampe ist die Sonne |
| 18 | Bahnhof der Achterbahn | Häuser als Vorgärten |
| 19 | Wolkenanleger | Es schneit Watte |
| 20 | Startrampe | Planeten als Mobile über dem Feuer |
| 21 | Das Lager auf eurem eigenen Bauch | Alle Bewohner winken |

Hingehen lohnt sich, ist aber nie Pflicht: Am Feuer zu sitzen zeigt das nächste Ziel, das Fundbüro bewertet Funde live, die Milbenband spielt eure beste Mühlenmelodie.

## 12. Funde
- Rund 60 Funde im Album, 3 bis 6 je Schicht, dazu Großfunde für alle gemeinsam. Jeder neue: dauerhaft +2 % Geld und ein Platz im Fundbüro.
- Jeder Fund zahlt: 40 % ×3, 35 % ×6, 20 % ×9,5, 5 % ×20, bezogen auf anfangs 2 Sekunden Einnahmen. Mehr als ×20 gibt es nie, auch nicht mit Zuschlägen. In Schicht 7 sind das höchstens gut 4 Minuten Mühlengeld, im Schnitt 1,5. Knöpfe im Zweig "Glück und Funde" erhöhen das (Block `funde`). Etwa alle 110 Sekunden taucht einer auf. Nie leer, selten riesig. Große Treffer werden mit Fanfare geöffnet.
- Kein Echtgeld, keine Kisten zu kaufen.

## 13. Koop
- 1 bis 4 Spieler, Einstieg jederzeit. Geld, Tafel, Fortschritt gemeinsam. Tank, Richtungswahl, Umbau, Helmfarbe jeder selbst.
- Menge × Spielerzahl, Preise × (1 + 0,85 je weiterem Spieler). Gerechnet dauert das Spiel in jeder Besetzung etwa 15 Stunden, zu viert aber mit viermal so vielen fliegenden Teilen und vierfachem Geld.
- Zusammen lohnt sich: gemeinsamer Mühlenschwung, Großfunde, Durchbrüche, Fahrzeuge mit vier Plätzen. Allein ist jeder dieser Momente genauso schaffbar.
- Der Gastgeber speichert, Mitspieler behalten Helm und Erfolge.

## 14. Tempo (gerechnet, nicht gespielt)

| Spielertyp | Gesamt | Bruno + Rocko + letzter Riese | Erster Nieser |
|---|---|---|---|
| Normal, allein | **14,7 h** | 6,5 + 4,3 + 3,9 | 1:08 |
| Geübt | 11,7 h | 5,3 + 3,3 + 3,1 | 0:51 |
| Langsam | 19,1 h | 9,0 + 5,3 + 4,8 | 1:58 |
| Zu zweit / dritt / viert | 14,2 / 14,2 / 14,2 h | 6,3 + 4,1 + 3,8 | 1:03 bis 1:05 |
| Kauft immer zuerst nur einen Zweig | 13,9 bis 15,6 h | je nach Zweig | 1:15 bis 1:25 |

- Neuer Knopf im Schnitt alle 3,2 Minuten. Die längste Pause ohne neuen Knopf dauert 9,5 Minuten, auch rund um die Nieser. Langsame Spieler warten höchstens 11 Minuten. Dazu rund 1.900 Stufen (viele davon mit einem Klick zurückgekauft), etwa 16 der 24 Nieswurzknoten und 14 Umbauten. Die restlichen Nieswurzknoten sind für den Endlosmodus.
- **Kein Zweig ist eine Falle:** Wer einen Zweig immer zuerst kauft, braucht 14 bis 16 Stunden. Einen Zweig ganz wegzulassen lohnt sich nie.
- **Niesen lohnt sich:** Wer den ersten Nieser auslässt, braucht gut 3 Stunden länger. Öfter als vorgesehen geht nicht, denn sonst wäre das Spiel in 9 Stunden vorbei.
- **Neue Knöpfe erst bei der Ankunft:** Die Knöpfe einer Schicht (auch ihre neue Stufengrenze) gibt es erst, wenn jemand die Schicht zum ersten Mal betreten hat, nicht schon beim Durchbruch darüber. So bleibt das neue Werkzeug ein Moment der Ankunft.
- **Niemand steckt fest:** Nach 3 Minuten ohne neuen Knopf werden alle offenen Knöpfe alle 30 Sekunden halb so teuer (`angebot`). Sind schon alle angenäht, wird die Schicht nach 3 Minuten mürbe und bricht immer schneller durch (`muerbe`).
- Im echten Spiel gemessen, mit einem automatischen Spieler: Schicht 1 in 7:46 min (gerechnet 9,9), Schicht 2 in 21:35 min (gerechnet 27), Schicht 3 in 23:23 min (gerechnet 30). Zusammen 53 statt 68 min. Er schaut sich nie um und zögert nie, so schnell ist in der Rechnung ein geübter Spieler (51 min, ganzes Spiel 11,5 Stunden). Für einen Menschen beim ersten Mal bleibt es bei 15 Stunden, das ist aber noch mit niemandem gemessen.
- Nach den neuen Laufregeln und ohne Haarkatapult noch einmal gemessen: Schicht 1 in 7:18 bis 8:02 min, Schicht 2 in 22:15 bis 22:44 min, Schicht 3 in 23:36 min. Es hat sich also nichts verschoben.
- Schicht 4 schafft der automatische Spieler in 26:35 min (gerechnet 39, ein geübter Spieler 28). Schicht 5 lief bei ihm zuerst 48 min (Ziel um 32). Danach nötige Menge von 380 auf 240 Mio. und die Knöpfe um rund 40 % gesenkt, dazu der Magnet in Schicht 6. Das ganze Spiel bleibt gerechnet bei 15 Stunden. Zweite Messung: 32:36 min, längste Kaufpause 3:25, also im Ziel.
- Schicht 6 lief beim automatischen Spieler 58:33 min (Ziel um 32). Grund: Leeren dauert rund 9 s statt 4,5 s. Danach nötige Menge von 4,4 auf 2,3 Mrd. und alle Knöpfe außer dem Magnet auf die Hälfte gesenkt. Zweite Messung: 30:49 min bis 55 %, 34:50 min mit Durchbruch, längste Pause ohne neuen Knopf 3:13, also im Ziel. Weil Schicht 5 und 6 dasselbe zeigen, rechnet das Modell ab Schicht 7 jetzt mit dem langsameren eigenen Räumen (`modell_tempo` 0,4). Mengen, Preise und Helfer sind dort angepasst, die Dauer jeder Schicht bleibt.
- Schicht 7 brauchte beim automatischen Spieler mit den alten Zahlen 44:44 min, vier Knöpfe wirkten noch nicht. Das passt zur alten Rechnung (43,8), nicht zum langsameren Räumen. Mit den neuen Zahlen ist sie also vielleicht zu kurz. Zweite Messung mit den neuen Zahlen und allen Knöpfen: 31:32, 18:35 und über 32 min. Der schnelle Lauf hatte einen Fund mit 75 Bio. € auf einmal. Darum sind Glücksfunde jetzt gedeckelt, die Mengen bleiben. In 160 gerechneten Zufallsläufen bleibt der Mittelwert jeder Schicht gleich, die Streuung in Schicht 7 schrumpft von 31 bis 42 auf 36 bis 39 min. Dritte Messung mit gedeckelten Funden: 31:38, 34:43 und 33:32 min, alle im Ziel.
- **Falls es zu schnell geht:** Der beste Messwert ist die Zeit bis zum ersten Großen Nieser. Gerechnet sind 1:08 Stunden. Braucht ein Mensch weniger als eine Stunde, `python3 tests/strecken.py daten/balancing.json 1.4 4 neu.json`: Ab Schicht 4 wird alles länger, ein geübter Spieler landet bei 14,8 statt 11,5 Stunden, die Preise bleiben.

## 15. Stil und Ton
- **Bild:** Look der gewählten Blender-Bilder. Runde, weiche Haut, faserige Fusseln, dichtes rotes Haar, Creme, Petrol und Messing bei den Geräten, warmes Licht. Genaues steht beim Stil-Thread.
- **Eklig? Nein.** Lustig, warm, ein bisschen albern. Der Riese ist liebenswert, kein Körperhorror, nichts Schmieriges aus dem echten Leben.
- **Klang:** Der Riese ist das Instrument, die Mühle ist die Spieluhr. Jeder Treffer spielt den nächsten Ton, jede Schicht hat eine eigene Melodie in derselben Tonart, am Ende spielen alle zusammen. Geräusche entstehen aus Mund, Stoff, Küche und Bad statt aus Standard-Klangsammlungen.
- **Texte:** kurz, freundlich, trocken. Keine Erklärfenster, sondern ein Satz im richtigen Moment.

## 16. Was nicht dazugehört
- Kein Dorf- oder Fabrikbau. Das Lager wächst von selbst, die Milbenbahn braucht keine Planung.
- Keine Gegner, die töten, kein Hunger, keine Zeitlimits, kein Sortieren.
- Kein Geldverdienen bei geschlossenem Spiel, kein Echtgeld, keine täglichen Pflichten.
- Keine Marken, keine Inhalte aus "Shave the Giant", "Lost Bitcoin" oder anderen Spielen.
- Kein Mehrspieler über vier, keine Handy-Fassung.

## 17. Reihenfolge beim Bau
1. **Kern:** Schicht 1, Lager klein, Speichern (Phase 3).
2. Schicht 2 mit Trinkhalm, Lawinen, Fusion, Stufenknöpfen.
3. Schicht 3 mit Nieser, Nieswurz, Zurückkaufen. **Ab hier ist es ein vollständiges kleines Spiel von etwa 1,5 Stunden.**
4. Knopftafel in voller Schönheit, Klangsystem.
5. Schicht 4 und 5: Flüssigkeit, Fäden, Roboter, Kitzelrausch, Umbauten.
6. Schicht 6 und 7: Funde, Milben. 7. Schicht 8 bis 10 mit Finale. 8. Rocko. 9. Riese aller Riesen und Endlosmodus.

Nach jeder Schicht: `tests/simulation.py` und der automatische Spieler im echten Spiel. Weichen sie mehr als 20 % ab, `rechenmodell` anpassen und `tests/kalibrieren.py` laufen lassen.

**Größte Risiken:** Schlamm (echte Flüssigkeit ist teuer, deshalb sinkender Spiegel plus Teilchen), viele Milben, Teile im Netz zu viert abgleichen (nur Ergebnis, nicht jedes Teil), Riese 3 mit ganz neuen Größenordnungen (Welt wird verkleinert, nicht der Spieler vergrößert).
