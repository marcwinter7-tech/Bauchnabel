class_name RockoKonzert
extends Finalebild
## Bild 5: Das Konzert. Rocko spielt seiner Mutter das Lied richtig herum, und alle im Bauch spielen mit.
## Jeder nimmt sich ein Instrument vom Tisch. Eine Taste, jeder Ton passt, gewertet wird nichts. In der letzten Strophe singt der Wurm.

const LIED := 14.0                    # ab hier läuft schlaflied_gitarre
const STROPHE_S := 12.0 * Wurmlied.VIERTEL_S
const WURM_AB := 7                    # die achte Strophe gehört ihm
const TUCH := 91.0
const DAUER := 105.0
const TISCH := Vector2(0.3, 22.9)     # vorn am Nabelrand, dahinter sieht man die Küche
const KRANZ := 1.02                   # so weit außen liegen die Instrumente
const NAH := 2.6
const PAUSE_S := 0.12
const NAMEN := ["Stimmgabel", "Discokugel", "Basskanone", "Glöckchen", "Fingerhuttrommel", "Spieluhr"]
const FARBEN := [Color("cfe4ff"), Color("ff8fe0"), Color("ff7d4a"), Color("ffd76a"), Color("b8e08a"), Color("ffb6c8")]
## Schicht für Schicht spielt der Nabel mit: Strophe -> [Klang, Farbe]
const ORTE := [["wabe_schub_%d", "ffc863"], ["milben_hey", "ff9ed0"], ["stampfer", "ff7d4a"], ["ring_antwort_%d", "cfe4ff"], ["salz_ton_%d", "b57bff"], ["stachel_klirr_%d", "ffb08a"], ["wabe_schub_%d", "ffe2a0"], ["", "ffc4dc"]]

var tisch := Node3D.new()
var klein := KleinerFussel.new()
var _instrumente: Array[Node3D] = []
var _hat: Dictionary = {}             # Spieler -> Instrument
var _pause := 0.0
var _drueckte := false
var _schwung: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _milben: Array[Node3D] = []
var _nabel := OmniLight3D.new()
var _nabel_an := 0.0
var _geruehrt := false

func beginnen() -> void:
	var a: Ausguck = f.ausguck_holen()
	a.rundbild("muttis_kueche")
	a.jacke(0.62)
	a.licht(0.9, Color("ffd19a"))
	a.helligkeit(1.0)
	f.blende.farbe(Color("120a06"), 0.0, 0.8)
	f.ton["kueche"] = [0.35, 1.0]
	_tisch_bauen()
	var o := _boden(TISCH.x + 0.95 * (mein_platz() - 1.5) + 1.2, TISCH.y + 2.0)
	hinsetzen(o, tisch.position + Vector3(0, 1.75, 0))
	add_child(klein)
	klein.muetze_auf(true)
	klein.position = _boden(2.3, 22.7)
	klein.rotation.y = PI + 0.5
	klein.ruhe("sitzen", 0.0)
	for k in 9:
		var m := Modelle.laden("milbe_mittel")
		add_child(m)
		RockoNachtfahrt._nackt(m)
		m.position = _boden(-5.0 + k * 0.8 + (4.2 if k > 4 else 0.0), 22.0 + 0.3 * sin(k * 1.7))
		m.rotation.y = PI - 0.28 * signf(k - 4.5)
		(m.find_child("AnimationPlayer", true, false) as AnimationPlayer).play("ruhe")
		_milben.append(m)
	var g: Wurmglas = f.glas_holen()
	g.global_position = tisch.position + Vector3(0, 1.02, 0)
	g.rotation = Vector3(0, PI * 0.58, 0) # von der Seite, damit Mutti und die Band sein Gesicht sehen
	g.winkt = 0.0
	g.wurm.miene = "lauschen"
	var schein := OmniLight3D.new() # die Lichterkette vom Lager, sonst sieht man die Instrumente nur als Schatten
	schein.position = tisch.position + Vector3(0.6, 3.4, 3.0)
	schein.light_color = Color("ffc98a")
	schein.light_energy = 1.6
	schein.omni_range = 9.0
	add_child(schein)
	_nabel.position = Vector3(0, -3.0, 0)
	_nabel.omni_range = 34.0
	_nabel.light_energy = 0.0
	add_child(_nabel)

