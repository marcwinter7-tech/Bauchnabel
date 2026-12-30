class_name Himmelsereignisse
extends Node3D
## Was in der Wolkenwolle passiert: Schafe aus Wolke, der feste Regenbogen samt Topf, ein Papierflieger, das schwarze Schaf und
## die Milben, die Wolken hüten. Der Gastgeber stößt an, nie zwei große Dinge zugleich.

const SCHAFE := 7
const BOGEN_VON := Vector2(-13.0, -7.5)
const BOGEN_BIS := Vector2(11.5, -9.5)
const BOGEN_HOCH := 7.5
const BOGEN_BREIT := 1.7              # halbe Breite
const BOGEN_WAECHST_S := 3.5
const FLIEGER_S := 26.0
const HIRTEN := 3
const SCHAF_ORT := Vector3(-8.0, 6.5, 9.0)
const WACHSEN_S := 3.0

var welt: Welt
var bogen := 0                        # 0 noch nicht, 1 steht da, 2 Topf besucht
var flieger_t := -1.0
var schaf := ""                       # "", "klein", "gross"
var _bogen_t := 0.0
var _bogenbild: MeshInstance3D
var _topf: Node3D
var _badegast: Node3D
var _flieger: Node3D
var _schwarz: Node3D
var _schwarz_t := -1.0                # seit dem Füttern
var _donnert := 8.0
var _schafe: Array = []               # [Bild, Halbmesser, Höhe, Winkel, Tempo]
var _kopf_hoch := 0.0
var _hirten: Array = []               # [Milbe, Wölkchen, Zeit, Winkel]
var _uhr := 0.0
var _pruefen := 5.0
var _zaehlt := 50.0

func aufbauen(w: Welt, d: Dictionary) -> void:
	welt = w
	name = "Ereignisse"
	var z := RandomNumberGenerator.new()
	z.seed = 47
	for k in SCHAFE:
		var s := WolkenPlatzhalter.schaf()
		add_child(s)
		_schafe.append([s, z.randf_range(20.0, 46.0), z.randf_range(-82.0, -58.0), z.randf() * TAU, z.randf_range(0.010, 0.022) * (1 if k % 2 else -1)])
	bogen = int(d.get("bogen", 0))
	if bogen > 0:
		_bogen_t = BOGEN_WAECHST_S
		_bogen_bauen()
	schaf = str(Spiel.stand.himmel.get("schaf", ""))
	if schaf != "" and not (schaf == "gross" and Spiel.stand.geschafft >= 19):
		_schaf_bauen()

func packen() -> Dictionary:
	return {"bogen": bogen}

func laeuft() -> bool:
	return flieger_t >= 0.0 or _schwarz_t >= 0.0 and _schwarz_t < WACHSEN_S or bogen == 1 and _bogen_t < BOGEN_WAECHST_S

func _anteil() -> float:
	return Spiel.stand.anteil(Spiel.bal)

func _process(dt: float) -> void:
	_uhr += dt
	_schafe_treiben(dt)
	_hueten(dt)
	_bogen_schritt(dt)
	_fliegen(dt)
	_schwarzes_schaf(dt)
	_pruefen -= dt
	if _pruefen > 0.0 or not Spiel.bin_gastgeber() or not Spiel.laeuft or Spiel.stand.unten_offen():
		return
	_pruefen = 1.0
	if not welt.schichtwelt.ruhig() or welt.traeume.laeuft() or Spiel.ist_bereit():
		return
	var z := Wolken.zahlen(Spiel.bal)
	if bogen == 0 and _anteil() >= float(z["regenbogen_ab"]):
		_bogen_kommt.rpc()
	elif not bool(Spiel.stand.himmel.get("flieger", false)) and _anteil() >= float(z["flugzeug_ab"]):
		Spiel.himmel_merken("flieger", true)
		_flieger_kommt.rpc()
	elif schaf == "" and _anteil() >= float(z["schaf_ab"]):
		Spiel.himmel_merken("schaf", "klein")
		_schaf_kommt.rpc()

