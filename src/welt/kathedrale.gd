class_name Kathedrale
extends Node3D
## Schicht 9 rundherum: Farbflecken, der Schatten unter dem Boden, Tag und Nacht, der Klang des Raums, und was von selbst geschieht:
## Sonnenstrahl, Brunos Summen, Lachtränen, Ankunft und der Regenbogenfussel. Der Gastgeber entscheidet, wann.

const OBEN := Vector3(1.6, -97.0, 3.2)    # dort kommt das Licht herein
const KOMMT_S := 6.0                      # so lange vorher wird der Sonnenstrahl angekündigt
const STRAHL_R := 2.6
const SUMMT_S := 360.0
const LIED_S := 8.2
const HAELT_INNE_AB := 0.30
const STILL_S := 3.0
const TROPFEN := 14
const TROPFEN_TAKT := 0.5
const ANKUNFT_S := 5.2
const RUTSCHT_S := 2.6

enum E {NICHTS, SONNE, SUMMEN, INNE, TRAENEN}

var welt: Welt
var nacht := 0.0                          # 0 Tag, 1 T-Shirt-Nacht, 2 stockdunkel
var finster := 0.0                        # vom Durchbruch
var was := E.NICHTS
var uhr := 0.0
var ankunft := -1.0
var regenbogen := {}                      # {ort, kennung}, solange einer liegt
var bis_regenbogen := -1.0                # so viele Teile noch
var _z: Dictionary
var _bis_sonne := 200.0
var _bis_summen := 120.0
var _inne_vorbei := false
var _saat := 0
var _beschienen := {}
var _flecken: MultiMeshInstance3D
var _strahl: SpotLight3D
var _kegel: MeshInstance3D
var _kegel_stoff: ShaderMaterial
var _schatten := 0.0
var _schatten_uhr := 0.0
var _tropfen: MultiMesh
var _faellt: Array = []                   # Tränen: [Ort, Zeit bis zum Aufschlag, Kristall]
var _takt := 0.0
var _nr := 0
var _bogen: MeshInstance3D
var _bogen_kristall: Node3D
var _geraeumt := -1.0
var _schluck := 0.0

func aufbauen(w: Welt, d: Dictionary) -> void:
	welt = w
	name = "Kathedrale"
	_z = Salzkristalle.zahlen(Spiel.bal)
	_bis_sonne = float(d.get("sonne", 200.0))
	_bis_summen = float(d.get("summen", 120.0))
	_inne_vorbei = bool(d.get("inne", false))
	bis_regenbogen = float(d.get("regenbogen_in", -1.0))
	_flecken = Look.lichtflecken_bauen(self)
	_strahl = SpotLight3D.new()
	_strahl.position = OBEN
	_strahl.light_color = Color("fff0cf")
	_strahl.spot_range = 44.0
	_strahl.spot_angle = 6.5
	_strahl.light_energy = 0.0
	_strahl.visible = false
	add_child(_strahl)
	_kegel = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 1.1
	c.bottom_radius = STRAHL_R
	c.height = 30.0
	c.radial_segments = 36
	c.cap_top = false
	c.cap_bottom = false
	_kegel.mesh = c
	_kegel_stoff = Look.material("lichtstrahl").duplicate()
	_kegel_stoff.set_shader_parameter("farbe", Color("ffe3a6"))
	_kegel_stoff.set_shader_parameter("auslauf", 0.0)
	_kegel.material_override = _kegel_stoff
	_kegel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_kegel.rotation.x = PI / 2
	_kegel.position.z = -15.0
	_strahl.add_child(_kegel)
	_tropfen_bauen()
	if d.has("regenbogen"):
		regenbogen_legen(Lichtwerk._v(d["regenbogen"]))