func _boden(x: float, z: float) -> Vector3:
	return Vector3(x, welt.gelaende.hoehe(x, z), z)

## Der Lagertisch mit sechs Instrumenten, ringsum das Glas
func _tisch_bauen() -> void:
	tisch.position = _boden(TISCH.x, TISCH.y)
	add_child(tisch)
	RockoPlatzhalter.teil(tisch, RockoPlatzhalter.rolle(1.45, 1.45, 0.12, 40), "Holz", Vector3(0, 0.94, 0))
	RockoPlatzhalter.teil(tisch, RockoPlatzhalter.rolle(0.42, 0.22, 0.9, 20), "HolzDunkel", Vector3(0, 0.45, 0))
	welt.haarfeld.raeumen(tisch.position, 3.0)
	for k in 6:
		var n := _instrument(k)
		var w := TAU * k / 6.0 + PI
		n.position = Vector3(sin(w) * KRANZ, 1.02, cos(w) * KRANZ)
		tisch.add_child(n)
		_instrumente.append(n)

static func _instrument(k: int) -> Node3D:
	var n := Node3D.new()
	var R := RockoPlatzhalter
	match k:
		0:
			R.teil(n, R.rolle(0.03, 0.03, 0.26, 12), "Stahl", Vector3(0, 0.13, 0))
			R.teil(n, R.kasten(0.20, 0.04, 0.05), "Stahl", Vector3(0, 0.27, 0))
			for s: float in [-1.0, 1.0]:
				R.teil(n, R.kasten(0.045, 0.42, 0.05), "Stahl", Vector3(s * 0.08, 0.48, 0))
		1:
			R.eigen(n, R.spiegelkugel(0.24, 10), WurmPlatzhalter.farbstoff(Color("d3daea"), 0.16, 0.16, 0.7), Vector3(0, 0.27, 0))
			R.teil(n, R.reif(0.05, 0.02), "Gold", Vector3(0, 0.54, 0), Vector3(PI / 2, 0, 0))
		2:
			R.teil(n, R.rolle(0.20, 0.30, 0.52, 24), "Petrol", Vector3(0, 0.30, 0), Vector3(-1.0, 0, 0))
			R.teil(n, R.reif(0.27, 0.05), "Koralle", Vector3(0, 0.44, -0.21), Vector3(-1.0, 0, 0))
			for s: float in [-1.0, 1.0]:
				R.teil(n, R.rolle(0.12, 0.12, 0.06, 20), "Holz", Vector3(s * 0.24, 0.13, 0.05), Vector3(0, 0, PI / 2))
		3:
			R.teil(n, R.rolle(0.19, 0.08, 0.26, 28), "Gold", Vector3(0, 0.17, 0))
			R.teil(n, R.reif(0.17, 0.03), "Gold", Vector3(0, 0.05, 0))
			R.teil(n, R.kugel(0.05), "Koralle", Vector3(0, 0.03, 0))
			R.teil(n, R.rolle(0.03, 0.04, 0.22, 12), "Holz", Vector3(0, 0.41, 0))
		4:
			for i in 3:
				var r := 0.15 - 0.025 * i
				R.teil(n, R.rolle(r, r * 0.86, 0.24 - 0.03 * i, 24), "Stahl", Vector3([-0.17, 0.15, 0.02][i], 0.12, [0.04, 0.05, -0.17][i]))
				R.teil(n, R.reif(r * 0.9, 0.02), "Messing", Vector3([-0.17, 0.15, 0.02][i], 0.23, [0.04, 0.05, -0.17][i]))
		5:
			var u := Modelle.laden("spieluhr")
			for was: String in ["HandL", "HandR", "Halter", "kauf_solo", "kauf_duett"]:
				(u.find_child(was, true, false) as Node3D).visible = false
			u.position.y = 0.12
			n.add_child(u)
	return n

