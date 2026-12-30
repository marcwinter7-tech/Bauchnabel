class_name Wurmschleife
extends Node3D
## Das Ende von Schicht 16. Alle kurbeln den Ohrwurm dreimal rückwärts um die Säule, bis er eine große Schleife ist.
## Dann wird es still. Jemand zieht an den Enden, die Luft geht hinaus, und das Lied läuft zum ersten Mal richtig herum.

enum S {WARTET, KURBELN, ZWICK, STILL, ZIEHEN, LUFT, GLAS, FERTIG}

const TEMPO := 5.2                    # m/s, so schnell läuft er die Leuchtspur entlang
const DANEBEN := 0.35                 # so viel davon bleibt, wenn man woandershin schaut
const TRIFFT_GRAD := 70.0
const HILFE := 1.6
const ZWICK_S := 2.6
const STILL_S := 9.0
const ZIEHT_S := 2.6
const ZIEHT_NOCH_S := 0.4
const VON_SELBST_S := 25.0
const LUFT_S := 9.0
const GLAS_S := 15.0
const KREISE := [[11.6, 0.0], [8.0, 0.0], [6.9, 5.4]] # je Runde Abstand zur Säule und Höhe: außen herum, unter sich durch, oben darüber
const PUNKTE := 14
const BOGEN := Vector3(0.0, 6.4, 9.0) # Mitte der Schleife über dem Boden
const FORM := [Vector3(3.9, -4.4, 1.4), Vector3(2.4, -2.4, 1.6), Vector3(0.4, -0.2, 1.7), Vector3(-2.4, 1.7, 1.0), Vector3(-5.4, 3.1, 0.0), Vector3(-7.4, 1.1, -0.3), Vector3(-5.2, -1.2, 0.0), Vector3(-2.2, -0.4, 0.6),
	Vector3(0.2, 0.2, 0.9), Vector3(2.6, -0.4, 0.6), Vector3(5.4, -1.2, 0.0), Vector3(7.4, 1.1, -0.3), Vector3(5.4, 3.1, 0.0), Vector3(2.4, 1.8, 1.0), Vector3(-0.5, -0.4, 1.7), Vector3(-3.0, -3.9, 1.5)]
const GLAS := Vector3(0.0, 0.0, 7.4)

var welt: Welt
var hoehle: Wurmhoehle
var stand := S.WARTET
var uhr := 0.0
var weg := 0.0                        # so weit ist sein Hinterteil auf der Spur, in Metern
var _anfang_winkel := 0.0
var _seit := 0.0                      # wie lange schon gekurbelt wird
var _von := PackedVector3Array()      # wo er vorher lag
var _knoten := PackedVector3Array()   # so lag er, als die Luft hinausging
var _start := Vector3.ZERO
var _zieher: Dictionary = {}
var _zug := 0.0
var _spur: MultiMeshInstance3D
var _glas: Node3D
var _milbe: Node3D
var _abgleich := 0.0
var _melden := 0.0
var _landet := false

func aufbauen(w: Welt, h: Wurmhoehle, d: Dictionary) -> void:
	welt = w
	hoehle = h
	name = "Wurmschleife"
	auspacken(d)
	if Spiel.stand.unten_offen():
		stand = S.FERTIG
		hoehle.figur.visible = false

func packen() -> Dictionary:
	return {"weg": snappedf(weg, 0.1), "winkel": snappedf(_anfang_winkel, 0.001), "stand": stand}

## Beim Laden beginnt sie mit den geschafften Runden wieder beim Kurbeln. Wer dazukommt, übernimmt den Stand der anderen.
func auspacken(d: Dictionary) -> void:
	weg = float(d.get("weg", 0.0))
	_anfang_winkel = float(d.get("winkel", 0.0))

func laeuft() -> bool:
	return stand != S.WARTET and stand != S.FERTIG

func fertig() -> bool:
	return stand >= S.GLAS

func offen() -> bool:
	return stand == S.KURBELN

func fuehrt() -> bool:
	return stand != S.WARTET

func stumm() -> bool:
	return stand > S.KURBELN

