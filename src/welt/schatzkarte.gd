class_name Schatzkarte
extends Node3D
## Alle neun Minuten fallen drei Kartenstücke aus Haufen. Zusammen zeigen sie die Dünen und ein Kreuz.
## Dort 4 s graben, dann kommt der Schatz zum Vorschein und muss wie ein Großfund herausgezogen werden.
## Zu mehreren sieht jeder nur die Stücke, die er selbst aufgehoben hat: Man muss reden.

const TEILE := 3
const ERSTE_NACH_S := 60.0            # nach dem Kauf kommt die erste Karte bald
const AUFHEBEN := 1.8
const AM_KREUZ := 2.4
const LIEGT_HOECHSTENS_S := 50.0      # danach kommt ein vergessenes Stück angeflattert

signal geaendert

var welt: Welt
var besitz: Array[int] = [0, 0, 0]    # Kartenstück -> Spieler, 0 = noch nicht gefunden
var kreuz := Vector2.INF
var uhr := ERSTE_NACH_S
var gegraben := 0.0
var _gefallen := 0                    # so viele Stücke sind schon herausgefallen
var _liegt: Dictionary = {}           # Nummer -> [Node3D, Ort, Alter]
var _graebt: Dictionary = {}
var _zeichen: Decal
var _klang := 0.0

func aufbauen(w: Welt, d: Dictionary) -> void:
	welt = w
	name = "Schatzkarte"
	uhr = float(d.get("uhr", ERSTE_NACH_S))
	var b: Array = d.get("besitz", [])
	for k in mini(b.size(), TEILE): # wem ein Stück gehörte, ist nach dem Laden egal: Der Gastgeber hat sie
		besitz[k] = 1 if int(b[k]) != 0 else 0
	_gefallen = besitz.count(1)
	if d.has("x"):
		kreuz_setzen(float(d["x"]), float(d["z"]), true)

func packen() -> Dictionary:
	var d := {"uhr": snappedf(uhr, 1.0), "besitz": besitz.duplicate()}
	if kreuz.is_finite():
		d["x"] = snappedf(kreuz.x, 0.01)
		d["z"] = snappedf(kreuz.y, 0.01)
	return d

func gefunden() -> int:
	return TEILE - besitz.count(0)

func sehe_ich(k: int) -> bool:
	return besitz[k] != 0 and (besitz[k] == welt.ich.id or not welt.spieler.has(besitz[k]) or welt.spieler.size() == 1)

func _process(dt: float) -> void:
	_teile_bewegen(dt)
	if kreuz.is_finite():
		_kreuz_zeigen(dt)
	if not Spiel.bin_gastgeber() or not Spiel.frei("schatzkarte") or Spiel.stand.unten_offen():
		return
	if uhr > 0.0:
		uhr -= dt

## Gastgeber: Ein Haufen ist gerade offen. Ist eine Karte fällig, steckt darin ein Stück.
func haufen_offen(o: Vector3) -> void:
	if Spiel.bin_gastgeber() and Spiel.frei("schatzkarte") and uhr <= 0.0 and _gefallen < TEILE and not kreuz.is_finite():
		welt.schichtwelt.kartenteil_legen.rpc(_gefallen, o.x, o.z)

func teil_legen(k: int, x: float, z: float) -> void:
	if k < 0 or k >= TEILE or _liegt.has(k):
		return
	_gefallen = maxi(_gefallen, k + 1)
	var n := Node3D.new()
	var blatt := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 0.8)
	q.subdivide_width = 6
	blatt.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = Kartenblatt.papier(k)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.95
	m.emission_enabled = true
	m.emission_texture = m.albedo_texture
	m.emission_energy_multiplier = 0.35
	blatt.material_override = m
	n.add_child(blatt)
	var licht := OmniLight3D.new()
	licht.light_color = Color("ffe08a")
	licht.light_energy = 1.2
	licht.omni_range = 4.0
	n.add_child(licht)
	add_child(n)
	_liegt[k] = [n, Vector3(x, 0, z), 0.0]
	Klang.spiele("karte_teil", Vector3(x, welt.gelaende.hoehe(x, z) + 1.0, z))
	welt.hinweis.emit("Da flattert ein Stück einer Karte heraus!")

