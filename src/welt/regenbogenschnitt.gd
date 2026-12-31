class_name Regenbogenschnitt
extends Node3D
## Das Ende von Schicht 9: In der Mitte wächst ein klarer Kristall, fünf alte Spiegel werfen ihr Licht hinein.
## Beim fünften Ton steht ein Regenbogen im Raum, dreht sich und schneidet eine Scheibe aus dem Boden. Sie sinkt mit allen ins Dunkle.
## Im Bild sinkt nicht die Scheibe: Der ganze Raum darum herum steigt. So bleibt jedes Korn liegen, wo es liegt.

enum P {WARTET, SPIEGEL, WEISS, SCHNITT, SINKT, DUNKEL, AUGEN, VORBEI}

const WAECHST_S := 3.5
const HOCH := 6.0
const RADIUS := 8.2                   # so weit reicht der Schnitt
const NAH := 3.0
const SAUGT_S := 1.3                  # so lange muss man einen Spiegel absaugen
const FAENGT_GRAD := 13.0             # so ungefähr reicht, dann rastet er ein
const WEISS_S := 1.5
const TIEF := 62.0
const LEER_S := 3.2                   # die Batterie geht aus
const DUNKEL_S := 7.0
const AUGEN_S := 9.5

class Alt:                            # ein alter Spiegel
	var ort := Vector3.ZERO           # Fuß
	var mitte := Vector3.ZERO
	var frei := 0.0                   # 0 bis 1, so sauber ist er
	var fest := false                 # eingerastet
	var hin := Vector3.FORWARD        # dorthin wirft er das Licht
	var bild: Node3D
	var glas: Node3D
	var kruste: Node3D
	var ap: AnimationPlayer
	var halter := 0
	var halter_uhr := 0.0

var welt: Welt
var phase := P.WARTET
var uhr := 0.0
var von_selbst := false
var alte: Array[Alt] = []
var hoehe := 0.0                      # so weit ist der Raum schon gestiegen
var _z: Dictionary
var _kristall: MultiMeshInstance3D
var _wuchs := 0.0
var _strahlen: Array[MultiMeshInstance3D]
var _bogen: MeshInstance3D
var _raumteile: Node3D                # Ring, Schacht und das Licht weit oben
var _ring: MeshInstance3D
var _stern: MeshInstance3D
var _steigt: Array = []               # [Knoten, Ruhehöhe]
var _augen: Node3D
var _augen_ap: AnimationPlayer
var _gold: MeshInstance3D
var _gold_licht: OmniLight3D
var _hilft := 0.0
var _saug := 0.0
var _sende := 0.0
var _stimme := 0
var _halte := -1
var _verblasst := 0.0

func aufbauen(w: Welt, d: Dictionary) -> void:
	welt = w
	name = "Regenbogenschnitt"
	_z = Salzkristalle.zahlen(Spiel.bal)["regenbogen"]
	if Spiel.stand.unten_offen():
		phase = P.VORBEI
	elif d.has("alte"):
		_wieder(d["alte"])

func packen() -> Dictionary:
	if alte.is_empty() or phase == P.VORBEI:
		return {}
	return {"alte": alte.map(func(a: Alt) -> Array: return [Lichtwerk._l(a.ort), snappedf(a.frei, 0.01), a.fest])}

func auspacken(d: Dictionary) -> void:
	if phase == P.WARTET and d.has("alte"):
		_wieder(d["alte"])

func _wieder(l: Array) -> void:
	var orte := PackedVector3Array()
	for a: Array in l:
		orte.append(Lichtwerk._v(a[0]))
	_beginnen(orte, true)
	for i in l.size():
		alte[i].frei = float(l[i][1])
		if alte[i].frei >= 1.0:
			_sauber(i, true)
		if l[i][2]:
			_fest(i, true)

func laeuft() -> bool:
	return phase != P.WARTET and phase != P.VORBEI

## Ab dem weißen Licht gehört das Bild dem Schnitt
func kino() -> bool:
	return phase in [P.WEISS, P.SCHNITT, P.SINKT, P.DUNKEL, P.AUGEN]

func spiegel() -> Array[Salzkristalle.Spiegel]:
	return []

func kristalle() -> Kristalle:
	return welt.schichtwelt.brocken as Kristalle