func miene() -> String:
	match stand:
		S.KURBELN: return "stolz" if not hoehle.gekurbelt() else "schielen"
		S.ZWICK: return "staunen"
		S.STILL: return "staunen" if uhr < 3.0 else "lauschen" if uhr < 6.0 else "traurig"
		S.ZIEHEN: return "traurig"
		S.LUFT: return "staunen" if uhr < 4.0 else "muede"
		S.GLAS: return "lauschen" if uhr < 5.5 else "schlafen"
	return ""

func aufforderung() -> String:
	if stand == S.KURBELN:
		var runde := mini(3, 1 + int(weg / _laenge() * 3.0))
		if welt.ich.werkzeug == "spieluhr" or not Spiel.frei("gegenmelodie"):
			return "Dreimal rückwärts um die Säule!  Runde %d von 3" % runde
		return "Spieluhr nehmen (2) und kurbeln!  Runde %d von 3" % runde
	if stand == S.ZIEHEN:
		return "E halten: Vorsichtig ziehen" if _ende_nah(welt.ich.ort) else "Jemand muss an einem Ende ziehen."
	return ""

func benutzen() -> bool:
	if stand == S.ZIEHEN and _ende_nah(welt.ich.ort):
		zieht.rpc_id(1)
		return true
	return false

@rpc("any_peer", "call_local", "unreliable_ordered")
func zieht() -> void:
	_zieher[welt._absender()] = ZIEHT_NOCH_S

func _boden() -> float:
	return -welt.schichtwelt.thema.tiefe + 1.0

func _mitte() -> Vector3:
	return BOGEN + Vector3.UP * _boden()

## Kopf und Hinterteil hängen links und rechts bis fast auf den Boden.
func _ende_nah(p: Vector3) -> bool:
	for k: int in [0, 15]:
		var e: Vector3 = _mitte() + FORM[k]
		if Vector2(p.x - e.x, p.z - e.z).length() < 3.6 and p.y < _boden() + 6.0:
			return true
	return false

# ---------- Die Spur ----------

static func _laenge() -> float:
	var l := 0.0
	for k: Array in KREISE:
		l += TAU * float(k[0])
	return l

## Ort auf der Leuchtspur. Vor null liegt er noch auf seinem alten Kreis.
func _punkt(m: float) -> Vector3:
	var winkel := 0.0
	var r: float = KREISE[0][0]
	var y := 0.0
	var rest := m
	if m <= 0.0:
		winkel = m / r
	else:
		for k in KREISE.size():
			var um: float = TAU * float(KREISE[k][0])
			var teil := clampf(rest / um, 0.0, 1.0)
			winkel += teil * TAU
			if teil < 1.0 or k == KREISE.size() - 1:
				var vor: Array = KREISE[maxi(0, k - 1)]
				var sanft := smoothstep(0.0, 0.3, teil)
				r = lerpf(vor[0], KREISE[k][0], sanft)
				y = lerpf(vor[1], KREISE[k][1], sanft)
				break
			rest -= um
	var a := _anfang_winkel + winkel
	return Vector3(sin(a) * r, _boden() + y, cos(a) * r)

func gekurbelt(_wer: int, ziel: Vector3, sekunden: float) -> void:
	if not Spiel.bin_gastgeber() or stand != S.KURBELN:
		return
	var soll := _punkt(weg + 5.0)
	var trifft := absf(angle_difference(atan2(ziel.x, ziel.z), atan2(soll.x, soll.z))) < deg_to_rad(TRIFFT_GRAD)
	weg += sekunden * TEMPO * (1.0 if trifft else DANEBEN) / maxi(1, welt.spieler.size())

# ---------- Ablauf ----------

