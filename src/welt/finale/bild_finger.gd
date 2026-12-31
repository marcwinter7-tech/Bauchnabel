class_name BildFinger
extends Finalebild
## Bild 4: Der Finger. Der Ring platzt aus dem Nabel, rollt den Bauch hinunter und bleibt dreimal an Haaren hängen.
## Dann kommt der Finger, der in jeder Schicht gesucht hat, und diesmal läuft man ihm entgegen: Ring heben, zielen, Pling.

enum P {FLUG, ROLLT, SUCHT, STECKT}

const FLUG_S := 2.6
const WEG := [Vector2(-4.5, 21.2), Vector2(-9.0, 19.8), Vector2(-13.6, 18.8), Vector2(-17.8, 19.2), Vector2(-20.0, 21.6)] # am Rand entlang, am Lager vorbei auf die freie Wiese
const WEG_M := 17.0
const HAKT_BEI := [0.30, 0.58, 0.82]  # hier hängt er an einem Haar fest
const HAKT_VON_SELBST_S := 9.0
const SCHIEBEN_NAH := 5.6
const HEBEN_NAH := 6.4
const TASTET_S := 5.2                 # ein Griff von oben herunter und wieder hinauf
const HOCH := 13.0                    # so hoch wartet die Fingerspitze
const ZIEL_M := 2.3                   # so genau muss der Ring darunter liegen
const RING_HOCH := 1.7
const HALBMESSER := 4.5
const PLING_STILLE := 2.4

var phase := P.FLUG
var uhr := 0.0
var ring: Node3D
var klein := KleinerFussel.new()
var finger := Riesenfinger.new()
var s_weg := 0.0                      # 0 bis 1 auf dem Weg
var _tempo := 0.0
var _hakt := -1.0
var _haken_nr := 0
var _schieber: Dictionary = {}        # Spieler -> Restzeit
var _heber: Dictionary = {}
var _senden := 0.0
var _roll := 0.0
var _lage := Vector2.ZERO             # Ring in der Fingerphase
var _hub := 0.0
var _hub_v := 0.0
var _griff := 0                       # der wievielte Griff
var _griff_uhr := -2.5
var _ziel := Vector2.ZERO
var _ziel_alt := Vector2.ZERO
var _kreis := Vector2.ZERO            # wo ich am Ring stehe, von seiner Mitte aus
var _steckt_y := 0.0
var _kipp := Feder.new(60.0, 7.0)
var _gold := OmniLight3D.new()
var _wald_vorher: Dictionary = {}     # MultiMesh -> Puffer, wie er war

func beginnen() -> void:
	f.blende.farbe(Color("fff2d8"), 0.0, 1.8)
	f.orchester = 10
	ring = Modelle.laden("ehering")
	(ring.find_child("Kollision", true, false) as Node3D).visible = false
	add_child(ring)
	_gold.light_color = Color("ffc877")
	_gold.light_energy = 1.4
	_gold.omni_range = 9.0
	ring.add_child(_gold)
	add_child(klein)
	klein.muetze_auf(true)
	add_child(finger)
	finger.visible = false
	var w := WEG[0] as Vector2
	var p := w + Vector2(4.2, 1.6) + Vector2(1.2, 0.2) * mein_platz()
	hinsetzen(_boden(p), _boden(w) + Vector3.UP * 3.0)
	welt.haarfeld.raeumen(_boden(WEG[4]), 14.0) # Ring und Finger sollen frei zu sehen sein
	welt.haarfeld.raeumen(_boden(WEG[2]), 6.0)
	_wald_oeffnen(WEG[4], 13.0)
	Klang.spiele_flach("plopp_gross", 0.7)
	Klang.spiele_flach("milben_hey")
	for k in 6:
		welt.effekte.zeigen("konfetti", _boden(Vector2(randf_range(-9, 3), randf_range(20.5, 23))) + Vector3.UP * 2.0)
	welt.ich.wackeln(1.2)