func fertige() -> int:
	return alte.filter(func(a: Alt) -> bool: return a.fest).size()

## Fünf freie Plätze rund um die Mitte
func _plaetze() -> PackedVector3Array:
	var l := PackedVector3Array()
	for i in 5:
		var best := Vector3.INF
		var note := INF
		for v in 60:
			var w := TAU * i / 5.0 + 0.3 + (((v % 15) / 14.0) - 0.5) * 0.9
			var r := 4.6 + 0.55 * (v / 15)
			var p := Vector3(sin(w) * r, 0, cos(w) * r)
			p.y = welt.gelaende.hoehe(p.x, p.z)
			var n := absf(r - 5.2) + (6.0 if kristalle().im_weg(p, 1.3) else 0.0) + absf((v % 15) / 14.0 - 0.5)
			for t in welt.schichtwelt.trichter.liste:
				n += 5.0 * float(Vector2(t.x - p.x, t.z - p.z).length() < 4.2)
			if n < note:
				note = n
				best = p
		l.append(best)
	return l

# ---------- 1: Der klare Kristall und die alten Spiegel ----------

@rpc("authority", "call_local", "reliable")
func _los(orte: PackedVector3Array) -> void:
	_beginnen(orte, false)
	welt.hinweis.emit("Unter dem Boden wird es hell. In der Mitte wächst etwas, und fünf alte Spiegel tauchen auf.")

func _beginnen(orte: PackedVector3Array, schon_da: bool) -> void:
	if phase != P.WARTET:
		return
	phase = P.SPIEGEL
	uhr = WAECHST_S if schon_da else 0.0
	_wuchs = 1.0 if schon_da else 0.0
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = Look.netz("gestein_salz", "SalzNah0")
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D.IDENTITY)
	_kristall = MultiMeshInstance3D.new()
	_kristall.multimesh = mm
	_kristall.material_override = Look.material("salz")
	add_child(_kristall)
	_strahlen = Look.strahlen_bauen(self, 12)
	for o in orte:
		var a := Alt.new()
		a.ort = o
		a.bild = Modelle.laden("alter_spiegel")
		a.bild.position = o
		a.bild.rotation.y = atan2(-o.x, -o.z)
		add_child(a.bild)
		a.glas = a.bild.find_child("Glas", true, false)
		a.kruste = a.bild.find_child("Kruste", true, false)
		a.ap = a.bild.find_child("AnimationPlayer", true, false)
		a.mitte = (a.bild.find_child("Mitte", true, false) as Node3D).global_position - Vector3.UP * position.y
		var quer := Vector3(-o.z, 0, o.x).normalized() * (1.0 if alte.size() % 2 else -1.0)
		a.hin = (-Vector3(o.x, 0, o.z).normalized() * 0.55 + quer + Vector3.UP * 0.25).normalized() # schaut noch daneben
		alte.append(a)
	Klang.spiele_flach("salz_ton_6", 0.5)
	_kristall_zeigen()

func _kristall_zeigen() -> void:
	var h := HOCH * smoothstep(0.0, 1.0, _wuchs)
	var y := welt.gelaende.hoehe(0, 0)
	_kristall.transform = Transform3D(Basis.from_scale(Vector3(4.2, maxf(h, 0.01), 4.2)), Vector3(0, y - 0.05, 0))
	_kristall.multimesh.set_instance_custom_data(0, Look.salz_wert(0, 0.25 + 0.15 * fertige(), 6, 0.3))

func ziel() -> Vector3:
	return Vector3(0, welt.gelaende.hoehe(0, 0) + 2.6, 0)

func nah(p: Vector3) -> int:
	var best := -1
	var weit := NAH
	for i in alte.size():
		var d := Vector2(alte[i].ort.x - p.x, alte[i].ort.z - p.z).length()
		if d < weit and not alte[i].fest:
			weit = d
			best = i
	return best

## Den nächsten, bei dem noch etwas zu tun ist: für Zielanzeige und automatischen Spieler
func naechster(p: Vector3) -> int:
	var best := -1
	var weit := INF
	for i in alte.size():
		var d := alte[i].ort.distance_to(p)
		if not alte[i].fest and d < weit:
			weit = d
			best = i
	return best

