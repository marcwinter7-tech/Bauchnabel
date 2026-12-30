# Schicht 15: echte Modelle einsetzen, Zwischenstand vom 31.12.2026, 0:06 Uhr
Angehalten, weil Marc zuerst Schicht 1 bis 10 fertig haben möchte. Dieser Zweig ist NICHT fertig und nicht geprüft, nicht zusammenführen.

Schon drin: alle Modelle und Shader von Stil- und Werkzeug-Thread, die neue look.gd (samt Zeilen aus look_ergaenzung.md). Der Import läuft ohne Skriptfehler, sonst ist nichts geprüft. Der Code ist noch unverändert, die Modelle werden zum Teil schon über ihren Namen geladen (FestivalPlatzhalter.bau).

Noch zu tun:
1. FestivalPlatzhalter: seide() -> Look.material("seide"), mottenstoff() -> Look.stoff("MotteFern"), Mottennetz -> motte_fern, Lampe in der Hand auch "mottenschwarm". Alte Bauformen löschen.
2. mottennester.gd: gestein_mottennest, 0 bis 2 hängend, 3 und 4 sitzend, drei Feinheiten (bis 10 m, bis 18 m, dahinter), Zusatzwerte r offen, g Rascheln, b angeleuchtet. Sitzende sind breiter: Größe etwa 1,7 x Radius, Fuß bei -0,49. Laternen aus laterne_seide, 0,55 x Nest.
3. festplatz.gd: samtwiese (hoehenfeld, schritt 0.5, nass, lichter, drehen, drehwinkel, loch_m), Look.festlicht_bauen statt eigener Strahler, Look.garderobe_licht, Garderobe auf die höchste ihrer vier Ecken, Zelte abwechseln, Kette_12 mit Masten, Menge mit Zusatzwert 4 und 5 und Material "milbe" mit takt und laola statt des Hüpfens über die Halter.
4. thema.gd und fusselfeld.gd: gestein_festmuell (Fuß bei y = 0, also mittig rücken), Säcke als mittlere Teile (mehr als fünf Formen erlauben), Goldstücke brauchen im Shader festmuell eine Farbe.
5. grosse_motte.gd: eigene Bewegungen statt _flattern, Mond an der Marke "Mond", Look.schein_bauen am Mond.
6. feuerwerk.gd: Look.feuerwerk_bauen. Achtung, im Modell heißt der bewegte Knoten "Rakete_001".
7. Mottenreiter, Türsteher bei der Bändchenkontrolle, Festivalhüte, Glutkern, Kopfhörerkind (Bewegungen), Sofortbild, neue Bewegungen der Mitspieler (licht_hoch, licht_schwenken, surfen, haengen).
8. Lager: Fanmeile (26,0 | 44,6) und Mottenstall (-22,6 | 46,8) liegen jenseits der 45 m und brauchen Gelaende.vorplatz.
9. Alle neuen Modelle in aufwaermen.gd, dann Prüfungen, Lauf mit dem automatischen Spieler, zu zweit, Bilder.
Anleitungen: assets/LIESMICH.md "Schicht 15" und bauchnabel-quellen/werkzeuge/SCHICHT-15-EINBAU.md.
