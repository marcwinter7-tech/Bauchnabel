class_name Friseursalon
extends Node3D
## Friseursalon im Lager, eine Haarspraydose als Haus: E setzt die nächste Frisur auf den eigenen Helm. Alle anderen sehen sie.
## Auf dem Stuhl sitzt ein Probierkopf, damit man selbst weiß, was man trägt. Es kostet nichts und bringt nichts.

const NAH := 4.2
const SITZ := 0.72                    # Kopfhöhe über dem Sitz, der Probierkopf steckt auf einer Stange

const HELMMITTE := Vector3(0, 1.50, -0.015)
const KNOTEN := ["igel", "tolle", "iro", "locken", "zopf", "grau"]

var welt: Welt
var _haus: Node3D
var _stuhl: Node3D
var _trommel: Node3D
var _schere: Node3D
var _helm: Node3D
var _kopf: Node3D
var _zeigt := -2
var _dreh := Feder.new(60.0, 6.0)

func aufbauen() -> void:
	name = "Friseursalon"
	_haus = Modelle.laden("friseursalon")
	add_child(_haus)
	Look.lampen(_haus)
	_stuhl = _haus.find_child("Stuhlsitz", true, false)
	_trommel = _haus.find_child("Trommel", true, false)
	_schere = _haus.find_child("Schere", true, false)
	RockoPlatzhalter.teil(_stuhl, RockoPlatzhalter.rolle(0.06, 0.12, SITZ), "Holz", Vector3(0, SITZ * 0.5, 0))
	_helm = Node3D.new()
	_helm.position.y = SITZ
	_stuhl.add_child(_helm)
	var figur := Modelle.laden("mitspieler") # derselbe Helm, den alle tragen
	for n: String in ["Helm", "Helmteile", "Visier"]:
		var alt := figur.find_child(n, true, false) as MeshInstance3D
		var m := MeshInstance3D.new()
		m.mesh = alt.mesh
		for k in alt.mesh.get_surface_count():
			m.set_surface_override_material(k, alt.get_surface_override_material(k))
		m.position = -HELMMITTE
		_helm.add_child(m)
	figur.free()

## Ein Haarschnitt für den Helm. Ursprung ist die Mitte des Helms, er wippt beim Laufen.
static func frisur(nr: int) -> Node3D:
	var alle := Modelle.laden("frisuren")
	for k in KNOTEN.size():
		if k != nr:
			alle.find_child("Frisur_" + KNOTEN[k], true, false).queue_free()
	var ap := alle.find_child("AnimationPlayer", true, false) as AnimationPlayer
	ap.get_animation("wippen").loop_mode = Animation.LOOP_LINEAR
	ap.play("wippen")
	return alle

func nah(ort: Vector3) -> bool:
	return _stuhl != null and ort.distance_to(_stuhl.global_position) < NAH

func aufforderung() -> String:
	return "E: Frisur wechseln (jetzt: %s)" % name_von(frisur_von(Spiel.profil))

static func name_von(nr: int) -> String:
	return Haarspray.FRISUREN[nr] if nr >= 0 else "keine"

static func frisur_von(profil: String) -> int:
	return int((Spiel.stand.rocko.get("frisuren", {}) as Dictionary).get(profil, -1))

## Reihum durch alle, am Ende wieder ohne. Das graue Haar gibt es nur, wenn es Rocko nicht mehr hat.
static func naechste(nr: int, grau_da: bool) -> int:
	var n := nr + 1
	if n == Haarspray.GRAU and not grau_da:
		n += 1
	return n if n < Haarspray.FRISUREN.size() else -1

func benutzen() -> void:
	var neu := naechste(frisur_von(Spiel.profil), Spiel.stand.rocko.get("grau_weg", false))
	Spiel.frisur_setzen(neu)
	Klang.spiele("schere", _stuhl.global_position, randf_range(0.9, 1.2))
	Klang.spiele("spray_schuettelt" if neu < 0 else "spray_aus", _stuhl.global_position, 1.1, 0.7)
	welt.effekte.zeigen("schnipsel", _stuhl.global_position + Vector3.UP * 0.8)
	_dreh.stoss(Vector3(0, 26.0, 0))

func _process(dt: float) -> void:
	var nr := frisur_von(Spiel.profil)
	if nr != _zeigt:
		_zeigt = nr
		if _kopf:
			_kopf.queue_free()
			_kopf = null
		if nr >= 0:
			_kopf = frisur(nr)
			_helm.add_child(_kopf)
	_trommel.rotate_object_local(Vector3.UP, dt * 1.4)
	_schere.rotation.z = 0.10 * sin(Time.get_ticks_msec() * 0.0011)
	_stuhl.rotation.y = PI + _dreh.schritt(dt).y + 0.25 * sin(Time.get_ticks_msec() * 0.0007)