func standhoehe(x: float, z: float, y: float) -> float:
	if bogen == 0 or _bogen_t < BOGEN_WAECHST_S * 0.9:
		return -INF
	var ab := BOGEN_BIS - BOGEN_VON
	var p := Vector2(x, z) - BOGEN_VON
	var t := p.dot(ab) / ab.length_squared()
	if t < 0.0 or t > 1.0 or absf(p.cross(ab.normalized())) > BOGEN_BREIT:
		return -INF
	var h := _bogen_y(t)
	return h if h <= y + 0.9 else -INF

func aufforderung(s: Spieler) -> String:
	if schaf == "klein" and _schwarz and _schwarz.position.distance_to(s.ort) < 9.0 and _schwarz_t < 0.0:
		return "Die kleine Gewitterwolke traut sich nicht. Schenk ihr einen Blitz!" if Spiel.frei("blitz") else ""
	return ""

# ---------- Schafe ----------

func _schafe_treiben(dt: float) -> void:
	_kopf_hoch = maxf(0.0, _kopf_hoch - dt)
	for k in _schafe.size():
		var s: Array = _schafe[k]
		s[3] += s[4] * dt
		var n: Node3D = s[0]
		n.position = Vector3(sin(s[3]) * s[1], s[2] + 0.6 * sin(_uhr * 0.4 + k), cos(s[3]) * s[1])
		n.rotation = Vector3(0.05 * sin(_uhr * 0.5 + k), s[3] + (PI * 0.5 if s[4] > 0.0 else -PI * 0.5), 0.04 * sin(_uhr * 0.7 + k * 2.0))
		_kauen(n, k, _kopf_hoch > 0.0)

func _kauen(n: Node3D, k: int, schaut: bool) -> void:
	var kopf := n.find_child("Kopf", true, false) as Node3D
	var ziel := -0.35 if schaut else 0.25 + 0.05 * sin(_uhr * 5.0 + k * 1.7)
	kopf.rotation.x = lerpf(kopf.rotation.x, ziel, 0.06)
	kopf.rotation.z = 0.0 if schaut else 0.04 * sin(_uhr * 2.5 + k)

## In diesem Moment, nur einmal: Alle heben die Köpfe.
func alle_schauen() -> void:
	_kopf_hoch = Flug.ERSTES_S

## Bei der Ankunft schwebt eines ganz nah vorbei und kaut.
@rpc("authority", "call_local", "reliable")
func schaf_vorbei(saat: int) -> void:
	var s: Array = _schafe[posmod(saat, SCHAFE)]
	var ich := welt.ich
	var a := atan2(ich.ort.x, ich.ort.z)
	s[1] = maxf(Vector2(ich.ort.x, ich.ort.z).length() + 5.0, 9.0)
	s[2] = ich.ort.y + 1.0
	s[3] = a - s[4] * 14.0 - signf(s[4]) * 0.25
	Klang.spiele("schaf", ich.auge() + ich.blick() * 5.0)

# ---------- Schäfchenmilben ----------

func _hueten(dt: float) -> void:
	if not Spiel.frei("schaefchen"):
		return
	if _hirten.is_empty():
		for k in HIRTEN:
			var m := Moorereignisse.tanzmilbe(false)
			(m.find_child("AnimationPlayer", true, false) as AnimationPlayer).play("laufen" if (m.find_child("AnimationPlayer", true, false) as AnimationPlayer).has_animation("laufen") else "tanzen")
			var set := WolkenPlatzhalter.hirtenset()
			m.add_child(set)
			set.scale = Vector3.ONE * 0.62
			var w := WolkenPlatzhalter.schaf()
			w.scale = Vector3.ONE * 0.7
			add_child(m)
			add_child(w)
			_hirten.append([m, w, k * 7.0, k * 2.1])
	var tr := welt.fusselfeld.trichter[mini(1, welt.fusselfeld.trichter.size() - 1)]
	for k in _hirten.size():
		var h: Array = _hirten[k]
		h[2] += dt
		if h[2] > 21.0:
			h[2] = 0.0
			h[3] += 2.4
		var t: float = clampf(h[2] / 20.0, 0.0, 1.0)
		var aussen := Vector2(sin(h[3]), cos(h[3])) * 14.5
		var ziel := Vector2(tr.x, tr.z) + (aussen - Vector2(tr.x, tr.z)).normalized() * 2.4
		var o := aussen.lerp(ziel, t)
		var hin := (ziel - aussen).normalized()
		var hinter := o - hin * 2.0 + Vector2(-hin.y, hin.x) * sin(_uhr * 1.1 + k) * 0.8
		(h[1] as Node3D).position = Vector3(o.x, welt.gelaende.hoehe(o.x, o.y) + 0.3 + 0.1 * absf(sin(_uhr * 4.0 + k)), o.y)
		(h[0] as Node3D).position = Vector3(hinter.x, welt.gelaende.hoehe(hinter.x, hinter.y), hinter.y)
		for n: Node3D in [h[0], h[1]]:
			n.rotation.y = atan2(hin.x, hin.y)
		(h[1] as Node3D).scale = Vector3.ONE * 0.7 * smoothstep(1.0, 0.92, t) * smoothstep(0.0, 0.05, t)
	_zaehlt -= dt
	if _zaehlt <= 0.0:
		_zaehlt = randf_range(80.0, 150.0)
		Klang.spiele("hirte_zaehlt", (_hirten[0][0] as Node3D).position)

