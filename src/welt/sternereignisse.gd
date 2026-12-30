class_name Sternereignisse
extends Node3D
## Was im All passiert: der winzige Mond, auf dem schon jemand war, ein Brief, die Finsternis und alle vier Minuten ein Komet.
## Der Gastgeber stößt an, nie zwei Dinge zugleich. Alles läuft danach bei jedem nach derselben Uhr.

enum E { NICHTS, BRIEF, FINSTERNIS, KOMET }
const BRIEF_S := 110.0
const LESEN_S := 8.0
const KOMET_S := 22.0
const KOMET_GOLD := 10
const NAH := 9.0

var welt: Welt
var raum: Sternenraum
var art := E.NICHTS
var t := 0.0
var reitet := false
var _mond: Node3D
var _mond_da := 0.0
var _brief: Node3D
var _liest := -1.0
var _brief_von := Vector3.ZERO
var _brief_nach := Vector3.ZERO
var _komet: Node3D
var _schweif: MeshInstance3D
var _schweifstoff: ShaderMaterial
var _k_von := Vector3.ZERO
var _k_mitte := Vector3.ZERO
var _k_nach := Vector3.ZERO
var _gold := 0
var _komet_in := 60.0
var _pruefen := 5.0
var _uhr := 0.0
var _traum_mal := 1.0

func aufbauen(w: Welt, r: Sternenraum, d: Dictionary) -> void:
	welt = w
	raum = r
	name = "Ereignisse"
	_komet_in = float(d.get("komet_in", 60.0))
	if d.has("mond"):
		var o: Array = d["mond"]
		_mond_bauen(Vector3(o[0], o[1], o[2]))
		_mond_da = 1.0
	if art == E.NICHTS and str(Spiel.stand.sterne.get("brief", "")) == "unterwegs": # beim Speichern flog er gerade
		Spiel.stand.sterne["brief"] = "post"

func packen() -> Dictionary:
	var d := {"komet_in": snappedf(_komet_in, 1.0)}
	if _mond:
		d["mond"] = [snappedf(_mond.position.x, 0.1), snappedf(_mond.position.y, 0.1), snappedf(_mond.position.z, 0.1)]
	return d

func auspacken(d: Dictionary) -> void:
	if d.has("mond") and _mond == null:
		var o: Array = d["mond"]
		_mond_bauen(Vector3(o[0], o[1], o[2]))
		_mond_da = 1.0

func laeuft() -> bool:
	return art != E.NICHTS

func still() -> float:
	return smoothstep(0.0, 3.0, t) * (1.0 - smoothstep(_finster_s() - 3.0, _finster_s(), t)) if art == E.FINSTERNIS else 0.0

func _finster_s() -> float:
	return float(Sternstaub.zahlen(Spiel.bal)["finsternis_s"])

func _process(dt: float) -> void:
	_uhr += dt
	_mond_schweben(dt)
	if art != E.NICHTS:
		t += dt
	match art:
		E.BRIEF: _brief_fliegt(dt)
		E.FINSTERNIS: _verfinstern()
		E.KOMET: _komet_zieht(dt)
	if Spiel.bin_gastgeber() and Spiel.laeuft and Spiel.frei("kometengold") and not raum.parade.laeuft():
		_komet_in -= dt
	_pruefen -= dt
	if _pruefen > 0.0 or not Spiel.bin_gastgeber() or not Spiel.laeuft or Spiel.stand.unten_offen():
		return
	_pruefen = 1.0
	if art != E.NICHTS or not raum.drin and not Netz.verbunden or not welt.schichtwelt.ruhig() or welt.traeume.laeuft() or Spiel.ist_bereit() or raum.parade.laeuft():
		return
	var z := Sternstaub.zahlen(Spiel.bal)
	var a := Spiel.stand.anteil(Spiel.bal)
	if _mond == null and a >= float(z["erster_ab"]):
		_mond_kommt.rpc(freier_ort(5.0))
	elif not Spiel.stand.sterne.has("brief") and a >= float(z["brief_ab"]):
		Spiel.stern_merken("brief", "unterwegs")
		var s := welt.ich
		var seite := s.blick().cross(Vector3.UP).normalized()
		var vor := s.auge() + s.blick() * 15.0
		_brief_kommt.rpc(vor - seite * 38.0 + Vector3.UP * 5.0, vor + seite * 3.0)
	elif not bool(Spiel.stand.sterne.get("finsternis", false)) and a >= float(z["finsternis_ab"]):
		Spiel.stern_merken("finsternis", true)
		_finster_wird.rpc()
	elif Spiel.frei("kometengold") and _komet_in <= 0.0:
		_komet_in = float(z["komet"]["alle_s"])
		komet_los()