func schritt(dt: float) -> void:
	haltung("musizieren", _hat.keys() if not _hat.is_empty() else [-1])
	var t := f.t
	if jetzt(1.0):
		welt.einblendung.emit("Ihr seid die Band", "Jeder nimmt sich ein Instrument vom Tisch.")
	if jetzt(3.4):
		Klang.spiele_flach("mikro_raeuspern", 0.9, 0.6)
	for k in 6: # er stimmt die Gitarre
		if jetzt(6.0 + k * 0.8):
			Klang.spiele_flach("schlaflied_mitspiel_4_%d" % [7, 6, 1, 0, 3, 7][k], 0.5 + 0.02 * k, 0.45)
	if jetzt(LIED):
		Klang.spiele_flach("schlaflied_gitarre")
		f.hinweis("Das Lied. Er spielt es zum ersten Mal für sie.")
	var seit := t - LIED
	var strophe := int(seit / STROPHE_S) if seit >= 0.0 else -1
	_nabel_spielt(dt, seit, strophe)
	_wurm_singt(strophe, seit)
	_spielen(dt)
	_milben_wippen(seit)
	for k in 6:
		_schwung[k] = maxf(0.0, _schwung[k] - dt * 3.0)
		_instrument_stellen(k)
	if not _geruehrt and strophe >= 5: # sie nimmt das Taschentuch
		_geruehrt = true
		f.ausguck.stoff().set_shader_parameter("mitte", load("res://assets/texturen/muttis_kueche_zu_mitte.webp"))
	if jetzt(TUCH):
		Klang.spiele_flach("mutti_taschentuch")
	if t > DAUER - 3.0:
		f.blende.farbe(Color("0c0806"), 1.0, 2.6)
	if t >= DAUER and Spiel.bin_gastgeber():
		f.weiter()

## Jede befreite Schicht spielt eine Strophe lang von unten mit.
func _nabel_spielt(dt: float, seit: float, strophe: int) -> void:
	_nabel_an = move_toward(_nabel_an, 0.0, dt * 0.9)
	if strophe >= 0 and strophe < ORTE.size() and seit < 74.0:
		var viertel := seit / Wurmlied.VIERTEL_S
		_nabel.light_color = Color(ORTE[strophe][1])
		if int(viertel / 3.0) != int((viertel - dt / Wurmlied.VIERTEL_S) / 3.0): # auf der Eins jedes Takts
			_nabel_an = 1.0
			var name: String = ORTE[strophe][0]
			if name != "":
				Klang.spiele(name % Wurmlied.mitspielton(seit) if name.contains("%") else name, Vector3(0, -6, 0), 1.0, 0.35)
	_nabel.light_energy = 5.0 * _nabel_an * _nabel_an

func _wurm_singt(strophe: int, _seit: float) -> void:
	var g: Wurmglas = f.glas
	var dran := strophe == WURM_AB
	g.deckel_auf = move_toward(g.deckel_auf, 1.0 if strophe == WURM_AB else 0.0, 0.03)
	if jetzt(LIED + (WURM_AB - 0.12) * STROPHE_S):
		Klang.spiele("glas_klappert", g.global_position, 1.3, 0.6)
	if jetzt(LIED + WURM_AB * STROPHE_S):
		Klang.spiele_flach("schlaflied_wurm")
		g.wurm.miene = "singen"
	if dran and int(f.t / Wurmlied.VIERTEL_S) != int(f.vorher / Wurmlied.VIERTEL_S):
		g.wurm.singt(0.8)
	if jetzt(LIED + WURM_AB * STROPHE_S + 9.6): # am meisten staunt er selbst
		g.wurm.miene = "staunen"
		g.hopp()
		klein.huepfen()

func _milben_wippen(seit: float) -> void:
	for k in _milben.size():
		var h := absf(sin(PI * seit / Wurmlied.VIERTEL_S / 1.5 + k * 0.3)) if seit > 0.0 and seit < 74.0 else 0.0
		_milben[k].position.y = _boden(_milben[k].position.x, _milben[k].position.z).y + 0.12 * h
		_milben[k].rotation.z = 0.10 * sin(PI * seit / Wurmlied.VIERTEL_S / 3.0) if h > 0.0 else 0.0

# ---------- Mitspielen ----------

func _spielen(dt: float) -> void:
	_pause -= dt
	var ich := welt.ich
	var drueckt := ich.steuerung.saugen
	if drueckt and not _drueckte and _pause <= 0.0 and _hat.has(ich.id):
		_pause = PAUSE_S
		f.sagen("ton", Wurmlied.mitspielton(maxf(0.0, f.t - LIED)))
	_drueckte = drueckt

