class_name Grossfund
extends Node3D
## Taschenuhr, Blechritter, Kreisel und der Schatz der Karte: hausgroß, halb verschüttet, mit vier Seilen dran.
## E im Takt der Trommel drücken: Hau ruck! Freie Seile übernehmen Schrubbi und Schrubbine. Der Gastgeber zählt mit.

const GROSS := 1.45                   # die Modelle sind 5 bis 7 m groß, hier sollen sie alles überragen
const SEIL_WEIT := 6.6                # so weit vom Fund liegt das lose Seilende
const NAH := 2.6
const TIEF := {"uhr": 4.0, "ritter": 1.9, "kreisel": 3.6, "schatz": 2.4}
const SCHIEF := {"uhr": Vector3(-0.5, 0, 0.35), "ritter": Vector3(-0.7, 0, 0.3), "kreisel": Vector3(0.45, 0, -0.5), "schatz": Vector3(0.4, 0, 0.45)}
const NACHHER_S := {"uhr": 9.0, "ritter": 7.0, "kreisel": 20.0, "schatz": 6.0}
const SCHATZ_GROSS := 4.6

var welt: Welt
var geborgen: Array = []              # was schon heraus ist, ohne den Schatz
var art := ""                         # was gerade daliegt
var ort := Vector3.ZERO
var zug := 0.0
var frei_seit := -1.0                 # seit so vielen Sekunden ist er heraus
var _zeigt := 0.0
var _uhr := 0.0
var _schlag := 0
var _zieher: Dictionary = {}          # Spieler -> [Restzeit, Seil]
var _bild: Node3D
var _halter: Node3D
var _ap: AnimationPlayer
var _seile: Array[Seil] = []
var _enden: Array[Vector3] = []
var _loch := Feder.new(120.0, 8.0)
var _abgleich := 0.0
var _taste := 99.0                    # seit dem letzten Druck auf E
var _tanz := Vector2.ZERO
var _anim_stufe := 0

func aufbauen(w: Welt, d: Dictionary) -> void:
	welt = w
	name = "Grossfund"
	geborgen = (d.get("geborgen", []) as Array).duplicate()
	if str(d.get("art", "")) != "":
		legen(str(d["art"]), float(d["x"]), float(d["z"]), true)
		zug = float(d.get("zug", 0.0))
		_zeigt = zug

func packen() -> Dictionary:
	var d := {"geborgen": geborgen.duplicate()}
	if art != "" and frei_seit < 0.0:
		d.merge({"art": art, "x": snappedf(ort.x, 0.01), "z": snappedf(ort.z, 0.01), "zug": snappedf(zug, 0.01)})
	return d

## Ein Platz, der frei genug ist: weit weg von den Trichtern und nicht direkt an der Wand
func _platz() -> Vector2:
	var best := Vector2(0, -8)
	var punkte := -INF
	for k in 24:
		var p := Vector2.from_angle(randf() * TAU) * randf_range(5.0, 9.5)
		var s := 0.0
		for t in welt.schichtwelt.trichter.liste:
			s += minf(p.distance_to(Vector2(t.x, t.z)), 9.0)
		for b in welt.schichtwelt.brocken.liste:
			if b.frei and Vector2(b.x, b.z).distance_to(p) < 3.0:
				s -= 1.5
		if s > punkte:
			punkte = s; best = p
	return best

func legen(was: String, x: float, z: float, leise := false) -> void:
	_wegnehmen()
	art = was
	ort = Vector3(x, 0, z)
	zug = 0.0
	_zeigt = 0.0
	frei_seit = -1.0
	_uhr = 0.0
	_schlag = 0
	_anim_stufe = 0
	_halter = Node3D.new()
	add_child(_halter)
	if art == "schatz":
		_bild = Fundstuecke.modell("matroschka")
		_bild.scale = Vector3.ONE * SCHATZ_GROSS
		(_bild.get_child(0) as Node3D).position.y = 0.62
	else:
		_bild = Modelle.laden("grossfund_" + art)
		_bild.scale = Vector3.ONE * GROSS
		(_bild.find_child("Kollision", true, false) as Node3D).visible = false
	_halter.add_child(_bild)
	_halter.rotation.y = atan2(-x, -z)
	_ap = _bild.find_child("AnimationPlayer", true, false)
	if _ap:
		for a in _ap.get_animation_list():
			_ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR if a in ["ticken", "drehen"] else Animation.LOOP_NONE
		if art == "ritter":
			_ap.play("aufstehen")
			_ap.pause()
			_ap.seek(0.0, true)
	for k in 4:
		var s := Seil.new()
		add_child(s)
		_seile.append(s)
		_enden.append(Vector3.ZERO)
	_stellen(0.016)
	if not leise:
		Klang.spiele("grossfund_da", ort + Vector3.UP * welt.gelaende.hoehe(x, z))
		welt.hinweis.emit("Da ragt etwas Riesiges heraus! Packt ein Seil und zieht im Takt.")
		welt.ich.wackeln(0.4)