func komet_los() -> void:
	var w := randf() * TAU
	var von := Vector3(sin(w), randf_range(-0.35, 0.5), cos(w)).normalized()
	var quer := von.cross(Vector3.UP).normalized()
	_komet_kommt.rpc(von * 74.0, quer * randf_range(16.0, 24.0) + Vector3.UP * randf_range(9.0, 18.0), (-von + quer * 0.5).normalized() * 74.0, welt.fusselfeld.kennungen_holen(KOMET_GOLD))

## Weit weg von allen Planeten und nicht über der Mühle
func freier_ort(r: float) -> Vector3:
	var best := Vector3.ZERO
	var note := -INF
	for k in 60:
		var h := 1.0 - 2.0 * (k + 0.5) / 60.0
		var a := k * 2.399
		var o := Vector3(sqrt(1.0 - h * h) * cos(a), h * 0.7, sqrt(1.0 - h * h) * sin(a)).normalized() * (24.0 + 4.0 * (k % 4))
		var n := minf(raum.planeten.abstand(raum.planeten.naechster(o + Sternenraum.MITTE), o + Sternenraum.MITTE) - r, 8.0) if raum.planeten.uebrig() > 0 else 8.0
		n -= absf(o.distance_to(welt.ich.ort - Sternenraum.MITTE) - 22.0) * 0.1
		if n > note:
			note = n
			best = o
	return best + Sternenraum.MITTE

# ---------- Der Erste ----------

@rpc("authority", "call_local", "reliable")
func _mond_kommt(o: Vector3) -> void:
	_mond_bauen(o)
	welt.einblendung.emit("Da steht eine Fahne", "Auf einem winzigen Mond. War schon jemand hier?")
	Klang.spiele_flach("sternbild_3")

func _mond_bauen(o: Vector3) -> void:
	_mond = SternPlatzhalter.mondfahne()
	add_child(_mond)
	_mond.position = o
	_mond.rotation = Vector3(0.12, atan2(-o.x, Sternenraum.MITTE.z - o.z), 0.10)
	var l := OmniLight3D.new()
	l.light_color = Color("ffdca8")
	l.light_energy = 0.7
	l.omni_range = 9.0
	l.position = Vector3(1.0, 5.0, 3.0)
	_mond.add_child(l)

func _mond_schweben(dt: float) -> void:
	if _mond == null:
		return
	_mond_da = move_toward(_mond_da, 1.0, dt / 3.0)
	_mond.scale = Vector3.ONE * maxf(0.01, smoothstep(0.0, 1.0, _mond_da))
	_mond.rotation.z = 0.10 + 0.03 * sin(_uhr * 0.3)
	if _stuhl():
		_stuhl().visible = not bool(Spiel.stand.sterne.get("mondfahne", false))

func _stuhl() -> Node3D:
	return _mond.find_child("Klappstuhl", true, false) as Node3D

func _am_mond(s: Spieler) -> bool:
	return _mond != null and _mond_da >= 1.0 and s.ort.distance_to(_mond.position + Vector3.UP) < 6.0 and not bool(Spiel.stand.sterne.get("mondfahne", false))

@rpc("any_peer", "call_local", "reliable")
func _stuhl_fassen() -> void:
	if bool(Spiel.stand.sterne.get("mondfahne", false)):
		return
	Klang.spiele("sternbild_5", _mond.position)
	welt.hinweis.emit("Der Klappstuhl ist noch warm. Er kommt mit ins Lager.")
	if Spiel.bin_gastgeber():
		Spiel.stern_merken("mondfahne", true)

# ---------- Der Brief ----------

@rpc("authority", "call_local", "reliable")
func _brief_kommt(von: Vector3, nach: Vector3) -> void:
	art = E.BRIEF
	t = 0.0
	_liest = -1.0
	_brief_von = von
	_brief_nach = nach
	_brief = SternPlatzhalter.riesenbrief()
	add_child(_brief)
	_brief.position = von
	Klang.spiele("sternbild_1", von)
	welt.einblendung.emit("Ein Brief", "Er trudelt vorbei, groß wie ein Tor.")

