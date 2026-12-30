class_name Moshpit
extends Node3D
## Moshpit: Wer drei Sekunden im Kreis rennt, hinterlässt einen Strudel aus Staub und Kram, der acht Sekunden lang alles Lose in
## die Mitte zieht. Zwölf Milben rennen mit, rempeln und entschuldigen sich. Gilt in jeder Schicht.
##
## Ob jemand im Kreis rennt, merkt sein eigener Rechner. Wohin die Teile hüpfen, sagt der Gastgeber.

const PROBE_S := 0.15
const RENNT_M_S := 3.2
const SCHRITT_S := 0.5                # so oft hüpft alles ein Stück weiter
const JE_SCHRITT := 140
const LEUTE := 12
const RUHE_S := 5.0

class Kreis:
	var mitte := Vector2.ZERO
	var radius := 3.0
	var uhr := 0.0
	var links := false
	var schritt := 0
	var milben: MultiMeshInstance3D
	var rempelt := PackedFloat32Array()

var welt: Welt
var gezogen := 0                      # nur zum Messen
var kreise: Array[Kreis] = []
var _punkte := PackedVector2Array()
var _uhr := 0.0
var _ruhe := 0.0

func _ready() -> void:
	name = "Moshpit"

static func _zahlen() -> Dictionary:
	return Boxengraben.zahlen(Spiel.bal)["moshpit"]

func _process(dt: float) -> void:
	if not Spiel.frei("moshpit") or welt.schichtwelt == null:
		return
	_ruhe -= dt
	_uhr += dt
	if _uhr >= PROBE_S:
		_merken(_uhr)
		_uhr = 0.0
	var laut := 0.0
	for k: Kreis in kreise.duplicate():
		_strudeln(k, dt)
		laut = maxf(laut, clampf(1.2 - Vector2(welt.ich.ort.x, welt.ich.ort.z).distance_to(k.mitte) / 18.0, 0.0, 1.0))
	if laut > 0.0:
		Klang.schleife("mosh", laut)

func _merken(dt: float) -> void:
	var ich := welt.ich
	var p := Vector2(ich.ort.x, ich.ort.z)
	if not ich.im_nabel() or ich.sitzt or ich.gebunden or _ruhe > 0.0 or not _punkte.is_empty() and _punkte[-1].distance_to(p) < RENNT_M_S * dt:
		_punkte.clear()
		return
	_punkte.append(p)
	var noetig := roundi(float(_zahlen()["runden_s"]) / PROBE_S)
	if _punkte.size() < noetig:
		return
	_punkte = _punkte.slice(-noetig)
	var k := Boxengraben.kreis(_punkte, float(_zahlen()["radius_m"]))
	if k.z > 0.0:
		_ruhe = float(_zahlen()["dauer_s"]) + RUHE_S
		var links := (_punkte[0] - Vector2(k.x, k.y)).angle_to(_punkte[3] - Vector2(k.x, k.y)) > 0.0
		_punkte.clear()
		_beginnt.rpc(Vector2(k.x, k.y), k.z, links)

@rpc("any_peer", "call_local", "reliable")
func _beginnt(mitte: Vector2, radius: float, links: bool) -> void:
	if welt.schichtwelt == null or not mitte.is_finite() or not is_finite(radius) or kreise.size() >= 4:
		return
	var k := Kreis.new()
	k.mitte = mitte.limit_length(16.0)
	k.radius = clampf(radius, 1.5, float(_zahlen()["radius_m"]))
	k.links = links
	k.milben = _leute()
	k.rempelt.resize(LEUTE)
	kreise.append(k)
	Klang.spiele("milben_hey", _oben(k.mitte))
	if not Spiel.stand.rocko.has("mosh_erklaert"):
		Spiel.stand.rocko["mosh_erklaert"] = true
		welt.hinweis.emit("MOSHPIT! Alles Lose wirbelt in die Mitte.")

func _oben(p: Vector2) -> Vector3:
	return Vector3(p.x, welt.standhoehe(p.x, p.y), p.y)

