class_name Riesenhand
extends Node3D
## Die Hand des Größten im hellen Arbeitshandschuh. Sie kommt dorthin, wo es juckt, kratzt vier Sekunden und wartet auf mehr.
## Der Gastgeber führt die Liste (handliste.gd), alle anderen sehen dieselbe Stelle. Sie löst nichts, sie ist nur das Bild dazu.

const SENDEN_S := 0.1
const SCHIEBT_M := 2.6
const FERN_Y := 34.0                  # so hoch wartet sie, wenn niemand streut

var welt: Welt
var liste := Handliste.new()
var ort := Vector3(0, 0, 0)
var phase := Handliste.P.FORT
var weise := ""
var fuehrt := Callable()              # das Rathaus bestimmt, wo sie ist: Aufruf(dt) -> Vector3
var fluglage := 0.0                   # 1 = Handfläche nach oben
var gerufen := 0                      # nur zum Messen
var _bild := Node3D.new()
var _finger: Array[Node3D] = []
var _schatten: MeshInstance3D
var _uhr := 0.0
var _hoch := FERN_Y
var _senden := 0.0
var _vorher := Handliste.P.FORT
var _schnipst := -1.0
var _verwuschelt := false

func aufbauen(w: Welt) -> void:
	welt = w
	name = "Riesenhand"
	liste.einrichten(Spiel.bal)
	liste.ort = Vector3(0, _grund(0, 0) + FERN_Y, 0)
	ort = liste.ort
	add_child(_bild)
	_bauen()
	_bild.visible = false
	_schatten = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(9, 9)
	q.orientation = PlaneMesh.FACE_Y
	_schatten.mesh = q
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = Effekte._weich()
	m.albedo_color = Color(0.02, 0.02, 0.05, 0.0)
	m.no_depth_test = false
	_schatten.material_override = m
	_schatten.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_schatten)

## Platzhalter, bis es riesenhandschuh.glb gibt: vier Finger mit je zwei Gliedern, Daumen, Handfläche, Bund und Ärmel
func _bauen() -> void:
	var P := RockoPlatzhalter
	var stoff := "Handschuh"
	P.teil(_bild, P.kugel(1.0), stoff, Vector3(0, 4.9, 0.9), Vector3(0.35, 0, 0), Vector3(2.5, 2.2, 1.25))
	P.teil(_bild, P.kugel(1.0), "Leder", Vector3(0, 4.7, 0.35), Vector3(0.35, 0, 0), Vector3(2.1, 1.7, 1.0))
	for k in 5:
		var f := Node3D.new()
		f.position = Vector3(-1.75 + k * 1.15, 3.9, 0.6) if k < 4 else Vector3(2.2, 5.2, 0.4)
		_bild.add_child(f)
		_finger.append(f)
		var lang: float = [1.75, 2.0, 1.95, 1.6, 1.5][k]
		P.teil(f, _kapsel(0.54, lang + 0.9), stoff, Vector3(0, -lang * 0.5, 0))
		P.teil(f, P.reif(0.52, 0.06), "Leder", Vector3(0, -0.25, 0))
		var g := Node3D.new()
		g.name = "Glied"
		g.position.y = -lang
		f.add_child(g)
		P.teil(g, _kapsel(0.50, lang + 0.7), stoff, Vector3(0, -lang * 0.42, 0))
		P.teil(g, P.kugel(0.5), "Leder", Vector3(0, -lang * 0.86, 0), Vector3.ZERO, Vector3(0.96, 0.8, 0.96))
	P.teil(_bild, P.rolle(1.95, 2.25, 1.1, 32), "Koralle", Vector3(0, 7.3, 1.7), Vector3(0.28, 0, 0))
	P.teil(_bild, P.reif(2.15, 0.16), "Creme", Vector3(0, 7.9, 1.87), Vector3(0.28, 0, 0))
	P.teil(_bild, P.rolle(1.75, 3.0, 34.0, 32), "StoffPetrol", Vector3(0, 24.0, 6.2), Vector3(0.28, 0, 0))

