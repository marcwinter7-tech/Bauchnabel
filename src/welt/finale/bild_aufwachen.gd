class_name BildAufwachen
extends Finalebild
## Bild 5: Er wacht auf. Erst ein Auge, groß wie ein See, dann das andere, der Blick zum Wecker, eine lange Pause.
## Dann kippt die Welt: Zähneputzen, Hose, Treppe, Hupe. Wer nicht festhält, rutscht. Am Ende fällt das Hemd wie ein Vorhang.

const WAS := 9.6
const KIPPT := 12.8
const HEMD := 24.5
const DAUER := 31.5
const PLATZ := Vector2(0.0, 23.2)       # vorn am Nabelrand, da steht nichts zwischen uns und Brunos Gesicht
## Beginn, Neigung in Grad (seitlich, nach vorn), Klang
const STATIONEN := [[12.8, 25.0, -6.0, "rums"], [15.2, -14.0, 4.0, "buersten"], [17.6, 18.0, 9.0, "stampfer"], [19.6, -22.0, -8.0, "rums"], [21.6, 12.0, 6.0, "mobil_hupe"], [23.6, 0.0, 0.0, ""]]
const RUTSCHER := ["fass", "zelt", "badeente", "kernseife"]

var haelt := false
var _neig := Feder.new(16.0, 4.2)
var _hemd: Hemd
var _dinge: Array[Node3D] = []
var _treppe := 0.0
var klein := KleinerFussel.new()

func beginnen() -> void:
	f.blende.farbe(Color.BLACK, 0.0, 0.1)
	var o := PLATZ
	var p := o + Vector2(1.3, 0.3) * (mein_platz() - 1.5)
	hinsetzen(Vector3(p.x, welt.gelaende.hoehe(p.x, p.y), p.y), Vector3.INF)
	welt.ich.sitzt = false
	add_child(klein)
	klein.muetze_auf(true)
	klein.position = _boden(o + Vector2(2.2, -2.4))
	klein.rotation.y = PI
	klein.ruhe("stehen", 0.0)
	welt.anfall.gesicht.pose("ruhe")
	f.orchester = 0

func _boden(p: Vector2) -> Vector3:
	return Vector3(p.x, welt.gelaende.hoehe(p.x, p.y) + welt.gelaende.versatz(p.x, p.y), p.y)

func schritt(dt: float) -> void:
	var t := f.t
	var g := welt.anfall.gesicht
	if jetzt(0.6):
		welt.hinweis.emit("Psst. Da oben bewegt sich etwas.")
		welt.ich.fuehren(_schau_hin)
	if jetzt(1.6):
		g.pose("auge_auf", 30.0)
		g.blick = Vector2.ZERO
		Klang.spiele_flach("augen_auf", 0.7)
	if jetzt(3.6):
		g.blinzeln()
		Klang.spiele_flach("bruno_schnieft", 0.95, 0.7)
	if jetzt(5.4):
		g.blick = Vector2(-0.9, -1.0) # auf die Hand, da steckt der Ring
	if jetzt(7.0):
		g.blick = Vector2(1.3, -0.1) # zum Wecker
		Klang.schleife("feder_tickt", 0.8, 0.9)
	if jetzt(8.6):
		g.pose("staunt", 40.0)
		g.blinzeln_an = false
		Klang.schleife("feder_tickt", 0.0)
	if jetzt(WAS):
		g.pose("ruft", 120.0)
		g.blick = Vector2.ZERO
		Klang.spiele_flach("bruno_was")
		f.blende.sprechen("WAS?!  SCHON SO SPÄT?!", 2.9, 92, Color("fff0d0"))
		welt.ich.wackeln(2.6)
		klein.huepfen(1.6)
		welt.fusselfeld.stossen(welt.ich.ort, 40.0, Vector3(0, 16, 6))
	if jetzt(KIPPT - 0.6):
		welt.ich.loslassen()
		welt.einblendung.emit("Festhalten!", "Er steht auf.")
	for s: Array in STATIONEN:
		if jetzt(s[0]):
			_station(s)
	_kippen(dt)
	_rutschen_lassen(dt)
	if t > HEMD:
		_hemd_faellt()
	if t >= DAUER and Spiel.bin_gastgeber():
		f.weiter()

var _blick := 0.0
var _blick_von := Basis()

## Der Blick geht von selbst zum Gesicht und bleibt dort, bis Bruno aufspringt.
func _schau_hin(dt: float, k: Camera3D) -> void:
	welt.ich.kamera_normal(dt)
	_blick = minf(1.0, _blick + dt / 1.6)
	var ziel := Basis.looking_at(BrunosGesicht.richtung() + Vector3(0, 0.0, 0))
	k.global_basis = k.global_basis.orthonormalized().slerp(ziel, smoothstep(0.0, 1.0, _blick))
	k.fov = lerpf(float(Einstellungen.hole("sichtfeld")), 46.0, smoothstep(0.0, 1.0, _blick))
	welt.ich.gier = lerp_angle(welt.ich.gier, 0.0, 1.0 - exp(-dt * 3.0))
	welt.ich.nick = lerpf(welt.ich.nick, 0.18, 1.0 - exp(-dt * 3.0))

