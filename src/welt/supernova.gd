class_name Supernova
extends Node3D
## Ein Fusselstern in der Mühle: Eine Minute lang zählt jeder Schuss zweieinhalbmal. Sie leuchtet dabei wie ein Leuchtturm, ganz
## ohne Weißblitz. Hier steckt auch der Umbau Urknall und das, was man vom zehnten Nieser im All sieht.

const BACKEN_S := 1.6
const STERN_STUFE := 5                # Fusionsstufe "Fusselstern"

var welt: Welt
var raum: Sternenraum
var gezuendet := 0                    # nur zum Messen
var _t := -1.0                        # seit dem Zünden
var _stern: MeshInstance3D
var _strahlen: Node3D
var _licht: OmniLight3D
var _knall := -1.0
var _knall_ort := Vector3.ZERO
var _punkt: MeshInstance3D
var _pause := 0.0
var _nieser := -1.0
var _plopp := 0

func aufbauen(w: Welt, r: Sternenraum) -> void:
	welt = w
	raum = r
	name = "Supernova"
	_stern = MeshInstance3D.new()
	_stern.mesh = SternPlatzhalter.netz("Staub2Nah")
	_stern.material_override = SternPlatzhalter.leuchtstoff(Color(1.0, 0.93, 0.78), 1.6)
	_stern.visible = false
	add_child(_stern)
	_punkt = MeshInstance3D.new()
	_punkt.mesh = SternPlatzhalter.kugelnetz(3)
	var s := ShaderMaterial.new()
	s.shader = load("res://src/welt/druckwelle.gdshader")
	s.set_shader_parameter("farbe", Color("ffb870"))
	_punkt.material_override = s
	_punkt.visible = false
	add_child(_punkt)
	_strahlen = Node3D.new()
	add_child(_strahlen)
	for k in 2:
		var m := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 5.0
		c.bottom_radius = 0.35
		c.height = 46.0
		c.cap_top = false
		c.cap_bottom = false
		c.radial_segments = 32
		m.mesh = c
		var st := ShaderMaterial.new()
		st.shader = load("res://src/welt/leuchtturm.gdshader")
		m.material_override = st
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.rotation = Vector3(0, 0, PI * 0.5 if k else -PI * 0.5)
		m.position = Vector3(-23.5 if k else 23.5, 0, 0)
		_strahlen.add_child(m)
	_licht = OmniLight3D.new()
	_licht.light_color = Color("ffe0a8")
	_licht.omni_range = 42.0
	_licht.light_energy = 0.0
	add_child(_licht)
	_strahlen.visible = false

func _trichter() -> Vector3:
	return welt.fusselfeld.trichter[1] if welt.fusselfeld.trichter.size() > 1 else Gelaende.ALL_MITTE

func _nah(s: Spieler) -> bool:
	return welt.gelaende.im_all(s.ort) and s.ort.distance_to(_trichter()) < 6.5

func _im_tank(s: Spieler) -> int:
	for k in s.tank.inhalt.size():
		if Tank.stufe_von(s.tank.inhalt[k]["art"]) >= STERN_STUFE:
			return k
	return -1

## Was fehlt, als Satz. Leer = es kann losgehen
func fehlt(s: Spieler) -> String:
	var wartet := Sternstaub.supernova_wartet(Spiel.bal, Spiel.stand)
	if wartet > 0.0:
		return "Die Mühle ruht sich noch %d Sekunden aus" % ceili(wartet)
	if not Spiel.frei("sternschnuppennetz") and _im_tank(s) < 0:
		var hat := 0
		for t: Dictionary in s.tank.inhalt:
			hat += int(Tank.stufe_von(t["art"]) == STERN_STUFE - 1)
		return "Dafür fehlt ein Fusselstern im Beutel (F pressen%s)" % (", Glutkerne: %d" % hat if hat else "")
	return ""

func aufforderung(s: Spieler) -> String:
	if not Spiel.frei("supernova") or not _nah(s):
		return ""
	var f := fehlt(s)
	return "E: Supernova! Eine Minute lang zählt alles %s-fach" % str(Sternstaub.zahlen(Spiel.bal)["supernova"]["mal"]).replace(".", ",") if f == "" else ""

