extends Node
## Hält jeder Mitspieler jedes Werkzeug richtig? Beide Hände am Griff, Düse vor dem Körper, Wechsel ohne Reste, beim Arbeiten und bei jedem Blickwinkel.
## godot --headless --path . --fixed-fps 30 res://tests/handwerkzeuge.tscn

const ALLE := ["hand", "sauger", "schere", "rasierer", "harke", "hammer", "schaum", "frost", "feder", "angel", "pfeife", "magnet", "laserpointer", "taschenspiegel", "hobel", "peitsche",
	"gasballon", "zuender", "eislawine", "splitterschlag", "milben_mineure", "blubberbombe", "lichtsense", "kamm", "sprayfackel", "stimmgabel", "klangprisma", "basskanone", "donnerwolke"]

var welt: Welt
var s: Spieler
var _nr := 0
var _t := -1.0
var _schlimm := 0.0
var _fehler := 0
var _kinder := 0

func _ready() -> void:
	Steuerung.tasten_anlegen()
	Spiel.speichern_erlaubt = false
	Spiel.neues_spiel(98)
	Ausgangsstand.setzen(9)
	var sz := (load("res://src/oberflaeche/spielszene.tscn") as PackedScene).instantiate()
	welt = sz.get_node("Welt")
	welt.autospieler = self
	add_child(sz)

func schritt(_dt: float) -> void:
	pass

func _process(dt: float) -> void:
	if welt.ich == null or welt.schichtwelt == null:
		return
	_t += dt
	if _t < 0.0:
		return
	if s == null:
		welt._spieler_anlegen(20, false)
		s = welt.spieler[20]
	var f := s.figur
	var blick := -1.0 + 1.9 * clampf((_t - 0.8) / 1.6, 0.0, 1.0)
	f.empfangen(Vector3(0, welt.gelaende.hoehe(0, 34), 34), 0.4 * _nr, blick, _t > 1.0 and _t < 2.4)
	s.werkzeug = ALLE[_nr]
	var h := f.werkzeug
	if _t > 0.8:
		_schlimm = maxf(_schlimm, h.daneben)
	if _t < 3.0:
		return
	var m := s.muendung()["ort"] as Vector3
	var weg := m.distance_to(s.auge())
	var modelle := h.get_parent().get_child_count()
	if _nr == 1:
		_kinder = modelle # Sauger: nur die Figur selbst
	var gut: bool = h._aktuell == ALLE[_nr] and _schlimm < 0.05 and weg < 2.6 and (h._bild != null or _nr < 2) and (_nr < 2 or modelle == _kinder + 1)
	print("%s  %-16s Hand höchstens %.1f cm daneben, Düse %.2f m vom Auge, Teile %d" % ["ok    " if gut else "FEHLER", ALLE[_nr], _schlimm * 100.0, weg, modelle])
	_fehler += int(not gut)
	_nr += 1
	_t = 0.0
	_schlimm = 0.0
	if _nr == ALLE.size():
		print("HANDWERKZEUGE fertig, %d Fehler" % _fehler)
		get_tree().quit(int(_fehler > 0))
		set_process(false)