# ---------- Regenbogen ----------

@rpc("authority", "call_local", "reliable")
func _bogen_kommt() -> void:
	bogen = 1
	_bogen_t = 0.0
	_bogen_bauen()
	Klang.spiele("wunsch_0", _bogen_ort(0.5))
	welt.hinweis.emit("Zwischen den Gewittern steht ein Regenbogen. Und er ist fest!")

func _bogen_y(t: float) -> float:
	var g := welt.gelaende
	return lerpf(g.hoehe(BOGEN_VON.x, BOGEN_VON.y), g.hoehe(BOGEN_BIS.x, BOGEN_BIS.y), t) + BOGEN_HOCH * sin(t * PI) - 0.15

func _bogen_ort(t: float) -> Vector3:
	var o := BOGEN_VON.lerp(BOGEN_BIS, t)
	return Vector3(o.x, _bogen_y(t), o.y)

func _bogen_bauen() -> void:
	_bogenbild = MeshInstance3D.new()
	var s := StandardMaterial3D.new()
	s.vertex_color_use_as_albedo = true
	s.vertex_color_is_srgb = true
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.cull_mode = BaseMaterial3D.CULL_DISABLED
	s.roughness = 0.35
	s.rim_enabled = true
	s.rim = 0.4
	s.emission_enabled = true
	s.emission = Color(0.10, 0.10, 0.10)
	_bogenbild.material_override = s
	add_child(_bogenbild)
	_topf = WolkenPlatzhalter.regenbogentopf()
	add_child(_topf)
	_badegast = Moorereignisse.tanzmilbe(false)
	_topf.add_child(_badegast)
	_badegast.position.y = 0.95
	_badegast.scale = Vector3.ONE * 0.8
	_bogen_zeichnen()

const FARBEN := [Color("e8465a"), Color("f48a3c"), Color("f7cf4a"), Color("6fc26a"), Color("4aa9dc"), Color("5a6fd0"), Color("9a62c8")]

func _bogen_zeichnen() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ab := (BOGEN_BIS - BOGEN_VON).normalized()
	var quer := Vector3(-ab.y, 0, ab.x)
	var bis := _bogen_t / BOGEN_WAECHST_S
	const N := 48
	for i in roundi(N * clampf(bis, 0.0, 1.0)):
		var a := _bogen_ort(float(i) / N)
		var b := _bogen_ort(float(i + 1) / N)
		for f in 7:
			var u0 := lerpf(-BOGEN_BREIT, BOGEN_BREIT, f / 7.0)
			var u1 := lerpf(-BOGEN_BREIT, BOGEN_BREIT, (f + 1) / 7.0)
			var e := [a + quer * u0, a + quer * u1, b + quer * u0, b + quer * u1]
			for k: int in [0, 2, 1, 1, 2, 3]:
				st.set_normal(Vector3.UP)
				st.set_color(Color(FARBEN[f], 0.80))
				st.add_vertex(e[k])
	_bogenbild.mesh = st.commit()

