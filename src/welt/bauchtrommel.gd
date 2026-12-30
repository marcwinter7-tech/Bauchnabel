class_name Bauchtrommel
extends Node3D
## Steht am ersten Trichter. Alle vier Minuten leuchtet das Fell: E, dann acht Schläge im Takt mit der linken Maustaste.
## Ab fünf Treffern antwortet Brunos Bauch mit Magenknurren. Daneben: ein Pfft, und man darf gleich noch einmal.

const NEBEN := Vector2(3.4, -2.6)     # neben dem Trichter
const NAH := 3.6
const VORLAUF := 4                    # so viele Schläge zählt sie vor
const GENAU_S := 0.17
const GOLD := Color("ffd27a")

var welt: Welt
var wartet := 25.0                    # bis das Fell wieder leuchtet
var _ort := Vector3.INF
var _bild: Node3D
var _ap: AnimationPlayer
var _fell: Node3D
var _licht: OmniLight3D
var _ring: MeshInstance3D
var _sprung := Feder.new(150.0, 9.0)
var _t := -1.0                        # läuft seit so vielen Sekunden
var _getroffen: Dictionary = {}       # Schlag -> true, zählt für alle zusammen
var _meine: Dictionary = {}           # Schläge, bei denen ich schon gedrückt habe
var _taste := false
var _zuletzt := -1

func _ready() -> void:
	Spiel.gekauft.connect(func(id: String, _s: int) -> void:
		if id == "bauchtrommel" and _bild == null:
			_aufstellen()
			_sprung.x = Vector3.ONE * -0.95)
	_aufstellen()

## Gleich neben dem Trichter. In der Milbenstadt der nächste Fleck, an dem weder Haus noch Marktstand, Mast oder Brunnen steht.
func _freier_platz(t: Vector2) -> Vector2:
	var st := welt.schichtwelt.stadt
	if st == null:
		return (t + NEBEN).limit_length(Gelaende.WAND - 3.0)
	var best := t + NEBEN
	var beste := -INF
	for i in 11:
		for k in 24:
			var p := t + Vector2.from_angle(k * TAU / 24.0) * (4.0 + i * 0.8)
			if p.length() > 9.4:
				continue
			var luft := p.distance_to(Milbenbahn.UNTEN) - 2.4
			for h: Array in st.sperren:
				luft = minf(luft, p.distance_to(Vector2(h[0].x, h[0].z)) - float(h[1]) - 1.9)
			var gut := minf(luft, 0.0) * 10.0 - i * 0.5 # erst Platz, dann Nähe
			if gut > beste:
				beste = gut
				best = p
	return best

func _aufstellen() -> void:
	if not Spiel.frei("bauchtrommel") or welt.schichtwelt == null or welt.schichtwelt.trichter.liste.is_empty():
		return
	var t := welt.schichtwelt.trichter.liste[0]
	var p := _freier_platz(Vector2(t.x, t.z))
	_bild = Modelle.laden("bauchtrommel")
	add_child(_bild)
	_ap = _bild.find_child("AnimationPlayer", true, false)
	_ap.get_animation("ruhe").loop_mode = Animation.LOOP_LINEAR
	_ap.play("ruhe")
	_fell = _bild.find_child("Fell", true, false)
	_ort = Vector3(p.x, 0, p.y)
	_bild.rotation.y = atan2(-p.x, -p.y)
	if welt.schichtwelt.stadt:
		welt.volk.sperre_dazu(Vector3(p.x, welt.gelaende.hoehe(p.x, p.y), p.y), 1.35, 1.6)
	_licht = OmniLight3D.new()
	_licht.light_color = GOLD
	_licht.omni_range = 5.0
	_licht.position.y = 1.7
	_licht.light_energy = 0.0
	_bild.add_child(_licht)
	# Ein Lichtring zieht sich zum Schlag hin auf das Fell zusammen
	_ring = MeshInstance3D.new()
	var r := TorusMesh.new()
	r.inner_radius = 0.95
	r.outer_radius = 1.05
	r.rings = 48
	r.ring_segments = 6
	_ring.mesh = r
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = GOLD
	_ring.material_override = m
	_ring.position.y = 1.16
	_ring.scale.y = 0.4
	_ring.visible = false
	_bild.add_child(_ring)

func packen() -> float:
	return snappedf(wartet, 1.0)

func _zahlen() -> Dictionary:
	return Fundgrube.zahlen(Spiel.bal)["bauchtrommel"]

func laeuft() -> bool:
	return _t >= 0.0

func bereit() -> bool:
	return _bild != null and wartet <= 0.0 and not laeuft() and not Spiel.stand.unten_offen() and not (welt.schichtwelt.fest and welt.schichtwelt.fest.laeuft())

func nah(p: Vector3) -> bool:
	return _bild != null and Vector2(p.x - _ort.x, p.z - _ort.z).length() < NAH and absf(p.y - _ort.y) < 4.0

## Ich trommle gerade mit
func dabei() -> bool:
	return laeuft() and nah(welt.ich.ort)