func _process(dt: float) -> void:
	uhr += dt
	for wer: int in _zieher.keys():
		_zieher[wer] -= dt
		if _zieher[wer] <= 0.0:
			_zieher.erase(wer)
	var gastgeber := Spiel.bin_gastgeber()
	match stand:
		S.WARTET:
			if gastgeber and Spiel.laeuft and Spiel.ist_bereit() and not Spiel.stand.unten_offen() and hoehle.auftritt <= 0.0 and not welt.kitzel.lacht() and not hoehle.ereignisse.laeuft() and not welt.takt.droppt():
				if weg <= 0.0:
					_anfang_winkel = atan2(hoehle.hinterteil().x, hoehle.hinterteil().z)
				_beginnt.rpc(_anfang_winkel, weg)
		S.KURBELN:
			_seit += dt
			var z: Dictionary = Ohrwurm.zahlen(Spiel.bal)["schleife"]
			if gastgeber:
				if _seit > float(z["hilfe_nach_s"]) or not Spiel.frei("gegenmelodie") and _seit > 6.0:
					weg += dt * TEMPO * 0.5
				if _seit > float(z["hoechstens_s"]):
					weg += dt * TEMPO * HILFE
				_melden -= dt
				if Netz.verbunden and _melden <= 0.0:
					_melden = 0.2
					_weit.rpc(weg)
				if weg >= _laenge():
					_naechster.rpc(S.ZWICK)
			_spur_zeigen()
		S.ZWICK:
			if gastgeber and uhr > ZWICK_S:
				_naechster.rpc(S.STILL)
		S.STILL:
			if gastgeber and uhr > STILL_S:
				_naechster.rpc(S.ZIEHEN)
		S.ZIEHEN:
			if not _zieher.is_empty() or uhr > VON_SELBST_S:
				_zug += dt
			if gastgeber:
				_melden -= dt
				if Netz.verbunden and _melden <= 0.0:
					_melden = 0.2
					_gezogen.rpc(_zug)
				if _zug > ZIEHT_S:
					_naechster.rpc(S.LUFT)
		S.LUFT:
			if gastgeber and uhr > LUFT_S:
				_naechster.rpc(S.GLAS)
		S.GLAS:
			_glas_schritt()
			if gastgeber and uhr > GLAS_S:
				_naechster.rpc(S.FERTIG)

@rpc("authority", "call_remote", "unreliable_ordered")
func _weit(m: float) -> void:
	weg = m

@rpc("authority", "call_remote", "unreliable_ordered")
func _gezogen(s: float) -> void:
	_zug = s

@rpc("authority", "call_local", "reliable")
func _beginnt(winkel: float, m: float) -> void:
	_anfang_winkel = winkel
	weg = m
	_von = hoehle.orte.duplicate()
	_betreten(S.KURBELN)
	hoehle._winker.einig = true
	Klang.spiele_flach("menge_jubel_gross", 1.0, 0.6)
	Klang.wurm.neues()
	welt.hinweis.emit("Die Säule ist kahl. Der Ohrwurm singt sein großes Finale! Kurbelt ihn dreimal darum herum.")
	for k in 6:
		var a := k * TAU / 6.0
		welt.effekte.zeigen("konfetti", Vector3(sin(a) * 8.0, _boden() + 5.0, cos(a) * 8.0))

@rpc("authority", "call_local", "reliable")
func _naechster(s: S) -> void:
	_betreten(s)

func _betreten(s: S) -> void:
	if s != S.KURBELN:
		_von = hoehle.orte.duplicate()
	stand = s
	uhr = 0.0
	match s:
		S.KURBELN:
			_seit = 0.0
		S.ZWICK:
			if _spur:
				_spur.visible = false
			welt.takt.stumm = true
			Klang.spiele("schleife_zwick", _mitte())
		S.STILL:
			for k in 4:
				get_tree().create_timer(0.8 + k * 1.9).timeout.connect(_tropfen)
			get_tree().create_timer(4.2).timeout.connect(func() -> void:
				if is_inside_tree():
					hoehle.figur.singt(0.6)
					Klang.spiele("wurm_la_fragend", hoehle.kopf())
					welt.hinweis.emit("„… la?“"))
		S.ZIEHEN:
			_zug = 0.0
		S.LUFT:
			_knoten = _von
			_start = _von[0] if _von.size() == 16 else _mitte()
			Klang.spiele_flach("luft_raus")
			Klang.spiele_flach("lachen_nah", 1.0, 0.7)
			welt.hinweis.emit("Pffffffffffffft!")
			get_tree().create_timer(5.0).timeout.connect(func() -> void:
				if is_inside_tree():
					welt.hinweis.emit("Das Lied. Diesmal richtig herum."))
		S.GLAS:
			_glas_bauen()
			Klang.spiele_flach("waben_schlaflied")
			hoehle.waben.abstuerzen()
			for k in hoehle.waben.liste.size():
				hoehle.waben.leuchten(k, 1.0)
		S.FERTIG:
			hoehle.figur.visible = false
			welt.takt.stumm = false
			if Spiel.bin_gastgeber():
				welt.durchbruch()