func packen() -> Dictionary:
	var d := {"sonne": snappedf(_bis_sonne, 1.0), "summen": snappedf(_bis_summen, 1.0), "inne": _inne_vorbei, "regenbogen_in": snappedf(bis_regenbogen, 1.0)}
	if not regenbogen.is_empty():
		d["regenbogen"] = Lichtwerk._l(regenbogen["ort"])
	return d

func auspacken(d: Dictionary) -> void:
	if d.has("regenbogen"):
		regenbogen_legen(Lichtwerk._v(d["regenbogen"]))

func laeuft() -> bool:
	return was != E.NICHTS or ankunft >= 0.0

func kristalle() -> Kristalle:
	return welt.schichtwelt.brocken as Kristalle

func _process(dt: float) -> void:
	if welt == null:
		return
	_raumklang()
	_licht_setzen(dt)
	if ankunft >= 0.0:
		_ankommen(dt)
	elif Spiel.stand.tiefste < 9 and welt.ich.im_nabel() and welt.ich.tempo.y < -8.0 and welt.ich.ort.y < -113.0 and welt.ich.ort.y > -124.0:
		_ankunft_beginnen()
	if was != E.NICHTS:
		uhr += dt
		match was:
			E.SONNE: _sonne(dt)
			E.SUMMEN: _summen(dt)
			E.INNE:
				if uhr > STILL_S:
					was = E.NICHTS
			E.TRAENEN: _weinen(dt)
	_bogen_zeigen(dt)
	if Spiel.laeuft and Spiel.bin_gastgeber() and not Spiel.stand.unten_offen():
		_planen(dt)

# ---------- Wann was kommt (Gastgeber) ----------

func _planen(dt: float) -> void:
	var sw := welt.schichtwelt
	_regenbogen_zaehlen()
	if sw.schnitt and sw.schnitt.laeuft():
		return
	_bis_sonne -= dt
	_bis_summen -= dt
	if not sw.ruhig() or welt.kitzel.lacht():
		return
	if not _inne_vorbei and Spiel.stand.anteil(Spiel.bal) > HAELT_INNE_AB:
		_inne_vorbei = true
		_los.rpc(E.INNE, 0)
	elif _bis_sonne <= 0.0:
		_bis_sonne = float(_z["sonnenstrahl"]["alle_s"])
		_los.rpc(E.SONNE, randi() % 1000)
	elif _bis_summen <= 0.0:
		_bis_summen = SUMMT_S
		_los.rpc(E.SUMMEN, randi() % 1000)

## Nach einem ganzen Lachanfall kommen die Freudentränen.
func weinen() -> void:
	if Spiel.bin_gastgeber() and Spiel.frei("lachtraenen") and not Spiel.stand.unten_offen():
		_los.rpc(E.TRAENEN, randi() % 1000)

@rpc("authority", "call_local", "reliable")
func _los(art: E, saat: int) -> void:
	was = art
	uhr = 0.0
	_saat = saat
	_beschienen = {}
	_nr = 0
	match art:
		E.SONNE: welt.hinweis.emit("Oben geht die Sonne auf. Gleich fällt ein Strahl bis hier herunter.")
		E.SUMMEN: Klang.spiele_flach("bruno_summt")
		E.TRAENEN:
			_takt = 0.0
			Klang.spiele_flach("bruno_schnieft", 0.8)
			welt.hinweis.emit("Bruno weint vor Lachen. Die Tränen lösen das Salz!")

# ---------- Licht, Schatten, Klang ----------

