# Hinweise zu den Modellen ab Schicht 6
Was nicht schon in der Bauvorlage steht. „fern“ = Fassung für Mitspieler.

## Schicht 6 Fundgrube
- Look.tiefe_setzen(6), wand_bauen(self,-56,-84,6), nabel_licht, wand_fundgrube(true). Brocken: fundgrube_boden, gestein_geruempel (INSTANCE_CUSTOM r Lücken, g aufgestellt, b Look.INHALT), metallstachel, kleinkram; roentgen_setzen, huepfen_setzen, magnet_setzen, wandstelle, haufen_kette.
- Lager: fundbuero (-2.2,43.9), fundregal (-7.7,42.9), muenzpflaster über Look.pflaster_legen.
- magnet, roentgenbrille (+fern): kauf_greifstrahl/kauf_magnetsturm erst ausblenden, eins zeigen; Marker Muendung, Schwarm 2,5 m davor. ziehen .6, ruhe 4, start .35, benutzen Schleife .8, werfen .45 (los .18), stopp .4, wegstecken .3. Brille aufsetzen .45 (ab .35 nur Knoten Aufgesetzt, x mit Seitenverhältnis/1.78 strecken), absetzen .3.
- riesenmurmel Radius 3.5, Stoff Riesenglas (lichter 0..1, stadt, stadt_sicht). muenzboden: ENTWEDER Heil ODER Riegel_00..11+Schlosskranz; drehen rastet 1.0/1.9/2.7, dann aufgehen; Loch Radius 3.2, Murmelmitte 1.4 m über Boden.
- angelhaken (Taste Y): eigene HandL, die des anderen Werkzeugs ausblenden; Leine, Oese; schuss los .10, Haken weg .15; gefangen klickt .07.
- grossfund_uhr/kreisel/ritter: Seil_1..4, Kollision unsichtbar.
- deo_rakete: Kind von Brust bei (0,.92,.345), Blick −Z; Duese_1/2; zuenden .2, schub Schleife, leer hustet .08/.30.
- splitterschlag: Hammer-Animationen + aufladen 1.2, schlag .5 (Treffer .16), Marker Muendung.
- walfischmaul: Kind von Duese im rucksacksauger, Duese_* und Grosses_maul ausblenden; auf .15, schlucken .45 (zu .06, Beule .16–.30), ruhe.
- muenzpraege praegen .3 (Treffer .10, Stück weg .26, Auswurf); federspeicher spannen 1 s über seek, loslassen .6; bauchtrommel schlag .2 (Treffer .11), Stand_1..4.
- aufziehmaus laufen, umkippen (Aufprall .24), gefangen; auktionspult zuschlag .4 (.16), Auslage; funde_6 sechs Fund_*, Matroschka_1..3, Oberteil, Oberteil_1..3, aufspringen (Plopp .10), Rest ausblenden.
- schrubbi kauf_schrubbis_spuernase mit Kind Kiste (nur beim Tragen), schnueffeln Schleife .8.

## Schicht 7 Milbenstadt
- milbe (nah), milbe_mittel, milbe_fern: Hut_nuss/erbse/zylinder/schirm/party/gasmaske, Klammer, Koffer ausblenden (fern: Fern_gasmaske); Schopf aus, wenn Hut außer Schirm. Fell #f4dcae #f79d97 #8edcb6 #8fc6ec. Marker Traegt, Kopf. Schleifen ruhe 4.8, laufen .4, rennen .25, tragen .5, klopfen .5, tanzen .96, festhalten .6; einmal kopfdrehen .3, jubeln 1.0, winken 1.2. 0,6 m, vorn +Z.
- milbenpfeife: Erbse, Schnur, HandR, Muendung; kurz (Ton .12), start, lang, stopp, triller (.14/.33/.52).
- kellerschluessel Ursprung Bartspitze, Traeger_01..10. kellerluke Boden 0, Schloss, Griff_1..4; drehen 2 s (Rucke .30/.95/1.55), auffliegen .6 (.24); braucht dunklen Schacht.
- milbenkind Ursprung Mitte, juchzen .4. reitmilbe Sitz, Maul, Hut; laufen .5, klettern .7, fressen .4 (.21), kommen .8, kuscheln 1.5 (neigt +X), springen .5 (.13). koenigin Hand, Kopf, Traegt; erscheinen 1.5 (hebt 1.45 m), zeigen .8, sprechen 1.6, nicken .6. Fell Königin #e2bcc4, Reitmilbe #d8a066.
- milben_mineure: losschicken .5 (Sack weg ab .265); _welt fährt +Z, Griff_1..5 auf .64 m, Zuendpunkt, tragen .5, zuenden 3 s. milbenbahn Korb (Ursprung am Seil, Sitz_1..2, Fuellung), Mast (Seil_1/2), Rolle (Achse X): einzeln abhängen. laufrad Kind von Koerper im rucksacksauger bei (0,−.05,−.175), X −90°, Größe .62, Rad um X, Platz_1..7. milbenmuehle Platz_1/2, Einwurf, Auswurf, mahlen .8, treffer .3.
- assel Leine, laufen .4, zusammenrollen .5 (Kugelmitte .33 m). funde_7: zeitung, geige, briefmarke, pokal, fernrohr, liebesbrief. milbenarche Wasserlinie 0, Bug +Z, Platz_00..19, schaukeln 4 s versteckt den Schirm, aufklappen .8 (.24), danach kein schaukeln. klavier Marker Platz.