func _brief_fliegt(dt: float) -> void:
	if _brief == null:
		return
	var k := get_viewport().get_camera_3d()
	if _liest >= 0.0:
		var war := _liest
		_liest += dt
		# zwischen Auge und Sonne, damit das Licht hindurchfällt
		var sonne := Sternenraum.SONNE.normalized()
		var hin := welt.ich.auge() + sonne * 7.5
		var f := 1.0 - exp(-dt * 2.4)
		_brief.position = _brief.position.lerp(hin, f)
		_brief.basis = _brief.basis.orthonormalized().slerp(Basis.looking_at(sonne), f)
		var durch := _brief.find_child("Durch", true, false) as Label3D
		if durch:
			durch.modulate.a = smoothstep(2.2, 4.0, _liest) * (1.0 - smoothstep(LESEN_S - 0.6, LESEN_S + 0.6, _liest))
			for l: Label3D in _brief.find_children("*", "Label3D", true, false):
				if l != durch:
					l.modulate.a = 1.0 - 0.75 * smoothstep(1.6, 3.6, _liest)
		if war < 2.2 and _liest >= 2.2:
			Klang.spiele_flach("sternbild_6")
		if _liest > LESEN_S:
			_brief_weg()
		return
	var u := clampf(t / 22.0, 0.0, 1.0)
	_brief.position = _brief_von.lerp(_brief_nach, 1.0 - pow(1.0 - u, 2.0)) + Vector3(0, 0.6 * sin(t * 0.5), 0)
	var zu := (k.global_position - _brief.position).normalized() if k else Vector3.BACK
	var soll := Basis.looking_at(-zu) * Basis.from_euler(Vector3(0.25 * sin(t * 0.4), 0.45 * sin(t * 0.31), 0.2 * sin(t * 0.27)))
	_brief.basis = _brief.basis.orthonormalized().slerp(soll, 1.0 - exp(-dt * 0.8))
	if t > BRIEF_S and Spiel.bin_gastgeber():
		_brief_lesen.rpc() # die Milbenpost hält ihn selbst gegen die Sonne

@rpc("any_peer", "call_local", "reliable")
func _brief_lesen() -> void:
	if art == E.BRIEF and _liest < 0.0:
		_liest = 0.0
		welt.ich.blicke_zu(welt.ich.auge() + Sternenraum.SONNE.normalized() * 10.0) if raum.drin and welt.ich.oben == Basis.IDENTITY and welt.ich.ort.distance_to(_brief.position) < 16.0 else null