func _teile_bewegen(dt: float) -> void:
	for k: int in _liegt.keys():
		var e: Array = _liegt[k]
		e[2] += dt
		var o: Vector3 = e[1]
		if e[2] > LIEGT_HOECHSTENS_S: # der Wind trägt es zum Nächsten, der da ist
			o = o.move_toward(Vector3(welt.ich.ort.x, 0, welt.ich.ort.z), dt * 3.0)
			e[1] = o
		var h := welt.gelaende.hoehe(o.x, o.z)
		var faellt := 2.6 * exp(-float(e[2]) * 1.1)
		var n: Node3D = e[0]
		n.position = Vector3(o.x, h + 0.9 + faellt + 0.12 * sin(e[2] * 2.0) + welt.gelaende.versatz(o.x, o.z), o.z)
		n.rotation = Vector3(0.25 * sin(e[2] * 1.7), e[2] * 1.3, 0.35 * sin(e[2] * 2.3))
		if e[2] > 0.6 and Vector2(o.x - welt.ich.ort.x, o.z - welt.ich.ort.z).length() < AUFHEBEN and absf(welt.ich.ort.y - h) < 4.0:
			welt.schichtwelt.kartenteil_nehmen.rpc(k)

func teil_nehmen(k: int, wer: int) -> void:
	if not _liegt.has(k):
		return
	(_liegt[k][0] as Node3D).queue_free()
	_liegt.erase(k)
	besitz[k] = wer
	Klang.spiele_flach("karte_teil", 1.15)
	geaendert.emit()
	if gefunden() < TEILE:
		welt.hinweis.emit("Kartenstück %d von %d" % [gefunden(), TEILE])
	elif Spiel.bin_gastgeber():
		var p := _stelle()
		welt.schichtwelt.kreuz_setzen.rpc(p.x, p.y)

func _stelle() -> Vector2:
	var p := Vector2(0, 8)
	for versuch in 40:
		p = Vector2.from_angle(randf() * TAU) * randf_range(3.5, 12.0)
		var gut := true
		for t in welt.schichtwelt.trichter.liste:
			gut = gut and p.distance_to(Vector2(t.x, t.z)) > 5.0
		var g := welt.schichtwelt.gross
		if gut and (g.art == "" or p.distance_to(Vector2(g.ort.x, g.ort.z)) > 6.0):
			break
	return p

func kreuz_setzen(x: float, z: float, leise := false) -> void:
	kreuz = Vector2(x, z)
	gegraben = 0.0
	if _zeichen == null:
		_zeichen = Decal.new()
		_zeichen.size = Vector3(2.6, 3.0, 2.6)
		_zeichen.texture_albedo = Kartenblatt.kreuz_bild()
		_zeichen.albedo_mix = 0.9
		add_child(_zeichen)
	_zeichen.visible = true
	_zeichen.position = Vector3(x, welt.gelaende.hoehe(x, z), z)
	geaendert.emit()
	if not leise:
		Klang.spiele_flach("fund")
		welt.hinweis.emit("Die Karte ist komplett! Sucht das Kreuz in den Dünen.")

func _kreuz_zeigen(dt: float) -> void:
	_zeichen.position.y = welt.gelaende.hoehe(kreuz.x, kreuz.y) + welt.gelaende.versatz(kreuz.x, kreuz.y)
	for wer: int in _graebt.keys():
		_graebt[wer] -= dt
		if _graebt[wer] <= 0.0:
			_graebt.erase(wer)
	if _graebt.is_empty():
		gegraben = maxf(0.0, gegraben - dt * 0.5)
		return
	gegraben += dt / float(Fundgrube.zahlen(Spiel.bal)["schatzkarte"]["graben_s"])
	_klang -= dt
	if _klang <= 0.0:
		_klang = 0.42
		var o := Vector3(kreuz.x, welt.gelaende.hoehe(kreuz.x, kreuz.y) + 0.4, kreuz.y)
		Klang.spiele("graben", o)
		welt.effekte.zeigen("muenzen", o)
		welt.effekte.zeigen("staub", o)
		welt.fusselfeld.stossen(o, 2.0, Vector3.UP * 8.0)
		welt.schichtwelt.masse.lockern(kreuz.x, kreuz.y, 2.0, 0.5)
	if gegraben >= 1.0 and Spiel.bin_gastgeber() and welt.schichtwelt.gross.art == "":
		var p := kreuz
		_fertig.rpc()
		welt.schichtwelt.grossfund_legen.rpc("schatz", p.x, p.y)

@rpc("authority", "call_local", "reliable")
func _fertig() -> void:
	kreuz = Vector2.INF
	_zeichen.visible = false
	besitz = [0, 0, 0]
	_gefallen = 0
	gegraben = 0.0
	uhr = float(Fundgrube.zahlen(Spiel.bal)["schatzkarte"]["alle_s"])
	geaendert.emit()

func nah(p: Vector3) -> bool:
	return kreuz.is_finite() and Vector2(p.x, p.z).distance_to(kreuz) < AM_KREUZ

func graben(wer: int) -> void:
	_graebt[wer] = 0.3

func aufforderung() -> String:
	if welt.schichtwelt.gross.art != "":
		return "Erst den Großfund herausziehen, dann hier graben"
	return "E halten: Graben" if gegraben < 0.02 else "Graben …  %d %%" % int(gegraben * 100.0)
