class_name Milbenarmee
extends Node3D
## Schwenkt jemand die Fahne, stürmen Tausende los: von der Wand zum Ziel, am Urfussel hinauf, drüber weg
## und auf dem Hintern wieder hinunter. Er findet das angenehm. Nur Bild und Klang, was Milben schaffen, rechnet milben.gd.
## Jeder rechnet seine eigenen, übers Netz geht nur Start und Ziel.

const HOECHSTENS := 900
const RENNT := 6.5
const RUTSCHT := 9.0
const BREIT := 7.0
const PAUSE_S := 9.0
const HERAUS_S := 2.6                 # so lange strömen sie aus der Wand
const MAL := 0.62                     # kleiner als die Milben der Stadt, dafür viele

class Rennt:
	var weg := 0.0                    # Meter auf der eigenen Bahn
	var start := 0.0                  # Sekunden Verspätung
	var seite := 0.0                  # -1 bis 1
	var zufall := 0.0
	var von := Vector3.ZERO
	var nach := Vector3.ZERO
	var nochmal := 0                  # so oft will er noch einmal

var welt: Welt
var _mm: MultiMesh
var _leute: Array[Rennt] = []
var _pause := 0.0
var _uhr := 0.0
var _ziel := Vector3.ZERO
var _von := Vector3.ZERO
var _am_urfussel := false
var _kichert := 0.0
var gestuermt := 0

func bereit() -> bool:
	return _pause <= 0.0

@rpc("any_peer", "call_local", "reliable")
func stuermen(von: Vector3, ziel: Vector3) -> void:
	if not bereit() or not von.is_finite() or not ziel.is_finite():
		return
	_pause = PAUSE_S
	_uhr = 0.0
	gestuermt += 1
	if _mm == null:
		_bauen()
	var nest := welt.schichtwelt.nest
	_am_urfussel = nest != null and nest.akt < Urnest.KLEIN and Vector2(ziel.x - nest.figur.ort.x, ziel.z - nest.figur.ort.z).length() < nest.figur.radius() + 7.0
	_ziel = nest.figur.ort if _am_urfussel else ziel
	# Sie kommen hinter dem Fahnenträger aus der Wand
	var aus := (von - _ziel) * Vector3(1, 0, 1)
	aus = aus.normalized() if aus.length() > 0.5 else Vector3.BACK
	_von = _an_der_wand(_ziel, aus)
	var quer := Vector3(-aus.z, 0, aus.x)
	var n := clampi(int(Spiel.stand.milben / 6.0), 120, HOECHSTENS)
	_leute.clear()
	for k in n:
		var r := Rennt.new()
		r.zufall = fmod(k * 0.618034, 1.0)
		r.seite = fmod(k * 0.7548777, 1.0) * 2.0 - 1.0
		r.start = r.zufall * HERAUS_S
		r.nochmal = 1 if k % 3 == 0 and _am_urfussel else 0
		r.von = _begrenzt(_von + quer * r.seite * BREIT)
		r.nach = _begrenzt(_ziel - aus * 14.0 + quer * r.seite * BREIT * 1.3)
		_leute.append(r)
	Klang.spiele("pfiff_lang", von)
	Klang.spiele("chor_jubel", _von)
	welt.effekte.zeigen("staub", _von + Vector3.UP)

func _an_der_wand(m: Vector3, hin: Vector3) -> Vector3:
	var p := m
	for k in 40:
		if Vector2(p.x, p.z).length() > Gelaende.WAND - 1.6:
			break
		p += hin
	return _begrenzt(p)

static func _begrenzt(p: Vector3) -> Vector3:
	var q := Vector2(p.x, p.z).limit_length(Gelaende.WAND - 1.2)
	return Vector3(q.x, p.y, q.y)

func _bauen() -> void:
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.use_custom_data = true
	_mm.mesh = Look.netz("milbe_fern", "Fern_nuss")
	_mm.instance_count = HOECHSTENS
	_mm.visible_instance_count = 0
	var i := MultiMeshInstance3D.new()
	i.multimesh = _mm
	i.material_override = Look.material("milbe")
	i.custom_aabb = AABB(Vector3(-22, -160, -22), Vector3(44, 170, 44))
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(i)

