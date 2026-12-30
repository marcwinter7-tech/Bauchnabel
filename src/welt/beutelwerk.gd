class_name Beutelwerk
extends Node3D
## Alle Teebeutel mit Loch, die gerade draußen hängen, auch die der Mitspieler: Schnur, Beutel, Loch, Klang und das Biegen
## ringsum. Ab Schicht 17 in jeder Schicht da. Regeln stehen in lochbeutel.gd.

const SENDEN_S := 0.08
const VERGESSEN_S := 1.2
const STOFFE := ["moebel", "hausrat"]
const HOECHSTENS := 4

class Bild:
	var n: Node3D
	var loch: Node3D
	var watte: Node3D
	var schnur: Seil
	var ort := Vector3.ZERO
	var soll := Vector3.ZERO
	var still := 0.0
	var zug := 0.0
	var dick := 1.0                       # nach einem großen Bissen kurz kugelrund
	var dreh := 0.0

var welt: Welt
var gesperrt := false                    # das leere Haus wird gerade zugeklappt
var bilder: Dictionary = {}              # Spieler -> Bild
var _senden := 0.0
var _war := false
var _ruelpst := -1.0

func aufbauen(w: Welt) -> void:
	welt = w
	name = "Beutelwerk"

func hat(id: int) -> bool:
	return bilder.has(id)

## Der eigene Spieler sagt, wo sein Beutel hängt. dt = INF: sofort senden
func melden(ort: Vector3, an: bool, watte: bool, dt: float) -> void:
	_setzen(welt.ich.id, ort, an, watte)
	_senden -= dt
	if Netz.verbunden and _senden <= 0.0:
		_senden = SENDEN_S
		if an:
			_lage.rpc(ort, watte)
		else:
			_weg.rpc()

@rpc("any_peer", "call_remote", "unreliable_ordered")
func _lage(ort: Vector3, watte: bool) -> void:
	if ort.is_finite():
		_setzen(multiplayer.get_remote_sender_id(), ort, true, watte)

@rpc("any_peer", "call_remote", "reliable")
func _weg() -> void:
	_setzen(multiplayer.get_remote_sender_id(), Vector3.ZERO, false, false)

func _setzen(id: int, ort: Vector3, an: bool, watte: bool) -> void:
	if not an:
		if bilder.has(id):
			(bilder[id] as Bild).n.queue_free()
			(bilder[id] as Bild).schnur.queue_free()
			bilder.erase(id)
		return
	if not bilder.has(id):
		var b := Bild.new()
		b.n = modell()
		add_child(b.n)
		b.loch = b.n.find_child("Loch", true, false)
		b.watte = b.n.find_child("Watte", true, false)
		b.schnur = Seil.new("Papier")
		b.schnur.dicke = 0.022
		add_child(b.schnur)
		b.ort = ort
		bilder[id] = b
	var b: Bild = bilder[id]
	b.soll = ort
	b.still = 0.0
	b.watte.visible = watte

## Woher der Sog dieses Spielers kommt, leer = aus der Hand
func quelle(id: int) -> Dictionary:
	if id == welt.ich.id:
		return welt.ich.beutel.quelle() if welt.ich.beutel.aussen else {}
	if not bilder.has(id):
		return {}
	return {"ort": (bilder[id] as Bild).ort, "richtung": Vector3.UP, "weite": 4.0, "cos": -1.0}

## Ein großes Stück ist weg: Es rülpst und entschuldigt sich.
func ruelpsen(o: Vector3) -> void:
	for b: Bild in bilder.values():
		if b.ort.distance_to(o) < 9.0:
			b.dick = 1.7
			if _ruelpst < 0.0:
				_ruelpst = 0.9
				Klang.spiele("loch_ruelpst_%d" % (randi() % 3), b.ort)