func _brief_weg() -> void:
	art = E.NICHTS
	var b := _brief
	_brief = null
	var tw := create_tween()
	tw.tween_property(b, "position", b.position + Vector3(20, 34, 0), 3.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(b, "scale", Vector3.ONE * 0.05, 3.5).set_ease(Tween.EASE_IN)
	tw.tween_callback(b.queue_free)
	Klang.spiele("rakete_brause", b.position, 1.3, 0.6)
	welt.hinweis.emit("Die Milbenpost nimmt den Brief mit. Irgendwann kommt er an.")
	if Spiel.bin_gastgeber():
		Spiel.stern_merken("brief", "post")

# ---------- Finsternis ----------

@rpc("authority", "call_local", "reliable")
func _finster_wird() -> void:
	art = E.FINSTERNIS
	t = 0.0
	Klang.spiele_flach("finsternis")
	if raum.drin and welt.ich.gefuehrt == Callable() and not welt.ich.mond.aktiv():
		welt.einblendung.emit("Es wird dunkel", "Ein Planet schiebt sich vor die Sonne.")

func _verfinstern() -> void:
	var lang := _finster_s()
	raum.verdeckt = smoothstep(0.0, 5.0, t) * (1.0 - smoothstep(lang - 4.5, lang, t))
	raum.faden = maxf(0.0, 0.95 * smoothstep(9.0, 15.0, t) * (1.0 - smoothstep(lang - 5.0, lang - 2.5, t)))
	raum.planeten.haelt_an = t > 1.0 and t < lang - 2.0
	if t >= lang:
		raum.planeten.haelt_an = false
		raum.verdeckt = 0.0
		raum.faden = 0.0
		art = E.NICHTS

# ---------- Komet ----------

@rpc("authority", "call_local", "reliable")
func _komet_kommt(von: Vector3, mitte: Vector3, nach: Vector3, basis: int) -> void:
	art = E.KOMET
	t = 0.0
	_k_von = von + Sternenraum.MITTE
	_k_mitte = mitte + Sternenraum.MITTE
	_k_nach = nach + Sternenraum.MITTE
	_gold = 0
	_basis = basis
	if _komet == null:
		_komet_bauen()
	_komet.visible = true
	_schweif.visible = true
	_komet.position = _k_von
	Klang.spiele_flach("komet")
	welt.einblendung.emit("Ein Komet", "Sein Schweif ist aus Gold. Man kann mitreiten.")

var _basis := 0

func _bahn(u: float) -> Vector3:
	return _k_von.lerp(_k_mitte, u).lerp(_k_mitte.lerp(_k_nach, u), u)

func _komet_bauen() -> void:
	_komet = Node3D.new()
	add_child(_komet)
	var m := Planeten._haut("haarspray", 3, 0.6)
	m.set_instance_shader_parameter("gross", 1.3)
	m.scale = Vector3.ONE * 1.25
	_komet.add_child(m)
	var hof := MeshInstance3D.new()
	hof.mesh = SternPlatzhalter.kugelnetz(3)
	var s := ShaderMaterial.new()
	s.shader = load("res://src/welt/druckwelle.gdshader")
	s.set_shader_parameter("farbe", Color("ffd98a"))
	s.set_shader_parameter("kraft", 0.9)
	hof.material_override = s
	hof.scale = Vector3.ONE * 1.9
	hof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_komet.add_child(hof)
	var l := OmniLight3D.new()
	l.light_color = Color("ffd070")
	l.light_energy = 2.6
	l.omni_range = 22.0
	_komet.add_child(l)
	_schweif = MeshInstance3D.new()
	_schweif.mesh = SternPlatzhalter.seilnetz()
	_schweifstoff = ShaderMaterial.new()
	_schweifstoff.shader = load("res://src/welt/schweif.gdshader")
	_schweifstoff.set_shader_parameter("rausch", load("res://assets/texturen/rausch3d.res"))
	_schweif.material_override = _schweifstoff
	_schweif.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_schweif.custom_aabb = AABB(Vector3(-90, -290, -90), Vector3(180, 180, 180))
	add_child(_schweif)

func _komet_zieht(dt: float) -> void:
	var u := clampf(t / KOMET_S, 0.0, 1.0)
	var o := _bahn(u)
	_komet.position = o
	_komet.rotate(Vector3(0.3, 0.8, 0.2).normalized(), dt * 1.4)
	_schweifstoff.set_shader_parameter("p0", o)
	_schweifstoff.set_shader_parameter("p1", _bahn(maxf(0.0, u - 0.13)))
	_schweifstoff.set_shader_parameter("p2", _bahn(maxf(0.0, u - 0.26)))
	_schweifstoff.set_shader_parameter("kraft", smoothstep(0.0, 0.08, u) * (1.0 - smoothstep(0.92, 1.0, u)))
	var nah := 1.0 - smoothstep(10.0, 60.0, welt.ich.ort.distance_to(o))
	Klang.schleife("komet_zieht", 0.8 * nah if raum.drin else 0.0)
	var faellig := int(smoothstep(0.2, 0.8, u) * KOMET_GOLD)
	while _gold < faellig:
		var z := RandomNumberGenerator.new()
		z.seed = _basis + _gold
		var menge := Spiel.bal.flocke(20)
		var weg := Vector3(z.randfn(), z.randfn(), z.randfn()) * 1.2
		welt.fusselfeld.anlegen(o + weg, weg, menge, menge * float(Spiel.bal.schicht(20)["wert"]) * 5.0, Color("ffcf5a"), Tank.art_fuer(4, 20), _basis + _gold)
		_gold += 1
	if reitet:
		var ich := welt.ich
		ich.ort = o + Vector3.UP * 1.25
		ich.tempo = Vector3.ZERO
		ich.tritt._alt = INF
		if ich.steuerung.springen or u > 0.93:
			_absteigen()
	if u >= 1.0:
		_komet.visible = false
		_schweif.visible = false
		art = E.NICHTS

func _absteigen() -> void:
	reitet = false
	welt.ich.sitzt = false
	welt.ich.tempo = (_k_nach - _k_von).normalized() * 6.0

func _am_kometen(s: Spieler) -> bool:
	return art == E.KOMET and not reitet and not s.sitzt and s.ort.distance_to(_komet.position) < NAH and t < KOMET_S * 0.85

# ---------- E ----------

func benutzen() -> bool:
	var s := welt.ich
	if art == E.BRIEF and _liest < 0.0 and s.ort.distance_to(_brief.position) < 18.0:
		_brief_lesen.rpc()
		return true
	if _am_kometen(s):
		s.oben = Basis.IDENTITY
		s.sitzt = true
		reitet = true
		Klang.spiele_flach("lasso_legt_sich", 1.2)
		return true
	if _am_mond(s):
		_stuhl_fassen.rpc()
		return true
	return false

func aufforderung(s: Spieler) -> String:
	if reitet:
		return "Leertaste: Absteigen"
	if art == E.BRIEF and _liest < 0.0 and s.ort.distance_to(_brief.position) < 18.0:
		return "E: Gegen die Sonne halten"
	if _am_kometen(s):
		return "E: Auf dem Kometen mitreiten"
	if _am_mond(s):
		return "E: Den Klappstuhl anfassen"
	return ""

func _exit_tree() -> void:
	Klang.schleife("komet_zieht", 0.0)
	if reitet and is_instance_valid(welt.ich):
		welt.ich.sitzt = false