func _wegnehmen() -> void:
	for s in _seile:
		s.queue_free()
	_seile.clear()
	_enden.clear()
	if _halter:
		_halter.queue_free()
		_halter = null
	art = ""
	_zieher.clear()

func liegt() -> bool:
	return art != "" and frei_seit < 0.0

func _anker(k: int) -> Vector3:
	var m := _bild.find_child("Seil_%d" % (k + 1), true, false) as Node3D
	if m:
		return m.global_position
	var w := k * PI / 2.0 + PI / 4.0
	return _halter.global_transform * (Vector3(cos(w) * 1.1, 2.4, sin(w) * 1.1))

## Das Seil, das hier am Boden liegt. -1 = keins
func nah(p: Vector3) -> int:
	if not liegt():
		return -1
	var k := -1
	var best := NAH
	for i in _enden.size():
		var d := Vector2(_enden[i].x - p.x, _enden[i].z - p.z).length()
		if d < best:
			best = d; k = i
	return k

func aufforderung() -> String:
	if _zieher.has(welt.ich.id):
		return "E im Takt: Hau ruck!  %d %%" % int(zug * 100.0)
	return "E: Am Seil ziehen, immer beim Trommelschlag"

## Vom eigenen Spieler, jedes Bild. true = hält ein Seil
func ziehen(s: Spieler, dt: float) -> bool:
	_taste += dt
	var k := nah(s.ort)
	if k < 0:
		return false
	var st := s.steuerung
	if st.benutzen_neu:
		_taste = 0.0
		var gut := _zieher.has(s.id) and Hauruck.im_takt(_uhr, _takt())
		welt.schichtwelt.seil_ruck.rpc(k, gut)
		s.kopfstoss(Vector3(0, -0.5, 1.4) if gut else Vector3(0, -0.2, 0.5))
		if gut:
			s.wackeln(0.15)
	if not st.benutzen and _taste > Hauruck.HAELT_S:
		return false
	welt.schichtwelt.seil_haelt.rpc(k)
	return true

func _takt() -> float:
	return float(Hauruck.zahlen(Spiel.bal)["takt_s"])

func haelt(wer: int, k: int) -> void:
	if liegt() and k >= 0 and k < 4:
		_zieher[wer] = [0.35, k]

func ruck(wer: int, k: int, gut: bool) -> void:
	if not liegt() or k < 0 or k >= 4:
		return
	haelt(wer, k)
	Klang.spiele("hauruck", _enden[k], 1.15 if gut else 0.9, 1.0 if gut else 0.4)
	if gut:
		_loch.stoss(Vector3(0, 1.6, 0))
		welt.effekte.zeigen("muenzen", Vector3(ort.x, welt.gelaende.hoehe(ort.x, ort.z) + 0.8, ort.z))
		if Spiel.bin_gastgeber():
			zug += Hauruck.ruck(Spiel.bal, _zieher.size())

func stand_setzen(z: float) -> void:
	zug = z

func hindernis_weg(p: Vector3, r: float) -> Vector3:
	return welt._raus(p, _halter.position.x, _halter.position.z, 2.7 + r) if art != "" and p.y < ort.y + 4.0 else p