func _licht_setzen(dt: float) -> void:
	var soll := maxf(minf(welt.nacht.dunkel(), 1.0), finster)
	if absf(soll - nacht) > 0.002:
		nacht = soll
		Look.kathedrale_nacht(nacht, welt.schichtwelt.raum.lichter())
		(Look.material("lichtfleck") as ShaderMaterial).set_shader_parameter("kraft", 1.5 * (1.0 - minf(nacht, 1.0)))
	# Etwas Großes unter dem Boden atmet und zieht langsam seine Kreise. Niemand sagt etwas dazu.
	var ruht := was == E.INNE
	_schatten_uhr += dt * (0.0 if ruht else 1.0)
	_schatten = lerpf(_schatten, 1.0 if ruht else 0.62 + 0.3 * sin(_schatten_uhr * 0.52), 1.0 - exp(-dt * 1.2))
	var w := _schatten_uhr * 0.021
	(Look.material("salz_boden") as ShaderMaterial).set_shader_parameter("schatten", Vector4(-1.5 + 5.0 * sin(w * 1.7), -3.0 + 5.0 * cos(w), 5.5, _schatten * (1.0 - 0.6 * minf(nacht, 1.0))))

func _raumklang() -> void:
	var hier := 1.0 if welt.ich.im_nabel() and welt.ich.ort.y < -90.0 else 0.0
	Klang.andacht = lerpf(Klang.andacht, hier, 0.05)
	Klang.schleife("raum_stille", hier * (0.0 if was == E.INNE else 0.9), 1.0)
	var i := welt.ich
	Klang.schleife("koerner_rollen", 0.35 * hier * i.laufanteil() * float(welt.schichtwelt.masse.dicke(i.ort.x, i.ort.z) > 0.03), 1.0)

func _exit_tree() -> void:
	Klang.andacht = 0.0
	for n: String in ["raum_stille", "koerner_rollen", "traenen", "salz_loest"]:
		Klang.schleife(n, 0.0)

# ---------- Sonnenstrahl ----------

func _sonne(dt: float) -> void:
	var dauer := float(_z["sonnenstrahl"]["dauer_s"])
	var t := uhr - KOMMT_S
	var kraft := smoothstep(-KOMMT_S * 0.4, 0.8, t) * (1.0 - smoothstep(dauer - 1.5, dauer, t))
	_strahl.visible = kraft > 0.0
	var f := clampf(t / dauer, 0.0, 1.0)
	var p := Salzkristalle.sonnenbahn(f, _saat)
	var ziel := Vector3(p.x, Salzkristalle.BODEN, p.y)
	_strahl.look_at_from_position(OBEN, ziel, Vector3.FORWARD)
	_strahl.light_energy = 34.0 * kraft * (1.0 - 0.7 * minf(nacht, 1.0))
	_kegel_stoff.set_shader_parameter("kraft", 0.5 * kraft)
	if t > 0.0 and t < dauer:
		var k := kristalle()
		for q in k.liste.size():
			var m := k.raum.mitte[q]
			if k.raum.hoch[q] > 0.05 and Vector2(m.x - p.x, m.z - p.y).length() < STRAHL_R + k.raum.dick[q]:
				k.licht[q] = maxf(k.licht[q], kraft)
				if not _beschienen.has(q):
					_beschienen[q] = true
					k.klingen(q, 0.7)
					if Spiel.bin_gastgeber():
						k.belichten(q, Lichtwerk.kraft_von("gastgeber") * float(_z["sonnenstrahl"]["arbeit_je_kristall_s"]), OBEN)
		welt.fusselfeld.stossen(ziel, 1.4, Vector3.UP * 0.6 * dt)
	if t >= dauer:
		was = E.NICHTS
		_strahl.visible = false

# ---------- Bruno summt ----------

## Ein tiefer Ton, und die Kristalle antworten einer nach dem anderen.
func _summen(_dt: float) -> void:
	var k := kristalle()
	while _nr < 14 and uhr > 0.55 + _nr * LIED_S / 14.0:
		var q := (_nr * 37 + _saat) % k.liste.size()
		for i in 40:
			if k.raum.hoch[(q + i) % k.liste.size()] > 0.05:
				k.licht[(q + i) % k.liste.size()] = 0.9
				k.klingen((q + i) % k.liste.size(), 0.4, 0.5)
				break
		_nr += 1
	if uhr > LIED_S + 0.8:
		was = E.NICHTS