## Am Ziel beginnt schon der ferne Haarwald. Seine Halme gehören keinem Haarfeld, für dieses Bild legen sie sich flach.
func _wald_oeffnen(o: Vector2, weit: float) -> void:
	for m in welt.kulisse.find_children("*", "MultiMeshInstance3D", true, false):
		var mm := (m as MultiMeshInstance3D).multimesh
		if mm == null or _wald_vorher.has(mm) or mm.transform_format != MultiMesh.TRANSFORM_3D:
			continue
		var ort := (m as Node3D).global_position
		var b := mm.get_aabb()
		if not Rect2(ort.x + b.position.x, ort.z + b.position.z, b.size.x, b.size.z).grow(weit).has_point(o):
			continue
		var puffer := mm.buffer
		if puffer.is_empty():          # ohne Anzeige gibt es keine Bilddaten
			return
		var breit := puffer.size() / mm.instance_count
		var neu := puffer.duplicate()
		for i in mm.instance_count:
			var a := i * breit
			if Vector2(ort.x + puffer[a + 3], ort.z + puffer[a + 11]).distance_squared_to(o) < weit * weit:
				for k: int in [0, 1, 2, 4, 5, 6, 8, 9, 10]:
					neu[a + k] = 0.0
		_wald_vorher[mm] = puffer
		mm.buffer = neu

func _boden(p: Vector2) -> Vector3:
	return Vector3(p.x, welt.gelaende.hoehe(p.x, p.y), p.y)

func _punkt(u: float) -> Vector2:
	var x := clampf(u, 0.0, 1.0) * (WEG.size() - 1)
	var k := mini(int(x), WEG.size() - 2)
	var r := x - k
	return (WEG[k] as Vector2).cubic_interpolate(WEG[k + 1], WEG[maxi(k - 1, 0)], WEG[mini(k + 2, WEG.size() - 1)], r)

func _phase(p: P) -> void:
	phase = p
	uhr = 0.0

func schritt(dt: float) -> void:
	uhr += dt
	_kipp.schritt(dt)
	for wer: int in _schieber.keys():
		_schieber[wer] -= dt
		if _schieber[wer] <= 0.0: _schieber.erase(wer)
	for wer: int in _heber.keys():
		_heber[wer] -= dt
		if _heber[wer] <= 0.0: _heber.erase(wer)
	match phase:
		P.FLUG: _flug()
		P.ROLLT: _rollen(dt)
		P.SUCHT: _suchen(dt)
		P.STECKT: _stecken(dt)
	_klein_laeuft(dt)

func _v(x: float, z: float) -> Vector3:
	return Vector3.UP * welt.gelaende.versatz(x, z)

## Aus dem Nabel in einem Bogen auf den Rand, hochkant
func _flug() -> void:
	var u := clampf(uhr / FLUG_S, 0.0, 1.0)
	var ziel := _boden(WEG[0]) + Vector3.UP * HALBMESSER
	var p := Vector3(-1.0, -2.0, 5.0).lerp(ziel, u) + Vector3.UP * sin(u * PI) * 11.0
	ring.transform = Transform3D(Basis(Vector3.UP, 0.6) * Basis(Vector3.BACK, u * TAU + PI * 0.5), p)
	if u >= 1.0:
		_phase(P.ROLLT)
		Klang.spiele("ring_tiefer_ton", ring.position, 1.0)
		Klang.spiele("rums", ring.position, 0.8, 0.7)
		welt.ich.wackeln(1.4)
		welt.effekte.zeigen("staub", _boden(WEG[0]))
		welt.hinweis.emit("Er rollt weg! Hinterher!")