static func _kapsel(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = maxf(h, r * 2.0)
	c.radial_segments = 24
	c.rings = 6
	return c

func _grund(x: float, z: float) -> float:
	return welt.standhoehe(x, z) if welt.schichtwelt else -50.0

func laeuft() -> bool:
	return phase != Handliste.P.FORT

## Bei allen: Hier juckt es.
func juckt(wer: int, von: Vector3, bis: Vector3) -> void:
	gerufen += 1
	weise = Juckpulver.weise_von(wer)
	if Spiel.bin_gastgeber():
		liste.dazu(wer, von, bis)

@rpc("authority", "call_remote", "unreliable_ordered")
func _stand(o: Vector3, p: int) -> void:
	ort = o
	phase = clampi(p, 0, Handliste.P.size() - 1) as Handliste.P

func boing(o: Vector3) -> void:
	Klang.spiele("hand_boing", o)
	welt.effekte.zeigen("staub", o)

func _process(dt: float) -> void:
	_uhr += dt
	if Spiel.bin_gastgeber() and not fuehrt.is_valid():
		liste.schritt(dt)
		ort = liste.ort
		phase = liste.phase
		_senden += dt
		if Netz.verbunden and _senden > SENDEN_S and (phase != Handliste.P.FORT or _vorher != phase):
			_senden = 0.0
			_stand.rpc(ort, phase)
	if phase != _vorher:
		_wechsel()
		_vorher = phase
	var ziel := ort
	var hoch := FERN_Y
	if fuehrt.is_valid():
		ziel = fuehrt.call(dt)
		hoch = 0.0
		_bild.position = ziel
	else:
		var h := _grund(ort.x, ort.z)
		match phase:
			Handliste.P.KOMMT: hoch = 3.5
			Handliste.P.KRATZT: hoch = 0.25 + 0.35 * absf(sin(_uhr * 9.0))
			Handliste.P.WARTET: hoch = 5.0 + 0.4 * sin(_uhr * 1.7)
			Handliste.P.UEBERLEGT: hoch = 7.0
		_hoch = lerpf(_hoch, hoch, 1.0 - exp(-dt * (7.0 if hoch < _hoch else 3.0)))
		_bild.position = _bild.position.lerp(Vector3(ort.x, h + _hoch, ort.z), 1.0 - exp(-dt * 12.0))
	_bild.visible = fuehrt.is_valid() or phase != Handliste.P.FORT or _hoch < FERN_Y - 2.0
	_bild.rotation = Vector3(-0.1 + fluglage * PI * 0.72, _uhr * 0.0, 0.12 * sin(_uhr * 1.3) * (1.0 if phase != Handliste.P.KRATZT else 0.3))
	_finger_stellen(dt)
	_schatten_legen(ziel, dt)
	_klingen()
	_wegschieben()

func _wechsel() -> void:
	match phase:
		Handliste.P.KOMMT:
			if _vorher in [Handliste.P.FORT, Handliste.P.WARTET]:
				Klang.spiele_flach("finger_pfeifen", 1.0, 0.8)
		Handliste.P.KRATZT:
			if weise == "schnipsen":
				_schnipst = 0.0
			welt.effekte.zeigen("staub", ort)
		Handliste.P.UEBERLEGT:
			Klang.spiele("hand_ueberlegt", ort)

func _finger_stellen(dt: float) -> void:
	var kratzt := phase == Handliste.P.KRATZT and not fuehrt.is_valid()
	if _schnipst >= 0.0:
		var vor := _schnipst
		_schnipst += dt
		if vor < 0.7 and _schnipst >= 0.7:
			Klang.spiele("hand_schnipst", ort)
			welt.ich.wackeln(0.35 * clampf(1.0 - welt.ich.ort.distance_to(ort) / 22.0, 0.0, 1.0))
		if _schnipst > 1.4:
			_schnipst = 0.0 if kratzt else -1.0
	for k in 5:
		var f := _finger[k]
		var g := f.get_node("Glied") as Node3D
		var krumm := 0.25 + 0.06 * sin(_uhr * 1.4 + k)
		var glied := 0.45
		if fluglage > 0.0:
			krumm = lerpf(krumm, -0.05, fluglage)
			glied = 0.12
		elif weise == "schnipsen" and _schnipst >= 0.0 and k in [1, 4]: # Zeigefinger spannt gegen den Daumen
			var los := smoothstep(0.7, 0.78, _schnipst)
			krumm = lerpf(1.1, -0.9, los) if k == 1 else 0.7
			glied = lerpf(1.5, 0.1, los)
		elif kratzt and (weise == "kratzen" and k < 4 or k == 1):
			krumm = 0.15 + 0.5 * sin(_uhr * 13.0 + (k * 0.5 if weise == "kratzen" else 0.0))
			glied = 0.6 + 0.4 * sin(_uhr * 13.0 + 1.0)
		elif weise != "kratzen" and k != 1 and k < 4: # die anderen sind eingerollt
			krumm = 1.25
			glied = 1.7
		f.rotation = Vector3(-krumm, 0, 0.9 if k == 4 else 0.0)
		g.rotation.x = -glied * 0.8

func _schatten_legen(ziel: Vector3, dt: float) -> void:
	var m := _schatten.material_override as StandardMaterial3D
	var soll := 0.0 if phase == Handliste.P.FORT and not fuehrt.is_valid() else 0.62
	m.albedo_color.a = move_toward(m.albedo_color.a, soll, dt * 1.6)
	_schatten.visible = m.albedo_color.a > 0.01
	_schatten.position = Vector3(ziel.x, _grund(ziel.x, ziel.z) + 0.25, ziel.z)
	_schatten.scale = Vector3.ONE * (1.0 + 0.3 * smoothstep(0.0, 12.0, _hoch))

func _klingen() -> void:
	var nah := clampf(1.0 - welt.ich.ort.distance_to(ort) / 26.0, 0.0, 1.0)
	var an := phase == Handliste.P.KRATZT and not fuehrt.is_valid()
	Klang.schleife("hand_kratzt", 0.8 * nah if an and weise != "kratzen" else 0.0)
	Klang.schleife("hand_furche", 0.8 * nah if an and weise == "kratzen" else 0.0)

## Sie schiebt einen beiseite wie eine Katze.
func _wegschieben() -> void:
	var ich := welt.ich
	if phase != Handliste.P.KRATZT or fuehrt.is_valid() or not ich.im_nabel() or ich.gebunden:
		return
	var d := (ich.ort - ort) * Vector3(1, 0, 1)
	if d.length() < SCHIEBT_M and absf(ich.ort.y - ort.y) < 4.0:
		var weg := d.normalized() if d.length() > 0.05 else Vector3.RIGHT
		ich.tempo += weg * (SCHIEBT_M - d.length()) * 1.4
		if not _verwuschelt:
			_verwuschelt = true
			welt.hinweis.emit("Die Hand verwuschelt dir vorsichtig die Haare.")

func _exit_tree() -> void:
	for n: String in ["hand_kratzt", "hand_furche"]:
		Klang.schleife(n, 0.0)