# ---------- Lachtränen ----------

func _tropfen_bauen() -> void:
	var form := SphereMesh.new()
	form.radius = 0.5
	form.height = 1.0
	form.radial_segments = 24
	form.rings = 16
	_tropfen = MultiMesh.new()
	_tropfen.transform_format = MultiMesh.TRANSFORM_3D
	_tropfen.mesh = form
	_tropfen.instance_count = TROPFEN
	_tropfen.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _tropfen
	var m := Look.stoff("Hatschi").duplicate() as ShaderMaterial
	for w: Array in [["tief", Color("#7fb2bd")], ["haut", Color("#e6f6f4")], ["herz", Color("#fff6e4")]]:
		m.set_shader_parameter(w[0], w[1])
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-25, -130, -25), Vector3(50, 60, 50))
	add_child(mi)

func _weinen(dt: float) -> void:
	var dauer := float(_z["traenen"]["dauer_s"])
	var an := uhr < dauer
	Klang.schleife("traenen", 0.8 if an else 0.0)
	Klang.schleife("salz_loest", 0.6 if an and uhr > 1.5 else 0.0)
	var k := kristalle()
	_takt -= dt
	if an and _takt <= 0.0:
		_takt += TROPFEN_TAKT
		var z := RandomNumberGenerator.new()
		z.seed = _saat * 100 + _nr
		_nr += 1
		var q := z.randi() % k.liste.size()
		for i in k.liste.size():
			if k.raum.hoch[(q + i) % k.liste.size()] > 0.05:
				q = (q + i) % k.liste.size()
				_faellt.append([k.raum.mitte[q] + Vector3.UP * k.raum.hoch[q], 1.3, q, z.randf_range(1.3, 2.4)])
				break
		var a := z.randf() * TAU # und einer daneben, einfach nur nass
		var r := 14.0 * sqrt(z.randf())
		_faellt.append([Vector3(sin(a) * r, Salzkristalle.BODEN, cos(a) * r), 1.3, -1, z.randf_range(0.7, 1.4)])
	var i := 0
	while i < _faellt.size():
		var t: Array = _faellt[i]
		t[1] -= dt
		if t[1] > 0.0:
			if i < TROPFEN:
				var g: float = t[3]
				var wackel := 1.0 + 0.08 * sin(uhr * 13.0 + i)
				_tropfen.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(g * wackel, g * 1.35 / wackel, g * wackel)), (t[0] as Vector3) + Vector3.UP * 17.0 * t[1]))
			i += 1
			continue
		_faellt.remove_at(i)
		welt.effekte.zeigen("schweiss", t[0])
		Klang.spiele("tropfen_klatscht", t[0], 0.55)
		if int(t[2]) >= 0:
			k.licht[t[2]] = 1.0
			welt.effekte.zeigen("eisstaub", t[0])
			if Spiel.bin_gastgeber() and k.raum.hoch[t[2]] > 0.05: # zusammen die halbe eigene Kraft in dieser Zeit
				k.belichten(t[2], Lichtwerk.kraft_von("gastgeber") * float(_z["traenen"]["arbeit_je_s_mal"]) * TROPFEN_TAKT, t[0])
		elif Vector2(welt.ich.ort.x - t[0].x, welt.ich.ort.z - t[0].z).length() < 1.2:
			welt.ich.wackeln(0.25)
	_tropfen.visible_instance_count = mini(_faellt.size(), TROPFEN)
	if not an and _faellt.is_empty():
		was = E.NICHTS

# ---------- Ankunft ----------