func benutzen() -> bool:
	var s := welt.ich
	if not Spiel.frei("supernova") or not _nah(s) or fehlt(s) != "":
		return false
	if not Spiel.frei("sternschnuppennetz"):
		var t: Dictionary = s.tank.inhalt[_im_tank(s)]
		s.tank.inhalt.erase(t)
		s.tank.menge = maxf(0.0, s.tank.menge - t["menge"])
		Spiel.treffer_melden(t["menge"], t["wert"], Tank.schicht_von(t["art"])) # verloren geht er nicht
	_anfragen.rpc_id(1)
	return true

@rpc("any_peer", "call_local", "reliable")
func _anfragen() -> void:
	if Spiel.bin_gastgeber() and Sternstaub.supernova_wartet(Spiel.bal, Spiel.stand) <= 0.0:
		_zuenden.rpc(welt._absender())
		await get_tree().create_timer(BACKEN_S + 0.6, false).timeout
		Spiel.stern_merken("supernova", Spiel.stand.spielzeit)

@rpc("authority", "call_local", "reliable")
func _zuenden(wer: int) -> void:
	var s: Spieler = welt.spieler.get(wer)
	_t = 0.0
	gezuendet += 1
	_stern.position = s.ort + s.oben * Vector3(0, 1.3, 0) if s else _trichter() + Vector3.UP * 3.0
	Klang.spiele("supernova_backen", _trichter())

func _process(dt: float) -> void:
	_pause -= dt
	_backen(dt)
	_leuchten(dt)
	_zusammenziehen(dt)

func _backen(dt: float) -> void:
	if _t < 0.0:
		return
	var vor := _t
	_t += dt
	var auf := smoothstep(0.0, 0.7, _t)
	_stern.visible = _t < 0.75
	_stern.position = _stern.position.lerp(_trichter(), auf * 0.35)
	_stern.scale = Vector3.ONE * lerpf(1.0, 0.14, auf)
	_stern.rotate_y(dt * 9.0)
	var l := welt.schichtwelt.trichter.liste
	if not l.is_empty() and _t > 0.6 and _t < BACKEN_S + 0.7: # dicke Backen
		var u := (_t - 0.6) / BACKEN_S
		var dick := smoothstep(0.0, 0.6, u) * (1.0 - smoothstep(0.92, 1.06, u)) + 0.02 * sin(_t * 50.0) * smoothstep(0.3, 0.9, u) * float(u < 1.0)
		l[0].bild.scale = Vector3(1.0 + 0.28 * dick, 1.0 - 0.10 * dick, 1.0 + 0.28 * dick)
	if vor < BACKEN_S + 0.6 and _t >= BACKEN_S + 0.6:
		Klang.spiele("supernova_an", _trichter())
		raum.druckwelle(_trichter(), 12.0)
		welt.ich.wackeln(0.5)
		welt.einblendung.emit("Supernova", "Eine Minute lang zählt jeder Treffer mehr.")
	if _t > BACKEN_S + 1.4:
		_t = -1.0

func _leuchten(dt: float) -> void:
	var rest := Sternstaub.supernova_rest(Spiel.bal, Spiel.stand)
	var hell := smoothstep(0.0, 4.0, rest)
	var war := _licht.light_energy
	_licht.light_energy = move_toward(war, 3.2 * hell, dt * 2.4) # geht weich auf, nie ein Blitz
	_licht.position = _trichter() + Vector3.UP * 1.4
	_strahlen.visible = _licht.light_energy > 0.02
	_strahlen.position = _licht.position
	_strahlen.rotation = Vector3(0.18, _strahlen.rotation.y + dt * 0.9, 0.12)
	for m: MeshInstance3D in _strahlen.get_children():
		(m.material_override as ShaderMaterial).set_shader_parameter("kraft", _licht.light_energy / 3.2)

# ---------- Umbau Urknall ----------

