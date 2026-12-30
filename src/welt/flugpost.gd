class_name Flugpost
extends Node3D
## Flugpost: Der Große Nieser hat drei Funde über den Bauch verstreut. Drei Minuten lang zeigen Leuchtraketen, wo sie liegen.
## Es sind dieselben, die sonst als Erste in Schicht 2 kämen. Sie stehen im Spielstand und bleiben liegen, bis jemand sie findet.

const ZAHL := 3
const ZEIGT_S := 180.0
const ALLE_S := 7.0
const FARBEN := [Color("ff5a4a"), Color("ffd24a"), Color("5ad0ff")]
const STEIGT_S := 1.5
const HAENGT_S := 4.0
const HOCH := 26.0

var welt: Welt
var _bilder: Array[Node3D] = []
var _gezeigt: Array = []
var _uhr := 0.0
var _seit := 9999.0                   # Sekunden seit dem Nieser
var _naechste := 0
var _raketen: Array = []              # [Node3D, Uhr, Farbe, Ort]
var _abzug := 0
var _bitte := 0.0

func _ready() -> void:
	name = "Flugpost"

## Der Gastgeber verstreut sie. Weit weg vom Lager, aber dort, wo man ohnehin rasieren muss.
func verstreuen() -> void:
	_seit = 0.0
	_uhr = ALLE_S - 5.0
	if not Spiel.bin_gastgeber() or not Spiel.frei("flugpost"):
		return
	var arten: Array[String] = []
	for nr: int in Fundstuecke.ARTEN:
		if nr <= Spiel.stand.tiefste:
			for a: Array in Fundstuecke.ARTEN[nr]:
				arten.append(a[0])
	var l: Array = []
	for k in ZAHL:
		for versuch in 240: # wird es eng, dürfen sie näher beieinander liegen
			var w := randf_range(-0.8, 0.8)
			var r := randf_range(Gelaende.INNEN + 4.0, Gelaende.AUSSEN - 5.0)
			var p := Vector3(sin(w) * r, 0, cos(w) * r)
			if not welt.gelaende.auf_spielflaeche(p.x, p.z, 2.5) or Vector2(p.x, p.z).distance_to(Gelaende.LAGER) < 14.0 or welt.hindernisse_weg(p, 1.2).distance_to(p) > 0.01:
				continue
			if l.any(func(a: Array) -> bool: return Vector2(a[1] - p.x, a[2] - p.z).length() < 12.0 * (1.0 - versuch / 400.0)):
				continue
			l.append([arten[randi() % arten.size()], snappedf(p.x, 0.01), snappedf(p.z, 0.01)])
			break
	_abzug = l.size()
	_post.rpc(l)

@rpc("authority", "call_local", "reliable")
func _post(l: Array) -> void:
	Spiel.stand.post = l.duplicate(true)
	_seit = minf(_seit, 1.0) if l.size() == ZAHL else _seit

@rpc("any_peer", "call_local", "reliable")
func _nehmen(x: float, z: float) -> void:
	if not Spiel.bin_gastgeber():
		return
	for a: Array in Spiel.stand.post:
		if Vector2(float(a[1]) - x, float(a[2]) - z).length() < 0.1:
			var rest := Spiel.stand.post.duplicate(true)
			rest.erase(a)
			_post.rpc(rest)
			Spiel.fund_auszahlen(Fundstuecke.wert(), str(a[0]))
			return

func _process(dt: float) -> void:
	_seit += dt
	_bitte -= dt
	if Spiel.stand.post != _gezeigt:
		_neu_zeigen()
	if _abzug > 0 and welt.schichtwelt: # dafür kommen sie dort nicht noch einmal
		for k in _abzug:
			welt.schichtwelt.funde.ueberspringen()
		_abzug = 0
	var oben := not welt.ich.im_nabel()
	for k in _bilder.size():
		var a: Array = Spiel.stand.post[k]
		var o := Vector3(float(a[1]), 0, float(a[2]))
		o.y = welt.gelaende.hoehe(o.x, o.z) + 0.95 + 0.12 * sin(_seit * 2.2 + k)
		_bilder[k].position = o + Vector3.UP * welt.gelaende.versatz(o.x, o.z)
		_bilder[k].rotation.y += dt * 1.1
		if oben and _bitte <= 0.0 and welt.ich.ort.distance_to(o) < 2.4:
			_bitte = 0.6
			welt.effekte.zeigen("funken", o)
			_nehmen.rpc_id(1, float(a[1]), float(a[2]))
			break # die Liste ist jetzt eine andere
	if _seit < ZEIGT_S and not _bilder.is_empty() and oben:
		_uhr += dt
		if _uhr >= ALLE_S / _bilder.size():
			_uhr = 0.0
			_naechste = (_naechste + 1) % _bilder.size()
			_starten(_bilder[_naechste].position, FARBEN[_naechste % 3])
	_raketen_fliegen(dt)

func _neu_zeigen() -> void:
	_gezeigt = Spiel.stand.post.duplicate(true)
	for b in _bilder:
		b.queue_free()
	_bilder.clear()
	for k in _gezeigt.size():
		var n := Fundstuecke.modell(str(_gezeigt[k][0]))
		add_child(n)
		n.add_child(_schein(FARBEN[k % 3], 2.6, 0.4))
		var l := OmniLight3D.new()
		l.light_color = FARBEN[k % 3]
		l.omni_range = 5.0
		l.light_energy = 1.4
		l.position.y = 0.6
		n.add_child(l)
		_bilder.append(n)

func _schein(farbe: Color, gross: float, deckt: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * gross
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = Effekte._weich()
	m.albedo_color = Color(farbe, deckt)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

func _starten(o: Vector3, farbe: Color) -> void:
	var n := Node3D.new()
	add_child(n)
	n.position = o
	var kern := _schein(farbe, 2.4, 1.0)
	n.add_child(kern)
	n.add_child(_schein(Color(1, 1, 0.9), 0.8, 1.0))
	var l := OmniLight3D.new()
	l.light_color = farbe
	l.omni_range = 30.0
	l.shadow_enabled = false
	n.add_child(l)
	_raketen.append([n, 0.0, farbe, o, l, kern])
	Klang.spiele("rakete_start", o, 1.5, 0.6)

func _raketen_fliegen(dt: float) -> void:
	for r: Array in _raketen.duplicate():
		var vor: float = r[1]
		r[1] = vor + dt
		var t: float = r[1]
		var n: Node3D = r[0]
		var o: Vector3 = r[3]
		if t < STEIGT_S:
			var u := t / STEIGT_S
			n.position = o + Vector3(0.5 * sin(t * 9.0), HOCH * (1.0 - pow(1.0 - u, 2.2)), 0.5 * cos(t * 9.0))
			(r[4] as OmniLight3D).light_energy = 2.0
		else: # hängt am Himmel, flackert und sinkt
			var s := t - STEIGT_S
			if vor < STEIGT_S:
				welt.effekte.zeigen("funken", n.position)
				Klang.spiele("rakete_blueht_0", n.position, 1.4, 0.6)
			n.position = o + Vector3(0.6 * sin(s), HOCH - s * 1.6, 0)
			var hell := (1.0 - s / HAENGT_S) * (0.8 + 0.2 * randf())
			(r[4] as OmniLight3D).light_energy = 5.0 * maxf(0.0, hell)
			(r[5] as Node3D).scale = Vector3.ONE * (0.4 + 2.4 * maxf(0.0, hell))
			if s >= HAENGT_S:
				n.queue_free()
				_raketen.erase(r)
