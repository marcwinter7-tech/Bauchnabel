extends Node
## Probe der Glattrasur im laufenden Spiel: Ein Bot schäumt den ganzen Bauch ein, zieht ihn glatt, saugt die Röllchen auf und schießt sie in die Mühle.
## Aufruf: godot --headless --fixed-fps 60 --path . res://tests/rasur.tscn [-- runden=2 trocken=1 bis=400]
## Zu zweit (werkzeuge/koop.sh rasur): rolle=gastgeber | gast. Der Gast schäumt, der Gastgeber zieht, am Ende müssen beide gleich sein.

const BESTE := 1e9                 # Euro je Sekunde, damit sich die Summe leicht prüfen lässt
const SCHAUM_RINGE := [41.0, 34.5, 28.0, 23.6]

var welt: Welt
var rolle := "allein"
var _bis := 900.0
var _runden := 1
var _trocken := false
var _runde := 1
var _t := 0.0
var _start := 0.0
var _phase := 0
var _weg: Array[Vector2] = []
var _k := 0
var _zeiten := {}
var _fertig := false
var _fest := 0.0
var _letzter := Vector2.ZERO
var _ende := -1.0

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("rolle="): rolle = a.substr(6)
		if a.begins_with("bis="): _bis = float(a.substr(4))
		if a.begins_with("runden="): _runden = int(a.substr(7))
		if a == "trocken=1": _trocken = true
	Steuerung.tasten_anlegen()
	Spiel.speichern_erlaubt = false
	if rolle != "gast":
		Spiel.neues_spiel(97)
		Ausgangsstand.setzen(5)
		Spiel.stand.glattrasur["beste"] = BESTE
		assert(rolle == "allein" or Netz.gastgeber_werden() == OK)
		_los()
	else:
		await get_tree().create_timer(3.0).timeout
		Netz.beigetreten.connect(func() -> void:
			Spiel.profil = "gast%d" % Netz.eigene_id()
			Spiel.stand_erbitten())
		Spiel.stand_ersetzt.connect(_los, CONNECT_ONE_SHOT)
		assert(Netz.beitreten("127.0.0.1") == OK)

func _los() -> void:
	Spiel.wunsch_setzen({"glattrasur": 1.0}, 1e9) # der Knopf ist noch verborgen
	var sz: Node = load("res://src/oberflaeche/spielszene.tscn").instantiate()
	welt = sz.get_node("Welt")
	welt.autospieler = self
	get_tree().root.add_child.call_deferred(sz)
	Spiel.runde_neu.connect(func(_h: int) -> void:
		Spiel.wunsch_setzen({"glattrasur": 1.0}, 1e9)
		await get_tree().process_frame
		await get_tree().process_frame
		for n in get_tree().root.get_children():
			if n.has_node("Welt"):
				welt = n.get_node("Welt"))

## Bögen um den Nabel, hin und zurück
func _boegen(ringe: Array, rand: float) -> Array[Vector2]:
	var aus: Array[Vector2] = []
	for i in ringe.size():
		var r: float = ringe[i]
		var w := Gelaende.HALBWINKEL - rand / r
		var n := int(2.0 * w * r / 1.5)
		for k in n + 1:
			var a := lerpf(-w, w, float(k) / n) * (1.0 if i % 2 == 0 else -1.0)
			aus.append(Vector2(sin(a), cos(a)) * r)
	return aus

func _anfangen(phase: int) -> void:
	_phase = phase
	_k = 0
	var haut := welt.glatthaut
	match phase:
		1:
			_weg = _boegen(SCHAUM_RINGE, 1.5)
			welt.ich.werkzeug_waehlen(8)
		2:
			var ringe := []
			var r := 43.6
			while r > 21.0:
				ringe.append(r)
				r -= 2.75
			_weg = _boegen(ringe, 0.2)
			welt.ich.werkzeug_waehlen(9)
		3:
			_weg = _rest_weg()
	_start = _t
	if phase != 3 or not _zeiten.has("rest"): print("RASUR %s Runde %d Phase %d ab %.0f s, glatt %.1f %%, Fläche %.0f m2" % [rolle, _runde, phase, _t, haut.regel.anteil() * 100.0, haut.regel.flaeche_m2()])