## Weiß. Ein Ton. Man rutscht lautlos auf einer schrägen Kristallfläche bis in die Mitte und steht zwischen den Säulen.
func _ankunft_beginnen() -> void:
	ankunft = 0.0
	var i := welt.ich
	i.gebunden = true
	i.tempo = Vector3.ZERO
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = Look.netz("gestein_salz", "SalzNah0")
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D.IDENTITY)
	mm.set_instance_custom_data(0, Look.salz_wert(0, 0.35, 4, 0.4))
	var mi := MultiMeshInstance3D.new()
	mi.name = "Rutsche"
	mi.multimesh = mm
	mi.material_override = Look.material("salz")
	mi.basis = Basis(Vector3.RIGHT, deg_to_rad(62.0)) * Basis.from_scale(Vector3(6.0, 12.0, 5.0))
	mi.position = Vector3(0.0, Salzkristalle.BODEN - 0.9, 2.2)
	add_child(mi)

func _bahn(f: float) -> Vector3:
	var g := welt.gelaende
	var unten := Vector3(0, 0, 1.2)
	unten.y = g.hoehe(unten.x, unten.z)
	var oben := Vector3(0, unten.y + 5.4, 10.4)
	var h := pow(f, 1.6)
	var p := oben.lerp(unten, h)
	p.y = maxf(p.y, g.hoehe(p.x, p.z))
	return p

func _ankommen(dt: float) -> void:
	var war := ankunft
	ankunft += minf(dt, 0.05)
	var i := welt.ich
	var blende := Weissblende.holen(get_tree())
	if war < 0.6:
		blende.weiss(ankunft / 0.6)
		i.ort.y = maxf(i.ort.y - 9.0 * dt, -122.0)
		if ankunft >= 0.6:
			Klang.spiele_flach("salz_ton_4")
			i.gier = 0.0
			i.nick = -0.12
	else:
		blende.weiss(1.0 - smoothstep(1.0, 2.4, ankunft))
		var f := clampf((ankunft - 0.9) / RUTSCHT_S, 0.0, 1.0)
		i.ort = _bahn(f)
		if f >= 1.0 and i.gebunden:
			i.gebunden = false
			i.tempo = Vector3(0, 0, -2.0)
	if ankunft > ANKUNFT_S:
		ankunft = -1.0
		blende.weiss(0.0)
		var r := get_node_or_null("Rutsche") as Node3D
		if r:
			Klang.spiele("salz_zerspringt", r.position + Vector3.UP, 1.1, 0.7)
			for q in 4:
				welt.effekte.zeigen("eisstaub", r.position + Vector3(0, 1.0 + q, 2.0 * q))
			r.queue_free()

## Der erste laute Ton in dieser Stille: Dreißig Milben drehen sich um.
var _geschimpft := false

func laut(ort: Vector3) -> void:
	if not _geschimpft and welt.ich.im_nabel():
		_geschimpft = true
		get_tree().create_timer(0.7, false).timeout.connect(func() -> void: Klang.spiele("milben_schhh", ort + Vector3(3, 0, 2)))

# ---------- Regenbogenfussel ----------

## Einer von 10.000 sichtbaren Teilen. Der Gastgeber zählt mit, was verschwindet.
func _regenbogen_zaehlen() -> void:
	if not Spiel.frei("regenbogen"):
		return
	var jetzt := float(Spiel.stand.lage()["geraeumt"]) / Spiel.bal.flocke(9)
	if bis_regenbogen < 0.0:
		bis_regenbogen = Salzkristalle.bis_regenbogen(true, randf())
	if _geraeumt >= 0.0:
		bis_regenbogen -= maxf(0.0, jetzt - _geraeumt)
	_geraeumt = jetzt
	if bis_regenbogen <= 0.0 and regenbogen.is_empty():
		bis_regenbogen = Salzkristalle.bis_regenbogen(false, randf())
		for i in 30:
			var a := randf() * TAU
			var r := randf_range(3.0, 13.0)
			var p := Vector3(sin(a) * r, 0, cos(a) * r)
			p.y = welt.gelaende.hoehe(p.x, p.z)
			if not kristalle().im_weg(p, 0.8):
				_regenbogen_da.rpc(p)
				break