## Wohin der Pfeil neben dem Ziel zeigt, null = nirgends
func wohin(von: Vector3) -> Variant:
	var i := naechster(von) if phase == P.SPIEGEL else -1
	return alte[i].ort if i >= 0 else null

func aufforderung() -> String:
	if phase != P.SPIEGEL:
		return ""
	var i := nah(welt.ich.ort)
	if i >= 0 and alte[i].frei < 1.0:
		return "Den alten Spiegel absaugen" if welt.ich.werkzeug == "sauger" else "1 drücken: Sauger nehmen und den alten Spiegel absaugen"
	return "E halten und in die Mitte schauen" if i >= 0 else ""

## Jeden Frame vom eigenen Spieler: absaugen und drehen
func _anpacken(dt: float) -> void:
	var s := welt.ich
	_sende -= dt
	if s.werkzeug == "sauger" and s.saugen.an:
		for i in alte.size():
			var a := alte[i]
			var zu := a.mitte - s.auge()
			if a.frei < 1.0 and zu.length() < Spiel.wert("saug_reichweite") + 2.5 and zu.normalized().dot(s.blick()) > 0.82:
				_saug += dt
				if randf() < dt * 14.0:
					welt.effekte.zeigen("eisstaub", a.mitte + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0))
				if _saug > 0.2:
					_saugt.rpc_id(1, i, _saug)
					_saug = 0.0
				break
	var n := nah(s.ort) if s.steuerung.benutzen and not s.gebunden else -1
	if n >= 0 and alte[n].frei >= 1.0 and (alte[n].halter_uhr <= 0.0 or alte[n].halter == s.id):
		var a := alte[n]
		_halte = n
		a.halter = s.id
		a.halter_uhr = 0.5
		var t := Salzkristalle.ende(s.auge(), s.blick(), 14.0)
		var hin := (s.auge() + s.blick() * t - a.mitte)
		if hin.length() > 1.5:
			a.hin = a.hin.slerp(hin.normalized(), 1.0 - exp(-dt * 7.0)).normalized()
		Klang.schleife("spiegel_dreht", 0.5, 0.7)
		if _sende <= 0.0:
			_sende = 0.1
			_dreht.rpc(n, a.hin)
		var soll := ziel() - a.mitte
		if absf(Vector2(a.hin.x, a.hin.z).angle_to(Vector2(soll.x, soll.z))) < deg_to_rad(FAENGT_GRAD) and absf(a.hin.y) < 0.6: # hoch oder tief ist gleich, die Seite zählt
			_rastet_an.rpc_id(1, n)
	else:
		_halte = -1

@rpc("any_peer", "call_local", "reliable")
func _saugt(i: int, s: float) -> void:
	if Spiel.bin_gastgeber() and phase == P.SPIEGEL and i >= 0 and i < alte.size() and alte[i].frei < 1.0 and s > 0.0:
		_staub.rpc(i, minf(1.0, alte[i].frei + minf(s, 0.5) / SAUGT_S))

@rpc("authority", "call_local", "reliable")
func _staub(i: int, frei: float) -> void:
	if i < alte.size() and alte[i].frei < 1.0:
		alte[i].frei = frei
		if frei >= 1.0:
			_sauber(i, false)

func _sauber(i: int, still: bool) -> void:
	var a := alte[i]
	a.frei = 1.0
	if still:
		a.ap.play("freiwerden")
		a.ap.advance(5.0)
	else:
		a.ap.play("freiwerden")
		Klang.spiele("salz_zerspringt", a.mitte, 0.9, 0.7)
		welt.effekte.zeigen("eisstaub", a.mitte)

@rpc("any_peer", "call_remote", "unreliable_ordered")
func _dreht(i: int, hin: Vector3) -> void:
	if phase == P.SPIEGEL and i >= 0 and i < alte.size() and hin.is_finite() and hin.length_squared() > 0.5 and not alte[i].fest:
		alte[i].halter = multiplayer.get_remote_sender_id()
		alte[i].halter_uhr = 0.5
		alte[i].hin = hin.normalized()

@rpc("any_peer", "call_local", "reliable")
func _rastet_an(i: int) -> void:
	if Spiel.bin_gastgeber() and phase == P.SPIEGEL and i >= 0 and i < alte.size() and not alte[i].fest and alte[i].frei >= 1.0:
		_rastet.rpc(i)

