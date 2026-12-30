extends Node
## Sucht die ganze Bauchoberfläche ab: Jedes sichtbare Haar muss sich mit Schere und Rasierer abschneiden lassen.
## Geht jeden begehbaren Fleck ab, schaut in alle Richtungen und schneidet mit den echten Werkzeugen. Danach darf nichts mehr stehen,
## auch nicht nach Speichern und Laden, mit einem alten Stand (platz=NN) oder nach dem Großen Nieser.
## godot --headless --fixed-fps 60 --path . res://tests/haarsuche.tscn -- [mit=rasierer] [platz=NN] [geschafft=N] [halb=1]

const SCHRITT := 0.7
const RICHTUNGEN := 8

var welt: Welt
var _mit := "schere"
var _platz := -1
var _geschafft := 0
var _halb := false                    # erst unordentlich mähen, speichern, laden, dann alles
var _nieser := false
var _fehler := 0
var _teil := 0
var _bilder := 0

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("mit="): _mit = a.substr(4)
		if a.begins_with("platz="): _platz = int(a.substr(6))
		if a.begins_with("geschafft="): _geschafft = int(a.substr(10))
		if a == "halb=1": _halb = true
		if a == "nieser=1": _nieser = true
	Steuerung.tasten_anlegen()
	if _platz >= 0:
		assert(Spiel.spiel_laden(_platz))
	else:
		Spiel.neues_spiel(97)
		if _geschafft > 0:
			Ausgangsstand.setzen(_geschafft + 1)
	Spiel.speichern_erlaubt = false
	if _nieser:
		Nieser.neue_runde(Spiel.bal, Spiel.stand)
	_laden()

func _laden() -> void:
	if welt:
		welt.get_parent().queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	var s := (load("res://src/oberflaeche/spielszene.tscn") as PackedScene).instantiate()
	welt = s.get_node("Welt")
	welt.autospieler = self
	add_child(s)
	_bilder = 0

func _process(_dt: float) -> void:
	if welt == null or not is_instance_valid(welt) or not welt.is_inside_tree():
		return
	_bilder += 1
	if _bilder != 4:
		return
	if _halb and _teil == 0:
		_teil = 1
		_unordentlich()
		Spiel.stand.flaum = welt.flaum.als_text()
		_laden()
		return
	_absuchen(_mit)
	_pruefen()
	print("HAARSUCHE fertig, %d Fehler" % _fehler)
	get_tree().quit(mini(_fehler, 1))

## Wie ein Mensch: krumme Bahnen, die sich mal überlappen und mal Lücken lassen
func _unordentlich() -> void:
	var z := RandomNumberGenerator.new()
	z.seed = 5
	for k in 900:
		var w := z.randf_range(-0.8, 0.8)
		var r := z.randf_range(22.0, 43.0)
		welt.flaum.maehen(Vector3(sin(w) * r, 0, cos(w) * r), z.randf_range(0.7, 1.1))

func _stehen_kann(p: Vector3) -> bool:
	return welt.hindernisse_weg(welt.gelaende.begrenzen(p, 0.4), 0.4).distance_to(p) < 0.05

func _absuchen(mit: String) -> void:
	var sp := welt.ich
	sp.werkzeug = mit
	var s := sp.schneiden
	for durchgang in 2:
		for i in int(76.0 / SCHRITT):
			for j in int(38.0 / SCHRITT):
				var p := Vector3(-38.0 + i * SCHRITT, 0, 9.0 + j * SCHRITT)
				if not _stehen_kann(p):
					continue
				p.y = welt.gelaende.hoehe(p.x, p.z)
				sp.ort = p
				sp.nick = 0.0
				for k in RICHTUNGEN:
					sp.gier = TAU * k / RICHTUNGEN
					s.ziel = welt.haarfeld.baum_vor(sp.ort, sp.blick(), Schneiden.REICHWEITE)
					if mit == "schere":
						s._zuschnappen()
						for q in 60: # Baumhaare brauchen mehrere Schnitte
							if s.ziel and s.ziel.zustand == Haarfeld.Z.STEHT:
								s._zuschnappen()
					else:
						s._rasierer(0.2)

func _pruefen() -> void:
	var f := welt.flaum
	var orte: Array[Vector3] = []
	for m: Vector2i in f._zellen:
		for b: Array in f._zellen[m]:
			orte.append(b[3])
	_melden("Fellbüschel", orte, f._im_feld)
	orte = []
	for h in welt.haarfeld.haare:
		if h.zustand == Haarfeld.Z.STEHT and h.platz >= 0:
			orte.append(h.wurzel)
	_melden("große Haare", orte, func(_x: float, _z: float) -> bool: return true)
	orte = []
	for m in welt.kulisse._wald: # der gemalte Wald ringsum muss außer Reichweite stehen
		for i in m.multimesh.instance_count:
			var o := m.transform * m.multimesh.get_instance_transform(i).origin
			if welt.gelaende.auf_spielflaeche(o.x, o.z, 0.0):
				orte.append(o)
	_melden("Haare der Landschaft auf der Spielfläche", orte, func(_x: float, _z: float) -> bool: return true)

func _melden(was: String, orte: Array[Vector3], _gilt: Callable) -> void:
	var innen := orte.filter(func(o: Vector3) -> bool: return welt.gelaende.auf_spielflaeche(o.x, o.z, 0.0))
	print("%s  %s: %d stehen noch, davon %d auf der Spielfläche %s" % ["ok    " if innen.is_empty() else "FEHLER", was, orte.size(), innen.size(), innen.slice(0, 400).filter(func(_o: Vector3) -> bool: return randf() < 12.0 / maxf(12.0, innen.size())).map(func(o: Vector3) -> Vector3: return o.snappedf(0.1))])
	if not innen.is_empty(): _fehler += 1
