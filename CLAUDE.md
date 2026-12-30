# Bauchnabel-Spiel (Godot 4.8, GDScript)

Start: `godot --path .` · Tests: `godot --headless --path . res://tests/alle.tscn` · nach neuen Dateien einmal `godot --headless --path . --import`

- `daten/balancing.json` alle Zahlen und Upgrades, einzige Quelle
- `src/logik` Regeln ohne Anzeige; `spiel.gd` (Autoload Spiel) ist die einzige Stelle, die den Stand ändert
- `src/speichern` Spielstände mit Version und Umwandlung, Einstellungen
- `src/welt` 3D-Welt: Boden, Haare, Fusseln, Spieler, Werkzeuge
- `src/oberflaeche` Anzeige, Menüs, Klang
- `src/netz` Mitspielen
- `assets` Modelle, Texturen, Shader, Klänge, Schriften (Modelle entstehen in Blender, siehe assets/LIESMICH.md)
- `tests` Regel-Tests, automatischer Spieler, Rechenmodell
- `docs` SPIELPLAN.md, Bauvorlagen je Schicht, IDEEN.md, ENTSCHEIDUNGEN.md
- `werkzeuge` Hilfsskripte (Abgleich mit dem Projektordner, Bilder, Bauen)
- Skilltree („Knopftafel“): `src/oberflaeche/tafel*.gd`, Bilder in `assets/tafel` aus `werkzeuge/tafel` (Blender). Neues Upgrade: Eintrag in balancing.json, Symbol in `symbole.py`, dann `knopf_rechnen.py was=knoepfe ids=<id> gr=288 spp=32 aus=assets/tafel/` und `kreide.py <id>`. Ansehen: `werkzeuge/tafelbild.sh lage=anfang,mitte,spaet`, einen Knopf samt Zettel: `lage=knopf knopf=<id,id>`
- Einstellungen: Werte und Vorgaben in `src/speichern/einstellungen.gd` (`STANDARD`), Grafikstufen und Einzelregler als Tabelle in `src/speichern/grafik.gd`, Fenster in `src/oberflaeche/einstellungsseite.gd`. „Hoch“ ist das abgenommene Aussehen und bleibt Vorgabe. Welcher Tonregler für welchen Klang gilt, steht in `klanggruppen.gd` (Anfang des Klangnamens). Teures Neurechnen hängt an `Einstellungen.grafik_geaendert`, nicht an `geaendert`. Ansehen: `bild.sh szene=einstellungen wo=menue|pause seiten=0,1,2,3`, alle Stufen vom selben Fleck mit Rechenzeit: `bild.sh szene=stufen nur=start`, jeder Regler einzeln: dazu `regler=1`
- Admin-Modus (Esc → Admin-Modus, F1 Menü, F2 fliegen, F4 Anzeige): `src/logik/admin.gd` (Autoload Admin), Regeln in `adminwerk.gd`, Menü `adminmenue.gd`. Läuft auf einer Kopie (Platz 91), Schicht 21 bleibt ein Fragezeichen. Prüfen: `--headless --fixed-fps 30 res://tests/admin.tscn -- teil=stand|ende|helfer|schichten von=1 bis=7`, zu zweit `werkzeuge/koop.sh admin`. Mehrere zugleich nur mit eigenem `XDG_DATA_HOME`.
- Klänge: entstehen in `werkzeuge/klang` (Python, numpy und scipy). Einen Klang neu rechnen: `python3 werkzeuge/klang/klaenge.py <name>`, danach `--import`. Was im Spiel wirklich zu hören ist, nimmt `werkzeuge/klang/mitschnitt.tscn` auf. Musik: `rocko.py` (Schicht 11 bis 16) und `orchester.py` (17 bis 21, Schluss), Takt über `Klang.takt` (`src/oberflaeche/taktuhr.gd`). Lied des Ohrwurms: `Klang.wurm` (`wurmlied.gd`). Saugen und Schießen klingen über `src/welt/sogklang.gd`