func _station(s: Array) -> void:
	var mal := 1.0 if Einstellungen.hole("wackeln") else 0.2
	_neig.ziel = Vector3(deg_to_rad(s[2]), 0, deg_to_rad(s[1])) * mal
	if s[3] != "":
		Klang.spiele_flach(s[3], 0.8)
		welt.ich.wackeln(1.8)
		for k in 4:
			_werfen()
	if not haelt: # wer steht, rutscht den Hang hinunter
		welt.ich.schleudern(Vector3(-sign(float(s[1])) * 5.0, 4.0, 1.5))
	welt.fusselfeld.stossen(welt.ich.ort, 30.0, Vector3(-sign(float(s[1])) * 14.0, 12, 2))

func _kippen(dt: float) -> void:
	var ich := welt.ich
	var soll := f.t > KIPPT - 1.0 and f.t < HEMD + 1.5 and ich.steuerung.benutzen
	if soll != haelt:
		haelt = soll
		ich.sitzt = soll
		if soll:
			Klang.spiele_flach("harke_haken", 1.2, 0.8)
	var n := _neig.schritt(dt)
	ich.schieflage = n * 0.8 if f.t > KIPPT else Vector3.ZERO
	welt.gelaende.luft = lerpf(welt.gelaende.luft, 1.4 * absf(n.z) + (0.7 * absf(sin(f.t * 5.2)) if f.t > 19.4 and f.t < 23.4 else 0.0), 1.0 - exp(-dt * 6.0))
	if f.t > KIPPT and f.t < HEMD:
		Klang.schleife("sturm", 0.35 + 0.4 * absf(n.z), 0.8)
		_treppe += dt
		if f.t > 19.4 and f.t < 23.4 and _treppe > 0.42: # die Treppe hinunter, Stufe für Stufe
			_treppe = 0.0
			Klang.spiele_flach("stampfer", 0.6, 0.9)
			ich.wackeln(1.0)
			ich.kopfstoss(Vector3(0, -1.6, 0))

## Tassen, Seife, eine Badeente: Was nicht angenäht ist, fliegt vorbei.
func _werfen() -> void:
	var name: String = ["badeente", "matroschka", "pokal", "teetasse", "wecker"].filter(func(n: String) -> bool: return Modelle.da(n)).pick_random() if Modelle.da("badeente") else ""
	if name == "":
		return
	var n := Modelle.laden(name)
	var fest := n.find_child("Kollision")
	if fest: fest.queue_free()
	add_child(n)
	var gross := (randf_range(0.10, 0.2) if name == "badeente" else randf_range(0.5, 1.0))
	var seite := signf(_neig.ziel.z) if _neig.ziel.z != 0.0 else 1.0
	n.scale = Vector3.ONE * gross
	n.position = welt.ich.ort + Vector3(seite * 14.0, randf_range(3.0, 7.0), randf_range(-12.0, -4.0))
	n.set_meta("v", Vector3(-seite * randf_range(9.0, 15.0), randf_range(2.0, 6.0), randf_range(-1.0, 2.0)))
	n.set_meta("d", Vector3(randf_range(-3, 3), randf_range(-3, 3), randf_range(-3, 3)))
	_dinge.append(n)

func _rutschen_lassen(dt: float) -> void:
	for n in _dinge.duplicate():
		var v: Vector3 = n.get_meta("v")
		v.y -= 9.0 * dt
		n.position += v * dt
		n.rotation += (n.get_meta("d") as Vector3) * dt
		var b := welt.gelaende.hoehe(n.position.x, n.position.z)
		if n.position.y < b + 0.4 and v.y < 0.0:
			v.y = absf(v.y) * 0.5
			Klang.spiele("ente_quietscht" if randf() < 0.3 else "kugel_klack", n.position, randf_range(0.8, 1.2), 0.6)
		n.set_meta("v", v)
		if n.position.distance_to(welt.ich.ort) > 40.0:
			_dinge.erase(n)
			n.queue_free()

func _hemd_faellt() -> void:
	if _hemd == null:
		_hemd = Hemd.new()
		_hemd.welt = welt
		add_child(_hemd)
		Klang.spiele_flach("hemd_faellt")
		Klang.schleife("sturm", 0.0)
	_hemd.senken(smoothstep(HEMD, HEMD + 2.8, f.t))
	for k in 4: # Knopf für Knopf wird es dunkel
		if jetzt(HEMD + 3.0 + k * 0.62):
			Klang.spiele_flach("hemd_knopf_%d" % k)
			welt.ich.wackeln(0.7)
			f.blende.farbe(Color("120c0a"), [0.35, 0.62, 0.85, 1.0][k], 0.12)

func aufforderung() -> String:
	if f.t < KIPPT - 0.8 or f.t > HEMD:
		return ""
	return "Gut festhalten …" if haelt else "E halten: FESTHALTEN!"

func benutzen() -> bool:
	return f.t > KIPPT - 1.0

func enden() -> void:
	var ich := welt.ich
	ich.schieflage = Vector3.ZERO
	ich.sitzt = false
	if ich.gefuehrt.is_valid():
		ich.loslassen()
	var g := welt.anfall.gesicht
	g.blick = Vector2.ZERO
	g.blinzeln_an = true
	g.pose("ruhe")
	g.visible = false
	welt.gelaende.luft = 0.0
	Klang.schleife("sturm", 0.0)
	Klang.schleife("feder_tickt", 0.0)
