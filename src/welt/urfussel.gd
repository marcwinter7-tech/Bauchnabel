class_name Urfussel
extends Node3D
## Der Urfussel: ein kleines, rosiges Wesen in einem riesigen Pelz. Hier steht nur, wie er aussieht und sich bewegt.
## Akt, Haltung und Ort entscheidet das Nest (nest.gd), die Größe folgt aus dem Fortschritt.

const MODELL_M := 0.8                 # so groß ist er im Modell
const UNTERFELL := 60
const SCHLEIFEN := ["schlafen", "traeumen", "rollen", "stehen", "stemmen", "schlottern", "sitzen", "brueten"]
const ROLL_R := 0.42                  # Halbmesser der Kugel, bezogen auf seine Größe

var welt: Welt
var gross := 12.0                     # gezeigte Größe in Metern
var gross_soll := 12.0
var _atem := 0.0
var pelz := 1.0                       # 1 = ganz bedeckt, 0 = nackt
var ort := Vector3.ZERO               # Ruhehöhe
var gier := 0.0
var blick := Vector3.INF              # wen er anschaut
var rollt := 0.0                      # Drehwinkel der Kugel
var _modell: Node3D
var _halter: Node3D
var _dreh: Node3D
var ap: AnimationPlayer
var _plaetze: Array[Node3D] = []
var _unter: MultiMesh
var _feder := Feder.new(90.0, 7.0)
var _druck := Feder.new(70.0, 6.0)
var _ruhe := "schlafen"
var _skelett: Skeleton3D
var _kopf := -1
var _schau := Quaternion.IDENTITY

func aufbauen(w: Welt) -> void:
	welt = w
	name = "Urfussel"
	_dreh = Node3D.new()
	add_child(_dreh)
	_halter = Node3D.new()
	_dreh.add_child(_halter)
	_modell = Modelle.laden("urfussel")
	_halter.add_child(_modell)
	ap = _modell.find_child("AnimationPlayer", true, false)
	for a in SCHLEIFEN:
		ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	_nicht_kreiseln(ap.get_animation("rollen"))
	_skelett = _modell.find_child("Skeleton3D", true, false)
	if _skelett:
		_kopf = _skelett.find_bone("Kopf")
	for k in Urnest.FELL:
		_plaetze.append(_marke("Fell_%02d" % k))
	for k in Urnest.KRUSTEN.size():
		_plaetze.append(_marke("Kruste_%d" % k))
	var mi := MultiMeshInstance3D.new()
	_unter = MultiMesh.new()
	_unter.transform_format = MultiMesh.TRANSFORM_3D
	_unter.use_colors = true
	_unter.mesh = Thema.fuer(10).grosse[0].netz(2)
	_unter.instance_count = UNTERFELL
	mi.multimesh = _unter
	mi.material_override = Look.material("fussel")
	mi.custom_aabb = AABB(Vector3(-16, -16, -16), Vector3(32, 32, 32))
	add_child(mi)
	for k in UNTERFELL:
		_unter.set_instance_color(k, Thema.FELLTON[k % 4].darkened(0.12))
	ruhe("schlafen", 0.0)

## In der Animation dreht sich die Kugel ohne Ende auf der Stelle, so käme niemand an die Krusten. Gedreht wird sie nur mit `rollt`.
static func _nicht_kreiseln(a: Animation) -> void:
	for k in range(a.get_track_count() - 1, -1, -1):
		if str(a.track_get_path(k)).ends_with(":Mitte"):
			a.remove_track(k)

func _marke(n: String) -> Node3D:
	return _modell.find_child(n, true, false) as Node3D

## Ort und Richtung (y zeigt aus dem Körper heraus) eines Büschels, in Ruhehöhe
func platz(k: int) -> Transform3D:
	var t := _plaetze[k].global_transform
	return Transform3D(t.basis.orthonormalized(), t.origin - Vector3.UP * (global_position.y - ort.y))

func marke(n: String) -> Vector3:
	return _marke(n).global_position

## Kopf, Augenhöhe
func augen() -> Vector3:
	return _marke("Muetzenhalt").global_position - Vector3.UP * gross * 0.12

func radius() -> float:
	return gross * 0.42

## Große Tiere bewegen sich langsam: Das Tempo der Animationen sinkt mit der Größe.
func gemach() -> float:
	return clampf(pow(MODELL_M / maxf(gross, 0.3), 0.36), 0.36, 1.15)