@rpc("authority", "call_local", "reliable")
func _rastet(i: int) -> void:
	if alte[i].frei < 1.0:
		_sauber(i, false)
	_fest(i, false)

func _fest(i: int, still: bool) -> void:
	alte[i].fest = true
	if not still:
		Klang.spiele("spiegel_rastet", alte[i].mitte)
		Klang.spiele_flach("fuenf_toene_%d" % (fertige() - 1))

## Wer nach zwei Minuten noch nicht fertig ist, dem helfen die Milben.
func _helfen(dt: float) -> void:
	if not (von_selbst or uhr > float(_z["hoechstens_s"])):
		return
	_hilft -= dt
	if _hilft <= 0.0:
		_hilft = 0.9 if von_selbst else 8.0
		var i := naechster(welt.ich.ort)
		if i >= 0:
			if not von_selbst and fertige() < 5:
				Klang.spiele("milben_schhh", alte[i].ort, 1.3, 0.5)
			_rastet.rpc(i)

# ---------- 3: Der Regenbogen ----------

@rpc("authority", "call_local", "reliable")
func _phase(p: P) -> void:
	phase = p
	uhr = 0.0
	match p:
		P.WEISS:
			Klang.spiele_flach("laser_an", 0.6)
			_absetzen()
		P.SCHNITT:
			_bogen = Look.regenbogen_bauen(self, Vector3(0, welt.gelaende.hoehe(0, 0), 0), RADIUS)
			var m := _bogen.material_override as ShaderMaterial
			m.set_shader_parameter("flaeche", 0.35)
			m.set_shader_parameter("schneide", 1.0)
			Klang.spiele_flach("regenbogen")
			_schacht_bauen()
			_stimme = 0
		P.SINKT:
			Klang.spiele_flach("scheibe_sinkt")
			_hinauf_beginnen()
		P.DUNKEL:
			Klang.spiele_flach("laser_leer")
			if welt.ich.werkzeug == "laserpointer":
				welt.ich.ansicht.anim("leer")
			welt.schichtwelt.licht.dunkel = true
			_augen_bauen()
		P.AUGEN:
			_augen.visible = true
			_augen_ap.play("aufgehen")
			Klang.spiele_flach("augen_auf")
		P.VORBEI:
			_vorbei()

## Alle stehen auf der Scheibe, wenn sie sich löst. Wer draußen ist, kommt an ihren Rand.
func _absetzen() -> void:
	var s := welt.ich
	var sw := welt.schichtwelt
	var draussen := not s.im_nabel() or s.ort.y < Salzkristalle.BODEN - 20.0 or s.ort.y > Salzkristalle.BODEN + 14.0
	sw.alle_absteigen()
	if draussen or Vector2(s.ort.x, s.ort.z).length() > RADIUS - 1.2:
		var w := atan2(s.ort.x, s.ort.z) if not draussen else TAU * Netz.platz_von(s.id) / 4.0
		s.ort = Vector3(sin(w), 0, cos(w)) * (RADIUS - 2.2)
		s.ort.y = welt.gelaende.hoehe(s.ort.x, s.ort.z)
		s.tempo = Vector3.ZERO
		s.blicke_zu(ziel() + Vector3.UP)
	s.gebunden = true

func _schneiden() -> void:
	var lang := float(_z["schneiden_s"])
	var f := clampf(uhr / lang, 0.0, 1.0)
	var m := _bogen.material_override as ShaderMaterial
	m.set_shader_parameter("kraft", smoothstep(0.0, 1.2, uhr) * (1.0 - smoothstep(lang - 1.0, lang, uhr)))
	m.set_shader_parameter("schneide", smoothstep(1.0, 1.8, uhr))
	var dreh := PI * smoothstep(0.06, 0.94, f) # zwei Füße, jeder schneidet einen halben Kreis
	_bogen.rotation.y = dreh
	if Engine.get_process_frames() % 5 == 0 and f < 0.96:
		for s: float in [-1.0, 1.0]:
			var p := Vector3(cos(dreh), 0, -sin(dreh)) * RADIUS * s
			p.y = welt.gelaende.hoehe(p.x, p.z) + 0.2
			welt.effekte.zeigen("eisstaub", p)
	welt.ich.wackeln(0.12)
	# Die übrigen Kristalle singen mit, einer nach dem anderen verstummt
	var k := kristalle()
	for q in k.liste.size():
		k.licht_soll[q] = 1.0 if fposmod(q * 0.618, 1.0) > f else 0.0
	if _stimme < 12 and uhr > 0.6 + _stimme * lang / 13.0:
		for i in k.liste.size():
			var q := (_stimme * 53 + i) % k.liste.size()
			if k.raum.hoch[q] > 0.05:
				k.klingen(q, 0.55)
				break
		_stimme += 1