func _bogen_schritt(dt: float) -> void:
	if bogen == 0:
		return
	if _bogen_t < BOGEN_WAECHST_S:
		_bogen_t += dt
		_bogen_zeichnen()
	elif fmod(_uhr, 0.5) < dt: # die Wolle unter den Füßen des Bogens sinkt
		_bogen_zeichnen()
	var o := _bogen_ort(1.0)
	_topf.position = Vector3(o.x + 1.6, welt.gelaende.hoehe(o.x + 1.6, o.z), o.z)
	_topf.visible = _bogen_t >= BOGEN_WAECHST_S
	if bogen == 1 and _topf.visible and welt.ich.ort.distance_to(_topf.position) < 2.6:
		bogen = 2
		_topf_besucht.rpc()

@rpc("any_peer", "call_local", "reliable")
func _topf_besucht() -> void:
	if _topf == null:
		return
	bogen = 2
	Klang.spiele("besetzt", _topf.position)
	welt.hinweis.emit("Im Topf badet jemand. „Besetzt!“ Etwas herausgereicht bekommt ihr trotzdem.")
	var t := create_tween()
	t.tween_property(_badegast, "position:y", 1.25, 0.15)
	t.tween_property(_badegast, "position:y", 0.7, 0.4)
	if Spiel.bin_gastgeber():
		welt.schichtwelt.funde.vorziehen(_topf.position.x - 2.4, _topf.position.z + 2.0)

# ---------- Papierflieger ----------

@rpc("authority", "call_local", "reliable")
func _flieger_kommt() -> void:
	flieger_t = 0.0
	_flieger = WolkenPlatzhalter.papierflieger()
	add_child(_flieger)
	var l := Label3D.new()
	l.text = "Mittagspause\nbis 14 Uhr"
	l.font = Stil.schrift("", 20, Color.WHITE, true, 0).get_theme_font("font")
	l.font_size = 110
	l.outline_size = 0
	l.pixel_size = 0.011
	l.modulate = Color("3b4a7c")
	l.shaded = false
	l.position = Vector3(1.9, 0.85, -3.6)
	l.rotation = Vector3(-PI * 0.5 + 0.05, PI * 0.5, 0)
	l.double_sided = true
	_flieger.add_child(l)

func _fliegen(dt: float) -> void:
	if flieger_t < 0.0:
		return
	flieger_t += dt
	var t := flieger_t / FLIEGER_S
	Klang.schleife("flieger_gleitet", 0.8 * smoothstep(0.0, 0.1, t) * smoothstep(1.0, 0.85, t))
	if t >= 1.0:
		flieger_t = -1.0
		_flieger.queue_free()
		_flieger = null
		return
	var hier := _fliegerweg(t)
	var gleich := _fliegerweg(t + 0.01)
	_flieger.position = hier
	var hin := (gleich - hier).normalized()
	_flieger.basis = Basis.looking_at(-hin, Vector3.UP) * Basis(Vector3.BACK, 0.42 * smoothstep(0.08, 0.2, t) * smoothstep(0.8, 0.6, t))

## Durch die Lücke herein, eine weite Schleife um die Insel, dann hinaus in den Dunst
func _fliegerweg(t: float) -> Vector3:
	var a := t * TAU * 1.25
	var r := lerpf(3.0, 30.0, smoothstep(0.0, 0.3, t)) + 260.0 * pow(maxf(0.0, t - 0.68), 1.6) * 3.0
	return Vector3(sin(a) * r, lerpf(-26.0, -74.0, smoothstep(0.0, 0.42, t)) + 20.0 * smoothstep(0.7, 1.0, t), cos(a) * r)

# ---------- Das schwarze Schaf ----------

func _schaf_ort() -> Vector3:
	return Vector3(SCHAF_ORT.x, welt.gelaende.hoehe(SCHAF_ORT.x, SCHAF_ORT.z) + 2.4, SCHAF_ORT.z)

func _schaf_bauen() -> void:
	_schwarz = WolkenPlatzhalter.schaf(true)
	add_child(_schwarz)
	_schwarz.position = _schaf_ort()
	_schwarz.scale = Vector3.ONE * (0.65 if schaf == "klein" else 1.0)
	WolkenPlatzhalter.laune_setzen(_schwarz, 0.08 if schaf == "klein" else 0.55)
	if schaf == "gross":
		_schwarz_t = 99.0

