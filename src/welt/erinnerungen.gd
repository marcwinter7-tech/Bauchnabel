class_name Erinnerungen
extends Node3D
## Zwölf Dinge im Haus haben sich etwas gemerkt. Immer eines schimmert, E hebt es ans Ohr. Jedes nimmt den Platz des nächsten
## fälligen Funds ein. Was schon gehört ist, steht für immer in Spielstand.groesster.

const PAUSE_S := 45.0
const NAH := 2.6
const VORNE := "erinnerung_"
const LISTE := [ # Name, was man hört oder sieht, Klang, Bild, Ort im Haus
	["Brunos Kissen", "Man hört ihn schnarchen. Und dahinter, ganz klein, eine Fusselmühle.", "kissen_erinnert", "kissen", Vector2(-7.4, -4.0)],
	["Das Hemd über dem Stuhl", "Am Kragen klebt noch ein rotes Haar.", "", "hemd", Vector2(-3.0, 3.0)],
	["Das Fotoalbum", "Ein Bild von Brunos Bauch. Darauf ein winziger heller Punkt: euer Lagerfeuer.", "", "album", Vector2(3.4, -2.4)],
	["Eine Büroklammer", "Sie riecht nach Keksen. Und nach dem Tag, an dem es Krümel geregnet hat.", "", "bueroklammer", Vector2(7.6, 5.0)],
	["Ein Quietscheentchen", "Es quietscht genau wie das im Schlammsee.", "ente_quietscht", "entchen", Vector2(12.4, 1.0)],
	["Ein Kaugummipapier", "Der Witz darauf ist immer noch schlecht.", "milbe_kichert_1", "papierwitz", Vector2(1.0, 4.4)],
	["Ein Zinnsoldat", "Er salutiert. Oder er ist nur ein bisschen verbogen.", "", "zinnsoldat", Vector2(-13.0, 1.5)],
	["Eine Milbenzeitung", "Auf der Titelseite: „Riese niest. Stadt unverletzt.“", "", "zeitung", Vector2(-1.4, 11.2)],
	["Eine leere Bohnendose", "Hält man sie ans Ohr, hört man es noch rumpeln.", "magenknurren", "bohnendose", Vector2(-12.6, -4.0)],
	["Ein Salzstreuer", "Er weint. Nein, das ist nur Salz.", "", "salzstreuer", Vector2(4.8, 11.4)],
	["Ein Badesalz", "Es sprudelt kurz, als hätte es euch erkannt.", "", "badesalz", Vector2(13.2, -3.4)],
	["Eine Haarspange", "Bruno behauptet bis heute, sie sei nicht seine.", "", "haarspange", Vector2(2.6, -12.0)],
]

var welt: Welt
var da := -1
var _in := 6.0
var _bild: Node3D
var _uhr := 0.0

func aufbauen(w: Welt) -> void:
	welt = w
	name = "Erinnerungen"

static func gehoert() -> Array:
	return Spiel.stand.groesster.get("erinnerungen", [])

func _ort() -> Vector3:
	var p: Vector2 = LISTE[da][4]
	return Vector3(p.x, welt.standhoehe(p.x, p.y) + 0.8, p.y)

func aufforderung() -> String:
	return "E: Ans Ohr halten" if _nah() else ""

func _nah() -> bool:
	return da >= 0 and welt.ich.ort.distance_to(_ort() - Vector3.UP * 0.8) < NAH

func benutzen() -> bool:
	if not _nah():
		return false
	_nehmen.rpc_id(1, da)
	return true

func _process(dt: float) -> void:
	_uhr += dt
	if da >= 0 and _bild:
		var o := _ort()
		_bild.position = o + Vector3.UP * (welt.gelaende.versatz(o.x, o.z) + 0.1 * sin(_uhr * 2.0))
		_bild.rotation.y += dt * 0.8
	if not Spiel.bin_gastgeber() or not Spiel.laeuft or not Spiel.frei("erinnerung") or da >= 0 or Spiel.ist_bereit() or Spiel.stand.unten_offen():
		return
	_in -= dt
	if _in <= 0.0:
		var offen := range(LISTE.size()).filter(func(k: int) -> bool: return not _schon(k))
		if not offen.is_empty():
			_zeigen.rpc(offen[randi() % offen.size()])