@rpc("authority", "call_local", "reliable")
func _regenbogen_da(p: Vector3) -> void:
	regenbogen_legen(p)
	Klang.spiele_flach("regenbogenfussel")
	welt.hinweis.emit("Ein Regenbogenfussel! Er liegt unter dem Bogen.")

func regenbogen_legen(p: Vector3) -> void:
	if not regenbogen.is_empty():
		return
	regenbogen = {"ort": p, "uhr": 0.0}
	_bogen = Look.regenbogen_bauen(self, p, 3.4)
	(_bogen.material_override as ShaderMaterial).set_shader_parameter("kraft", 0.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = Look.netz("fussel", "FusselNah0")
	mm.instance_count = 7
	for f in 7: # sieben Farben, zu einem Bällchen verschlungen
		var o := Vector3(sin(f * 2.4), cos(f * 1.7) * 0.8, cos(f * 2.4)) * 0.16
		mm.set_instance_transform(f, Transform3D(Basis.from_euler(Vector3(f, f * 2.0, f * 3.0)).scaled(Vector3.ONE * 0.62), o))
		mm.set_instance_color(f, Color.from_hsv(f / 7.0, 0.62, 1.0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = Look.material("fussel")
	_bogen_kristall = mi
	add_child(mi)
	mi.position = p + Vector3.UP * 0.5

func _bogen_zeigen(dt: float) -> void:
	if regenbogen.is_empty():
		return
	regenbogen["uhr"] += dt
	var p: Vector3 = regenbogen["ort"]
	p.y = welt.gelaende.hoehe(p.x, p.z)
	_bogen.position = p
	_bogen.rotation.y = regenbogen["uhr"] * 0.25
	(_bogen.material_override as ShaderMaterial).set_shader_parameter("kraft", minf(1.0, float(regenbogen["uhr"]) / 1.5) * (0.85 + 0.15 * sin(regenbogen["uhr"] * 2.0)))
	_bogen_kristall.position = p + Vector3.UP * (0.55 + 0.06 * sin(regenbogen["uhr"] * 1.7))
	_bogen_kristall.rotation.y = regenbogen["uhr"] * 0.8
	var i := welt.ich
	var d := i.auge().distance_to(_bogen_kristall.position)
	var saugt: bool = i.werkzeug == "sauger" and i.saugen.an and d < Spiel.wert("saug_reichweite") + 1.0 and (_bogen_kristall.position - i.auge()).normalized().dot(i.blick()) > 0.85
	_schluck = _schluck + dt if saugt or Vector2(i.ort.x - p.x, i.ort.z - p.z).length() < 1.1 else 0.0
	if _schluck > 0.25:
		_schluck = -3.0
		_holen.rpc_id(1)

@rpc("any_peer", "call_local", "reliable")
func _holen() -> void:
	if Spiel.bin_gastgeber() and not regenbogen.is_empty():
		_geholt.rpc(welt._absender())
		var w := Spiel.werte("gastgeber")
		var mal := float(w["preis"]) * (1.0 + Spiel.muehlenwerk.schwung * float(w["schwung_bonus_max"]))
		Spiel.bonus_geben(1000.0 * Spiel.bal.flocke(9) * float(Spiel.bal.schicht(9)["wert"]) * mal)

@rpc("authority", "call_local", "reliable")
func _geholt(wer: int) -> void:
	if regenbogen.is_empty():
		return
	regenbogen = {}
	_bogen.queue_free()
	var o := _bogen_kristall.position
	_bogen_kristall.queue_free()
	Klang.spiele_flach("regenbogenfussel", 1.12)
	welt.effekte.zeigen("funken", o)
	welt.effekte.zeigen("eisstaub", o)
	welt.hinweis.emit("Regenbogenfussel gefangen! Tausendfach wert." if wer == welt.ich.id else "Der Regenbogenfussel ist gefangen! Tausendfach wert.")