Stolperfallen
- `main` nur nach Marcs „A“, sonst auf `entwicklung` arbeiten.
- Alles auf dem Bauch wird in Ruhehöhe gerechnet; Atmen und Knurren addiert erst der Shader (`boden_versatz`) bzw. `Gelaende.versatz()`.
- Bilder ohne Grafikkarte: `werkzeuge/bild.sh`, dauert einige Sekunden pro Bild. Immer nur eines zugleich (rund 7 GB Speicher).
- Jeder Knoten mit `@rpc` braucht einen festen Namen, sonst findet ihn das Netz beim Mitspieler nicht.
- Neue Oberflächen in `src/welt/aufwaermen.gd` eintragen. Bauen nur mit `werkzeuge/bauen.sh`: sammelt sie (`vorab.gd`) und übersetzt die Shader ins Programm; mit `--headless` gebaut fehlen sie still. `TEILE=1` trennt Modelle, Bilder und Klänge ab (`teilen.py`, `src/speichern/inhalt.gd`); fertige `Nabelschau-Inhalt-*.pck` in export nie ändern oder löschen, das Programm prüft ihre Größe.
- Beim Optimieren bleibt die Grafik, wie sie ist (Marc). Nur weglassen, was im Bild nicht zu sehen ist, mit `bild.sh szene=vergleich schicht=1..4` belegen. Godots Dreieckszähler übersieht Netze mit eigenen Sparstufen: Aufwand mit `bild.sh szene=zeit` (Millisekunden) vergleichen, Rechenzeit der Skripte mit `tests/rechenzeit.tscn -- schicht=2`.
- Zu zweit prüfen: `werkzeuge/koop.sh schicht=4 kram=1 dauer=75`. Speichern mittendrin: `durchspielen.tscn -- stand=<Platz> laden=<Sekunde>`.
- Schicht 7 prüfen: `reiten.tscn` (Reitmilbe), `bahnfahrt.tscn` (Seilbahn), `stadtleben.tscn` (Ankunft, Laufrad, Chor, Mühle, Kinder, Mineure, Basar), `nieser3.tscn` (Milbenarche, Flugpost), jeweils mit `--headless --fixed-fps 30`; Bilder: `bild.sh szene=stadt was=leben sicht=chor|kinder|basar|karte|feilschen|mineure|muehle|nacht`.
- Schicht 9 prüfen: `salzprobe.tscn -- ab=0 bis=23` (jeder Kauf einmal, Laden, Schnitt, Sternwarte), Bilder: `bild.sh szene=salz eilig=1 was=laser|faellt|spiegel|sense|peitsche|segel|finger|sonne|traenen|bogen|milben|schnitt von=x,z zu=x,z`.
- Rocko (ab Schicht 11): `riese.gd` sagt, wer dran ist, `Klang.takt` den Schlag, `taktgefuehl.gd` wertet Treffer. Schicht 11 liegt in `haarspraywald.gd`, `stachelwald.gd`, `tolle.gd`. Noch fehlende Modelle baut `rocko_platzhalter.gd`: Kommt das echte, dort die Funktion löschen und in `aufwaermen.gd` eintragen. Bilder: `bild.sh szene=rocko schicht=11 kasse=1 was=wald`. Nur einzelne Prüfungen: `alle.tscn -- nur=haarspraywald,takt`.
- Das Paket muss unter 500 MB bleiben, sonst nimmt der Projektordner es nicht an: Modelle späterer Schichten in `export_presets.cfg` ausnehmen.
- Jedes sichtbare Haar muss abzuschneiden sein: `haarsuche.tscn -- mit=schere|rasierer`, `halb=1`, `platz=NN`, `nieser=1`. Nichts Unsichtbares darf im Weg stehen: `hindernissuche.tscn` (`--headless --fixed-fps 60`). Hindernisse erst mit `hindernis_dazu()` anmelden, wenn das Ding zu sehen ist.
- Glattrasur prüfen: `rasur.tscn -- schnell=1 runden=2` (Geld, Nieser), `rasur.tscn -- tempo=1` (Rechenzeit, Laden), `koop.sh rasur schnell=1 bis=78`, Schicht 1 danach `durchspielen.tscn -- sekunden=2400 glatt=1 geduld=150`.
- Nichts Einsaugbares darf ohne Halt schweben: `schwebesuche.tscn -- ab=1 bis=6`, `platz=NN` (`--headless --fixed-fps 60`), Bilder `bild.sh szene=fall schicht=2 t=1.2,11`. Was in den Wandfalten steckt, verwaltet `src/welt/wandkram.gd`.
- Titelbildschirm ansehen: `werkzeuge/titel/titelfolge.sh zeiten=0.3,2,4.5 [los=1.4] [maus=0.6,0.4] [folge=60]`, Stocken messen: `tests/menuezeit.tscn`. Langsam bewegte Controls ruckeln, weil Godot sie auf ganze Bildpunkte rückt: dafür Node2D nehmen oder eine winzige Drehung lassen. Im Menü nie `load()` für Großes, sondern `load_threaded_request`.
- Dauergeräusche: `Klang.schleife()` muss jeden Frame gerufen werden, sonst verklingt der Ton nach 0,3 s von selbst (`Klang.vergessen` zählt solche Fälle). Prüfen: `dauerton.tscn` (`--headless --fixed-fps 60`).
- Werkzeug in der Hand der Mitspieler (`src/welt/handwerkzeug.gd`) prüfen: `handwerkzeuge.tscn` (`--headless --fixed-fps 30`), neues Werkzeug dort in `ALLE` eintragen; Bilder `bild.sh szene=mitspieler haelt=schere,hammer tut=1 weit=2.5 dreh=0.85`.
- Nabelrand geändert: `tests/nabelrand.tscn`. Schicht 13: `tests/ringprobe.tscn` immer mit `--fixed-fps 60`.
- Brunos Hand: `src/welt/hand.gd` und `hand.gdshader` (Gelenke im Shader, Modell aus `bauchnabel-quellen/hand.py`, Drehpunkte stehen an allen drei Stellen). Bewegungen Bild für Bild: `bild.sh szene=folge was=finger|ziehen|rollen|pfropf zeiten=1,2,3 sicht=x,y,z,zx,zy,zz [auge=1]`. `hand.gdshader` und `pfropf.gdshader` entstehen aus `haut` und `fussel`: nach Änderungen dort `python3 werkzeuge/ableger.py`.
- Schicht 14 prüfen: `grabenprobe.tscn -- teil=waffen|musik|koffer|ereignisse|ende|runde` (`--headless --fixed-fps 30`), zu zweit `koop.sh schicht=14 kram=1`, Bilder `bild.sh szene=graben eilig=1 was=mosh|licht|limo|tuch|mikro|strom|finger|koffer|lager|regler|wumm|schuss von=x,z zu3=x,y,z`. Modelle sind Platzhalter aus `boxen_platzhalter.gd` und `graben_platzhalter.gd`.
