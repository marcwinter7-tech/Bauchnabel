class_name RockoPfeffer
extends Archenbild
## Bild 7: Pfeffer. Im Kartoffelsalat war Pfeffer. Alle auf die Arche, Mutti macht das Fenster auf, und der achte Nieser trägt sie
## hinaus. Sie steigen über die Straße, die Stadt, das Tal, bis man sieht, worauf das alles liegt. Es atmet.

const FENSTER := 9.4
const HINAUS := 1.2                   # Sekunden nach dem Nieser ist man durch den Spalt
const STEIGT_S := 27.0
const WEIT := 40.0                    # ab hier steht das Rundbild
const STILL := 43.5                   # die Musik ist weg, niemand spricht
const LA := 54.0
const WORT := 58.0
const ENDE := 65.0
const HOCH := Vector2(42.0, 8250.0)   # Meter über der Straße, am Anfang und am Ende
const ZURUECK := 7875.0               # so weit treibt die Arche dabei zur Seite
const ATEM_S := 9.0
const REELING := {1: Vector3(-1.0, 0.45, 0.55), 14: Vector3(-1.0, 0.45, 0.0), 15: Vector3(-0.8, 0.45, 1.1), 3: Vector3(-0.9, 0.45, -1.0)} # draußen sitzen alle an der Seite, das Segel im Rücken
const BLICK := -0.62                  # so weit schaut man beim Aufstieg von selbst hinunter
const LUFT_ORT := Vector3(0, 400, 0)  # hier oben ist nichts, was man noch sehen könnte

var _kugel := MeshInstance3D.new()
var _stoff := ShaderMaterial.new()
var _mond := DirectionalLight3D.new()
var _draussen := false
var _fahrt := Vector3.ZERO

func beginnen() -> void:
	var a: Ausguck = f.ausguck_holen()
	a.rundbild("muttis_kueche_herd")
	a.jacke(0.62)
	a.licht(0.45, Color("ffb765"))
	a.helligkeit(1.0)
	f.blende.farbe(Color("0c0806"), 0.0, 1.0)
	_arche_holen()
	ruhig_ab = TSCHI + 5.0
	if welt.ich.ort.distance_to(_ort) > 24.0 or welt.ich.ort.y < -4.0:
		var p := Vector2(-4.0 + mein_platz() * 1.4, 35.0)
		hinsetzen(Vector3(p.x, welt.gelaende.hoehe(p.x, p.y), p.y), Ausguck.MITTE)
	f.glas_holen().visible = true
	f.glas.wurm.miene = "lauschen"
	f.ton["kueche"] = [0.7, 1.0]
	_stoff.shader = preload("res://src/welt/finale/aufstieg.gdshader")
	for k in 4:
		_stoff.set_shader_parameter("stufe_%d" % k, load("res://assets/texturen/aufstieg_%d.webp" % k))
	_stoff.set_shader_parameter("rund", load("res://assets/texturen/aufstieg_pano.webp"))
	_stoff.render_priority = -100
	var s := SphereMesh.new()
	s.radius = 300.0
	s.height = 600.0
	s.radial_segments = 48
	s.rings = 24
	_kugel.mesh = s
	_kugel.material_override = _stoff
	_kugel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_kugel.visible = false
	add_child(_kugel)
	_mond.light_color = Color("b9ccff")
	_mond.light_energy = 0.0
	_mond.basis = Basis.looking_at(Vector3(0.42, -0.52, 0.62).normalized()) # steht dort, wo ihn der Himmel in aufstieg.gdshader malt
	_mond.visible = false
	add_child(_mond)

## Der letzte Blick gehört allen: Er lässt sich nicht überspringen.
func ganz_ansehen() -> bool:
	return u > TSCHI + STEIGT_S - 9.0

