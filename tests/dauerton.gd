extends Node
## Kein Dauergeräusch darf nach seinem Ereignis weiterlaufen: zieht den Haarpfropf und den Großen Knoten wirklich heraus,
## bricht das Ziehen ab, macht Pause und verlässt das Spiel mittendrin.
## godot --headless --fixed-fps 60 --path . res://tests/dauerton.tscn

const STILL_S := 1.0          # so lange darf es danach höchstens noch ausklingen

var welt: Welt
var _szene: Node
var _fehler := 0

func _ready() -> void:
	Steuerung.tasten_anlegen()
	process_mode = Node.PROCESS_MODE_ALWAYS
	# 1. Haarpfropf: anziehen, loslassen, dann ganz heraus
	await _spiel(1)
	await _ziehen(func() -> void: welt.pfropf.zieher[1] = 0.3, func() -> bool: return welt.pfropf.zug > 0.5)
	pruefe("Haarpfropf ist beim Ziehen zu hören", laut("ziehen"))
	await warte(4.0)
	pruefe("Haarpfropf losgelassen, still", not laut("ziehen"))
	await _ziehen(func() -> void: welt.pfropf.zieher[1] = 0.3, func() -> bool: return welt.pfropf.offen)
	await warte(STILL_S)
	pruefe("Haarpfropf heraus, still", not laut("ziehen"))
	await warte(12.0)
	pruefe("Haarpfropf 12 s später immer noch still", not laut("ziehen"))
	# 2. Großer Knoten: alle drei Fäden, dann rollt er und Schicht 3 geht auf
	await _spiel(2)
	var kn := welt.schichtwelt.knoten
	for k in 3:
		await _ziehen(func() -> void: kn.zieher[k] = [1, 0.3], func() -> bool: return kn.geloest[k])
		if k == 0:
			await warte(STILL_S)
			pruefe("Erster Faden los, still", not laut("ziehen"))
	await warte(STILL_S)
	pruefe("Großer Knoten rollt, Ziehen still", kn._roll > 0.0 and not laut("ziehen"))
	await warte(12.0)
	pruefe("Schicht 3 offen, Ziehen still", welt.schichtwelt.thema.nr == 3 and not laut("ziehen"))
	# 3. Pause mitten im Ziehen, dann zurück ins Hauptmenü
	await _spiel(1)
	await _ziehen(func() -> void: welt.pfropf.zieher[1] = 0.3, func() -> bool: return welt.pfropf.zug > 0.5)
	get_tree().paused = true
	await warte(STILL_S + 0.5)
	pruefe("Pause: kein Dauergeräusch", laute().is_empty())
	get_tree().paused = false
	await warte(0.5)
	pruefe("Nach der Pause ist der Wind wieder da", laut("wind"))
	_szene.free()
	pruefe("Hauptmenü: kein Dauergeräusch", laute().is_empty())
	pruefe("Kein Dauergeräusch wurde vergessen %s" % Klang.vergessen, Klang.vergessen.is_empty())
	print("DAUERTON fertig, %d Fehler" % _fehler)
	get_tree().quit(mini(_fehler, 1))

func _spiel(nr: int) -> void:
	if is_instance_valid(_szene):
		_szene.free()
	Spiel.neues_spiel(97)
	Spiel.speichern_erlaubt = false
	if nr > 1:
		Ausgangsstand.setzen(nr)
	_szene = (load("res://src/oberflaeche/spielszene.tscn") as PackedScene).instantiate()
	_szene.process_mode = Node.PROCESS_MODE_PAUSABLE
	welt = _szene.get_node("Welt")
	welt.autospieler = self
	add_child(_szene)
	await warte(1.0)
	if nr == 1:
		Spiel.stand.geraeumt = Spiel.stand.gesamt
	else:
		Spiel.stand.lage()["geraeumt"] = Spiel.stand.lage()["noetig"]
	await warte(0.5)

## Hält fest, bis das Ziel erreicht ist (höchstens 20 s).
func _ziehen(greifen: Callable, fertig: Callable) -> void:
	var t := 0.0
	while not fertig.call() and t < 20.0:
		greifen.call()
		await get_tree().process_frame
		t += get_process_delta_time()
	pruefe("Ziel beim Ziehen erreicht", fertig.call())

func warte(s: float) -> void:
	await get_tree().create_timer(s, true).timeout

func laut(name: String) -> bool:
	return laute().has(name)

func laute() -> Array:
	return Klang._schleifen.keys().filter(func(n: String) -> bool: return Klang._schleifen[n][2] > 0.0)

func pruefe(was: String, gut: bool) -> void:
	print("%s  %s" % ["ok    " if gut else "FEHLER", was])
	if not gut:
		_fehler += 1
