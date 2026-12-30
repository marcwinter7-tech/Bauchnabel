class_name Wurmfigur
extends Node3D
## Der Ohrwurm, wie man ihn sieht: 16 Glieder, die der Code biegt, und ein Gesicht mit Mienen. Weiß nichts vom Spiel,
## bekommt nur seine Glieder hingelegt. Die kleine Fassung im Einmachglas ist dieselbe Figur.

## Lid 0 offen, 1 zu. Mund 0 zu, 1 weit offen. froh 1 grinst, -1 hängen die Winkel. stiel: Augenstiele nach vorn. arm: 1 hoch. kopf: nach vorn geneigt
const MIENEN := {
	"singen": {"lid": 0.12, "mund": 0.30, "froh": 1.0, "stiel": 0.0, "arm": 0.55, "kopf": -0.10},
	"stolz": {"lid": 0.45, "mund": 0.45, "froh": 1.0, "stiel": -0.25, "arm": 1.0, "kopf": -0.32},
	"lauschen": {"lid": 0.05, "mund": 0.10, "froh": 0.6, "stiel": 0.18, "arm": 0.2, "kopf": 0.05},
	"schielen": {"lid": 0.0, "mund": 0.12, "froh": 0.2, "stiel": 0.12, "arm": 0.75, "kopf": 0.0},
	"peinlich": {"lid": 0.5, "mund": 0.10, "froh": 0.1, "stiel": 0.35, "arm": 0.9, "kopf": 0.22},
	"traurig": {"lid": 0.55, "mund": 0.12, "froh": -0.9, "stiel": 0.55, "arm": 0.0, "kopf": 0.35},
	"muede": {"lid": 0.92, "mund": 0.12, "froh": 0.7, "stiel": 0.4, "arm": 0.1, "kopf": 0.18},
	"schlafen": {"lid": 1.0, "mund": 0.06, "froh": 0.7, "stiel": 0.75, "arm": 0.0, "kopf": 0.42},
	"staunen": {"lid": -0.1, "mund": 0.7, "froh": 0.5, "stiel": -0.1, "arm": 0.7, "kopf": -0.05},
	"beleidigt": {"lid": 0.4, "mund": 0.05, "froh": -0.4, "stiel": 0.0, "arm": 0.25, "kopf": -0.2},
}

var miene := "singen"
var blick_auf := Vector3.INF          # wohin er schaut, in der Welt
var phase := 1
var prall := 1.0                      # Luft: 0 schlaff und dünn, 1 wie immer
var gross := 1.0                      # das ganze Tier, im Einmachglas winzig
var puls_takt := 0.0                  # wippt mit, 0 bis 1
var glieder: Array[Node3D] = []
var _kopf: Node3D
var _jetzt := {"lid": 0.1, "mund": 0.2, "froh": 1.0, "stiel": 0.0, "arm": 0.3, "kopf": 0.0}
var _mund_auf := 0.0                  # geht bei jedem Ton auf
var _leuchtet := 0.0
var _wellen: Array[float] = []        # Töne, die gerade durch den Körper laufen: Glied, an dem sie sind
var _uhr := 0.0
var _blinzeln := 2.0
var _tamburin: Node3D
var _trompete: Node3D
var _jacke: Array[Node3D] = []        # Knöpfe und Säume der Glitzerjacke, ab der vierten Phase
var _zaehne: Node3D
var _blaest := 0.0
var _ruhe: Dictionary = {}
var _haut: Array = []                 # je Glied seine Netze
var _hick := 0.0

func _init() -> void:
	name = "Ohrwurm"
	var n := WurmPlatzhalter.holen("ohrwurm")
	add_child(n)
	for k in 16:
		var g := n.find_child("Glied_%02d" % k, true, false) as Node3D
		glieder.append(g)
		_haut.append(g.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool: return ["Haut", "Falte", "Schnauze"].any(func(t: String) -> bool: return m.name.begins_with(t))))
	_kopf = n.find_child("Kopf", true, false)
	_zaehne = _kopf.find_child("Zaehne", true, false)
	for t: String in ["StielL", "StielR", "ArmL", "ArmR", "Mund", "BackeL", "BackeR"]:
		_ruhe[t] = (_kopf.find_child(t, true, false) as Node3D).transform
	var s := WurmPlatzhalter.holen("ohrwurm_schmuck")
	_tamburin = _nehmen(s, "Tamburin", glieder[14])
	_trompete = _nehmen(s, "Trompete", _kopf)
	for k in 3:
		_jacke.append(_nehmen(s, "Jacke_0%d" % (k + 1), glieder[k + 1]))
	s.free()
	_trompete.position = Vector3(1.7, -0.9, 1.6)
	_schmuck_zeigen()

