# Vorgaben für Modelle (vom Spiel-Thread, was der Code lädt)

Allgemein: 1 Einheit = 1 m, +Y oben. Datei `assets/modelle/<name>.glb`, Stoffnamen aus `Look.STOFFE`. Dreiecke: Werkzeug bis 40.000, Weltteil bis 25.000, was 80-mal vorkommt bis 3.000.
Einblenden je Kauf: Knoten `kauf_<upgrade-id>` oder `kauf_<id>_<stufe>`. Sie werden von selbst versteckt und springen beim Kauf hervor.

## Werkzeuge in der Hand (wie sauger.glb und haende.glb)
Ursprung = Kamera, -Z vorn, +X rechts, für 55 Grad Blickwinkel gebaut, mit Händen in denselben Handschuhen. Rechts unten im Bild, die Bildmitte bleibt frei.
Zittern, Laufwippen und Rückstoß macht der Code zusätzlich, die Animation darf sie also nicht enthalten.

| Datei | Marker und Knoten | Animationen |
|---|---|---|
| schere | `Muendung` an der Spitze | `ziehen` 0,5 s · `ruhe` Schleife · `benutzen` 0,4 s, **Klingen zu bei 0,14 s**, danach nachfedern · `wegstecken` 0,3 s |
| rasierer | `Muendung` vorn an der Klinge; Klinge 3 Stufen: `kauf_klinge_1..3` machen den Kopf breiter und schärfer | `ziehen` 0,5 · `ruhe` Schleife · `start` 0,2 · `benutzen` Schleife 0,5 (Messer laufen) · `stopp` 0,45 · `wegstecken` 0,3 |
| fusselharke | langer Stiel, Haken vorn, `Muendung` am Haken | `ziehen` 0,5 · `ruhe` · `start` 0,45 (ausholen, **Haken sitzt bei 0,30 s**) · `benutzen` Schleife 1,2 (gestemmt zerren, ruckt) · `stopp` 0,4 (reißt frei) · `wegstecken` 0,3 |
| rucksacksauger | Knoten und Animationen **genau wie sauger.glb** (Duese_*, Motor_*, Tank, Fuellung_00..23, Zeiger, Muendung, Auswurf), sichtbar viel größer, dicker Schlauch über die Schulter, Gurt im Bild | wie Sauger, `ziehen` 1,0 s: Gurte ziehen sich fest |
| meissel (Schicht 3) | Presslufthammer, `Muendung` an der Meißelspitze | wie Rasierer |

## Weltteile
| Datei | Maße und Ursprung | Knoten |
|---|---|---|
| haarpfropf | Verfilztes Knäuel, das den Nabel verschließt. Flach gewölbte Scheibe, **Radius 20,5, Höhe 11**, Mitte des Knäuels bei y = -3, Ursprung = Nabelmitte auf Hauthöhe. Der Rand soll unregelmäßig in die Haut greifen. Oberfläche dunkle verfilzte Haare mit eingeklemmten blauen Fusseln | keine Animation, er wird im Ganzen gezogen und fliegt als Ball weg |
| mitspieler | Figur wie im gelobten Bild: Helm mit Visier, Anzug, Sauger. **1,9 m hoch**, Ursprung zwischen den Füßen, schaut nach -Z | `ruhe` Schleife, `laufen` Schleife 0,7 s (Tempo 6 m/s), `saugen` Schleife, `springen` 0,5 s, `winken` 1,2 s. Knoten `Helm`: Farbe wird je Spieler gesetzt. Marker `Muendung` |
| knopf_rot | Knopf mit vier Löchern und Fadenrest, **Radius 0,6**, Dicke 0,16, Mitte im Ursprung, steht aufrecht (Fläche zeigt nach +Z) | - |
| fangtrichter | Öffnung **Radius 2,5**, Oberkante 3 m über dem Ursprung, auf Fusselkufen | Marker `Einwurf`, `Halmansatz`; Animation `treffer` 0,5 s |
| halm_stueck | Geringelter, durchsichtiger Trinkhalm, **4 m nach +Y, Radius 0,7**, stapelbar | - |
| halm_knick | Knickstück 90 Grad, von +Y nach +Z, gleiche Dicke, Ziehharmonika-Falten | Marker `Ende` |
| fusselballen | Verfilzter Riesenball, **Durchmesser 1 m**, Mitte im Ursprung, wird bis 5 m vergrößert, 80 Stück gleichzeitig | Netze `Ballen0..2`, dazu `Ballen0Fern..2Fern` bis 600 Dreiecke |
| grosser_knoten | Kugel aus drei dicken Fäden (rot, creme, petrol), **Durchmesser 9 m**, Mitte im Ursprung | Marker `Ende_1..3`, wo die Fäden herauskommen |
| finger | Brunos Fingerkuppe mit Nagel, Radius 6 m, 25 m lang, Spitze im Ursprung, kommt von oben (+Y ist die Hand) | - |
| kruemel_gross | Kantige Keksbrocken mit Schokolade, **1 m**, Mitte im Ursprung, bis 5 m vergrößert | `Brocken0..2`, `Brocken0Fern..2Fern` |
| funde_2 | Sockenfaden, Hemdknopf, Pflasterrest, bunter Noppenstein ohne Markenzeichen, Wattestäbchen, je etwa 1,2 m | Netze `Fund_sockenfaden`, `Fund_hemdknopf`, `Fund_pflaster`, `Fund_noppenstein`, `Fund_wattestaebchen` |
| perlmuttknopf | Schimmernder kleiner Knopf, Radius 0,35 | - |

Was fertig ist, darf einzeln kommen. Der Code zeigt es, sobald die Datei da ist.