## Der Bauch von oben: # glatt, s Schaum, . Stoppeln, o zählt nicht
func _karte() -> void:
	var regel := welt.glatthaut.regel
	for fz in range(0, Glattrasur.TIEF, 2):
		var t := ""
		for fx in Glattrasur.BREIT:
			var f := regel.felder[fz * Glattrasur.BREIT + fx]
			t += " " if not f & Glattrasur.GEHT else ("#" if f & Glattrasur.GLATT else ("s" if f & Glattrasur.SCHAUM else ".")) if f & Glattrasur.ZAEHLT else ("-" if f & Glattrasur.GLATT else "o")
		print("KARTE ", t)

## Was noch fehlt, immer das Nächste zuerst
func _rest_weg() -> Array[Vector2]:
	var aus: Array[Vector2] = []
	var regel := welt.glatthaut.regel
	var bestes := Vector2.INF
	var gut := INF
	var ich := Vector2(welt.ich.ort.x, welt.ich.ort.z)
	var vorn := Vector2(-sin(welt.ich.gier), -cos(welt.ich.gier))
	for i in regel.felder.size():
		if regel.felder[i] & (Glattrasur.ZAEHLT | Glattrasur.GLATT) == Glattrasur.ZAEHLT:
			var d := Glattrasur.mitte(i) - ich
			var nachbarn := 0 # lieber dorthin, wo noch viel steht
			for n: int in [-2, 2, -2 * Glattrasur.BREIT, 2 * Glattrasur.BREIT]:
				if regel.felder[posmod(i + n, regel.felder.size())] & (Glattrasur.ZAEHLT | Glattrasur.GLATT) == Glattrasur.ZAEHLT: nachbarn += 1
			var w := (d.length() if d.length() > 3.0 else 9.0) + 3.0 * absf(vorn.angle_to(d)) - 1.5 * nachbarn + randf()
			if w < gut:
				gut = w
				bestes = ich + d + d.normalized() * 0.8
	if bestes != Vector2.INF:
		aus.append(bestes)
	return aus

## Läuft auf den Punkt zu, der Blick führt. vor = so weit vor den Füßen soll der Punkt liegen
func _gehen(ziel: Vector2, vor: float, nick: float, dt: float) -> bool:
	var ich := welt.ich
	var st := ich.steuerung
	var d := ziel - Vector2(ich.ort.x, ich.ort.z)
	var soll := atan2(-d.x, -d.y)
	var schief := wrapf(soll - ich.gier, -PI, PI)
	st.dreh = Vector2(clampf(schief, -4.0 * dt, 4.0 * dt), clampf(nick - ich.nick, -2.0 * dt, 2.0 * dt))
	st.laufen = Vector2(0, 1.0 if absf(schief) < 1.2 else 0.25)
	return d.length() < vor

func _process(dt: float) -> void:
	if welt == null or not is_instance_valid(welt) or not welt.is_inside_tree() or welt.ich == null or _fertig:
		return
	_t += dt
	var ich := welt.ich
	var st := ich.steuerung
	var regel := welt.glatthaut.regel
	st.saugen = false
	st.schiessen = false
	st.laufen = Vector2.ZERO
	st.dreh = Vector2.ZERO
	st.springen = false
	if ich.im_nabel(): # hineingefallen: wieder hinauf
		ich.ort = Vector3(0, welt.gelaende.hoehe(0, 24) + 1.0, 24)
		ich.tempo = Vector3.ZERO
	if _t < 0.5 or (rolle != "allein" and welt.spieler.size() < 2 and _ende < 0.0):
		return
	if _t > _bis and _ende < 0.0:
		print("RASUR %s hört auf, %.1f %%" % [rolle, regel.anteil() * 100.0])
		_ende = _t + 8.0
	if _ende >= 0.0:
		if _t > _ende:
			_schluss()
		return
	# Hängt er fest, springt er zur Seite
	var hier := Vector2(ich.ort.x, ich.ort.z)
	_fest = _fest + dt if hier.distance_to(_letzter) < 0.8 else 0.0
	if hier.distance_to(_letzter) >= 0.8: _letzter = hier
	if _fest > 2.5 and _phase in [1, 2, 3]:
		_fest = 0.0
		_k += 3
		st.springen = true
	match _phase:
		0:
			_anfangen(2 if (_trocken or rolle == "gastgeber") and rolle != "gast" else 1)
		1:
			st.saugen = true
			if _k >= _weg.size():
				_zeiten["schaum"] = _t - _start
				if rolle == "gast":
					_anfangen(4)
				else:
					_anfangen(2)
			elif _gehen(_weg[_k], 4.0, -0.3, dt):
				_k += 1
		2, 3:
			if ich.werkzeug != "hobel":
				ich.werkzeug_waehlen(9)
			if rolle == "gastgeber" and _t < 16.0:
				return
			st.saugen = true
			if Spiel.stand.glattrasur.get("abschluss", false):
				_zeiten["hobel"] = _t - _start + float(_zeiten.get("hobel", 0.0))
				_anfangen(4)
			elif _k >= _weg.size():
				_zeiten["hobel"] = _t - _start + float(_zeiten.get("hobel", 0.0))
				_anfangen(3)
				_zeiten["rest"] = 1.0
			elif _gehen(_weg[_k], 2.4 if _phase == 2 else 1.4, -0.25, dt):
				_k += 1
		4:
			_sammeln(dt)

