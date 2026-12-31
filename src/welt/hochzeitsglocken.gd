class_name Hochzeitsglocken
extends Node3D
## Fünf Fingerhüte über dem ersten Trichter. Jeder Schuss genau in die Mitte läutet die nächste.
## Klingen alle fünf, prasselt Reis. Er zeigt, was der Schwung eingebracht hat, das Geld ist schon gezählt.

const MITTE := 0.24                   # so nah an der Mitte ist ein Schuss perfekt, Anteil am Trichterrand
const PAUSE_S := 0.75                 # eine Salve läutet nicht alle auf einmal
const VERGISST_S := 25.0              # so lange klingt die Reihe nach, dann beginnt sie von vorn
const GROSS := 1.7
const KOERNER := 150
const KORN := 0.13                    # im Finale sind sie groß wie Boote, hier passen sie in den Trichter
const RINGSUM := 6.0

class Korn:
	var ort := Vector3.ZERO
	var v := Vector3.ZERO
	var dreh := Vector3.ZERO
	var lage := Basis()
	var uhr := 0.0

var welt: Welt
var geklungen := 0                    # 0 bis 4, wie viele der Reihe schon läuten durften
var reis := 0.0                       # Restsekunden
var _pause := 0.0
var _still := 0.0
var _bild: Node3D
var _ap: Array[AnimationPlayer] = []
var _licht: OmniLight3D
var _schwung_geld := 0.0
var _mm: Array[MultiMesh] = []
var _koerner: Array[Korn] = []
var _rest := 0.0

func aufbauen(w: Welt, d: Dictionary) -> void:
	welt = w
	geklungen = clampi(int(d.get("geklungen", 0)), 0, 4)
	Spiel.gutgeschrieben.connect(_gutgeschrieben)

func packen() -> Dictionary:
	return {"geklungen": geklungen}

func _zahlen() -> Dictionary:
	return Urnest.zahlen(Spiel.bal)["glocken"]

func _hinstellen() -> void:
	_bild = Modelle.laden("hochzeitsglocken")
	add_child(_bild)
	var ap := _bild.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_ap.append(ap)
	for k in 4: # jede Glocke schwingt für sich, auch wenn die nächste schon läutet
		var noch := ap.duplicate() as AnimationPlayer
		ap.get_parent().add_child(noch)
		_ap.append(noch)
	_licht = OmniLight3D.new()
	_licht.light_color = Color("ffd98a")
	_licht.omni_range = 9.0
	_licht.light_energy = 0.0
	_licht.position.y = 1.6
	_bild.add_child(_licht)
	for n in 3:
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.mesh = Look.netz("reiskorn", "Reiskorn_%d" % n)
		m.instance_count = KOERNER / 3
		m.visible_instance_count = 0
		var i := MultiMeshInstance3D.new()
		i.multimesh = m
		var alt := m.mesh.surface_get_material(0)
		i.material_override = Look.stoff(alt.resource_name if alt else "Reis")
		i.custom_aabb = AABB(Vector3(-20, -160, -20), Vector3(40, 170, 40))
		i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(i)
		_mm.append(m)
	if welt.schichtwelt.trichter.liste.size() > 0:
		welt.effekte.zeigen("funken", _fuss() + Vector3.UP * 2.0)

func _fuss() -> Vector3:
	var s := welt.schichtwelt.trichter.liste[0]
	return Vector3(s.x, s.y, s.z)

## Der eigene Schuss ist im Trichter gelandet.
func getroffen(trichter_nr: int, ort: Vector3) -> void:
	if not Spiel.frei("hochzeitsglocken") or reis > 0.0 or trichter_nr != 1:
		return
	var m := _fuss()
	if Vector2(ort.x - m.x, ort.z - m.z).length() <= MITTE * welt.fusselfeld.trichter_radius:
		_perfekt.rpc_id(1)

@rpc("any_peer", "call_local", "unreliable")
func _perfekt() -> void:
	if not Spiel.bin_gastgeber() or _pause > 0.0 or reis > 0.0:
		return
	_pause = PAUSE_S
	_laeuten.rpc(geklungen)

@rpc("authority", "call_local", "reliable")
func _laeuten(k: int) -> void:
	k = clampi(k, 0, 4)
	if k == 0:
		_schwung_geld = 0.0
	geklungen = k + 1
	_still = 0.0
	Klang.spiele("glocke_%d" % k, _fuss() + Vector3.UP * 3.0)
	if _bild:
		_ap[k].stop()
		_ap[k].play("laeuten_%d" % k)
		welt.effekte.zeigen("funken", _bild.global_position + _bild.basis * (_bild.find_child("Glocke_%d" % k, true, false) as Node3D).position)
	if geklungen >= 5:
		geklungen = 0
		reis = float(_zahlen()["reis_s"])
		_rest = 0.0
		for i in 5:
			_nachlaeuten(i)
		welt.einblendung.emit("Reis!", "Der Schwung hat %s extra gebracht" % Zahlen.geld(_schwung_geld) if _schwung_geld >= 1.0 else "Alle fünf Glocken läuten")
		welt.ich.wackeln(0.3)

