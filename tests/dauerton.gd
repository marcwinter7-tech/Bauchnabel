extends Node
## Kein Dauergeräusch darf nach seinem Ereignis weiterlaufen: zieht den Haarpfropf und den Großen Knoten wirklich heraus,
## bricht das Ziehen ab, macht Pause und verlässt das Spiel mittendrin.
## godot --headless --fixed-fps 60 --path . res://tests/dauerton.tscn
## Mit -- schicht=9 [sekunden=150]: Der automatische Spieler spielt die Schicht mit allen Käufen samt Durchbruch, danach steigt er hinaus,
## macht Pause und geht ins Hauptmenü. Schreibt, was zu hören war, was stumm blieb und was hängen blieb.

const STILL_S := 1.0          # so lange darf es danach höchstens noch ausklingen

var welt: Welt
var _szene: Node
var _fehler := 0

func _ready() -> void:
	Steuerung.tasten_anlegen()
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("schicht="):
			await _schicht(int(a.trim_prefix("schicht=")))
			return
	# 1. Haarpfropf: anziehen, loslassen, dann ganz heraus
	await _spiel(1)
	await _ziehen(func() -> void: welt.pfropf.zieher[1] = 0.3, func() -> bool: return welt.pfropf.zug > 0.5)
	pruefe("Haarpfropf ist beim Ziehen zu hören", laut("ziehen"))
	await warte(4.0)
	pruefe("Haarpfropf losgelassen, still", not laut("ziehen"))
	await _ziehen(func() -> void: welt.pfropf.zieher[1] = 0.3, func() -> bool: return welt.pfropf.offen)
	await warte(STILL_S)
	pruefe("Haarpfropf heraus, still", not laut("ziehen"))
	await warte(12.0)
	pruefe("Haarpfropf 12 s später immer noch still", not laut("ziehen"))
	# 2. Großer Knoten: alle drei Fäden, dann rollt er und Schicht 3 geht auf
	await _spiel(2)
	var kn := welt.schichtwelt.knoten
	for k in 3:
		await _ziehen(func() -> void: kn.zieher[k] = [1, 0.3], func() -> bool: return kn.geloest[k])
		if k == 0:
			await warte(STILL_S)
			pruefe("Erster Faden los, still", not laut("ziehen"))
	await warte(3.0)
	pruefe("Großer Knoten rollt, Ziehen still", kn._roll > 0.0 and not laut("ziehen"))
	await warte(12.0)
	pruefe("Schicht 3 offen, Ziehen still", welt.schichtwelt.thema.nr == 3 and not laut("ziehen"))
	# 3. Pause mitten im Ziehen, dann zurück ins Hauptmenü
	await _spiel(1)
	await _ziehen(func() -> void: welt.pfropf.zieher[1] = 0.3, func() -> bool: return welt.pfropf.zug > 0.5)
	get_tree().paused = true
	await warte(STILL_S + 0.5)
	pruefe("Pause: kein Dauergeräusch", laute().is_empty())
	get_tree().paused = false
	await warte(0.5)
	pruefe("Nach der Pause ist der Wind wieder da", laut("wind"))
	_szene.free()
	pruefe("Hauptmenü: kein Dauergeräusch", laute().is_empty())
	pruefe("Kein Dauergeräusch wurde vergessen %s" % Klang.vergessen, Klang.vergessen.is_empty())
	print("DAUERTON fertig, %d Fehler" % _fehler)
	get_tree().quit(mini(_fehler, 1))

func _spiel(nr: int) -> void:
	if is_instance_valid(_szene):
		_szene.free()
	Spiel.neues_spiel(97)
	Spiel.speichern_erlaubt = false
	if nr > 1:
		Ausgangsstand.setzen(nr)
	_szene = (load("res://src/oberflaeche/spielszene.tscn") as PackedScene).instantiate()
	_szene.process_mode = Node.PROCESS_MODE_PAUSABLE
	welt = _szene.get_node("Welt")
	welt.autospieler = self
	add_child(_szene)
	await warte(1.0)
	if nr == 1:
		Spiel.stand.geraeumt = Spiel.stand.gesamt
	else:
		Spiel.stand.lage()["geraeumt"] = Spiel.stand.lage()["noetig"]
	await warte(0.5)

## Hält fest, bis das Ziel erreicht ist (höchstens 20 s).
func _ziehen(greifen: Callable, fertig: Callable) -> void:
	var t := 0.0
	while not fertig.call() and t < 20.0:
		greifen.call()
		await get_tree().process_frame
		t += get_process_delta_time()
	pruefe("Ziel beim Ziehen erreicht", fertig.call())