func ruhe(a: String, ueber := 0.6) -> void:
	_ruhe = a
	Nachlauf.spiele(ap, a, ueber)

## Einmal spielen, danach zurück in die Ruhe
func tut(a: String, ueber := 0.3, danach := "") -> float:
	if danach != "":
		_ruhe = danach
	Nachlauf.spiele(ap, a, ueber)
	ap.queue(_ruhe)
	return ap.get_animation(a).length / gemach()

func beschaeftigt() -> bool:
	return ap.current_animation != _ruhe

## Jemand zupft an ihm. Beim letzten Ruck geht das ganze Büschel ab, und er schüttelt sich.
func gezupft(o: Vector3, ganz: bool) -> void:
	var hin := (o - ort) * Vector3(1, 0, 1)
	_feder.stoss(hin.normalized() * (1.6 if ganz else 0.5))
	_druck.stoss(Vector3(0, 1.4 if ganz else 0.3, 0))
	if ganz and not beschaeftigt() and _ruhe in ["stehen", "sitzen"]:
		tut("schuetteln")

func _process(dt: float) -> void:
	gross = lerpf(gross, gross_soll, 1.0 - exp(-dt * 1.6))
	ap.speed_scale = gemach()
	var f := _feder.schritt(dt)
	var d := _druck.schritt(dt)
	var g := welt.gelaende
	position = ort + Vector3.UP * g.versatz(ort.x, ort.z)
	_dreh.rotation.y = gier
	var s := gross / MODELL_M
	_atem += dt * gemach() * 2.2
	var atmet := sin(_atem) * 0.018 if _ruhe == "rollen" else 0.0 # als Kugel, die anderen Haltungen atmen in ihrer Animation
	_dreh.scale = Vector3(1.0 - d.y * 0.03 + atmet, 1.0 + d.y * 0.05 - atmet * 0.6, 1.0 - d.y * 0.03 + atmet) * s
	var kugel := gross * ROLL_R / s
	if _ruhe == "rollen": # dreht sich um die eigene Mitte
		_halter.transform = Transform3D(Basis(), Vector3.UP * kugel) * Transform3D(Basis(Vector3.RIGHT, rollt), Vector3.ZERO) * Transform3D(Basis(), Vector3.DOWN * kugel)
	else:
		_halter.transform = _halter.transform.interpolate_with(Transform3D(Basis.from_euler(Vector3(f.z, 0, -f.x) * 0.06), Vector3.ZERO), 1.0 - exp(-dt * 5.0))
	_schauen(dt)
	_unterfell()

## Der Kopf folgt dem Nächsten, aber nur, wenn er wach ist.
func _schauen(dt: float) -> void:
	if _skelett == null or _kopf < 0:
		return
	var soll := Quaternion.IDENTITY
	if blick != Vector3.INF and _ruhe in ["stehen", "sitzen", "schlottern", "stemmen"]:
		var hin := (_dreh.global_transform.basis.orthonormalized().inverse() * (blick - augen())).normalized()
		soll = Quaternion.from_euler(Vector3(clampf(-hin.y, -0.5, 0.5), clampf(atan2(hin.x, hin.z), -0.9, 0.9), 0))
	_schau = _schau.slerp(soll, 1.0 - exp(-dt * 3.0))
	if absf(_schau.w) < 0.9999:
		_skelett.set_bone_pose_rotation(_kopf, _skelett.get_bone_pose_rotation(_kopf) * _schau)

## Unter den Büscheln sitzt dichtes, kurzes Fell. Es schrumpft mit und geht erst ganz am Ende aus.
func _unterfell() -> void:
	var hoch := global_position.y
	for k in UNTERFELL:
		var m := _plaetze[k]
		var t := m.global_transform
		var r := gross * 0.30 * pelz
		_unter.set_instance_transform(k, Transform3D(t.basis.orthonormalized().scaled_local(Vector3(1.2, 0.62, 1.2) * maxf(r, 0.001)), t.origin - Vector3(global_position.x, hoch, global_position.z)))

func hindernis_weg(p: Vector3, r: float) -> Vector3:
	return welt._raus(p, ort.x, ort.z, radius() + r) if p.y < ort.y + gross * 0.8 else p
