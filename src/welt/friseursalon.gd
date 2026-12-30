class_name Friseursalon
extends Node3D
## Friseursalon im Lager, eine Haarspraydose als Haus: E setzt die nächste Frisur auf den eigenen Helm. Alle anderen sehen sie.
## Auf dem Stuhl sitzt ein Probierkopf, damit man selbst weiß, was man trägt. Es kostet nichts und bringt nichts.

const NAH := 3.4

var welt: Welt
var _stuhl: Node3D
var _kopf: Node3D
var _zeigt := -2
var _dreh := Feder.new(60.0, 6.0)

func aufbauen() -> void:
	name = "Friseursalon"
	var haus := RockoPlatzhalter.modell("friseursalon")
	add_child(haus)
	_stuhl = haus.find_child("Stuhl", true, false)
	RockoPlatzhalter.teil(_stuhl, RockoPlatzhalter.rolle(0.10, 0.14, 0.30), "Holz", Vector3(0, 0.15, 0))
	RockoPlatzhalter.teil(_stuhl, RockoPlatzhalter.kugel(0.31), "Creme", Vector3(0, 0.58, 0))
	RockoPlatzhalter.teil(_stuhl, RockoPlatzhalter.kugel(0.25), "Gummi", Vector3(0, 0.56, -0.12))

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
			_kopf = RockoPlatzhalter.frisur(nr)
			_kopf.position.y = 0.58
			_stuhl.add_child(_kopf)
	_stuhl.rotation.y = _dreh.schritt(dt).y + 0.25 * sin(Time.get_ticks_msec() * 0.0007)