func schritt(dt: float) -> void:
	var t := f.t
	if jetzt(2.6):
		Klang.spiele_flach("nase_schnieft", 0.9)
		f.hinweis("Im Kartoffelsalat war Pfeffer.")
	if jetzt(EINSTEIGEN_AB - 0.8):
		welt.einblendung.emit("Alle auf die Arche!", "Ihr kennt das ja schon.")
		Klang.spiele("chor_antwort", _ort, 1.1)
		Klang.spiele("motte_gross_gurrt_0", _ort + Vector3(0, 4, 0))
	_einsteigen()
	if not _draussen:
		welt.gelaende.luft = _hub.schritt(dt).y + _luft()
	_milben_rennen()
	_klein_an_bord(dt)
	if u >= 0.0:
		_ablegen(dt)
	arche.transform = _lage()
	_glas_an_bord()
	if _an_bord.has(welt.ich.id):
		_mitfahren(dt)
	if _draussen:
		_steigen()

func _ablegen(dt: float) -> void:
	u += dt
	for k in 2:
		if _jetzt(HA[k], dt) :
			Klang.spiele_flach("rocko_niest_pfeffer_%d" % k)
			f.blende.sprechen(["Ha …", "Haaa …"][k], 1.7, [60, 84][k])
			f.ausguck.stoff().set_shader_parameter("nah", 0.0)
	if _jetzt(HA[2], dt):
		Klang.spiele_flach("rocko_niest_pfeffer_1", 1.12)
		f.blende.sprechen("Haaaaa …", 2.4, 104)
	if _jetzt(FENSTER, dt): # Mutti, ohne hinzusehen
		Klang.spiele_flach("fenster_auf")
		f.hinweis("Mutti macht das Fenster auf. Ohne hinzusehen.")
	if not _draussen:
		Einstellungen.verstummen(smoothstep(FENSTER + 1.4, STILLE + 0.6, u) * 0.9 if u < TSCHI else 0.0)
		f.ton["kueche"] = [0.7 * (1.0 - smoothstep(HA[2], STILLE, u)), 1.0]
	if _jetzt(TSCHI, dt):
		Einstellungen.verstummen(0.0)
		Klang.spiele_flach("rocko_niest_pfeffer_2")
		f.blende.sprechen("TSCHIIIII!", 1.6, 150, Color("fff6e6"))
		welt.ich.wackeln(3.4)
		_hub.v.y = -18.0
		f.blende.farbe(Color("fff6e6"), 0.6, 0.05)
		welt.fusselfeld.stossen(welt.ich.ort, 45.0, Vector3(0, 30, -80))
	if _jetzt(TSCHI + 0.12, dt):
		f.blende.farbe(Color("fff6e6"), 0.0, 0.6)
	if _jetzt(TSCHI + HINAUS - 0.18, dt):
		f.blende.farbe(Color("e9f0ff"), 1.0, 0.16)
	if _jetzt(TSCHI + HINAUS, dt):
		_hinaus()
	if _jetzt(LA, dt):
		Klang.spiele_flach("wurm_la_fragend")
		f.blende.untertitel("„… la?“", 2.8)
		f.glas.wurm.miene = "staunen"
		f.glas.wurm.singt(0.4)
	if _jetzt(WORT, dt):
		f.blende.sprechen("Riese 3.", 5.0, 104, Color("dfe8ff"))
	if _jetzt(ENDE - 2.0, dt):
		f.blende.farbe(Color("05070d"), 1.0, 1.8)
	if u >= ENDE and Spiel.bin_gastgeber():
		f.weiter()

## Aus dem Fenster: Ab jetzt gibt es nur noch die Arche, den Mond und das, was unter ihr liegt.
func _hinaus() -> void:
	_draussen = true
	welt.gelaende.luft = 0.0
	f.blende.farbe(Color("e9f0ff"), 0.0, 0.9)
	Klang.spiele_flach("aufstieg")
	f.ton.erase("kueche")
	f.ausguck.visible = false
	for n in welt.get_children():
		if n != f and not n is Spieler and not n.is_ancestor_of(f) and "visible" in n:
			n.visible = false
	for s: Spieler in welt.spieler.values():
		s.visible = true
	var e := welt.kulisse.umgebung()
	e.ambient_light_color = Color("8ea2e0")
	e.ambient_light_energy = 0.42
	e.background_energy_multiplier = 0.10
	welt.kulisse.sonne().visible = false
	_kugel.visible = true
	_mond.visible = true
	_mond.light_energy = 1.7
	(arche.find_child("Fallschirm", true, false) as Node3D).visible = true