func aufforderung() -> String:
	if laeuft():
		var k := _schlag()
		return "Gleich geht es los …" if k < 0 else "Linke Maustaste, wenn der Ring das Fell trifft!  %d von %d" % [_getroffen.size(), int(_zahlen()["noetig"])]
	return "E: Auf Brunos Bauch trommeln" if bereit() else ""

func hindernis_weg(p: Vector3, r: float) -> Vector3:
	return welt._raus(p, _ort.x, _ort.z, 1.15 + r) if _bild and p.y < _ort.y + 1.2 else p

## Der Schlag, der gerade am nächsten liegt. Unter 0 = noch im Vorlauf
func _schlag() -> int:
	return roundi(_t / float(_zahlen()["takt_s"])) - VORLAUF

func beginnen() -> void:
	_beginnen_anfragen.rpc_id(1)

@rpc("any_peer", "call_local", "reliable")
func _beginnen_anfragen() -> void:
	if Spiel.bin_gastgeber() and bereit():
		_los.rpc()

@rpc("authority", "call_local", "reliable")
func _los() -> void:
	_t = 0.0
	wartet = 0.0
	_getroffen.clear()
	_meine.clear()
	_zuletzt = -1

@rpc("any_peer", "call_local", "reliable")
func _treffer(k: int, gut: bool) -> void:
	if not laeuft() or k < 0 or k >= int(_zahlen()["schlaege"]):
		return
	_ap.stop()
	_ap.play("schlag")
	_ap.queue("ruhe")
	_sprung.stoss(Vector3(0, -2.6, 0))
	var o := _ort + Vector3.UP
	if gut:
		_getroffen[k] = true
		Klang.spiele("trommel_schlag", o, 0.8 + 0.05 * k, 1.0)
		Klang.spiele("trommel_fell", o, 1.0, 0.7)
		welt.effekte.zeigen("staub", o)
		welt.fusselfeld.stossen(o, 5.0, Vector3.UP * 7.0)
		if o.distance_to(welt.ich.ort) < 8.0:
			welt.ich.wackeln(0.3)
	else:
		Klang.spiele("trommel_daneben", o)

func _process(dt: float) -> void:
	if _bild == null:
		return
	var f := maxf(0.02, 1.0 + _sprung.schritt(dt).y * 0.08 + _sprung.x.x)
	var g := welt.gelaende
	_ort.y = g.hoehe(_ort.x, _ort.z)
	_bild.position = _ort + Vector3.UP * (g.versatz(_ort.x, _ort.z) - 0.12)
	_bild.scale = Vector3(2.0 - f if f > 0.9 else f, f, 2.0 - f if f > 0.9 else f)
	if not laeuft():
		wartet = maxf(0.0, wartet - dt)
		_licht.light_energy = (1.6 + 1.2 * sin(Time.get_ticks_msec() * 0.005)) if bereit() else 0.0
		return
	var takt := float(_zahlen()["takt_s"])
	_t += dt
	var k := _schlag()
	if k >= 0 and k != _zuletzt or k < 0 and int(_t / takt) != _zuletzt:
		_zuletzt = k if k >= 0 else int(_t / takt)
		if k < 0: # vorzählen
			Klang.spiele("trommel_schlag", _ort + Vector3.UP, 1.6, 0.35)
	var phase := fposmod(_t / takt, 1.0)
	_ring.visible = true
	var weit := lerpf(2.9, 1.0, phase)
	_ring.scale = Vector3(weit, 0.4, weit)
	(_ring.material_override as StandardMaterial3D).albedo_color = Color(GOLD, 0.25 + 0.75 * phase) if k >= 0 else Color(1, 1, 1, 0.15 + 0.3 * phase)
	_licht.light_energy = 3.0 * (1.0 - phase)
	if dabei() and welt.autospieler == null or dabei() and welt.ich.steuerung.saugen:
		_drueckt(k, takt)
	_taste = welt.ich.steuerung.saugen
	if Spiel.bin_gastgeber() and _t > (VORLAUF + int(_zahlen()["schlaege"])) * takt + 0.5:
		_fertig.rpc(_getroffen.size() >= int(_zahlen()["noetig"]))

func _drueckt(k: int, takt: float) -> void:
	if not welt.ich.steuerung.saugen or _taste or k < 0 or k >= int(_zahlen()["schlaege"]) or _meine.has(k):
		return
	_meine[k] = true
	_treffer.rpc(k, absf(_t / takt - (k + VORLAUF)) * takt <= GENAU_S)

@rpc("authority", "call_local", "reliable")
func _fertig(gut: bool) -> void:
	_t = -1.0
	_ring.visible = false
	if gut:
		wartet = float(_zahlen()["alle_s"])
		if Spiel.bin_gastgeber():
			welt.schichtwelt.knurren_ausloesen()
	else:
		wartet = 1.5
		Klang.spiele("trommel_daneben", _ort + Vector3.UP, 0.7)
		welt.hinweis.emit("Pfft. Bruno hat nichts gespürt. Gleich noch einmal!")
