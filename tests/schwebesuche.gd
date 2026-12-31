extends Node
## Nichts, was man aufsaugen kann, darf ohne Halt in der Luft bleiben. Verstreut Lose in jeder Schicht, auch an den Wänden und in
## Haufen, bricht sie durch und sieht nach, was unten ankommt. Dasselbe nach Speichern und Laden mit schwebenden Teilen.
## godot --headless --fixed-fps 60 --path . res://tests/schwebesuche.tscn -- [ab=1] [bis=6] [platz=NN]

var welt: Welt
var _szene: Node
var _nr := 1
var _bis := 6
var _platz := -1
var _fehler := 0
var _bild := 0
var _teile := 0
var _spitze := 0
var _langsam := 0.0
var _laedt := false

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("ab="): _nr = int(a.substr(3))
		if a.begins_with("bis="): _bis = int(a.substr(4))
		if a.begins_with("platz="): _platz = int(a.substr(6))
	Steuerung.tasten_anlegen()
	_naechste()

func _bauen() -> void:
	Spiel.speichern_erlaubt = false
	_szene = (load("res://src/oberflaeche/spielszene.tscn") as PackedScene).instantiate()
	welt = _szene.get_node("Welt")
	welt.autospieler = self
	add_child(_szene)
	_bild = 0
	_spitze = 0

func _weg() -> void:
	if _szene:
		_szene.queue_free()
		_szene = null
		welt = null
		await get_tree().process_frame
		await get_tree().process_frame

func _naechste() -> void:
	await _weg()
	if _platz >= 0:
		assert(Spiel.spiel_laden(_platz))
	else:
		Spiel.neues_spiel(97)
		if _nr > 1: Ausgangsstand.setzen(_nr)
	_bauen()

func _wahr(b: bool, was: String) -> void:
	print("%s  %s" % ["ok    " if b else "FEHLER", was])
	if not b: _fehler += 1

func _process(_dt: float) -> void:
	if welt == null or not welt.is_inside_tree():
		return
	var f := welt.fusselfeld
	_bild += 1
	if _bild in [380, 1380, 1980]:
		_merken()
	_spitze = maxi(_spitze, f._aktiv.size())
	f.set_process(false) # selbst angetrieben, damit sich die Rechenzeit messen lässt
	var t0 := Time.get_ticks_usec()
	f.schritt(1.0 / 60.0)
	if _bild > 500: _langsam = maxf(_langsam, (Time.get_ticks_usec() - t0) / 1000.0)
	welt.ich.ort = Vector3(-4, welt.gelaende.hoehe(-4, 36), 36) # wartet oben
	if _platz >= 0:
		if _bild == 5: print("        %d Lose, %d ohne Halt" % [f.lose, _ohne_halt().size()])
		if _bild == 1500:
			_pruefen("Stand %d" % _platz)
			_ende()
		return
	if _laedt:
		if _bild == 1500:
			_laedt = false
			_pruefen("Schicht %d nach dem Laden" % (_nr + 1))
			_nr += 1
			if _nr > _bis: _ende()
			else: _naechste()
		return
	if _bild > 500 and not Riese.geht_tiefer(Spiel.bal, _nr): # darunter ist noch nichts gebaut
		_ende()
	elif _bild == 10:
		_streuen()
	elif _bild == 500:
		_pruefen("Schicht %d vor dem Durchbruch" % _nr)
		if _nr > 1:
			var l := Spiel.stand.lage()
			l["geraeumt"] = float(l["noetig"])
		welt.durchbruch()
		_spitze = 0
	elif _bild == 560: # jetzt hängt noch fast alles oben: genau so sichern, wie Marcs Stand gesichert wurde
		_wahr(Spiel.stand.schicht_nr == mini(_nr + 1, Spiel.LETZTE_SCHICHT), "Schicht %d ist durchbrochen" % _nr)
	elif _bild == 900 and welt.schichtwelt.raum.kram: # der Boden sinkt: Was in der Wand steckt, muss mit
		var m := welt.schichtwelt.masse
		for k in m.hoch.size():
			m.hoch[k] = lerpf(m.boden[k], m.hoch[k], 0.25)
			m.geaendert[k] = true
	elif _bild == 2100:
		_pruefen("Schicht %d nach dem Durchbruch" % (_nr + 1))
		print("        höchstens %d Teile zugleich in Bewegung, Lose rechnen höchstens %.1f ms" % [_spitze, _langsam])
		_langsam = 0.0
		_schweben_lassen()
		Spiel._lage_holen()
		_laden.call_deferred()

func _ende() -> void:
	print("SCHWEBESUCHE fertig, %d Fehler" % _fehler)
	get_tree().quit(mini(_fehler, 1))
	set_process(false)

## Alte Stände kennen Lose, die in der Luft liegen
func _schweben_lassen() -> void:
	var f := welt.fusselfeld
	for i in Fusselfeld.MAX:
		if f._z[i] == Fusselfeld.Z.LIEGT and i % 3 == 0 and Vector2(f._ort[i].x, f._ort[i].z).length() < 16.0:
			f._ort[i].y += 9.0