## Aus einem Spielstand kommen Zahlen als Kommazahlen zurück.
static func _schon(k: int) -> bool:
	return gehoert().any(func(x: Variant) -> bool: return int(x) == k)

@rpc("authority", "call_local", "reliable")
func _zeigen(k: int) -> void:
	da = k
	if _bild:
		_bild.queue_free()
	_bild = _modell(LISTE[k][3])
	add_child(_bild)
	var l := OmniLight3D.new()
	l.light_color = Color("ffd8a8")
	l.omni_range = 4.5
	l.light_energy = 1.6
	l.position.y = 0.5
	_bild.add_child(l)
	Klang.spiele("fund", _ort(), 0.8)

@rpc("any_peer", "call_local", "reliable")
func _nehmen(k: int) -> void:
	if not Spiel.bin_gastgeber() or k != da:
		return
	_genommen.rpc(k)
	Spiel.groesster_merken("erinnerungen", gehoert() + [k])
	welt.schichtwelt.funde.ueberspringen()
	Spiel.fund_auszahlen(Fundstuecke.wert(), VORNE + str(k))
	_in = PAUSE_S

@rpc("authority", "call_local", "reliable")
func _genommen(k: int) -> void:
	var o := _ort()
	da = -1
	if _bild:
		_bild.queue_free()
		_bild = null
	welt.effekte.zeigen("funken", o)
	if LISTE[k][2] != "":
		Klang.spiele(LISTE[k][2], o, 1.0, 0.9)
	else:
		Klang.spiele("milben_schhh", o, 1.0, 0.6)
	welt.einblendung.emit(LISTE[k][0], LISTE[k][1])

static func _modell(was: String) -> Node3D:
	var P := RockoPlatzhalter
	var n := Node3D.new()
	match was:
		"kissen":
			P.teil(n, P.kugel(0.6), "Creme", Vector3.ZERO, Vector3(0.3, 0, 0), Vector3(1.2, 0.42, 0.85))
			P.teil(n, P.kugel(0.36), "Staub", Vector3(0, 0.12, 0.04), Vector3(0.3, 0, 0), Vector3(1.1, 0.4, 0.9))
		"hemd":
			P.teil(n, P.kasten(0.9, 1.1, 0.14), "Petrol")
			for s: float in [-1.0, 1.0]:
				P.teil(n, P.kasten(0.3, 0.75, 0.13), "Petrol", Vector3(0.55 * s, 0.12, 0), Vector3(0, 0, 0.35 * s))
				P.teil(n, P.kasten(0.24, 0.12, 0.17), "Creme", Vector3(0.12 * s, 0.53, 0.02), Vector3(0, 0, 0.5 * s))
			P.teil(n, P.rolle(0.012, 0.012, 0.5, 6), "GummiRot", Vector3(0.1, 0.4, 0.1), Vector3(0.2, 0, 1.1))
		"album":
			P.teil(n, P.kasten(1.1, 0.06, 0.8), "Koralle", Vector3(0, -0.06, 0), Vector3(0.5, 0, 0))
			for s: float in [-1.0, 1.0]:
				P.teil(n, P.kasten(0.5, 0.05, 0.72), "Papier", Vector3(0.26 * s, 0.0, 0), Vector3(0.5, 0, 0.06 * s))
				P.teil(n, P.kasten(0.34, 0.02, 0.4), "Senf", Vector3(0.26 * s, 0.05, 0), Vector3(0.5, 0, 0.06 * s))
		_:
			n.queue_free()
			return Fundstuecke.modell(was)
	return n
