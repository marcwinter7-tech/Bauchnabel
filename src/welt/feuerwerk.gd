class_name Feuerwerk
extends Node3D
## Eine Rakete im Marmeladenglas neben dem ersten Trichter, in jeder Schicht. E zündet, dann blüht ein Bild am Himmel auf,
## und die Kitzelanzeige springt nach oben. Wer nicht zündet, bekommt sie von einer ungeduldigen Milbe gezündet.

const UNGEDULD_S := 30.0              # so lange nach "bereit" wartet die Milbe noch
const STEIGT_S := 1.5
const BLUEHT_S := 3.4
const FUNKEN := 150
const GROSS_M := 7.5
const HOCH_M := 10.5
const NAH_M := 2.1
const BILDER := ["Milbe", "Herz", "Gitarre", "Fussel"]

var welt: Welt
var gezuendet := 0                    # nur zum Messen
var _wartet := 0.0                    # bis zur nächsten Rakete
var _t := -1.0
var _nr := 0
var _bild: Node3D
var _rakete: Node3D
var _milbe: Node3D
var _funken: MultiMesh
var _funkenbild: MultiMeshInstance3D
var _licht: OmniLight3D
var _mitte := Vector3.ZERO
var _punkte := PackedVector2Array()

func _zahlen() -> Dictionary:
	return Festival.zahlen(Spiel.bal)["feuerwerk"]

static func stelle(t: Vector2, seite: float, weit: float) -> Vector2:
	var hin := -t.normalized() if t.length() > 1.0 else Vector2(0, -1)
	var o := t + hin.rotated(seite) * weit
	return o if o.length() < Masse.rand - 1.5 else o.normalized() * (Masse.rand - 1.5)

func ort() -> Vector3:
	var t := welt.schichtwelt.trichter.liste[0]
	var o := stelle(Vector2(t.x, t.z), 1.75, 3.6)
	return Vector3(o.x, welt.gelaende.hoehe(o.x, o.y), o.y)

func da() -> bool:
	return Spiel.frei("feuerwerk") and not welt.schichtwelt.trichter.liste.is_empty()

func bereit() -> bool:
	return da() and _t < 0.0 and _wartet <= 0.0 and not Spiel.stand.unten_offen()

func nah(p: Vector3) -> bool:
	return bereit() and p.distance_to(ort()) < NAH_M

func _bauen() -> void:
	_bild = FestivalPlatzhalter.bau("rakete")
	add_child(_bild)
	_rakete = _bild.find_child("Rakete", true, false)
	_milbe = Moorereignisse.tanzmilbe(false)
	_milbe.position = Vector3(0.9, 0, 0.2)
	_bild.add_child(_milbe)
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.62
	_funken = MultiMesh.new()
	_funken.transform_format = MultiMesh.TRANSFORM_3D
	_funken.use_colors = true
	_funken.mesh = q
	_funken.instance_count = FUNKEN
	_funkenbild = MultiMeshInstance3D.new()
	_funkenbild.multimesh = _funken
	var s := FestivalPlatzhalter.zuglicht(Color(1, 1, 1))
	s.albedo_texture = Discokugeln.fleckbild()
	s.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	s.vertex_color_use_as_albedo = true
	_funkenbild.material_override = s
	_funkenbild.custom_aabb = AABB(Vector3.ONE * -12.0, Vector3.ONE * 24.0)
	_funkenbild.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_funkenbild.visible = false
	add_child(_funkenbild)
	_licht = OmniLight3D.new()
	_licht.omni_range = 26.0
	_licht.light_energy = 0.0
	add_child(_licht)

func zuenden() -> void:
	_zuenden.rpc_id(1)

@rpc("any_peer", "call_local", "reliable")
func _zuenden() -> void:
	if Spiel.bin_gastgeber() and bereit():
		_los.rpc(randi() % BILDER.size())

@rpc("authority", "call_local", "reliable")
func _los(nr: int) -> void:
	if _bild == null:
		_bauen()
	_wartet = float(_zahlen()["alle_s"])
	_t = 0.0
	_nr = nr
	gezuendet += 1
	_punkte = bild(nr, FUNKEN)
	_mitte = ort() + Vector3.UP * HOCH_M
	_mitte.x *= 0.75
	_mitte.z *= 0.75
	Klang.spiele("rakete_start", ort())

func _process(dt: float) -> void:
	if not da():
		return
	if _bild == null:
		_bauen()
	var o := ort()
	_bild.position = o + Vector3.UP * welt.gelaende.versatz(o.x, o.z)
	_wartet -= dt
	if Spiel.bin_gastgeber() and bereit() and _wartet < -UNGEDULD_S and welt.ich.im_nabel():
		_los.rpc(randi() % BILDER.size())
	_milbe.visible = _wartet < 0.0
	_rakete.visible = _t < STEIGT_S if _t >= 0.0 else _wartet < 6.0
	if _t < 0.0:
		_rakete.position = Vector3.ZERO
		_rakete.rotation = Vector3.ZERO
		return
	var vor := _t
	_t += dt
	if _t < STEIGT_S:
		var s := pow(_t / STEIGT_S, 2.0)
		var hin := _bild.to_local(_mitte)
		_rakete.position = hin * s + Vector3(0.25 * sin(_t * 17.0), 0, 0.25 * cos(_t * 15.0)) * s
		if fmod(_t, 0.08) < dt:
			welt.effekte.zeigen("funken", _rakete.global_position)
	elif vor < STEIGT_S:
		_aufbluehen()
	if _t >= STEIGT_S:
		_funken_zeigen((_t - STEIGT_S) / BLUEHT_S)
	if _t > STEIGT_S + BLUEHT_S:
		_t = -1.0
		_funkenbild.visible = false
		_licht.light_energy = 0.0

