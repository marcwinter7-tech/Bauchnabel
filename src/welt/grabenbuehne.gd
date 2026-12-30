class_name Grabenbuehne
extends Node3D
## Bühne, Licht und Fans im Boxengraben. Das Gebaute kommt aus grabenbau.gd, hier wird es lebendig: Die vier Scheinwerfer wandern,
## und je mehr Boxen spielen, desto satter leuchtet alles. Nichts blitzt, das Licht atmet nur.

const FANS := [40, 300]
const HUETE := ["erbse", "nuss", "party", "zylinder"] # vier Gruppen, jede hüpft etwas anders
const ECHTE := 12                     # Fans aus der Nähe sind richtige Milben
const ECHT_M := 5.0
const FREI_M := 1.7                   # so weit machen sie Platz
const PEGEL_SCHRITT := 0.04           # so fein folgt das Licht der Lautstärke

var welt: Welt
var graben: Graben
var boden: MeshInstance3D
var _landschaft: Node3D
var _rampe: Node3D
var _koepfe: Array[Node3D] = []
var _kreuzt := 0.0                    # so weit zeigen zwei Lampen auf den nächsten Fund
var _kreuz := Vector3.ZERO
var _elf: MeshInstance3D              # das Licht über der Zehn
var _uhr := 0.0
var _pegel := 0.0
var _gezeigt := -1.0
var _stufe := 1
var _strom := true
var _fans: Array[MultiMeshInstance3D] = []
var _steht: Array[Transform3D] = []   # je Fan, Gruppe um Gruppe
var _farbe := PackedByteArray()       # welches Fell
var _echt: Array[Node3D] = []
var _wer := PackedInt32Array()        # welchen Fan diese Milbe gerade spielt, -1 = keinen
var _such_uhr := 0.0
var _hoch := PackedFloat32Array([0, 0, 0, 0])
var _jubelt := 0.0

func aufbauen(w: Welt, g: Graben) -> void:
	welt = w
	graben = g
	name = "Buehne"
	var teile := Grabenbau.bauen(self)
	_landschaft = teile[0]
	_rampe = teile[1]
	boden = Grabenbau.boden(self)
	for k in 4:
		_koepfe.append(_landschaft.find_child("Kopf_%d" % k, true, false))
	var zehn := _landschaft.find_child("Stufe_10", true, false) as MeshInstance3D
	_elf = zehn.duplicate()
	_elf.name = "Stufe_11"
	_elf.position.y += 0.63
	_elf.visible = false
	zehn.get_parent().add_child(_elf)
	for f in _elf.mesh.get_surface_count():
		_elf.set_surface_override_material(f, Look.stoff("AnzeigeRot"))
	fans_setzen(FANS[0])

func stufe_zeigen(n: int) -> void:
	_stufe = n
	_elf.visible = n > 10 and _strom

## Der Strom ist weg: keine Lampe, keine Anzeige
func strom(da: bool) -> void:
	_strom = da
	for kopf in _koepfe:
		kopf.get_node("Licht").visible = da
		kopf.get_node("Kegel").visible = da
	stufe_zeigen(_stufe)

# ---------- Fans ----------

func fans_setzen(n: int) -> void:
	for mi in _fans:
		mi.queue_free()
	_fans.clear()
	_steht.clear()
	_farbe.clear()
	_wer.fill(-1)
	for m in _echt:
		m.visible = false
	var z := RandomNumberGenerator.new()
	z.seed = 40
	for hut: String in HUETE:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = Look.netz("milbe_fern", "Fern_" + hut)
		mm.instance_count = n / HUETE.size()
		for k in mm.instance_count:
			var p := _platz_suchen(z, n > 100)
			var fell := z.randf()
			_steht.append(Transform3D(Basis(Vector3.UP, -PI * 0.5 + z.randf_range(-0.5, 0.5)).scaled(Vector3.ONE * z.randf_range(1.35, 1.8)), p))
			_farbe.append(int(fell * 7.999))
			mm.set_instance_transform(k, _steht.back())
			mm.set_instance_color(k, Color.WHITE)
			mm.set_instance_custom_data(k, Color(3.0, z.randf_range(0.6, 1.0), z.randf(), fell))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = Look.material("milbe")
		mi.custom_aabb = AABB(Vector3(6, Boxengraben.TRIBUENE - 1.0, -17), Vector3(12, 5, 34))
		add_child(mi)
		_fans.append(mi)

## Vorn am Gitter drängen sie sich, nach hinten wird es lockerer. Von einigen Plätzen gewinnt der luftigste, damit keine Milbe in der anderen steckt.
func _platz_suchen(z: RandomNumberGenerator, voll: bool) -> Vector3:
	var bester := Vector3.ZERO
	var luft := -1.0
	for versuch in 24:
		var x := 9.15 + 6.4 * pow(z.randf(), 1.3)
		var l := sqrt(maxf(1.0, 16.4 * 16.4 - x * x))
		var p := Vector3(x, Boxengraben.TRIBUENE, z.randf_range(-l, l) if voll else z.randf_range(-6.5, 6.5) + 1.0)
		if Vector2(p.x - Grabenereignisse.STECKER.x, p.z - Grabenereignisse.STECKER.z + 2.0).length() < 4.0: # da steht der Stecker
			continue
		var d := 99.0
		for t in _steht:
			d = minf(d, t.origin.distance_squared_to(p))
		if d > luft:
			luft = d
			bester = p
	return bester