func _process(dt: float) -> void:
	if art == "":
		if Spiel.bin_gastgeber() and not Spiel.stand.unten_offen() and Spiel.laeuft:
			var f := Hauruck.faellig(Spiel.bal, geborgen, Spiel.stand.anteil(Spiel.bal))
			if f != "":
				var p := _platz()
				welt.schichtwelt.grossfund_legen.rpc(f, p.x, p.y)
		return
	_uhr += dt
	for wer: int in _zieher.keys():
		_zieher[wer][0] -= dt
		if _zieher[wer][0] <= 0.0 or not welt.spieler.has(wer):
			_zieher.erase(wer)
	if frei_seit < 0.0:
		_trommeln()
		if Spiel.bin_gastgeber():
			if not _zieher.is_empty():
				zug += Hauruck.zug(Spiel.bal, dt)
			else:
				zug = maxf(0.0, zug - dt * 0.01)
			_abgleich -= dt
			if _abgleich <= 0.0 and Netz.verbunden:
				_abgleich = 0.1
				welt.schichtwelt.grossfund_stand.rpc(zug)
			if zug >= 1.0:
				welt.schichtwelt.grossfund_frei.rpc()
				return
	else:
		_nachher(dt)
		if art == "":
			return
	_zeigt = lerpf(_zeigt, zug, 1.0 - exp(-dt * 6.0))
	_stellen(dt)

func _trommeln() -> void:
	var n := int(_uhr / _takt())
	if n == _schlag:
		return
	_schlag = n
	if ort.distance_to(Vector3(welt.ich.ort.x, 0, welt.ich.ort.z)) < 13.0:
		Klang.spiele("trommel_schlag", ort + Vector3.UP * (welt.gelaende.hoehe(ort.x, ort.z) + 1.0), 1.0, 1.0 if not _zieher.is_empty() else 0.45)

func _stellen(dt: float) -> void:
	var f := _loch.schritt(dt)
	var g := welt.gelaende
	var boden := g.hoehe(ort.x, ort.z)
	ort.y = boden
	var rest := 1.0 - smoothstep(0.0, 1.0, _zeigt)
	var tief: float = TIEF[art]
	_halter.position = Vector3(ort.x + _tanz.x, g.hoehe(ort.x + _tanz.x, ort.z + _tanz.y) + g.versatz(ort.x, ort.z) - tief * rest + f.y * 0.12, ort.z + _tanz.y)
	var schief: Vector3 = SCHIEF[art]
	_bild.rotation = schief * (0.25 + 0.75 * rest) * (0.0 if frei_seit >= 0.0 else 1.0) + Vector3(0, 0, sin(_uhr * 31.0) * 0.012 * (0.0 if _zieher.is_empty() else 1.0))
	if art == "ritter" and frei_seit < 0.0:
		_bild.rotation = schief * rest
	var robos := welt.schrubbi.liste.size() if not _zieher.is_empty() else 0
	welt.schrubbi.seile.clear()
	var frei := 0
	for k in _seile.size():
		_seile[k].visible = frei_seit < 0.0
		if frei_seit >= 0.0:
			continue
		var a := _anker(k)
		var hin := Vector3(a.x - _halter.position.x, 0, a.z - _halter.position.z).normalized()
		var wer := 0
		for id: int in _zieher:
			if _zieher[id][1] == k:
				wer = id
		var ruht := _halter.position + hin * SEIL_WEIT
		ruht.y = g.hoehe(ruht.x, ruht.z) + 0.1
		if wer != 0 and welt.spieler.has(wer):
			var s: Spieler = welt.spieler[wer]
			var vorn := Vector3(-sin(s.gier), 0, -cos(s.gier))
			_seile[k].spannen(a, s.ort + Vector3.UP * 1.05 + vorn * 0.55, 1.0, dt)
		elif frei < robos:
			welt.schrubbi.seile[frei] = [ruht, _halter.position]
			var r := welt.schrubbi.liste[frei]
			var dran := r.ort.distance_to(ruht) < 1.6
			_seile[k].spannen(a, r.ansicht + Vector3.UP * 0.7 if dran else ruht, 0.9 if dran else 0.0, dt)
			frei += 1
		else:
			_seile[k].spannen(a, ruht, 0.0, dt)
		_enden[k] = ruht