func _rollen(dt: float) -> void:
	var hakt := _hakt >= 0.0
	var schub := minf(2.0, _schieber.size())
	var ich := welt.ich
	if _am_ring(SCHIEBEN_NAH) and (ich.steuerung.benutzen or ich.laufwunsch.length() > 0.5):
		_senden -= dt
		if _senden <= 0.0:
			_senden = 0.25
			f.sagen("schiebt")
	if hakt:
		_hakt += dt * (1.0 + 6.0 * schub)
		_tempo = 0.0
		_kipp.stoss(Vector3(0, 0, sin(uhr * 9.0)) * dt * (1.0 + 3.0 * schub))
		if _hakt > HAKT_VON_SELBST_S and Spiel.bin_gastgeber():
			f.sagen("frei", _haken_nr)
	else:
		_tempo = move_toward(_tempo, 0.05 + 0.022 * schub, dt * 0.05)
		s_weg = minf(1.0, s_weg + _tempo * dt)
		_roll += _tempo * dt * WEG_M / HALBMESSER
		if _haken_nr < HAKT_BEI.size() and s_weg >= HAKT_BEI[_haken_nr]:
			_hakt = 0.0
			s_weg = HAKT_BEI[_haken_nr]
			Klang.spiele("haar_knickt", ring.position, 0.6)
			Klang.spiele("ring_antwort_%d" % (_haken_nr * 2), ring.position)
			_kipp.stoss(Vector3(0, 0, 2.2))
			if _haken_nr == 0:
				welt.hinweis.emit("Er hängt an einem Haar. Schiebt ihn an!")
	Klang.schleife("ring_rollt", clampf(_tempo * 16.0, 0.0, 1.0) * clampf(1.3 - ich.ort.distance_to(ring.position) / 34.0, 0.15, 1.0), 0.8 + _tempo * 4.0)
	var p := _punkt(s_weg)
	var hin := (_punkt(minf(1.0, s_weg + 0.02)) - _punkt(maxf(0.0, s_weg - 0.02))).normalized()
	var umfallen := smoothstep(0.965, 1.0, s_weg) # am Ende taumelt er wie eine Münze und legt sich hin
	var o := _boden(p)
	var achse := Vector3(hin.y, 0, -hin.x) # Rad: Achse quer zur Fahrt
	var b := Basis(Vector3(hin.x, 0, hin.y), _kipp.x.z * 0.10 + sin(uhr * 1.7) * 0.05) * Basis(achse, _roll) * Basis(Quaternion(Vector3.UP, achse))
	if umfallen > 0.0:
		b = b.orthonormalized().slerp(Basis(Vector3.UP, 0.4), umfallen)
	ring.transform = Transform3D(b, o + Vector3.UP * lerpf(HALBMESSER, 0.62, umfallen) + _v(p.x, p.y))
	if randf() < dt * 14.0 and _tempo > 0.02:
		welt.effekte.zeigen("staub", o)
		welt.fusselfeld.stossen(o, 3.0, Vector3(hin.x, 0.5, hin.y) * 5.0)
	if s_weg >= 1.0:
		_sucht_an()

func _sucht_an() -> void:
	_phase(P.SUCHT)
	Klang.schleife("ring_rollt", 0.0)
	Klang.spiele("ring_antwort_5", ring.position)
	_lage = WEG[4]
	_ziel = _lage + Vector2(3.0, -5.0)
	_ziel_alt = _ziel
	finger.visible = true
	_gold.omni_range = 26.0               # von unten sieht man den Finger nur im Schein des Rings
	_gold.light_energy = 4.0
	finger.stellen(_boden(_ziel) + Vector3.UP * 60.0)
	Klang.spiele_flach("finger_kommt")
	f.orchester = 4
	welt.hinweis.emit("Der Finger! Wie in jeder Schicht. Aber diesmal habt ihr, was er sucht.")

func _am_ring(weit: float) -> bool:
	var d := welt.ich.ort - ring.position
	return Vector2(d.x, d.z).length() < weit and absf(d.y) < 7.0