func _sammeln(dt: float) -> void:
	var ich := welt.ich
	var st := ich.steuerung
	if ich.werkzeug != "sauger":
		ich.werkzeug_waehlen(1)
	var teile := welt.glatthaut._teile
	var gebuckelt := ich.tank.inhalt.size()
	if ich.tank.menge > ich.saugen.tankgroesse() * 0.97 or (teile.is_empty() and gebuckelt > 0) or (_zeiten.has("schiesst")):
		_zeiten["schiesst"] = 1.0
		var m := Vector2(welt.muehle.ruhe.x, welt.muehle.ruhe.z)
		if _gehen(m, 9.0, 0.1, dt):
			st.laufen = Vector2.ZERO
			st.schiessen = true
		if gebuckelt == 0:
			_zeiten.erase("schiesst")
		return
	if teile.is_empty():
		var ganz: bool = Spiel.stand.glattrasur.get("abschluss", false)
		if not ganz and rolle != "allein":
			return
		_zeiten["sammeln"] = _t - _start
		var geld := float(Spiel.stand.glattrasur.get("geld", 0.0))
		print("RASUR %s Runde %d FERTIG nach %.0f s: Schaum %.0f, Hobel %.0f, Sammeln %.0f | Geld %.0f = %.1f s Einnahmen, abgeschlossen %s" % [rolle, _runde, _t, _zeiten.get("schaum", 0.0), _zeiten.get("hobel", 0.0), _zeiten.get("sammeln", 0.0), geld, geld / BESTE, ganz])
		if _runde < _runden:
			_runde += 1
			_phase = 0
			_t = 0.0
			_zeiten.clear()
			Spiel._niest = true
			Spiel.nieser_vollenden()
			return
		_ende = _t + (6.0 if rolle != "allein" else 0.0)
		return
	st.saugen = true
	var bestes: Glatthaut.Roellchen = null
	for r: Glatthaut.Roellchen in teile.values():
		if r.z in [Glatthaut.Z.LIEGT, Glatthaut.Z.ROLLT] and (bestes == null or r.ort.distance_squared_to(ich.ort) < bestes.ort.distance_squared_to(ich.ort)):
			bestes = r
	if bestes:
		_gehen(Vector2(bestes.ort.x, bestes.ort.z), 1.5, -0.35, dt)

func _schluss() -> void:
	_fertig = true
	var regel := welt.glatthaut.regel
	var stehen := 0
	for h in welt.haarfeld.haare:
		if h.zustand == Haarfeld.Z.STEHT and h.platz >= 0: stehen += 1
	print("ENDE %-9s glatt %d von %d, Felder %s, Maske %s, Röllchen %d, Geld %.0f, stehende Haare %d, Runde %d, Pack %d Zeichen" % [rolle, regel.glatt, regel.gesamt, regel.felder.hex_encode().md5_text().left(8), welt.glatthaut._maske.hex_encode().md5_text().left(8), welt.glatthaut._teile.size(), float(Spiel.stand.glattrasur.get("geld", 0.0)), stehen, Spiel.stand.nieser, JSON.stringify(welt.glatthaut.als_daten()).length()])
	await get_tree().create_timer(3.0 if rolle == "gastgeber" else 0.5).timeout
	get_tree().quit()