func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	_pause -= dt
	if _leute.is_empty():
		Klang.schleife("trappeln_viele", 0.0)
		return
	_uhr += dt
	var nest := welt.schichtwelt.nest
	var r := 0.0
	var hoch := 0.0
	if _am_urfussel and nest and nest.akt < Urnest.KLEIN: # er schrumpft oder rollt weg: Sie laufen hin, wo er ist
		_ziel = nest.figur.ort
		r = nest.figur.radius() * 1.04
		hoch = nest.figur.gross * 0.92
	var n := 0
	for k in range(_leute.size() - 1, -1, -1):
		var m := _leute[k]
		if _uhr < m.start:
			continue
		var t := _lage(m, r, hoch, dt)
		if t == Transform3D():
			_leute.remove_at(k)
			continue
		_mm.set_instance_transform(n, t)
		_mm.set_instance_color(n, Color.WHITE)
		_mm.set_instance_custom_data(n, Color(1.0 if t.basis.y.y > 0.35 else 3.0, 2.2, m.zufall, fmod(k * 0.381966, 1.0)))
		n += 1
	_mm.visible_instance_count = n
	var nah := clampf(1.3 - welt.ich.ort.distance_to(_ziel.lerp(_von, 0.3)) / 26.0, 0.0, 1.0)
	Klang.schleife("trappeln_viele", nah * minf(1.0, n / 150.0))
	_kichert -= dt
	if n > 60 and _kichert <= 0.0:
		_kichert = randf_range(0.5, 1.2)
		if _am_urfussel and hoch > 0.0 and _uhr > 2.0:
			Klang.spiele("ur_brummt_%d" % (randi() % 4), _ziel + Vector3.UP * hoch * 0.7, nest.stimme() * 1.25, 0.6)
			nest.figur.gezupft(_ziel + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)), false)
		else:
			Klang.spiele("milbe_kichert", _ziel + Vector3.UP, randf_range(0.9, 1.3))

## Ort auf der Bahn: Anlauf, den Buckel hinauf, oben drüber, auf dem Hintern hinunter, Auslauf. Leer = angekommen.
func _lage(m: Rennt, r: float, hoch: float, dt: float) -> Transform3D:
	var z := Vector3(_ziel.x, 0, _ziel.z)
	var von := Vector3(m.von.x, 0, m.von.z)
	var nach := Vector3(m.nach.x, 0, m.nach.z)
	var hin := z - von
	var lang := hin.length()
	hin = hin / maxf(lang, 0.01)
	var quer := Vector3(-hin.z, 0, hin.x)
	var klettern := r > 0.6 and absf(m.seite) < 0.92
	var bis := maxf(0.0, lang - (r * sqrt(1.0 - m.seite * m.seite * 0.85) if klettern else 0.0))
	var bogen := PI * maxf(r, hoch * 0.5) if klettern else 0.0
	var g := MAL * (0.85 + 0.3 * m.zufall)
	if m.weg < bis:
		m.weg += dt * RENNT * (0.85 + 0.3 * m.zufall)
		var p := von + hin * m.weg
		return _steht(p, hin, g, m)
	var u := (m.weg - bis) / maxf(bogen, 0.01)
	if klettern and u < 1.0:
		m.weg += dt * (RENNT * 0.8 if u < 0.5 else RUTSCHT) * (0.85 + 0.3 * m.zufall)
		if u > 0.94 and m.nochmal > 0: # noch einmal!
			m.nochmal -= 1
			m.weg = maxf(0.0, bis - 3.0)
		var w := PI * u
		var rand_ := r * sqrt(maxf(0.0, 1.0 - m.seite * m.seite * 0.85))
		var y := sin(w) * hoch * sqrt(maxf(0.0, 1.0 - m.seite * m.seite * 0.7))
		var p := z - hin * cos(w) * rand_ + quer * m.seite * r * 0.92 * (0.4 + 0.6 * absf(cos(w)))
		var steig := (hin * sin(w) * rand_ + Vector3.UP * cos(w) * maxf(hoch, 0.1)).normalized()
		var auf := (p - z + Vector3.UP * (y - hoch * 0.35)).normalized()
		auf = (auf - steig * auf.dot(steig)).normalized()
		var b := Basis.looking_at(steig, auf) * Basis(Vector3.UP, PI)
		if u > 0.5: # auf dem Hintern
			b = b * Basis(Vector3.RIGHT, -0.7)
		p.y = welt.gelaende.hoehe(z.x, z.z) + y + welt.gelaende.versatz(p.x, p.z)
		return Transform3D(b.scaled_local(Vector3.ONE * g), p)
	m.weg += dt * RENNT
	var rest := m.weg - bis - bogen
	var ab := z + (nach - z).normalized() * ((r if klettern else 0.0) + rest)
	if rest > nach.distance_to(z) or Vector2(ab.x, ab.z).length() > Gelaende.WAND - 0.9:
		return Transform3D()
	return _steht(ab, (nach - z).normalized(), g, m)

func _steht(p: Vector3, hin: Vector3, g: float, m: Rennt) -> Transform3D:
	p.y = welt.gelaende.hoehe(p.x, p.z) + welt.gelaende.versatz(p.x, p.z) + 0.1 * absf(sin(m.weg * 3.0 + m.zufall * 9.0))
	return Transform3D(Basis(Vector3.UP, atan2(hin.x, hin.z)).scaled(Vector3.ONE * g), p)

func _exit_tree() -> void:
	Klang.schleife("trappeln_viele", 0.0)