## Steht man oben bei den Fans, werden die nächsten zu richtigen Milben und treten einen Schritt beiseite.
func _echte_fans(dt: float) -> void:
	var ich := welt.ich.ort
	var da := welt.ich.im_nabel() and ich.x > 6.5 and absf(ich.y - Boxengraben.TRIBUENE) < 3.0
	var je := _steht.size() / HUETE.size()
	_such_uhr -= dt
	if _such_uhr <= 0.0:
		_such_uhr = 0.25
		var nah := []
		if da:
			for i in _steht.size():
				var d := _steht[i].origin.distance_to(ich)
				if d < ECHT_M:
					nah.append([d, i])
			nah.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		var soll := nah.slice(0, ECHTE).map(func(a: Array) -> int: return a[1])
		for q in _echt.size():
			if _wer[q] >= 0 and not _wer[q] in soll:
				_fans[_wer[q] / je].multimesh.set_instance_transform(_wer[q] % je, _steht[_wer[q]])
				_echt[q].visible = false
				_wer[q] = -1
		for i: int in soll:
			if not i in _wer:
				_echt_werden(i, je)
	for q in _echt.size():
		if _wer[q] < 0:
			continue
		var t := _steht[_wer[q]]
		var weg := (t.origin - ich) * Vector3(1, 0, 1)
		if weg.length() < FREI_M:
			t.origin += (weg.normalized() if weg.length() > 0.05 else Vector3.RIGHT) * (FREI_M - weg.length())
		t.origin.x = maxf(t.origin.x, Grabenbau.GITTER_X.y + 0.4)
		t.origin.y += welt.gelaende.versatz(t.origin.x, t.origin.z) + _fans[_wer[q] / je].position.y
		_echt[q].global_transform = Transform3D(t.basis, _echt[q].global_position.lerp(t.origin, 1.0 - exp(-dt * 12.0)))

func _echt_werden(i: int, je: int) -> void:
	var q := _wer.find(-1)
	if q < 0:
		if _echt.size() >= ECHTE:
			return
		q = _echt.size()
		var neu := Modelle.laden("milbe")
		for n: Node3D in neu.find_children("Koffer", "Node3D", true, false) + neu.find_children("Klammer", "Node3D", true, false) + neu.find_children("Zunge", "Node3D", true, false):
			n.visible = false
		add_child(neu)
		var ap: AnimationPlayer = neu.find_child("AnimationPlayer", true, false)
		ap.get_animation("jubeln").loop_mode = Animation.LOOP_LINEAR
		ap.play("jubeln")
		ap.seek(q * 0.17)
		_echt.append(neu)
		_wer.append(-1)
	_wer[q] = i
	var m := _echt[q]
	m.visible = true
	m.global_position = _steht[i].origin
	for n: Node3D in m.find_children("Hut_*", "Node3D", true, false):
		n.visible = n.name.begins_with("Hut_" + HUETE[i / je])
	for n: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		n.set_instance_shader_parameter("fell", Milbenvolk.FELLE[_farbe[i]])
	_fans[i / je].multimesh.set_instance_transform(i % je, Transform3D(Basis().scaled(Vector3.ONE * 0.001), Vector3(0, -200, 0)))

func jubeln(s: float) -> void:
	_jubelt = maxf(_jubelt, s)

func geschlagen(nr: int) -> void:
	for g in HUETE.size():
		if _jubelt > 0.0 or graben.stufe >= 3 and (nr + g) % maxi(1, 5 - graben.stufe / 2) == 0:
			_hoch[g] = 1.0

# ---------- Jedes Bild ----------

func _process(dt: float) -> void:
	_uhr += dt
	_jubelt = maxf(0.0, _jubelt - dt)
	_landschaft.position.y = -76.0 + welt.gelaende.versatz(0.0, 11.0)
	_rampe.position.y = welt.gelaende.versatz(-5.9, 9.0)
	_licht(dt)
	for g in _fans.size():
		_hoch[g] = maxf(0.0, _hoch[g] - dt * 2.6)
		var t := 1.0 - _hoch[g]
		_fans[g].position.y = 0.42 * 4.0 * t * (1.0 - t)
	_echte_fans(dt)

func _licht(dt: float) -> void:
	var ziel := minf(_stufe, 10) / 10.0
	if not _strom:
		ziel = 0.0
	elif welt.nacht.dunkel() > 0.02 and _pegel < ziel: # erst wird es wieder hell, dann kommt die Farbe zurück
		ziel = _pegel
	_pegel = move_toward(_pegel, ziel, dt * (0.35 if _strom else 4.0))
	if absf(_pegel - _gezeigt) >= PEGEL_SCHRITT or _pegel == ziel and _gezeigt != _pegel:
		_gezeigt = _pegel
		Look.graben_pegel(_pegel)
	Look.graben_licht(_uhr)
	var kreuz := welt.lichtshow.ziel_im_graben() if welt.lichtshow else Vector3.INF
	if kreuz != Vector3.INF:
		_kreuz = kreuz
	_kreuzt = move_toward(_kreuzt, 1.0 if kreuz != Vector3.INF else 0.0, dt * 0.8)
	if _kreuzt > 0.0:
		for k in [1, 2]:
			var hin := (_koepfe[k].get_parent() as Node3D).global_basis.inverse() * (_kreuz - _koepfe[k].global_position)
			_koepfe[k].quaternion = _koepfe[k].quaternion.slerp(Quaternion(Vector3.DOWN, hin.normalized()), smoothstep(0.0, 1.0, _kreuzt))
