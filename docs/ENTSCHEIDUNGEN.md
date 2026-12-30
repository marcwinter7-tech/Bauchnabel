# Entscheidungen
- 30.12.2026 Godot 4.8 mit Forward+, weil Marc ein PC-Programm mit hochwertigem Licht will und „Leons Zimmer“ auch in Godot ist.
- 30.12.2026 Eigene Bewegung über eine Höhenkarte statt Physik-Motor: läuft bei Tausenden Fusseln gleichmäßig und ist im Netz bei allen gleich.
- 30.12.2026 Spielfläche ist ein Ausschnitt von 100 Grad des Hautrings, damit sie dicht wirkt und die Wege zur Mühle kurz bleiben.
- 30.12.2026 Koop: Der Gastgeber führt Geld, Käufe und Fortschritt, jeder Spieler rechnet seine eigenen Würfe. So fühlt sich Saugen auch mit Verzögerung direkt an.
- 30.12.2026 Skilltree ist eine genähte Knopftafel, die mit jeder Schicht wächst: innere Ringe bleiben unter Fusseln, damit alles Sichtbare groß bleibt und der Durchbruch auch hier belohnt.
- 30.12.2026 `main` bleibt bis zu Marcs „A“ leer, gearbeitet wird auf `entwicklung`.
- 30.12.2026 Ab Schicht 2 ist der Nabel ein Schacht mit losem Material auf einer Höhenkarte, jede Schicht ein eigenes „Thema“ aus Netzen, Farben und Regeln. So kostet eine neue Schicht nur ihre Besonderheiten.
- 30.12.2026 Großer Nieser: Einmalige Käufe bleiben, Stufen fallen ab und lassen sich mit R billig zurückkaufen. Wer mitten im Nieser geht, hat trotzdem geniest.
- 30.12.2026 Fahrzeuge und Tauchpumpe sind nur eine andere „Sogquelle“ für denselben Sauger. Darum gelten alle Sauger-Käufe auch dort.
- 30.12.2026 Seil liegt auf Q, Tauchpumpe auf V, Kitzeln auf C, Feder und Angel auf 3 und 4. Das Mausrad geht reihum durch alles.
- 30.12.2026 Alle Oberflächen werden vor dem ersten Bild einzeln übersetzt, dazu 16 Arbeitsfäden in project.godot: Godot 4.8 kann sonst beim Laden stehen bleiben.
- 30.12.2026 Laufen: Auf liegende Haufen steigt man weich hinauf (src/welt/tritt.gd), statt an ihnen abzuprallen, die Kamera folgt an einer Feder. Marc wurde beim Laufen durch die Fusseln herumgeschleudert. Nachmessen mit tests/laufprobe.tscn.
- 30.12.2026 Haarkatapult entfernt (Wunsch von Marc). An den fünf Stellen stehen normale dicke Haare, Spielstand-Version 4 nimmt den Knopf aus alten Ständen.
- 30.12.2026 Ein Knopf wird erst käuflich, wenn jemand seine Schicht betreten hat, nicht schon beim Durchbruch.
- 30.12.2026 Saugen klingt wie ein Instrument: Die Plopps steigen mit dem Füllstand des Tanks und fallen beim Schießen, höchstens 9 je Sekunde einzeln, der Rest ist leises Gerassel. So hört man den Fortschritt, ohne dass es auf Dauer nervt.
- 30.12.2026 Klang der großen Momente: Der Verdichter auf dem Effekte-Weg lässt die ersten 22 ms durch, damit Schläge Wucht behalten. Lachen und Knurren laufen ohne den Hall des Nabels, sonst wird der Kitzelrausch zum Klangbrei.
- 30.12.2026 Milbenband: acht Schleifen mit "gruppe" in der Klangtabelle. Sie starten immer alle gleichzeitig und stumm, das Spiel zieht nur die Lautstärke hoch. Einzeln gestartet liefen sie bis zu 80 ms auseinander.
<<<<<<< HEAD
- 30.12.2026 Hauptmenü zeigt ein fertiges Bild statt der 3D-Welt, geladen wird hinter einem Ladebalken: Das Übersetzen und Bauen im Hintergrund war das Ruckeln am Titelbildschirm.
- 30.12.2026 Gebaut wird mit gerechneter Grafikkarte statt --headless, denn nur dann liegen die Shader schon übersetzt im Programm.
- 30.12.2026 Grafikstufen Niedrig, Mittel, Hoch. Standard ist Hoch, nichts stellt sie von selbst um, nur der Spieler (Marc, 13:10). Beim Optimieren darf man im Bild keinen Unterschied sehen.
- 30.12.2026 Glattrasur: Die Haut wird in Feldern von 0,5 m gezählt, bezahlt wird nach Anteil am ganzen Bauch. Gastgeber rechnet ab, jedes Feld zahlt je Runde nur einmal, auch zu zweit und nach dem Laden.
=======
- 30.12.2026 Die fünf Schlot-Töne (C G C E G) stehen einmal in `werkzeuge/klang/schlote.py` und klingen in Schicht 8, 9 und 10 wieder. Klänge, bei denen das Spiel die Nummer wählt (`schlot_puff_0..4`, `knall_0..4`, `korken_rein_0..4`, `salz_ton_0..6`, `glocke_0..4`, `hemd_knopf_0..3`), sind eigene Namen, alle anderen werden gewürfelt.
- 30.12.2026 Rockos Takt: Alle Musikspuren einer Schicht laufen als ein einziger Strom (AudioStreamSynchronized), `Klang.takt` liest daran die Zeit ab. Sichtbares hängt an `geschlagen`, Klänge zum Schlag an `gleich`, das um die Verzögerung des Tongeräts früher kommt.
>>>>>>> ccedcdf