func _instrument_stellen(k: int) -> void:
	var n := _instrumente[k]
	var wer: Variant = _hat.find_key(k)
	var s: Spieler = welt.spieler.get(wer) if wer != null else null
	var stoss := _schwung[k]
	if s == null:
		var w := TAU * k / 6.0 + PI
		n.position = Vector3(sin(w) * KRANZ, 1.02, cos(w) * KRANZ)
		n.scale = Vector3.ONE * (1.12 if _nahes() == k and not _hat.has(welt.ich.id) else 1.0)
		return
	var vorn := Vector3(-sin(s.gier), 0, -cos(s.gier))
	var quer := Vector3(-vorn.z, 0, vorn.x)
	var tief := -0.62 if s.lokal else -0.35
	n.global_position = s.auge() + vorn * (1.15 if s.lokal else 0.7) + quer * 0.12 + Vector3.UP * (tief + 0.10 * stoss * sin(stoss * 9.0))
	n.global_rotation = Vector3(0.25 * stoss, s.gier + PI, 0.18 * stoss * sin(stoss * 14.0))
	n.scale = Vector3.ONE * (1.0 + 0.12 * stoss)

func _nahes() -> int:
	var ich := welt.ich
	if ich.ort.distance_to(tisch.position) > NAH + 1.6:
		return -1
	var bester := -1
	var gut := 0.86
	for k in 6:
		if _hat.values().has(k):
			continue
		var w := TAU * k / 6.0 + PI
		var hin := tisch.position + Vector3(sin(w) * KRANZ, 1.25, cos(w) * KRANZ) - ich.auge()
		if hin.normalized().dot(ich.blick()) > gut:
			gut = hin.normalized().dot(ich.blick())
			bester = k
	return bester

func aufforderung() -> String:
	if _hat.has(welt.ich.id):
		return "Linke Maustaste: spielen. Es gibt keinen falschen Ton" if f.t < LIED + 14.0 else ""
	var k := _nahes()
	return "E: %s nehmen" % NAMEN[k] if k >= 0 else "Zum Tisch: Nehmt euch ein Instrument" if f.t > 5.0 and f.t < 60.0 else ""

func benutzen() -> bool:
	var k := _nahes()
	if k >= 0 and not _hat.has(welt.ich.id):
		f.sagen("nimmt", k)
	return true

func gesagt(wer: int, was: String, wert: Variant) -> void:
	match was:
		"nimmt":
			if _hat.has(wer) or _hat.values().has(int(wert)):
				return
			_hat[wer] = int(wert)
			_schwung[int(wert)] = 1.0
			Klang.spiele("schlaflied_mitspiel_%d_0" % int(wert), tisch.position, 1.0, 0.8)
		"ton":
			var k: int = _hat.get(wer, -1)
			var s: Spieler = welt.spieler.get(wer)
			if k < 0 or s == null:
				return
			_schwung[k] = 1.0
			if s.lokal:
				Klang.spiele_flach("schlaflied_mitspiel_%d_%d" % [k, int(wert)])
			else:
				Klang.spiele("schlaflied_mitspiel_%d_%d" % [k, int(wert)], s.auge())
			_note(s.auge() + s.blick() * 1.6 + Vector3.DOWN * 0.2, FARBEN[k])

## Jeder Ton lässt eine kleine Note aufsteigen.
func _note(o: Vector3, farbe: Color) -> void:
	var n := RockoPlatzhalter.eigen(self, WurmPlatzhalter.note(randi() % 3, true), WurmPlatzhalter.farbstoff(farbe, 0.4, 0.8), o)
	n.scale = Vector3.ONE * 0.22
	var t := create_tween().set_parallel()
	t.tween_property(n, "position", o + Vector3(randf_range(-0.8, 0.8), 2.6, randf_range(-0.9, -0.2)), 1.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	t.tween_property(n, "rotation", Vector3(0, randf_range(-3, 3), 0.4), 1.7)
	t.tween_property(n, "scale", Vector3.ONE * 0.01, 0.5).set_delay(1.2)
	t.chain().tween_callback(n.queue_free)

func packen() -> Dictionary:
	return {"hat": _hat}

func auspacken(d: Dictionary) -> void:
	_hat = d["hat"]

func enden() -> void:
	f.glas.deckel_auf = 0.0
	f.ausguck.stoff().set_shader_parameter("mitte", load("res://assets/texturen/muttis_kueche_mitte.webp"))