# ---------- 4: Die Scheibe sinkt, im Bild steigt der Raum ----------

func _schacht_bauen() -> void:
	_raumteile = Node3D.new()
	_raumteile.visible = false
	add_child(_raumteile)
	_ring = MeshInstance3D.new()
	_ring.mesh = _ring_netz()
	_ring.material_override = Look.material("salz_boden")
	_raumteile.add_child(_ring)
	# Der Schacht: dieselbe Nabelwand wie oben, nur enger
	var w := Look.wand_bauen(_raumteile, 0.0, -TIEF - 14.0, 9, 5)
	var eng := (RADIUS + 0.1) / 17.2
	w.scale = Vector3(eng, 1.0, eng)
	w.position.y = Salzkristalle.BODEN + 0.4
	_stern = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	_stern.mesh = s
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.86, 0.95, 1.0, 0.0)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_stern.material_override = m
	_stern.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_raumteile.add_child(_stern)

## Der Boden außerhalb des Schnitts, als eigener Ring, der mit hinaufgeht
static func _ring_netz() -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	var ringe := 8
	var teile := 72
	for r in ringe + 1:
		var weit := lerpf(RADIUS, 19.4, float(r) / ringe)
		for i in teile + 1:
			var w := TAU * i / teile
			var p := Vector3(sin(w) * weit, 0, cos(w) * weit)
			p.y = Look.salz_hoehe(p.x, p.z) + 0.03
			v.append(p)
			n.append(Vector3.UP)
	for r in ringe:
		for i in teile:
			var a := r * (teile + 1) + i
			idx.append_array([a, a + teile + 1, a + 1, a + 1, a + teile + 1, a + teile + 2])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

func _hinauf_beginnen() -> void:
	_raumteile.visible = true
	_bogen.queue_free()
	_bogen = null
	_kristall.visible = false
	welt.effekte.zeigen("eisstaub", ziel())
	Klang.spiele("salz_zerspringt", ziel(), 0.7)
	for a in alte:
		a.bild.queue_free()
	for x in _strahlen:
		x.visible = false
	var sw := welt.schichtwelt
	_steigt = []
	var k := kristalle()
	for q in k.liste.size():
		if k.raum.mitte[q].length() > 0.0 and Vector2(k.raum.mitte[q].x, k.raum.mitte[q].z).length() > RADIUS - 0.4:
			_steigt.append([k.liste[q].bild, k.liste[q].bild.position.y])
	for n: Node3D in [sw.licht, sw.kathedrale, sw.trichter]:
		_steigt.append([n, n.position.y])
	welt.ich.gebunden = true

func _steigen() -> void:
	var lang := float(_z["sinken_s"])
	var f := clampf(uhr / lang, 0.0, 1.0)
	# Ein Ruck, dann ganz ruhig wie ein Aufzug
	hoehe = TIEF * (0.35 * f * f + 0.65 * smoothstep(0.0, 1.0, f))
	_raumteile.position.y = hoehe
	welt.schichtwelt.raum.hinauf = hoehe
	for e: Array in _steigt:
		if is_instance_valid(e[0]):
			(e[0] as Node3D).position.y = float(e[1]) + hoehe
	# Der helle Raum über einem: erst ein Kreis, dann eine Münze, dann ein Stern
	var m := _stern.material_override as StandardMaterial3D
	m.albedo_color.a = 0.9 * smoothstep(0.35, 0.62, f)
	var weit := lerpf(RADIUS * 1.0, 0.25, smoothstep(0.5, 1.0, f))
	_stern.scale = Vector3(weit, 0.2, weit)
	_stern.position = Vector3(0, Salzkristalle.BODEN + 1.0, 0)
	welt.schichtwelt.kathedrale.finster = 2.0 * smoothstep(0.3, 0.98, f)
	welt.ich.wackeln(0.3 * (1.0 - smoothstep(0.0, 0.12, f)) + 0.05)
	Klang.schleife("urfussel_atmet", smoothstep(0.7, 1.0, f) * 0.7)