## Schicht 8 Pupsschlote (nur in der Vorschau geprüft)
- gasballon: Formen leer/voll/prall am Netz Ballon (voll, prall = Blendshapes), Instanzwerte fuellung 0..1 und rosa. loslassen: bei .12 s alles auf 0 und gasballon_welt an derselben Stelle erzeugen (1 m, Ursprung am Knoten).
- zuender: kauf_der_grosse_rums und kauf_knallfroesche, nur eins zeigen; die Trommel springt schon in benutzen weiter.
- laufsauger: Huefte_, Bein_, Unterbein_, Fuss_ mit VL/VR/HL/HR, Sohle_*, Längen 2.55 und 6.12 m; gehen 4.2 m/s, rennen 11.6 m/s; Muendung_1 Rüssel, 2..4 Bauch; Gasvorrat braucht fuellung; sitzen endet wie schlafen.
- blubberbombe: los .4 (Blasen raus .08), Netz Ballon braucht fuellung; gasblase 1 m, Instanzwert gas.
- bohnenkanone: Knoten Rohr selbst drehen, Grundstellung 32° hoch; Netz Bohne weg bei .11 s, bohne.glb fliegt, versteckt lassen bis laden.
- schlotkorken, russdiamant (schweben), funde_8.

## Schicht 10 Urfussel
- urfussel.glb .8 m, vorn +Z, Ursprung Boden, Skelett. Marker mit find_child(owned=false): Fell_00..59, Kruste_0..6, Ringhalt_L/R, Muetze. Netze Koerper, Augen, Lider, Haare, Nabelfluse. Blick über Knochen Auge_L/R.
- Schleifen schlafen 5, traeumen 2, rollen 2 s je Umdrehung am Ort, stehen 4, stemmen 1.2, schlottern 2.4, sitzen 4, brueten 4. Einmal auge_auf 1.5, einrollen 2, aufrollen 2, zudecken 1.5 (drückt .92/1.10), schuetteln .8, gaehnen 3, niesen 1.2 (Tschi .60), schauen 1.5, ring_schieben 2.5 (1.28–1.60), muetze_richten 1.2 (Mütze vorher an Marker, oben .70), winken 1.

## Schicht 9 Salzkristalle
- laserpointer(+_fern): Muendung; kauf_prisma/kauf_brennglas nur eins zeigen; ziehen, ruhe, start .2, benutzen (Schleife), stopp .25, leer 1.0, abstellen .6, wegstecken. laserpointer_welt: Drehkopf und Pointer dreht der Code, Muendung, hinstellen .5.
- taschenspiegel(+_fern): setzen .35, einrasten .2. taschenspiegel_welt 1.8 m: setzen, einrasten, Glas kippt der Code. alter_spiegel: freiwerden 1.0, danach blank.
- kristallsegel: Halt; oeffnen .4, gleiten (Schleife 2 s, selbst setzen), schliessen .3, zu.
- lichtsense(+_fern): wie Rasierer, aufladen 1.0, schwung .6, Schnitt .20; Klinge wächst von selbst. nasenhaarpeitsche(+_fern): Knochen Haar_00..11, Spitze; ausholen .5, schlag .45 (beginnt, wo ausholen endet), Knall .17.
- schlund(+_fern): Kind von Duese ohne Versatz, andere Düsen verstecken; auf .2, schlucken .5, ruhe (Schleife 3 s). kristalltank: Kind von Tank ohne Versatz, Glas, Deckel, Streben, Fussel verstecken; Kristalle_00..11 einzeln.
- lichtmuehle: Rad um y. kristallspieluhr: Kurbel; spielen (Schleife 4 s, selbst setzen; alle .25 s ein Ton), aufnehmen 1.0. milbenspiegel: Kind von Arm_R der Milbe, passt für nah, mittel, fern. niesklappe: Ursprung unten Mitte, auf .2, zu .3 (schlägt bei .11).
- funde_9: Fund_salzstreuer, brillenglas, teddyauge, christbaumkugel, schneekugel, kronleuchter, je mittig.