func _leute() -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = Look.netz("milbe_fern", "Fern_nuss")
	mm.instance_count = LEUTE
	for k in LEUTE:
		mm.set_instance_color(k, Color.WHITE)
		mm.set_instance_custom_data(k, Color(k * 0.4, 2.2, fmod(k * 0.618034, 1.0), fmod(k * 0.381966, 1.0)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = Look.material("milbe")
	mi.custom_aabb = AABB(Vector3(-25, -140, -25), Vector3(50, 160, 50))
	add_child(mi)
	return mi

func _strudeln(k: Kreis, dt: float) -> void:
	var dauer := float(_zahlen()["dauer_s"])
	k.uhr += dt
	if k.uhr >= dauer + 0.6 or welt.schichtwelt == null:
		k.milben.queue_free()
		kreise.erase(k)
		return
	_rennen(k, dt, dauer)
	if k.uhr < dauer and k.uhr > (k.schritt + 1) * SCHRITT_S:
		k.schritt += 1
		for q in 3:
			var a := k.uhr * 3.0 + q * TAU / 3.0
			welt.effekte.zeigen("staubrolle", _oben(k.mitte + Vector2(cos(a), sin(a)) * k.radius * (0.9 - 0.2 * q)))
		if Spiel.bin_gastgeber():
			_ziehen(k)

## Alles Lose im Kreis hüpft ein Stück herum und ein Stück hinein.
func _ziehen(k: Kreis) -> void:
	var ff := welt.fusselfeld
	var trichter: Array[Vector2] = []
	for q in range(1, ff.trichter.size()):
		trichter.append(Vector2(ff.trichter[q].x, ff.trichter[q].z))
	var ids := PackedInt64Array()
	var orte := PackedVector2Array()
	var da := ff.im_kegel(Vector3(k.mitte.x, welt.gelaende.hoehe(k.mitte.x, k.mitte.y), k.mitte.y), Vector3.UP, k.radius + 2.0, -1.0)
	var los := randi() % maxi(1, da.size())
	for q in da.size():
		if ids.size() >= JE_SCHRITT:
			break
		var i := da[(los + q) % da.size()]
		if not ff._z[i] in [Fusselfeld.Z.LIEGT, Fusselfeld.Z.ROLLT] or ff._bogen.has(i):
			continue
		var p := Vector2(ff._ort[i].x, ff._ort[i].z)
		var ziel := Boxengraben.neben_trichter(Boxengraben.strudel(p, k.mitte, float(_zahlen()["zug_m_s"]) * SCHRITT_S, k.links), trichter, ff.trichter_radius)
		if ziel.distance_to(p) > 0.2 and not welt.schichtwelt.brocken.im_weg(Vector3(ziel.x, ff._ort[i].y, ziel.y), 0.1):
			ids.append(ff.kennung(i))
			orte.append(ziel)
	gezogen += ids.size()
	if not ids.is_empty():
		_huepfen.rpc(ids, orte)

@rpc("authority", "call_local", "reliable")
func _huepfen(ids: PackedInt64Array, orte: PackedVector2Array) -> void:
	var ff := welt.fusselfeld
	for q in mini(ids.size(), orte.size()):
		var i: int = ff._nach_schl.get(ids[q], -1)
		if i >= 0:
			var nach := Vector3(orte[q].x, ff._ort[i].y, orte[q].y)
			nach.y = welt.gelaende.ablage(nach) + ff._groesse[i] * 0.42
			ff.werfen(ids[q], nach, 0.5 + 0.5 * fmod(ids[q] * 0.618, 1.0), SCHRITT_S * 0.95)

## Die Milben rennen im Kreis. Ab und zu rempelt eine die nächste an, hüpft zur Seite und sagt sofort Entschuldigung.
func _rennen(k: Kreis, dt: float, dauer: float) -> void:
	var da := smoothstep(0.0, 0.5, k.uhr) * (1.0 - smoothstep(dauer, dauer + 0.6, k.uhr))
	var seite := 1.0 if k.links else -1.0
	if randf() < dt * 1.3:
		var wer := randi() % LEUTE
		k.rempelt[wer] = 1.0
		var o := k.milben.multimesh.get_instance_transform(wer).origin
		Klang.spiele("mosh_entschuldigung_%d" % (randi() % 3), o, randf_range(0.9, 1.15), 0.8)
	for n in LEUTE:
		k.rempelt[n] = maxf(0.0, k.rempelt[n] - dt * 1.8)
		var a := (n + 0.35 * sin(n * 5.0)) * TAU / LEUTE + seite * k.uhr * 5.0 / k.radius
		var r := k.radius * (0.86 + 0.12 * sin(n * 2.4 + k.uhr * 1.7)) + 0.9 * sin(k.rempelt[n] * PI)
		var p := k.mitte + Vector2(cos(a), sin(a)) * r
		var y := welt.standhoehe(p.x, p.y) + welt.gelaende.versatz(p.x, p.y) + 0.2 * absf(sin(k.uhr * 9.0 + n)) + 0.5 * sin(k.rempelt[n] * PI)
		var lauf := Vector2(-sin(a), cos(a)) * seite
		var b := Basis(Vector3.UP, atan2(lauf.x, lauf.y) + 2.0 * k.rempelt[n]) * Basis(Vector3.RIGHT, 0.22)
		k.milben.multimesh.set_instance_transform(n, Transform3D(b.scaled(Vector3.ONE * maxf(0.001, da * (0.9 + 0.25 * fmod(n * 0.37, 1.0)))), Vector3(p.x, y, p.y)))