func _steigen() -> void:
	var her := u - TSCHI - HINAUS
	var x := clampf(her / STEIGT_S, 0.0, 1.0)
	var auf := 1.0 - pow(1.0 - x, 1.7) # erst schnell, dann immer ruhiger
	var h := HOCH.x * pow(HOCH.y / HOCH.x, auf)
	_stoff.set_shader_parameter("hoehe", h)
	_stoff.set_shader_parameter("versatz", Vector2(0.0, ZURUECK * pow(h / HOCH.y, 1.15)))
	_stoff.set_shader_parameter("oben", smoothstep(WEIT - TSCHI - 5.0, WEIT - TSCHI + 0.5, her))
	var still := u - STILL
	var atmet := -cos(maxf(0.0, still) / ATEM_S * TAU) * 0.5 + 0.5
	_stoff.set_shader_parameter("atem", atmet * smoothstep(0.0, 2.0, still))
	if still > 0.0:
		Klang.schleife("atem_riese", 0.9 * smoothstep(0.0, 1.0, still) * (1.0 - smoothstep(ENDE - 2.5, ENDE - 0.6, u)))
	_kugel.global_position = welt.ich.kamera.global_position
	Klang.schleife("wind", 0.5 * (1.0 - smoothstep(4.0, STEIGT_S, her)), 1.1)
	if u < ruhig_ab: # der Blick geht von selbst über die Reling hinunter zur Straße
		welt.ich.nick = lerpf(welt.ich.nick, BLICK, 0.12)

func _sitz(k: int) -> Vector3:
	return REELING.get(k, _platz(k)) if _draussen else _platz(k)

## Am Lager, durch den Spalt, dann ruhig im leeren Himmel
func _lage() -> Transform3D:
	var v := welt.gelaende.versatz(_ort.x, _ort.z)
	if u < TSCHI:
		var neig := 0.16 * smoothstep(HA[2], STILLE, u)
		return Transform3D(_grund * Basis(Vector3.RIGHT, -neig + 0.03 * sin(f.t * 3.0)), _ort + Vector3.UP * v)
	var her := u - TSCHI
	if not _draussen:
		var x := clampf(her / HINAUS, 0.0, 1.0)
		var bug := Basis.looking_at(Vector3(0, 0.25, -1).normalized())
		return Transform3D(_grund.slerp(bug, smoothstep(0.0, 0.5, her)), _ort.lerp(Ausguck.MITTE, x) + Vector3.UP * sin(x * PI) * 5.0)
	var ruhig := exp(-(her - HINAUS) * 0.35)
	return Transform3D(Basis.from_euler(Vector3(0.05 * sin(her * 0.9) + 0.28 * ruhig, -PI / 2.0 + 0.10 * sin(her * 0.23), 0.05 * sin(her * 0.7) + 0.3 * ruhig * sin(her * 2.0))), LUFT_ORT + Vector3(0, 0.3 * sin(her * 0.8), 0))

## Der Ohrwurm steht vorn auf dem Deck.
func _glas_an_bord() -> void:
	var x := smoothstep(0.0, 1.0, (f.t - EINSTEIGEN_AB - 1.0) / 2.6)
	var von := _ort + Vector3(-3.0, 0.0, 2.8)
	von.y = welt.gelaende.hoehe(von.x, von.z)
	f.glas.global_transform = Transform3D(arche.basis.orthonormalized() * Basis(Vector3.UP, PI), von.lerp(arche.transform * (_platz(2) + Vector3(0, -0.1, 0)), x) + Vector3.UP * sin(x * PI) * 1.6)
	f.glas.winkt = 0.6 if u > TSCHI + 3.0 and u < STILL else 0.0

func enden() -> void:
	super()
	Klang.schleife("atem_riese", 0.0)
	Klang.schleife("wind", 0.0)