# ---------- 5 bis 7: Dunkel, Atmen, Augen ----------

func _augen_bauen() -> void:
	var s := welt.ich
	var vorn := Vector3(s.blick().x, 0, s.blick().z).normalized()
	_augen = Modelle.laden("urfussel_augen")
	_augen_ap = _augen.find_child("AnimationPlayer", true, false)
	add_child(_augen)
	_augen.position = s.ort + vorn * 9.5 + Vector3.UP * 2.7
	_augen.rotation.y = atan2(-vorn.x, -vorn.z)
	_augen.visible = false
	_augen_leuchten(0.0)
	_gold = MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.72
	t.outer_radius = 0.9
	t.rings = 48
	_gold.mesh = t
	_gold.material_override = Look.stoff("Gold")
	add_child(_gold)
	_gold.position = s.ort + vorn * 8.0 + Vector3.UP * 0.75 + vorn.cross(Vector3.UP) * 2.2
	_gold.rotation = Vector3(1.1, s.gier + 0.4, 0.0)
	_gold.visible = false
	_gold_licht = OmniLight3D.new()
	_gold_licht.light_color = Color("ffd890")
	_gold_licht.omni_range = 4.0
	_gold_licht.light_energy = 0.0
	add_child(_gold_licht)
	_gold_licht.position = _gold.position - vorn * 1.6 + Vector3.UP * 0.8

func _augen_leuchten(an: float) -> void:
	for n: String in ["Auge_L", "Auge_R"]:
		(_augen.find_child(n, true, false) as MeshInstance3D).set_instance_shader_parameter("leuchten", an)

func _dunkel(vor: float) -> void:
	Klang.schleife("urfussel_atmet", 1.0)
	# Der Laserpointer zuckt noch zweimal, ganz langsam, dann ist er aus
	welt.schichtwelt.licht.dunkel = not (uhr > 0.7 and uhr < 1.2 or uhr > 1.9 and uhr < 2.1)
	if vor < LEER_S and uhr >= LEER_S:
		welt.hinweis.emit("Batterie leer.")
	var glanz := smoothstep(4.6, 5.1, uhr) * (1.0 - smoothstep(5.3, 6.2, uhr))
	_gold.visible = glanz > 0.01
	_gold_licht.light_energy = 2.6 * glanz
	_gold.rotation.z = 0.25 * (uhr - 5.0)

func _schauen(vor: float) -> void:
	Klang.schleife("urfussel_atmet", 1.0 - smoothstep(AUGEN_S - 1.5, AUGEN_S, uhr))
	_augen_leuchten(smoothstep(0.2, 1.8, uhr) * (1.0 - smoothstep(7.6, 8.6, uhr)))
	for t: Array in [[2.6, "schauen"], [4.6, "blinzeln"], [5.8, "blinzeln"], [7.4, "zugehen"]]:
		if vor < float(t[0]) and uhr >= float(t[0]):
			_augen_ap.play(t[1])

func _vorbei() -> void:
	Klang.schleife("urfussel_atmet", 0.0)
	_zuruecksetzen()
	var s := welt.ich
	s.gebunden = false
	s.tempo = Vector3.ZERO
	_verblasst = 1.0
	if Spiel.LETZTE_SCHICHT == 9: # Schicht 10 gibt es noch nicht: Man steht wieder in der Kathedrale
		get_tree().create_timer(2.6, false).timeout.connect(func() -> void:
			welt.einblendung.emit("Schicht 10: Das Nest des Urfussels", "Dafür braucht ihr alles, was ihr habt."))
	if Spiel.bin_gastgeber():
		welt.durchbruch()

func _zuruecksetzen() -> void:
	hoehe = 0.0
	welt.schichtwelt.raum.hinauf = 0.0
	for e: Array in _steigt:
		if is_instance_valid(e[0]):
			(e[0] as Node3D).position.y = e[1]
	_steigt = []
	for n: Node in [_raumteile, _augen, _gold, _gold_licht, _kristall]:
		if n:
			n.queue_free()
	_raumteile = null
	_kristall = null
	alte.clear()
	welt.schichtwelt.licht.dunkel = false