func _tropfen() -> void:
	if is_inside_tree() and stand == S.STILL:
		var a := randf() * TAU
		Klang.spiele("stille_tropfen", Vector3(sin(a) * 9.0, _boden(), cos(a) * 9.0))

# ---------- Wo er liegt ----------

## Legt die Glieder, solange die Schleife ihn führt.
func stellen(orte: PackedVector3Array, dt: float) -> void:
	var f := hoehle.figur
	if stand == S.WARTET:
		return
	if stand == S.FERTIG:
		return
	var an := smoothstep(0.0, 1.0, clampf(uhr / 2.4, 0.0, 1.0))
	var kette := _flugkette(uhr if stand == S.LUFT else LUFT_S) if stand in [S.LUFT, S.GLAS] else PackedVector3Array()
	for k in 16:
		var soll := orte[k]
		match stand:
			S.KURBELN:
				var m := weg - (15 - k) * hoehle.gang.abstand
				soll = _punkt(m) + Vector3.UP * (Wurmgang.dicke(k) * 0.95)
			S.ZWICK, S.STILL, S.ZIEHEN:
				var zieht_an := 1.0 + 0.5 * clampf(_zug / ZIEHT_S, 0.0, 1.0) if stand == S.ZIEHEN else 1.0
				var p: Vector3 = FORM[k]
				if k in [0, 15]:
					p = p * Vector3(zieht_an, 1.0, zieht_an) - Vector3.UP * 0.2 * (zieht_an - 1.0)
				elif not k in [2, 8, 14]:
					p *= 2.0 - zieht_an # die Schlaufen werden kleiner
				soll = _mitte() + p + Vector3.UP * 0.12 * sin(hoehle._uhr * 1.6 + k * 0.4)
				if stand == S.ZWICK:
					an = smoothstep(0.0, 1.0, clampf(uhr / ZWICK_S, 0.0, 1.0))
			S.LUFT:
				soll = kette[k]
				an = 1.0
			S.GLAS:
				var t := clampf(uhr / 4.5, 0.0, 1.0)
				var rund := Wurmfigur.rolle_legen(0.21, 0.16)
				var hier := kette[k].lerp(_glas_ort() + Vector3.UP * 0.25, smoothstep(0.0, 1.0, t)) + Vector3(sin(t * 9.0) * 1.6, 0, 0) * (1.0 - t)
				soll = hier + rund[k] * Vector3(1, 1, 1) * smoothstep(0.75, 1.0, t)
				an = 1.0
		orte[k] = _von[k].lerp(soll, an) if an < 1.0 and _von.size() == 16 else soll
	match stand:
		S.ZWICK: f.prall = lerpf(1.0, 0.25, smoothstep(0.2, 1.0, uhr / ZWICK_S))
		S.STILL, S.ZIEHEN: f.prall = 0.25
		S.LUFT: f.gross = _klein(uhr)
		S.GLAS:
			f.gross = 0.035
			f.prall = 0.9
	hoehle._boden.fill(_boden())
	_abgleich += dt

## Wie ein losgelassener Luftballon: dreimal durch die Höhle, erst wild, dann immer langsamer
func _flug(t: float) -> Vector3:
	var s := clampf(t / LUFT_S, 0.0, 1.0)
	var a := 0.4 + 6.0 * TAU * (1.0 - pow(1.0 - s, 1.9)) * 0.62
	var r := 9.6 + 3.2 * sin(a * 2.3) * (1.0 - s) - 1.5 * s
	var y := 7.0 + 5.5 * sin(a * 1.7 + 0.6) * (1.0 - s) + 1.0 * s
	return Vector3(sin(a) * r, _boden() + maxf(1.2, y), cos(a) * r).lerp(_start, 1.0 - smoothstep(0.0, 0.06, s))