func _suchen(dt: float) -> void:
	var ich := welt.ich
	# --- heben und tragen
	var hebt := ich.steuerung.benutzen and (_kreis != Vector2.ZERO or _am_ring(HEBEN_NAH)) and uhr > 1.0
	if hebt:
		if _kreis == Vector2.ZERO:
			var d := Vector2(ich.ort.x, ich.ort.z) - _lage
			_kreis = d.normalized() * (HALBMESSER + 0.55)
			ich.sitzt = true
			ich.kopfstoss(Vector3(0, -0.9, 0))
		_senden -= dt
		if _senden <= 0.0:
			_senden = 0.12
			var vorn := Vector3(-sin(ich.gier), 0, -cos(ich.gier))
			var w := vorn * ich.steuerung.laufen.y + Vector3(-vorn.z, 0, vorn.x) * ich.steuerung.laufen.x
			f.sagen("hebt", Vector2(w.x, w.z).limit_length(1.0))
	elif _kreis != Vector2.ZERO:
		_loslassen()
	var schub := Vector2.ZERO
	for wer: int in _wuensche.keys():
		if _heber.has(wer):
			schub += _wuensche[wer]
	var hilft := uhr > float(Urnest.zahlen(Spiel.bal)["finale"]["finger_nach_s"])
	_lage += schub.limit_length(1.0) * 2.6 * dt
	_lage = WEG[4] + (_lage - WEG[4]).limit_length(5.0)
	var soll := RING_HOCH if not _heber.is_empty() or hilft else 0.0
	_hub_v += ((soll - _hub) * 46.0 - _hub_v * 8.5) * dt
	_hub += _hub_v * dt
	if _kreis != Vector2.ZERO:
		var o := _lage + _kreis
		ich.ort = _boden(o)
	var schwank := _kipp.x
	ring.transform = Transform3D(Basis.from_euler(Vector3(0.05 * sin(uhr * 2.1) * _hub + schwank.x * 0.1, 0.4, 0.04 * cos(uhr * 1.7) * _hub)), _boden(_lage) + Vector3.UP * (0.62 + _hub) + _v(_lage.x, _lage.y))
	# --- der Finger tastet
	_griff_uhr += dt
	if _griff_uhr >= TASTET_S:
		_griff_uhr = 0.0
		if Spiel.bin_gastgeber():
			_griff += 1
			var daneben: float = [4.6, 3.2, 2.4, 1.4, 0.6, 0.0][mini(_griff, 5)] if not hilft else 0.0
			var w := randf() * TAU
			f.sagen("tastet", [_griff, _lage + Vector2(sin(w), cos(w)) * daneben])
	var u := clampf(_griff_uhr / TASTET_S, 0.0, 1.0)
	var xz := _ziel_alt.lerp(_ziel, smoothstep(0.0, 0.42, u))
	var runter := smoothstep(0.36, 0.60, u) * (1.0 - smoothstep(0.78, 1.0, u))
	var h := lerpf(HOCH, 0.4, runter) if uhr > 2.8 else lerpf(60.0, HOCH, smoothstep(0.0, 2.8, uhr))
	var tippt := 0.35 * absf(sin(uhr * 5.5)) * runter # er tastet mit der Kuppe
	finger.stellen(_boden(xz) + Vector3.UP * (h + tippt) + _v(xz.x, xz.y))
	if _griff_uhr >= TASTET_S * 0.6 and _griff_uhr - dt < TASTET_S * 0.6 and uhr > 3.0:
		# der erste Griff geht immer daneben, damit man sieht, was der Finger vorhat
		if Spiel.bin_gastgeber() and _griff > 0 and _hub > RING_HOCH * 0.55 and xz.distance_to(_lage) < ZIEL_M:
			f.sagen("steckt", [_lage, uhr])
		else:
			Klang.spiele("rums", _boden(xz), 1.1, 0.7)
			welt.effekte.zeigen("staub", _boden(xz))
			ich.wackeln(1.1)
			_kipp.stoss(Vector3(1.6, 0, 0))

var _wuensche: Dictionary = {}

func _loslassen() -> void:
	_kreis = Vector2.ZERO
	welt.ich.sitzt = false

func _stecken(dt: float) -> void:
	var o := _boden(_lage) + _v(_lage.x, _lage.y)
	# Der Ring gleitet auf den Finger, dann steht alles still.
	var drauf := smoothstep(0.0, 0.55, uhr)
	var hoch := smoothstep(6.2, 11.0, uhr)
	var krumm := smoothstep(PLING_STILLE + 0.5, PLING_STILLE + 1.6, uhr) * (1.0 - smoothstep(5.0, 6.2, uhr))
	var y := lerpf(0.4, 0.1, drauf) + hoch * hoch * 75.0
	finger.kruemmen(krumm)
	finger.stellen(Vector3(o.x, o.y + y, o.z))
	var am := lerpf(_steckt_y, 7.4, drauf) # so weit rutscht er bis unters Pflaster
	ring.transform = finger.am_finger(am)
	if uhr < PLING_STILLE:
		Einstellungen.verstummen(1.0)
	else:
		Einstellungen.verstummen(1.0 - smoothstep(PLING_STILLE, PLING_STILLE + 1.4, uhr))
	if uhr >= 3.4 and uhr - dt < 3.4:
		klein.quiek(1.4)
		klein.huepfen(1.4)
		Klang.spiele_flach("milben_hey", 1.1)
	if uhr >= 6.0 and uhr - dt < 6.0:
		Klang.spiele_flach("sturm", 1.3, 0.3)
	if uhr > 12.0 and Spiel.bin_gastgeber():
		f.weiter()

