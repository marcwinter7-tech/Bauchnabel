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

# ---------- Aussehen, Platzhalter bis es loch_im_beutel.glb gibt ----------

static var _dunkel: ShaderMaterial

static func lochstoff() -> ShaderMaterial:
	if _dunkel == null:
		_dunkel = ShaderMaterial.new()
		_dunkel.shader = load("res://src/welt/loch.gdshader")
	return _dunkel

static func modell() -> Node3D:
	var P := RockoPlatzhalter
	var n := Node3D.new()
	for s: float in [-1.0, 1.0]: # zwei Hälften des Beutels, oben gefaltet
		P.teil(n, P.kasten(0.62, 0.72, 0.03), "Papier", Vector3(0, -0.02, 0.13 * s), Vector3(-0.32 * s, 0, 0))
	P.teil(n, P.kasten(0.64, 0.10, 0.07), "Papier", Vector3(0, 0.36, 0))
	P.teil(n, P.kasten(0.09, 0.06, 0.10), "Stahl", Vector3(0, 0.38, 0))
	P.teil(n, P.kasten(0.62, 0.05, 0.32), "Papier", Vector3(0, -0.38, 0))
	P.teil(n, P.kasten(0.26, 0.20, 0.02), "Koralle", Vector3(0.38, 0.2, 0.1), Vector3(0.1, 0.4, 0.3)) # das Etikett: Nicht schütteln
	P.eigen(n, P.kugel(0.24), lochstoff(), Vector3(0, -0.06, 0), Vector3.ZERO, Vector3.ONE, "Loch")
	for s: float in [-1.0, 1.0]:
		P.teil(n.get_node("Loch"), P.kugel(0.028), "Weiss", Vector3(0.07 * s, 0.05, 0.22))
	var w := Node3D.new()
	w.name = "Watte"
	n.add_child(w)
	for k in 9:
		var a := k * TAU / 9.0
		P.teil(w, P.kugel(0.34), "LampionRosa", Vector3(sin(a) * 0.55, 0.12 * sin(k * 2.0), cos(a) * 0.55), Vector3.ZERO, Vector3(1.0, 0.7, 1.0))
	w.visible = false
	return n

## In der Hand: die Hände des Wirbelglases halten den Beutel am Etikett.
static func werkzeug(datei: String) -> Node3D:
	if RockoPlatzhalter.gibt_es(datei):
		return Look.werkzeug_laden(datei)
	var w := Look.werkzeug_laden("wirbelglas")
	var weg := w.find_child("Glas", true, false) as MeshInstance3D
	weg.mesh = null
	weg.position.y += 0.05
	for k: Node3D in weg.get_children():
		k.visible = false
	for n: String in ["kauf_riesenruessel", "kauf_zwillingssturm"]:
		(w.find_child(n, true, false) as Node3D).visible = false
	var b := modell()
	b.name = "Beutel"
	b.scale = Vector3.ONE * 0.17
	b.position = Vector3(0, -0.02, 0)
	RockoPlatzhalter.in_die_hand(b)
	(b.find_child("Watte", true, false) as Node3D).visible = datei == "zuckerwattenmaschine"
	weg.add_child(b)
	return w