func _nehmen(von: Node3D, was: String, an: Node3D) -> Node3D:
	var n := von.find_child(was, true, false) as Node3D
	n.owner = null
	n.get_parent().remove_child(n)
	an.add_child(n)
	return n

func phase_setzen(p: int) -> void:
	phase = p
	_schmuck_zeigen()

func _schmuck_zeigen() -> void:
	_tamburin.visible = phase >= 2
	_trompete.visible = phase >= 3
	for j in _jacke:
		j.visible = phase >= 4
	for k in 16:
		for m: MeshInstance3D in _haut[k]:
			if not m.name.begins_with("Schnauze"):
				m.set_instance_shader_parameter("glitzer", 1.0 if phase >= 4 and k in [1, 2, 3] else 0.0)

## Er singt einen Ton: Mund auf, und eine Welle läuft durch den ganzen Körper.
func singt(laut := 1.0) -> void:
	_mund_auf = laut
	_leuchtet = laut
	if _wellen.size() < 6:
		_wellen.append(-0.5)

func hickst() -> void:
	_hick = 0.4
	_mund_auf = 1.0

func blaest() -> void:
	_blaest = 1.0

func mund() -> Vector3:
	return _kopf.global_transform * Vector3(0, -0.6, 3.0)

## Legt den ganzen Körper hin. orte: Mitte jedes Glieds, wo es in dieser Figur liegt (für die kleine Fassung im eigenen Maß)
func legen(orte: PackedVector3Array, dt: float) -> void:
	_uhr += dt
	for q in range(_wellen.size() - 1, -1, -1):
		_wellen[q] += dt * 14.0
		if _wellen[q] > 17.0:
			_wellen.remove_at(q)
	_hick = maxf(0.0, _hick - dt)
	for k in mini(16, orte.size()):
		var hin := orte[maxi(0, k - 1)] - orte[mini(orte.size() - 1, k + 1)]
		if hin.length_squared() < 0.0001:
			hin = Vector3.BACK
		hin = hin.normalized()
		var quer := (Vector3.UP if absf(hin.y) < 0.96 else Vector3.RIGHT).cross(hin).normalized()
		var dick := 1.0 + 0.02 * sin(_uhr * 1.9 - k * 0.5)
		for w in _wellen:
			dick += 0.085 * exp(-pow(k - w, 2.0) * 0.7)
		dick += 0.10 * sin(_hick / 0.4 * PI)
		dick *= lerpf(0.42, 1.0, prall)
		var lang := 2.0 - dick if prall > 0.9 else 1.0
		glieder[k].transform = Transform3D(Basis(quer, hin.cross(quer), hin).scaled_local(Vector3(dick, dick, clampf(lang, 0.7, 1.15)) * gross), orte[k])
	_gesicht(dt)