## Er läuft mit seinen kurzen Beinen hinter dem Ring her.
func _klein_laeuft(dt: float) -> void:
	var ziel := Vector2.ZERO
	if phase in [P.FLUG, P.ROLLT]:
		ziel = _punkt(maxf(0.0, s_weg - 0.16)) + Vector2(1.6, 1.2)
	else:
		ziel = _lage + Vector2(5.6, 1.8)
	var o := Vector2(klein.position.x, klein.position.z)
	if klein.position == Vector3.ZERO:
		o = ziel
	var hin := ziel - o
	var v := hin.limit_length(3.2 * dt)
	o += v
	var laeuft := hin.length() > 0.3
	klein.position = _boden(o) + _v(o.x, o.y) + Vector3.UP * (absf(sin(f.t * 11.0)) * 0.13 if laeuft else 0.0)
	var schau := hin if laeuft else Vector2(ring.position.x, ring.position.z) - o
	klein.rotation.y = lerp_angle(klein.rotation.y, atan2(schau.x, schau.y), 1.0 - exp(-dt * 7.0))
	if klein._ruhe != "stehen":
		klein.ruhe("stehen")

func gesagt(wer: int, was: String, wert: Variant) -> void:
	match was:
		"schiebt":
			_schieber[wer] = 0.45
		"frei":
			if _hakt >= 0.0 and int(wert) == _haken_nr:
				_hakt = -1.0
				_haken_nr += 1
				_tempo = 0.07
				Klang.spiele("haar_weg", ring.position, 0.7)
				Klang.spiele("ring_antwort_%d" % (_haken_nr * 2), ring.position)
				welt.effekte.zeigen("schnipsel", ring.position)
		"hebt":
			if not _heber.has(wer):
				Klang.spiele("hauruck", ring.position, 1.05, 0.7)
				_kipp.stoss(Vector3(0.8, 0, 0))
			_heber[wer] = 0.4
			_wuensche[wer] = wert
		"tastet":
			_griff = int(wert[0])
			_ziel_alt = _ziel
			_ziel = wert[1]
			_griff_uhr = 0.0
			if _griff > 1:
				Klang.spiele_flach("finger_kommt", 1.35, 0.25)
		"steckt":
			_lage = wert[0]
			_steckt_y = _hub
			_phase(P.STECKT)
			_loslassen()
			f.orchester = 0
			Klang.alle_schleifen_aus()
			Klang.spiele_flach("ring_pling")
			welt.ich.kopfstoss(Vector3(0, 0.8, 0))
			finger.wind.emitting = false

func aufforderung() -> String:
	if phase == P.ROLLT and _hakt >= 0.0 and _am_ring(SCHIEBEN_NAH + 1.0):
		return "E halten: anschieben"
	if phase == P.SUCHT and uhr > 1.0:
		if _kreis != Vector2.ZERO:
			return "Unter den Finger tragen und halten!"
		return "E halten: Ring aufheben und dem Finger entgegen" if _am_ring(HEBEN_NAH) else ""
	return ""

func ziel() -> String:
	if phase == P.ROLLT and _hakt >= 0.0:
		return "Der Ring hakt: anschieben!"
	return "Zum Ring!" if phase == P.SUCHT and uhr > 1.0 and _kreis == Vector2.ZERO else ""

func wohin() -> Variant:
	return ring.position

func benutzen() -> bool:
	return phase in [P.ROLLT, P.SUCHT] and _am_ring(HEBEN_NAH)

func packen() -> Dictionary:
	return {"phase": phase, "s": s_weg, "nr": _haken_nr, "uhr": uhr, "lage": _lage}

func auspacken(d: Dictionary) -> void:
	s_weg = d["s"]
	_haken_nr = d["nr"]
	if int(d["phase"]) >= P.SUCHT:
		s_weg = 1.0
		_sucht_an()
		_lage = d["lage"]
		uhr = d["uhr"]
	elif int(d["phase"]) == P.ROLLT:
		_phase(P.ROLLT)

func enden() -> void:
	for mm: MultiMesh in _wald_vorher:
		mm.buffer = _wald_vorher[mm]
	_wald_vorher.clear()
	_loslassen()
	Einstellungen.verstummen(0.0)
	Klang.schleife("ring_rollt", 0.0)