## Reiben zwei Planeten aneinander, zieht sich alles in einen Punkt. Ein Funke. Stille. Dann regnet es Sternstaub.
func knallen(o: Vector3) -> void:
	if _pause > 0.0:
		return
	_pause = 7.0
	_knall = 0.0
	_knall_ort = o
	Klang.spiele("zuender_funke" if Klang.gibt_es("zuender_funke") else "planet_kern_aus", o)

func _zusammenziehen(dt: float) -> void:
	if _knall < 0.0:
		return
	var vor := _knall
	_knall += dt
	_punkt.visible = _knall < 1.1
	_punkt.position = _knall_ort
	var t := clampf(_knall / 1.0, 0.0, 1.0)
	_punkt.scale = Vector3.ONE * lerpf(9.0, 0.12, t * t * (3.0 - 2.0 * t))
	(_punkt.material_override as ShaderMaterial).set_shader_parameter("kraft", 0.25 + 1.2 * t)
	if vor < 1.0 and _knall >= 1.0:
		welt.effekte.zeigen("funken", _knall_ort)
	if vor < 2.1 and _knall >= 2.1: # erst ist Stille
		raum.druckwelle(_knall_ort, 13.0)
	if _knall > 2.1 and int(_knall * 6.0) != int(vor * 6.0):
		welt.effekte.zeigen("glitzer", _knall_ort + Vector3(randf_range(-7, 7), randf_range(-3, 7), randf_range(-7, 7)))
	if _knall > 5.0:
		_knall = -1.0

# ---------- Der zehnte Nieser ----------

const N_ZIEHT := Vector2(2.6, 12.6)
const N_OHOH := 12.9
const N_WEISS := Vector2(14.0, 16.0)
const N_TSCHI := 15.4
const N_ZURUECK := Vector2(17.4, 23.4)
const N_ENDE := 24.6

func niest() -> bool:
	return _nieser >= 0.0

func nieser_weiss() -> float:
	return smoothstep(N_WEISS.x, N_WEISS.y, _nieser) * (1.0 - smoothstep(N_WEISS.y + 0.6, N_ZURUECK.x + 0.4, _nieser)) if _nieser >= 0.0 else 0.0

## Von niesanfall.gd: Die Uhr des Niesers läuft dort.
func nieser_schritt(t: float) -> void:
	var vor := maxf(_nieser, 0.0)
	_nieser = t
	var eng := smoothstep(N_ZIEHT.x, N_ZIEHT.y, t) if t < N_WEISS.y else 0.0
	raum.himmel.set_shader_parameter("eng", eng)
	raum.sterne.set_shader_parameter("eng", eng)
	raum.sterne.set_shader_parameter("punkt", Vector3(0.05, 0.12, -1.0).normalized())
	if t > N_WEISS.y:
		raum.sterne.set_shader_parameter("da", smoothstep(N_ZURUECK.x, N_ZURUECK.y, t))
		raum.sterne.set_shader_parameter("verkehrt", 1.0)
	for e: Array in [[N_ZIEHT.x, "sternbild_7"], [N_OHOH, "stimme_ohoh"], [N_TSCHI, "riese3_tschi_fern"]]:
		if vor < e[0] and t >= e[0]:
			Klang.spiele_flach(e[1])
	if t > N_ZURUECK.x and t < N_ZURUECK.y and int(t * 3.4) != int(vor * 3.4):
		Klang.spiele_flach("stern_plopp_%d" % (_plopp % 8), randf_range(0.95, 1.05), 0.7)
		_plopp += 1

func nieser_kamera(_dt: float, k: Camera3D) -> void:
	k.global_position = Gelaende.ALL_MITTE + Vector3(0, 10, 28) + Vector3(0.3 * sin(_nieser * 0.3), 0.2 * sin(_nieser * 0.4), 0)
	k.global_basis = Basis.looking_at(Vector3(0.05, 0.05, -1.0))
	k.fov = lerpf(75.0, 66.0, smoothstep(N_ZIEHT.x, N_WEISS.x, _nieser))