func _laden() -> void:
	var daten: Dictionary = JSON.parse_string(JSON.stringify(Spiel.stand.als_daten()))
	await _weg()
	Spiel.stand = Spielstand.aus_daten(daten)
	Spiel._werte_puffer.clear()
	_laedt = true
	_bauen()

func _streuen() -> void:
	var z := RandomNumberGenerator.new()
	z.seed = 40 + _nr
	var f := welt.fusselfeld
	var art := Tank.art_fuer(0, _nr)
	for k in 260:
		var w := z.randf() * TAU
		var r := z.randf_range(1.0, 21.5) if _nr > 1 else z.randf_range(22.5, 40.0)
		if _nr == 1: w = z.randf_range(-0.8, 0.8)
		var p := Vector3(sin(w) * r, 0, cos(w) * r)
		p.y = welt.gelaende.hoehe(p.x, p.z) + 1.0
		f.anlegen(p, Vector3.ZERO, Spiel.bal.flocke(_nr), 1.0, Color.TRANSPARENT, art)
	for h in 8: # Haufen, meist nah an der Wand
		var w := h * TAU / 8.0 if _nr > 1 else -0.7 + h * 0.2
		var r := 15.5 if _nr > 1 else 30.0
		for k in 16:
			var p := Vector3(sin(w) * r + z.randf_range(-0.7, 0.7), 0, cos(w) * r + z.randf_range(-0.7, 0.7))
			p.y = welt.gelaende.hoehe(p.x, p.z) + 0.6 + k * 0.4
			f.anlegen(p, Vector3.ZERO, Spiel.bal.flocke(_nr), 1.0, Color.TRANSPARENT, art)

func _ohne_halt() -> Array[Vector3]:
	var f := welt.fusselfeld
	var l: Array[Vector3] = []
	for i in Fusselfeld.MAX:
		if f._z[i] in [Fusselfeld.Z.LIEGT, Fusselfeld.Z.ROLLT] and not f.hat_halt(i) and (not _vorhin.has(i) or _vorhin[i].distance_to(f._ort[i]) < 0.3):
			l.append(f._ort[i].snappedf(0.1))
	return l

var _vorhin: Dictionary = {}           # Teil -> wo es vor zwei Sekunden war. Was gerade fällt, schwebt nicht

func _merken() -> void:
	_vorhin.clear()
	for i in Fusselfeld.MAX:
		_vorhin[i] = welt.fusselfeld._ort[i]

func _pruefen(wo: String) -> void:
	var f := welt.fusselfeld
	var luft := _ohne_halt()
	_wahr(luft.is_empty(), "%s: %d Lose, davon ohne Halt %d %s" % [wo, f.lose, luft.size(), luft.slice(0, 8)])
	var versteckt := 0
	for i in Fusselfeld.MAX: # hinter den Falten käme niemand heran
		var p := f._ort[i]
		if f._z[i] == Fusselfeld.Z.LIEGT and welt.gelaende.wand_weg(p, 0.0).distance_to(p) > 0.3:
			versteckt += 1
	_wahr(versteckt == 0, "%s: %d Lose stecken in der Wand" % [wo, versteckt])
	_wahr(f._aktiv.size() < 450, "%s: das meiste kommt zur Ruhe (%d noch in Bewegung)" % [wo, f._aktiv.size()])
	var bei: Dictionary = {}
	if welt.schichtwelt and not welt.schichtwelt.hoehle and not welt.schichtwelt.stadt and not welt.schichtwelt.nest: # Kaugummi klebt an Fäden, Krusten an Häusern, Fell am Urfussel
		for b in welt.schichtwelt.brocken.liste:
			var g := welt.schichtwelt.brocken.groesse(b)
			var m := welt.schichtwelt.brocken as Moebel
			var unten := m._soll(b) if m else welt.gelaende.hoehe(b.x, b.z) + g * b.sorte.dicke # ein Stuhl darf auf der Kommode stehen
			if b.frei and b.kette == null and b.y > unten + 0.6:
				bei[Vector3(b.x, b.y, b.z).snappedf(0.1)] = g
	if welt.schichtwelt and welt.schichtwelt.raum.kram: # in den Falten steckt nur, was man auch erreicht
		var kram := welt.schichtwelt.raum.kram
		var hoch := 0
		var stumm := 0
		var da := 0
		for s in kram.liste:
			if s.z == Wandkram.Z.WEG: continue
			da += 1
			var h := kram._ueber_boden(s)
			if h > Wandkram.REICHT + 1.0: hoch += 1
			if h > 0.5 and s.z == Wandkram.Z.VERDECKT: stumm += 1
		_wahr(hoch == 0 and stumm == 0, "%s: %d Teile in der Wand, unerreichbar %d, nicht einsaugbar %d" % [wo, da, hoch, stumm])
	_wahr(bei.is_empty(), "%s: große Brocken ohne Halt: %s" % [wo, bei])