func _process(dt: float) -> void:
	var l := PackedVector4Array()
	for id: int in bilder.keys():
		var b: Bild = bilder[id]
		b.still += dt
		if id != welt.ich.id and b.still > VERGESSEN_S or not welt.spieler.has(id):
			_setzen(id, Vector3.ZERO, false, false)
			continue
		b.ort = b.soll if id == welt.ich.id else b.ort.lerp(b.soll, 1.0 - exp(-dt * 14.0))
		b.zug = move_toward(b.zug, 1.0, dt * 3.0)
		b.dick = lerpf(b.dick, 1.0, 1.0 - exp(-dt * 3.0))
		b.dreh += dt * (9.0 if b.watte.visible else 1.3)
		var v := Vector3.UP * welt.gelaende.versatz(b.ort.x, b.ort.z)
		b.n.position = b.ort + v
		var s: Spieler = welt.spieler[id]
		var hand: Vector3 = s.muendung()["ort"] + Vector3.UP * welt.gelaende.versatz(s.ort.x, s.ort.z)
		var hin := hand - b.n.position
		b.n.rotation = Vector3(clampf(hin.z * 0.03, -0.4, 0.4), b.dreh if b.watte.visible else atan2(hin.x, hin.z), clampf(-hin.x * 0.03, -0.4, 0.4))
		b.n.scale = Vector3(1.0 + 0.6 * (b.dick - 1.0), 1.0, 1.0 + (b.dick - 1.0))
		b.loch.scale = Vector3.ONE * (1.0 + 0.12 * sin(b.dreh * 6.0))
		b.schnur.spannen(hand, b.n.position + Vector3.UP * 0.42, 0.55, dt)
		if l.size() < HOECHSTENS:
			l.append(Vector4(b.ort.x, b.n.position.y, b.ort.z, b.zug))
	var eigen: Bild = bilder.get(welt.ich.id)
	Klang.schleife("loch_zieht", 0.55 if eigen else 0.0, 1.0 + 0.1 * (float(welt.ich.beutel.ziel >= 0)))
	if _ruelpst >= 0.0:
		_ruelpst -= dt
		if _ruelpst < 0.0:
			Klang.spiele_flach("loch_tschuldigung_%d" % (randi() % 2), 1.0, 0.7)
	if l.is_empty() and not _war:
		return
	_war = not l.is_empty()
	while l.size() < HOECHSTENS:
		l.append(Vector4.ZERO)
	for name_: String in STOFFE:
		(Look.material(name_) as ShaderMaterial).set_shader_parameter("loecher", l)
	if welt.schichtwelt.zimmer:
		welt.schichtwelt.zimmer.raum.loecher(l)

func _exit_tree() -> void:
	Klang.schleife("loch_zieht", 0.0)
	var leer := PackedVector4Array([Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO])
	for name_: String in STOFFE:
		(Look.material(name_) as ShaderMaterial).set_shader_parameter("loecher", leer)

# ---------- Aussehen ----------

static var _dunkel: Dictionary = {}

static func lochstoff(werkzeug_: bool) -> ShaderMaterial:
	if not _dunkel.has(werkzeug_):
		var m := ShaderMaterial.new()
		m.shader = load("res://src/welt/loch.gdshader")
		m.set_shader_parameter("werkzeug", werkzeug_)
		m.set_shader_parameter("sichtfeld", Look.WERKZEUG_SICHTFELD)
		_dunkel[werkzeug_] = m
	return _dunkel[werkzeug_]

## So hängt er draußen in der Welt: Beutel, Loch und die Zuckerwatte des Umbaus
static func modell() -> Node3D:
	var n := Modelle.laden("loch_im_beutel_welt")
	(n.find_child("Loch", true, false) as MeshInstance3D).material_override = lochstoff(false)
	(n.find_child("Watte", true, false) as Node3D).visible = false
	return n

## In der Hand: Er baumelt an einer Angel aus Brunos Kochlöffel.
static func werkzeug(datei: String) -> Node3D:
	var w := Look.werkzeug_laden(datei)
	(w.find_child("Loch", true, false) as MeshInstance3D).material_override = lochstoff(true)
	return w