func _aufbluehen() -> void:
	Klang.spiele("rakete_blueht_%d" % _nr, _mitte)
	Klang.spiele_flach("menge_ooh", 1.0, 1.0 if welt.schichtwelt.festplatz else 0.5)
	_funkenbild.position = _mitte
	_funkenbild.visible = true
	_licht.position = _mitte
	if welt.schichtwelt.festplatz:
		welt.schichtwelt.festplatz.jubeln(3.0)
	if Spiel.bin_gastgeber():
		welt.kitzel.regel.dazu(welt.kitzel.zahlen(), float(_zahlen()["kitzel"]))

func _funken_zeigen(t: float) -> void:
	var weit := GROSS_M * (1.0 - pow(1.0 - minf(1.0, t * 1.6), 3.0))
	var hell := (1.0 - smoothstep(0.55, 1.0, t)) * lerpf(1.5, 0.85, minf(1.0, t * 5.0)) # erst ein weißer Blitz, dann satte Farbe
	var zu := welt.ich.auge() - _mitte
	var b := Basis(Vector3.UP, atan2(zu.x, zu.z)) # das Bild schaut einen an
	for k in FUNKEN:
		var p := _punkte[k] * weit
		var o := b * Vector3(p.x, p.y, 0.5 * sin(k * 2.4) * weit * 0.16) + Vector3.DOWN * 2.6 * t * t * (0.7 + 0.6 * fmod(k * 0.618, 1.0))
		_funken.set_instance_transform(k, Transform3D(Basis().scaled(Vector3.ONE * (1.0 - 0.4 * t)), o))
		var f := farbe(_nr, k)
		var fl := hell * (0.65 + 0.35 * sin(k * 7.0 + t * 60.0))
		_funken.set_instance_color(k, Color(pow(f.r, 2.6) * fl, pow(f.g, 2.6) * fl, pow(f.b, 2.6) * fl)) # satt, sonst wird es im Leuchten weiß
	_licht.light_color = farbe(_nr, 0)
	_licht.light_energy = 4.0 * hell * (1.0 - t)

static func farbe(nr: int, k: int) -> Color:
	var l: Array = [[Color("ffb25c"), Color("ff7a4a"), Color("fff0c0")], [Color("ff4f86"), Color("ff8fb4"), Color("ffd0e0")], [Color("57c8ff"), Color("ff5fc0"), Color("fff0a0")], [Color("9dff8a"), Color("48e0c8"), Color("ffe27a")]][nr]
	return l[k % 3]

## Das Bild als n Punkte, etwa von -1 bis 1
static func bild(nr: int, n: int) -> PackedVector2Array:
	var aus := PackedVector2Array()
	var kreis := func(m: Vector2, rx: float, ry: float, anzahl: int) -> void:
		for q in anzahl:
			aus.append(m + Vector2(cos(q * TAU / anzahl) * rx, sin(q * TAU / anzahl) * ry))
	var strich := func(a: Vector2, b: Vector2, anzahl: int) -> void:
		for q in anzahl:
			aus.append(a.lerp(b, q / float(maxi(1, anzahl - 1))))
	match nr:
		0: # Milbe: Leib, Augen, Beine, Fühler
			kreis.call(Vector2(0, -0.1), 0.62, 0.5, 60)
			for s: float in [-1.0, 1.0]:
				kreis.call(Vector2(0.24 * s, 0.05), 0.14, 0.17, 16)
				for b in 3:
					strich.call(Vector2(0.55 * s, -0.15 - 0.16 * b), Vector2(0.95 * s, -0.05 - 0.36 * b), 7)
				strich.call(Vector2(0.2 * s, 0.4), Vector2(0.38 * s, 0.85), 7)
		1:
			for q in n:
				var a := q * TAU / n
				aus.append(Vector2(16.0 * pow(sin(a), 3.0), 13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a)) / 17.0 * (1.0 if q % 3 else 0.7))
		2: # Rockos Gitarre
			kreis.call(Vector2(-0.35, -0.45), 0.42, 0.36, 44)
			kreis.call(Vector2(-0.02, -0.08), 0.28, 0.25, 30)
			kreis.call(Vector2(-0.30, -0.40), 0.12, 0.12, 12)
			strich.call(Vector2(0.10, 0.10), Vector2(0.72, 0.78), 24)
			strich.call(Vector2(0.18, 0.02), Vector2(0.80, 0.70), 24)
			kreis.call(Vector2(0.82, 0.84), 0.13, 0.13, 14)
		_: # ein Fussel: lockiges Knäuel
			for q in n:
				var a := q * 0.35
				aus.append(Vector2.from_angle(a) * (0.15 + 0.7 * q / float(n)) + Vector2.from_angle(a * 5.3) * 0.13)
	while aus.size() < n:
		aus.append(aus[randi() % aus.size()] + Vector2(randf_range(-0.05, 0.05), randf_range(-0.05, 0.05)))
	aus.resize(n)
	return aus