@rpc("authority", "call_local", "reliable")
func _schaf_kommt() -> void:
	schaf = "klein"
	_schaf_bauen()
	Klang.spiele("schwarzes_schaf_huch", _schwarz.position)
	welt.hinweis.emit("Ein leises Donnern, und gleich darauf ein „Huch!“. Da ist eine kleine Gewitterwolke.")

func blitz_schenken(s: Spieler, von: Vector3) -> bool:
	if schaf != "klein" or _schwarz == null or _schwarz_t >= 0.0:
		return false
	var d := _schwarz.position + Vector3.UP * 0.6 - s.auge()
	if d.length() > 24.0 or d.angle_to(s.blick()) > 0.05 + 0.9 / maxf(d.length(), 1.0):
		return false
	_gefuettert.rpc(von)
	return true

@rpc("any_peer", "call_local", "reliable")
func _gefuettert(von: Vector3) -> void:
	if schaf != "klein" or _schwarz == null or not von.is_finite():
		return
	schaf = "gross"
	_schwarz_t = 0.0
	welt.schichtwelt.wolken.blitz_zeigen(von, _schwarz.position + Vector3.UP * 0.6, 0.14)
	if Spiel.bin_gastgeber():
		Spiel.himmel_merken("schaf", "gross")

func _schwarzes_schaf(dt: float) -> void:
	if _schwarz == null:
		return
	if _schwarz_t < 0.0:
		_schwarz.position = _schwarz.position.lerp(_schaf_ort() + Vector3(0, 0.3 * sin(_uhr), 0), minf(1.0, dt * 3.0))
		_schwarz.rotation.y += dt * 0.25
		_donnert -= dt
		if _donnert <= 0.0: # donnert ganz leise und erschrickt
			_donnert = randf_range(9.0, 15.0)
			Klang.spiele("schwarzes_schaf_huch", _schwarz.position, 1.0, 0.7)
			_schwarz.position.y += 0.7
		_kauen(_schwarz, 3, _donnert > 8.0)
		return
	var vor := _schwarz_t
	_schwarz_t += dt
	if vor < WACHSEN_S:
		var t := _schwarz_t / WACHSEN_S
		_schwarz.scale = Vector3.ONE * lerpf(0.65, 1.1, smoothstep(0.0, 0.75, t)) * (1.0 + 0.25 * smoothstep(0.75, 0.8, t) * smoothstep(1.0, 0.82, t))
		WolkenPlatzhalter.laune_setzen(_schwarz, lerpf(0.08, 0.6, smoothstep(0.7, 1.0, t)), 0.9 * smoothstep(0.0, 0.7, t) * smoothstep(1.0, 0.8, t))
		if vor < WACHSEN_S * 0.75 and _schwarz_t >= WACHSEN_S * 0.75:
			Klang.spiele("schwarzes_schaf_bumm", _schwarz.position)
			welt.schichtwelt.wolken.regnen(_schwarz.position, 1.4, 5.0, 3.0)
			if welt.ich.ort.distance_to(_schwarz.position) < 25.0:
				welt.ich.wackeln(0.4)
				welt.hinweis.emit("BUMM! Es strahlt vor Stolz und kommt jetzt mit euch.")
		return
	var ich := welt.ich
	var a := ich.gier + 2.4
	var ziel := ich.ort + Vector3(-sin(a) * 6.0, 2.0 + 0.3 * sin(_uhr), -cos(a) * 6.0) if ich.im_nabel() else _schaf_ort()
	var alt := _schwarz.position
	_schwarz.position = alt.lerp(ziel, 1.0 - exp(-dt * 0.7))
	var weg := _schwarz.position - alt
	if weg.length() > 0.004:
		_schwarz.rotation.y = lerp_angle(_schwarz.rotation.y, atan2(weg.x, weg.z), 1.0 - exp(-dt * 3.0))
	_kauen(_schwarz, 1, false)

func schaf_position() -> Vector3:
	return _schwarz.position if _schwarz and schaf == "gross" else Vector3.INF
