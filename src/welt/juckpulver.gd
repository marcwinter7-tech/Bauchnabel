class_name Juckpulver
extends Node3D
## Gestreutes Juckpulver. Der Gastgeber löst damit Häuser: Jeder Spieler arbeitet mit seiner ganzen Kraft, solange er streut
## und 4,8 s darüber hinaus. Wo die Hand gerade ist, spielt keine Rolle. Bei allen glitzern die Streifen auf dem Flaum.

const TICK_S := 0.25
const BILDER := 10
const SCHRITT_M := 0.5

class Stelle: # wirkt gerade, je Spieler eine
	var von := Vector3.ZERO
	var bis := Vector3.ZERO
	var rest := 0.0
	var ziele := PackedInt32Array()

var welt: Welt
var wirkt: Dictionary = {}            # Spieler -> Stelle
var geleistet := 0.0                  # nur zum Messen
var _tick := 0.0
var _bilder: Array = []               # [MeshInstance3D, Spieler, von, bis, Alter]
var _stoff: ShaderMaterial

func aufbauen(w: Welt) -> void:
	welt = w
	name = "Juckpulver"
	_stoff = ShaderMaterial.new()
	_stoff.shader = load("res://src/welt/juckpulver.gdshader")
	_stoff.set_shader_parameter("rausch", load(Look.T + "rausch3d.res"))

func haeuser() -> Haeuser:
	return welt.schichtwelt.brocken as Haeuser

func _zahlen() -> Dictionary:
	return Kleinstadt.zahlen(Spiel.bal)["juckpulver"]

static func weise_von(wer: int) -> String:
	var w := Spiel.werte(Spiel.profil_von(wer))
	return "schnipsen" if float(w.get("schnipsen", 0.0)) > 0.0 else "kratzen" if float(w.get("kratzen", 0.0)) > 0.0 else ""

func kraft_von(wer: int) -> float:
	var k := float(Spiel.werte(Spiel.profil_von(wer))["loesekraft"]) * float(Spiel.bal.roh["rechenmodell"]["loese_je_kraft"])
	var s: Spieler = welt.spieler.get(wer)
	return k * (Kleinstadt.MALEN_MAL if s and s.werkzeug == "fingerfarben" and Umbau.hat(Spiel.stand, "fingerfarben") else 1.0)

## Bei allen: Jemand hat hier gestreut.
func streuen(wer: int, von: Vector3, bis: Vector3) -> void:
	var st: Stelle = wirkt.get(wer)
	if st == null:
		st = Stelle.new()
		wirkt[wer] = st
	st.von = von
	st.bis = bis
	st.rest = Kleinstadt.wirkt_s(Spiel.bal)
	_zeigen(wer, von, bis)

func _process(dt: float) -> void:
	for q: Array in _bilder:
		q[4] += dt
		(q[0] as MeshInstance3D).set_instance_shader_parameter("alter", clampf(float(q[4]) / Kleinstadt.wirkt_s(Spiel.bal), 0.0, 1.0))
		(q[0] as MeshInstance3D).visible = q[4] < Kleinstadt.wirkt_s(Spiel.bal)
	_tick += dt
	if _tick < TICK_S:
		return
	var zeit := _tick
	_tick = 0.0
	var laut := 0.0
	for wer: int in wirkt.keys():
		var st: Stelle = wirkt[wer]
		var s := minf(zeit, st.rest)
		st.rest -= zeit
		laut = maxf(laut, 1.0 - welt.ich.ort.distance_to(st.bis) / 18.0)
		if not welt.spieler.has(wer) or st.rest <= 0.0:
			wirkt.erase(wer)
		if Spiel.bin_gastgeber() and s > 0.0 and welt.spieler.has(wer) and not Spiel.stand.unten_offen():
			_arbeiten(wer, st, s)
	_laut = clampf(laut, 0.0, 1.0)

var _laut := 0.0

func klingen() -> void:
	Klang.schleife("pulver_kribbelt", 0.45 * _laut)

func _arbeiten(wer: int, st: Stelle, zeit: float) -> void:
	var br := haeuser()
	st.ziele = br.im_streifen(st.von, st.bis, float(_zahlen()["breite_m"]) * 0.5)
	var arbeit := kraft_von(wer) * zeit
	geleistet += arbeit
	var weise := weise_von(wer)
	var o := (st.von + st.bis) * 0.5
	for runde in 4: # was hier übrig bleibt, geht ans nächste Haus, damit nichts verloren ist
		var fehlt := PackedFloat64Array()
		var summe := 0.0
		for k in st.ziele:
			fehlt.append(br.fehlt(k))
			summe += fehlt[-1]
		var teile := Kleinstadt.kraft_teilen(arbeit, st.ziele, fehlt, br.naechstes(o, st.ziele))
		arbeit = 0.0
		for k: int in teile:
			arbeit += maxf(0.0, float(teile[k]) - br.fehlt(k))
			br.arbeiten_mit(k, teile[k], o, weise)
		if arbeit <= 0.0 or teile.is_empty():
			break
		st.ziele = PackedInt32Array()

# ---------- Zu sehen ----------

func _zeigen(wer: int, von: Vector3, bis: Vector3) -> void:
	var q: Array = []
	for b: Array in _bilder: # derselbe Streifen wird länger
		if b[1] == wer and (b[2] as Vector3).is_equal_approx(von) and b[4] < Kleinstadt.wirkt_s(Spiel.bal):
			q = b
	if q.is_empty():
		if _bilder.size() < BILDER:
			var mi := MeshInstance3D.new()
			mi.material_override = _stoff
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			q = [mi, wer, von, bis, 0.0]
			_bilder.append(q)
		else:
			_bilder.sort_custom(func(a: Array, b: Array) -> bool: return a[4] > b[4])
			q = _bilder[0]
	q[1] = wer
	q[2] = von
	q[3] = bis
	q[4] = 0.0
	(q[0] as MeshInstance3D).mesh = _band(von, bis)
	(q[0] as MeshInstance3D).set_instance_shader_parameter("schaum", 1.0 if welt.spieler.has(wer) and (welt.spieler[wer] as Spieler).werkzeug == "fingerfarben" else 0.0)

## Ein flaches Band, das auf dem Flaum und über Dächern liegt
func _band(von: Vector3, bis: Vector3) -> ArrayMesh:
	var halb := float(_zahlen()["breite_m"]) * 0.28
	var weg := Vector2(bis.x - von.x, bis.z - von.z)
	var hin := weg.normalized() if weg.length() > 0.05 else Vector2.RIGHT
	var quer := hin.orthogonal()
	var lang := weg.length()
	var n := maxi(3, ceili((lang + 2.0 * halb) / SCHRITT_M))
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in n + 1:
		var s := -halb + (lang + 2.0 * halb) * i / n
		for j in 5:
			var p := Vector2(von.x, von.z) + hin * s + quer * halb * (j - 2) * 0.5
			v.append(Vector3(p.x, welt.standhoehe(p.x, p.y) + 0.07, p.y))
			var ab := maxf(0.0, maxf(-s, s - lang)) / halb
			uv.append(Vector2(s, clampf(sqrt(ab * ab + (j - 2) * (j - 2) * 0.25), 0.0, 1.0)))
	for i in n:
		for j in 4:
			var a := i * 5 + j
			idx.append_array(PackedInt32Array([a, a + 1, a + 5, a + 1, a + 6, a + 5]))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m