# ---------- Jeder Frame ----------

func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	if welt == null:
		return
	if _verblasst > 0.0: # es wird langsam wieder hell
		_verblasst = maxf(0.0, _verblasst - dt / 3.0)
		welt.schichtwelt.kathedrale.finster = 2.0 * _verblasst
	var vor := uhr
	uhr += dt
	match phase:
		P.WARTET:
			if Spiel.bin_gastgeber() and Spiel.ist_bereit() and not welt.kitzel.lacht() and welt.schichtwelt.ruhig():
				_los.rpc(_plaetze())
		P.SPIEGEL:
			if _wuchs < 1.0:
				_wuchs = minf(1.0, _wuchs + dt / WAECHST_S)
			_kristall_zeigen()
			_anpacken(dt)
			_alte_zeigen(dt)
			if Spiel.bin_gastgeber():
				if _wuchs >= 1.0:
					_helfen(dt)
				if fertige() == 5 and uhr > 1.5:
					_phase.rpc(P.WEISS)
		P.WEISS: # steigt sanft an und fällt wieder ab
			Weissblende.holen(get_tree()).weiss(smoothstep(0.0, 0.65, uhr) * (1.0 - smoothstep(0.8, WEISS_S, uhr)))
			_alte_zeigen(dt)
			if uhr >= WEISS_S and Spiel.bin_gastgeber():
				_phase.rpc(P.SCHNITT)
		P.SCHNITT:
			_alte_zeigen(dt)
			_schneiden()
			if uhr >= float(_z["schneiden_s"]) and Spiel.bin_gastgeber():
				_phase.rpc(P.SINKT)
		P.SINKT:
			_steigen()
			if uhr >= float(_z["sinken_s"]) and Spiel.bin_gastgeber():
				_phase.rpc(P.DUNKEL)
		P.DUNKEL:
			_dunkel(vor)
			if uhr >= DUNKEL_S and Spiel.bin_gastgeber():
				_phase.rpc(P.AUGEN)
		P.AUGEN:
			_schauen(vor)
			if uhr >= AUGEN_S and Spiel.bin_gastgeber():
				_phase.rpc(P.VORBEI)

func _alte_zeigen(dt: float) -> void:
	var l := []
	var z := ziel()
	for i in alte.size():
		var a := alte[i]
		a.halter_uhr = maxf(0.0, a.halter_uhr - dt)
		if a.fest:
			a.hin = a.hin.slerp((z - a.mitte).normalized(), 1.0 - exp(-dt * 9.0)).normalized()
		var von := Kathedrale.OBEN
		var ein := (a.mitte - von).normalized()
		var n := (a.hin - ein).normalized()
		var x := Vector3.UP.cross(n)
		if x.length() > 0.05 and a.frei >= 1.0:
			var soll := Basis(x.normalized(), n.cross(x.normalized()), n)
			a.glas.global_basis = Basis(a.glas.global_basis.orthonormalized().get_rotation_quaternion().slerp(soll.get_rotation_quaternion(), 1.0 - exp(-dt * 10.0)))
		var hell := 0.35 + 0.65 * a.frei
		if _wuchs >= 1.0:
			l.append([von, a.mitte, Color("fff1cf"), 0.5 * hell, 0.0])
			if a.frei >= 1.0:
				var weit := a.mitte.distance_to(z) if a.fest else minf(Salzkristalle.ende(a.mitte, a.hin, 30.0), float(Salzkristalle.trifft(kristalle().raum, a.mitte, a.hin, 30.0)[0]))
				l.append([a.mitte, a.mitte + a.hin * weit, Kristalle.farbe_von(i), 1.0, 0.0])
	Look.strahlen_setzen(_strahlen, l)

func hindernis_weg(p: Vector3, r: float) -> Vector3:
	if phase in [P.SPIEGEL, P.WEISS, P.SCHNITT]:
		p = welt._raus(p, 0.0, 0.0, 0.75 * _wuchs + r)
		for a in alte:
			p = welt._raus(p, a.ort.x, a.ort.z, 0.8 + r)
	return p

func _exit_tree() -> void:
	Klang.schleife("urfussel_atmet", 0.0)
	if kino() and welt and welt.ich:
		welt.ich.gebunden = false