func _nachlaeuten(k: int) -> void:
	get_tree().create_timer(0.35 + k * 0.16, false).timeout.connect(func() -> void:
		if _bild:
			_ap[k].stop()
			_ap[k].play("laeuten_%d" % k)
		Klang.spiele("glocke_%d" % k, _fuss() + Vector3.UP * 3.0, 1.0, 0.8))

func _gutgeschrieben(betrag: float, _menge: float, schwung: float) -> void:
	var b := Spiel.wert("schwung_bonus_max") * schwung
	_schwung_geld += betrag * b / (1.0 + b)

func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	if not Spiel.frei("hochzeitsglocken") or welt.schichtwelt.trichter.liste.is_empty():
		return
	if _bild == null:
		_hinstellen()
	_pause -= dt
	_still += dt
	if _still > VERGISST_S and geklungen > 0 and Spiel.bin_gastgeber():
		_vergessen.rpc()
	var s := welt.schichtwelt.trichter.liste[0]
	var g := GROSS
	_bild.transform = Transform3D(Basis(Vector3.UP, atan2(-s.x, -s.z)).scaled_local(Vector3.ONE * g), s.bild.position + Vector3.DOWN * 0.35)
	_licht.light_energy = lerpf(_licht.light_energy, 3.2 if reis > 0.0 else 0.35 * geklungen, 1.0 - exp(-dt * 5.0))
	reis = maxf(0.0, reis - dt)
	Klang.schleife("reis", clampf(1.0 - welt.ich.ort.distance_to(_fuss()) / 40.0, 0.0, 1.0) * minf(1.0, reis * 1.5))
	_prasseln(dt)

@rpc("authority", "call_local", "reliable")
func _vergessen() -> void:
	geklungen = 0

func _prasseln(dt: float) -> void:
	if reis <= 0.0 and _koerner.is_empty():
		return
	var m := _fuss()
	if reis > 0.4:
		_rest += dt * 46.0
	while _rest >= 1.0:
		_rest -= 1.0
		if _koerner.size() >= KOERNER:
			continue
		var k := Korn.new()
		var a := randf() * TAU
		var r := sqrt(randf()) * RINGSUM
		k.ort = m + Vector3(sin(a) * r, 11.0 + randf() * 3.0, cos(a) * r)
		k.v = Vector3(randf_range(-0.5, 0.5), -6.0, randf_range(-0.5, 0.5))
		k.dreh = Vector3(randf_range(-7, 7), randf_range(-3, 3), randf_range(-7, 7))
		k.lage = Basis.from_euler(Vector3(randf() * TAU, randf() * TAU, 0))
		_koerner.append(k)
	var n := [0, 0, 0]
	for i in range(_koerner.size() - 1, -1, -1):
		var k := _koerner[i]
		k.uhr += dt
		k.v.y -= 16.0 * dt
		var vorher := k.ort.y
		k.ort += k.v * dt
		k.lage = (Basis.from_euler(k.dreh * dt) * k.lage).orthonormalized()
		var im_trichter := Vector2(k.ort.x - m.x, k.ort.z - m.z).length() < welt.fusselfeld.trichter_radius
		if im_trichter and vorher >= m.y - 0.6 and k.ort.y < m.y - 0.6: # hinein, das klimpert
			_koerner.remove_at(i)
			continue
		var boden := welt.gelaende.hoehe(k.ort.x, k.ort.z) + 0.08
		if k.ort.y < boden:
			k.ort.y = boden
			k.v = Vector3(k.v.x * 0.6, absf(k.v.y) * 0.32, k.v.z * 0.6)
			k.dreh *= 0.5
			if k.v.y < 0.6:
				k.v = Vector3.ZERO
				k.dreh = Vector3.ZERO
		if k.uhr > 6.0:
			_koerner.remove_at(i)
	for i in _koerner.size():
		var k := _koerner[i]
		var f := i % 3
		if n[f] < KOERNER / 3:
			var g := KORN * smoothstep(6.0, 5.0, k.uhr)
			_mm[f].set_instance_transform(n[f], Transform3D(k.lage.scaled(Vector3.ONE * maxf(g, 0.001)), k.ort + Vector3.UP * welt.gelaende.versatz(k.ort.x, k.ort.z)))
			n[f] += 1
	for f in 3:
		_mm[f].visible_instance_count = n[f]