## Alle Glieder auf der Flugbahn, eins hinter dem anderen. Der Rest zieht sich noch aus der alten Schleife heraus.
func _flugkette(t: float) -> PackedVector3Array:
	var abstand := hoehle.gang.abstand * _klein(t) * 0.92
	var aus := PackedVector3Array([_flug(t)])
	var letzter := aus[0]
	var rest := abstand
	var q := 0
	while aus.size() < 16:
		t -= 0.012
		var p := letzter
		if t > 0.0:
			p = _flug(t)
		elif q < _knoten.size():
			p = _knoten[q]
			q += 1
		else:
			break
		var d := letzter.distance_to(p)
		while d >= rest and aus.size() < 16:
			letzter = letzter.lerp(p, rest / d)
			d -= rest
			rest = abstand
			aus.append(letzter)
		rest -= d
		letzter = p
	while aus.size() < 16:
		aus.append(aus[-1])
	return aus

func _klein(t: float) -> float:
	return lerpf(1.0, 0.035, pow(clampf(t / LUFT_S, 0.0, 1.0), 0.7))

# ---------- Leuchtspur und Glas ----------

func _spur_zeigen() -> void:
	if _spur == null:
		_spur = MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = WurmPlatzhalter.note(0)
		mm.instance_count = PUNKTE
		_spur.multimesh = mm
		_spur.material_override = WurmPlatzhalter.farbstoff(Color("ffb648"), 0.4, 0.9)
		_spur.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_spur)
	_spur.visible = true
	for k in PUNKTE:
		var m := weg + 2.4 + (k + fmod(uhr * 1.6, 1.0)) * 1.5
		var g := (1.0 - float(k) / PUNKTE) * (1.0 if m < _laenge() else 0.001)
		_spur.multimesh.set_instance_transform(k, Transform3D(Basis(Vector3.UP, uhr * 1.4 + k).scaled(Vector3.ONE * maxf(g * 0.85, 0.001)), _punkt(m) + Vector3.UP * (1.3 + 0.18 * sin(uhr * 3.0 + k))))

func _glas_ort() -> Vector3:
	return Vector3(GLAS.x, welt.gelaende.hoehe(GLAS.x, GLAS.z) + 1.05, GLAS.z)

## Eine Milbe hält geistesgegenwärtig ein leeres Einmachglas hin.
func _glas_bauen() -> void:
	_glas = WurmPlatzhalter.holen("einmachglas")
	(_glas.find_child("Deckel", true, false) as Node3D).visible = false
	add_child(_glas)
	_milbe = Modelle.laden("milbe_mittel")
	for weg_damit: String in ["Koffer", "Klammer", "Zunge"]:
		(_milbe.find_child(weg_damit, true, false) as Node3D).visible = false
	for hut: Node3D in _milbe.find_children("Hut_*", "Node3D", true, false):
		hut.visible = hut.name == "Hut_nuss"
	_milbe.scale = Vector3.ONE * 1.7
	add_child(_milbe)
	var ap: AnimationPlayer = _milbe.find_child("AnimationPlayer", true, false)
	ap.play("tragen")
	_landet = false

func _glas_schritt() -> void:
	var o := _glas_ort()
	var v := welt.gelaende.versatz(o.x, o.z)
	_glas.position = o + Vector3.UP * v
	_milbe.position = o + Vector3(0, v - 1.05, -0.55)
	if not _landet and uhr > 4.5:
		_landet = true
		Klang.spiele("glas_klappert", o, 1.0, 0.7)
		get_tree().create_timer(1.0).timeout.connect(func() -> void:
			if is_inside_tree():
				hoehle.figur.hickst()
				Klang.spiele("wurm_hick", _glas_ort(), 1.6, 0.6))
		get_tree().create_timer(5.8).timeout.connect(func() -> void:
			if is_inside_tree():
				Klang.spiele_flach("rocko_mutti")
				welt.hinweis.emit("Rocko, von sehr weit oben: „… Mutti?“"))

## In einer späteren Runde ist er schon ausgezogen: Der Boden gibt gleich nach.
func von_selbst() -> void:
	if stand == S.WARTET:
		_betreten(S.FERTIG)