## Heraus! Das ist der Moment: Er rutscht frei, und jeder tut sein Ding.
func befreien() -> void:
	frei_seit = 0.0
	zug = 1.0
	_anim_stufe = 0
	_loch.stoss(Vector3(0, 9.0, 0))
	welt.schrubbi.seile.clear()
	var o := ort + Vector3.UP * 1.5
	welt.effekte.zeigen("funken", o)
	welt.effekte.zeigen("muenzen", o)
	welt.effekte.zeigen("staub", o)
	Klang.spiele_flach("hauptgewinn")
	Klang.spiele("muenzlawine", o)
	welt.ich.wackeln(0.7)
	if art != "schatz" and not geborgen.has(art):
		geborgen.append(art)
	if art == "kreisel":
		_ap.play("drehen")
	elif art == "uhr":
		_ap.play("aufklappen")
		_ap.queue("ticken")
	elif art == "ritter":
		_ap.play("aufstehen")
		_ap.queue("salutieren")

func _nachher(dt: float) -> void:
	var war := frei_seit
	frei_seit += dt
	var o := _halter.position
	match art:
		"uhr": # schlägt zwölf, und alle Münzen hüpfen im Takt
			var n := int((frei_seit - 1.0) / 0.55)
			if frei_seit > 1.0 and n < 12 and int((war - 1.0) / 0.55) != n or war <= 1.0 and frei_seit > 1.0:
				Klang.spiele("trommel_fell", o, 1.6, 0.25)
				welt.fusselfeld.stossen(welt.ich.ort, 6.0, Vector3.UP * 9.0)
			if war <= 0.8 and frei_seit > 0.8:
				Klang.spiele("uhr_schlaegt", o + Vector3.UP * 3.0)
			Look.huepfen_setzen(absf(sin((frei_seit - 1.0) / 0.55 * PI)) * 0.8 if frei_seit > 1.0 and frei_seit < 7.6 else 0.0)
		"ritter":
			if war <= 1.3 and frei_seit > 1.3:
				Klang.spiele("ritter_salut", o + Vector3.UP * 3.0)
			if frei_seit > 4.0 and frei_seit < 5.6: # fällt fast um
				_bild.rotation.z = sin((frei_seit - 4.0) / 1.6 * PI) * 0.3 * sin(frei_seit * 7.0)
		"kreisel": # tanzt durch die Dünen und wirft alles Lose hoch
			Klang.schleife("kreisel_singt", clampf((20.0 - frei_seit) * 0.5, 0.0, 1.0), 0.8 + 0.3 * clampf(1.0 - frei_seit / 20.0, 0.0, 1.0))
			var w := frei_seit * 0.9
			var weit := 7.0 * smoothstep(0.0, 4.0, frei_seit)
			var wunsch := Vector2(cos(w) * weit - ort.x * smoothstep(0.0, 4.0, frei_seit), sin(w * 1.3) * weit - ort.z * smoothstep(0.0, 4.0, frei_seit))
			_tanz = _tanz.lerp(wunsch, 1.0 - exp(-dt * 1.2))
			_bild.rotation = Vector3(sin(frei_seit * 3.0), 0, cos(frei_seit * 2.4)) * lerpf(0.08, 0.3, frei_seit / 20.0)
			if int(war * 4.0) != int(frei_seit * 4.0):
				welt.fusselfeld.stossen(o, 3.2, Vector3.UP * 24.0)
				if int(frei_seit * 4.0) % 3 == 0:
					welt.effekte.zeigen("muenzen", o + Vector3.UP * 0.6)
			if o.distance_to(welt.ich.ort) < 3.4 and not welt.ich.gebunden and not welt.ich.sitzt:
				welt.ich.schleudern((welt.ich.ort - o).normalized() * 6.0 + Vector3.UP * 7.0)
	if frei_seit > float(NACHHER_S[art]): # ab ins Lager
		Klang.spiele("plopp", o + Vector3.UP * 2.0, 0.6)
		welt.effekte.zeigen("staub", o + Vector3.UP * 1.5)
		welt.effekte.zeigen("funken", o + Vector3.UP * 2.5)
		if art == "kreisel":
			Klang.schleife("kreisel_singt", 0.0)
		if art != "schatz":
			welt.hinweis.emit("%s steht ab jetzt oben im Lager." % Hauruck.TITEL["grossfund_" + art])
		_tanz = Vector2.ZERO
		_wegnehmen()