func _gesicht(dt: float) -> void:
	var soll: Dictionary = MIENEN.get(miene, MIENEN["singen"])
	for t: String in _jetzt:
		_jetzt[t] = lerpf(_jetzt[t], soll[t], 1.0 - exp(-dt * 7.0))
	_mund_auf = maxf(0.0, _mund_auf - dt * 2.4)
	_leuchtet = maxf(0.0, _leuchtet - dt * 1.8)
	_blaest = maxf(0.0, _blaest - dt * 0.9)
	_blinzeln -= dt
	if _blinzeln < -0.14:
		_blinzeln = randf_range(1.6, 5.0)
	var lid := 1.0 if _blinzeln < 0.0 else float(_jetzt["lid"])
	var wippt := 0.10 * puls_takt
	_kopf.rotation = Vector3(float(_jetzt["kopf"]) - wippt - 0.25 * _hick, 0.10 * sin(_uhr * 1.1), 0.09 * sin(_uhr * 2.2) * (1.0 if miene == "singen" else 0.3))
	for s: String in ["L", "R"]:
		var seite := -1.0 if s == "L" else 1.0
		var stiel := _kopf.find_child("Stiel" + s, true, false) as Node3D
		stiel.transform = (_ruhe["Stiel" + s] as Transform3D) * Transform3D(Basis.from_euler(Vector3(float(_jetzt["stiel"]) + 0.06 * sin(_uhr * 3.0 + seite) + wippt * 1.4, 0, seite * 0.05 * sin(_uhr * 1.7))), Vector3.ZERO)
		(stiel.find_child("Lid*", true, false) as Node3D).rotation.x = lerpf(-0.62, 1.32, clampf(lid, 0.0, 1.0))
		var auge := stiel.find_child("Auge*", true, false) as Node3D
		var pupille := auge.find_child("Pupille*", true, false) as Node3D
		var dreh := Vector3.ZERO
		if miene == "schielen":
			dreh = Vector3(0.10, -seite * 0.62, 0)
		elif blick_auf != Vector3.INF and is_inside_tree():
			var d := (auge.global_transform.affine_inverse() * blick_auf).normalized()
			dreh = Vector3(clampf(-asin(clampf(d.y, -1.0, 1.0)), -0.45, 0.45), clampf(atan2(d.x, d.z), -0.6, 0.6), 0)
		pupille.rotation = pupille.rotation.lerp(dreh, 1.0 - exp(-dt * 8.0))
		var arm := _kopf.find_child("Arm" + s, true, false) as Node3D
		var hoch: float = _jetzt["arm"]
		arm.transform = (_ruhe["Arm" + s] as Transform3D) * Transform3D(Basis.from_euler(Vector3(0.35 * sin(_uhr * 4.4 + seite * 0.8) * hoch, 0, -seite * (1.5 - 1.75 * hoch) + 0.22 * sin(_uhr * 3.1 + seite))), Vector3.ZERO)
	var auf := clampf(float(_jetzt["mund"]) + 0.85 * _mund_auf, 0.0, 1.15)
	var froh: float = _jetzt["froh"]
	var m := _kopf.find_child("Mund", true, false) as Node3D
	var form := Vector3(lerpf(1.0, 0.72, clampf(auf - 0.4, 0.0, 1.0)) * lerpf(0.62, 1.0, absf(froh)), lerpf(0.16, 1.15, auf), 1.0)
	if froh < 0.0:
		form.y *= -1.0
	_zaehne.visible = froh > -0.2
	m.transform = (_ruhe["Mund"] as Transform3D) * Transform3D(Basis.from_scale(form), Vector3(0, -0.42 if froh < 0.0 else 0.0, 0))
	for k in 16:
		for n: MeshInstance3D in _haut[k]:
			n.set_instance_shader_parameter("ton", _leuchtet * exp(-k * 0.35))
	if _trompete.visible:
		var am := smoothstep(0.0, 0.25, _blaest) # setzt sie an den Mund
		_trompete.position = Vector3(2.1, -1.3, 1.2).lerp(Vector3(0, -0.75, 2.5), am)
		_trompete.rotation = Vector3(0.75, 0.5, 0.3).lerp(Vector3(-0.16, 0, 0), am)
		_trompete.scale = Vector3.ONE * (1.0 + 0.14 * am * absf(sin(_uhr * 21.0)))

## Das Tamburin rasselt
func rasselt() -> void:
	var t := create_tween()
	_tamburin.scale = Vector3.ONE * 1.16
	_tamburin.rotation.z += 0.5
	t.tween_property(_tamburin, "scale", Vector3.ONE, 0.25)

## Eine ordentliche große Schleife oder ein zusammengerollter Schläfer für das Glas
static func rolle_legen(radius: float, dicke: float) -> PackedVector3Array:
	var aus := PackedVector3Array()
	for k in 16:
		var a := k * 0.62
		var r := radius * (1.0 - 0.028 * k)
		aus.append(Vector3(sin(a) * r, dicke * (0.25 + 0.075 * k), cos(a) * r))
	return aus