func warte(s: float) -> void:
	await get_tree().create_timer(s, true).timeout

func laut(name: String) -> bool:
	return laute().has(name)

func laute() -> Array:
	return Klangpruefung.laute()

func pruefe(was: String, gut: bool) -> void:
	print("%s  %s" % ["ok    " if gut else "FEHLER", was])
	if not gut:
		_fehler += 1

# ---------- Eine ganze Schicht ----------

const DRAUSSEN := ["wind", "schwarm_klirrt", "knurren", "feuer", "laufrad", "muenz_strom", "muehle", "atem", "schnarch", "wurm", "publikum", "musik"] # darf oben auf dem Bauch weiterlaufen, der Schwarm folgt dem Spieler
var _auto: Autospieler

func _process(dt: float) -> void:
	if _auto and is_instance_valid(welt) and welt.is_inside_tree() and not get_tree().paused:
		_auto.schritt(dt)

## Setzt den Fortschritt auf mindestens diesen Anteil, 0 = wieder ganz am Anfang.
func _geraeumt(nr: int, anteil: float) -> void:
	if nr == 1:
		Spiel.stand.geraeumt = maxf(Spiel.stand.geraeumt * signf(anteil), Spiel.stand.gesamt * anteil)
	else:
		var l := Spiel.stand.lage()
		l["geraeumt"] = maxf(float(l["geraeumt"]) * signf(anteil), float(l["noetig"]) * anteil)

func _schicht(nr: int) -> void:
	var dauer := 150.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("sekunden="):
			dauer = float(a.trim_prefix("sekunden="))
	Klang.takt.folgt_ton = false
	var ohr := Klangpruefung.new()
	add_child(ohr)
	await _spiel(nr)
	_geraeumt(nr, 0.0)
	for u in Spiel.bal.upgrades:
		if int(u["schicht"]) == nr:
			Spiel.stand.stufen[u["id"]] = 1
	Spiel._werte_puffer.clear()
	Spiel.stand.geld *= 1000.0
	_auto = Autospieler.new()
	_auto.welt = welt
	_auto.wuensche = Wunschspieler.new(_auto)
	var schritte := 9 if nr == 10 else 10 # vor Brunos Finale ist Schluss, das prüft finale.tscn
	for k in schritte: # in Schritten bis vor den Durchbruch, damit jedes Ereignis einmal kommt
		_geraeumt(nr, (k + 1) / 10.0)
		await warte(dauer / 10.0)
	for k in 260 if nr != 10 else 0:
		if Spiel.stand.schicht_nr > nr or Spiel.stand.unten_offen():
			break
		await warte(1.0)
	pruefe("Schicht %d durchbrochen" % nr, nr == 10 or Spiel.stand.schicht_nr > nr or Spiel.stand.unten_offen())
	await warte(6.0)
	print("        nach dem Durchbruch: ", laute())
	_auto = null
	var ich := welt.ich
	ich.steuerung.laufen = Vector2.ZERO
	ich.steuerung.saugen = false
	ich.steuerung.schiessen = false
	ich.steuerung.benutzen = false
	ich.sitzt = false
	ich.gebunden = false
	ich.ort = Vector3(Gelaende.START.x, 0, Gelaende.START.y)
	ich.ort.y = welt.gelaende.hoehe(ich.ort.x, ich.ort.z) + 0.5
	ich.tempo = Vector3.ZERO
	await warte(8.0)
	var haengt := laute().filter(func(n: String) -> bool: return not DRAUSSEN.any(func(d: String) -> bool: return n.contains(d)))
	pruefe("oben auf dem Bauch klingt nichts von unten weiter: %s (sonst: %s)" % [haengt, laute()], haengt.is_empty())
	get_tree().paused = true
	await warte(STILL_S + 2.5)
	pruefe("Pause: kein Dauergeräusch %s" % [laute()], laute().is_empty())
	get_tree().paused = false
	_szene.free()
	await warte(3.5)
	pruefe("Hauptmenü: nichts läuft weiter %s %s" % [laute(), Klangpruefung.endlose()], laute().is_empty() and Klangpruefung.endlose().is_empty())
	_fehler += ohr.bericht()
	print("DAUERTON Schicht %d fertig, %d Fehler" % [nr, _fehler])
	get_tree().quit(mini(_fehler, 1))
