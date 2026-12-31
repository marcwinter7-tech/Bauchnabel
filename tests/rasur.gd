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
var _schnell := false               # die Klinge springt über den Bauch, ohne dass jemand läuft: prüft nur Geld, Röllchen und Nieser
var _spur := false
var _runde := 1
var _t := 0.0
var _start := 0.0
var _phase := 0
var _weg: Array[Vector2] = []
var _k := 0
var _zeiten := {}
var _fertig := false
var _fest := 0.0
var _klemmt := 0.0
var _punkt := -1
var _punkt_uhr := 0.0
var _schicht := 4
var _vorbei := -9.0
var _seite := 1.0
var _letzter := Vector2.ZERO
var _ende := -1.0
var _los_messen := false            # tempo=1: wie viel Rechenzeit ein Bild mit Hobel oder Schaum kostet

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("rolle="): rolle = a.substr(6)
		if a.begins_with("bis="): _bis = float(a.substr(4))
		if a.begins_with("runden="): _runden = int(a.substr(7))
		if a == "trocken=1": _trocken = true
		if a.begins_with("schicht="): _schicht = int(a.substr(8))
		if a == "schnell=1": _schnell = true
		if a == "tempo=1": _los_messen = true
		if a == "spur=1": _spur = true
	Steuerung.tasten_anlegen()
	# gespeichert wird wie im echten Spiel: eigenen Ordner über XDG_DATA_HOME geben
	if rolle != "gast":
		Spiel.neues_spiel(97)
		Ausgangsstand.setzen(_schicht)
		Spiel.stand.glattrasur["beste"] = BESTE
		assert(rolle == "allein" or Netz.gastgeber_werden() == OK)
		_los()
	else:
		await get_tree().create_timer(3.0).timeout
		Netz.beigetreten.connect(func() -> void:
			Spiel.stand_erbitten())
		Spiel.stand_ersetzt.connect(_los, CONNECT_ONE_SHOT)
		assert(Netz.beitreten("127.0.0.1") == OK)

func _los() -> void:
	Spiel.wunsch_setzen({"glattrasur": 1.0}, 1e9) # damit das Können auch nach dem Nieser bleibt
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
			var p := Vector2(sin(a), cos(a)) * r
			if _lohnt(p):
				aus.append(p)
	return aus

## Nur hin, wo man stehen kann und in der Nähe noch etwas zu tun ist
func _lohnt(p: Vector2) -> bool:
	var weg := welt.hindernisse_weg(Vector3(p.x, 0, p.y), 0.7)
	if Vector2(weg.x, weg.z).distance_to(p) > 0.4:
		return false
	for k in 8:
		var q := p + Vector2.from_angle(k * PI / 4.0) * 2.0
		if welt.glatthaut.regel.hat(q.x, q.y, Glattrasur.ZAEHLT):
			return true
	return false

func _anfangen(phase: int) -> void:
	_phase = phase
	_k = 0
	var haut := welt.glatthaut
	match phase:
		1:
			_weg = _boegen(SCHAUM_RINGE, 1.5)
			welt.ich.werkzeug_waehlen(9)
		2:
			var ringe := []
			var r := 43.6
			while r > 21.0:
				ringe.append(r)
				r -= 2.75
			_weg = _boegen(ringe, 0.2)
			welt.ich.werkzeug_waehlen(10)
		3:
			_weg = _rest_weg()
			if _weg.is_empty(): _weg = [Vector2(-8, 36), Vector2(8, 26), Vector2(-20, 30)] # anderer Anlauf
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

## Noch einmal in Bögen, aber nur dort, wo etwas fehlt. Zwei Punkte Anlauf und Auslauf, weil die Klinge vor den Füßen liegt.
func _rest_weg() -> Array[Vector2]:
	var aus: Array[Vector2] = []
	var regel := welt.glatthaut.regel
	var links := _rest_seite
	_rest_seite = not links
	var r := 43.8 - randf() * 1.4
	while r > 20.5:
		var w := Gelaende.HALBWINKEL - 0.4 / r
		var n := int(2.0 * w * r / 1.5)
		var fehlt := PackedByteArray()
		fehlt.resize(n + 1)
		for k in n + 1:
			var a := lerpf(-w, w, float(k) / n)
			for q: float in [-1.0, 0.0, 1.0]:
				var i := Glattrasur.feld_bei(sin(a) * (r + q), cos(a) * (r + q))
				if i >= 0 and regel.felder[i] & (Glattrasur.ZAEHLT | Glattrasur.GLATT) == Glattrasur.ZAEHLT:
					for j in range(maxi(0, k - 3), mini(n, k + 2) + 1): fehlt[j] = 1
		var bogen: Array[Vector2] = []
		for k in n + 1:
			var a := lerpf(-w, w, float(k) / n)
			var p := Vector2(sin(a), cos(a)) * r
			if fehlt[k] and _lohnt(p): bogen.append(p)
		if links: bogen.reverse()
		links = not links
		aus.append_array(bogen)
		r -= 2.4
	return aus

var _rest_seite := false

## Läuft auf den Punkt zu, der Blick führt. vor = so weit vor den Füßen soll der Punkt liegen
func _gehen(ziel: Vector2, vor: float, nick: float, dt: float) -> bool:
	var ich := welt.ich
	var st := ich.steuerung
	var d := ziel - Vector2(ich.ort.x, ich.ort.z)
	var soll := atan2(-d.x, -d.y)
	var schief := wrapf(soll - ich.gier, -PI, PI)
	st.dreh = Vector2(clampf(schief, -4.0 * dt, 4.0 * dt), clampf(nick - ich.nick, -2.0 * dt, 2.0 * dt))
	st.laufen = Vector2(0, 1.0 if absf(schief) < 0.9 else 0.1)
	if ich.werkzeug == "hobel" and absf(schief) > 0.9: st.saugen = false # abheben, wenden, neu ansetzen
	# Steht etwas im Weg, geht er seitlich daran vorbei, jedes Mal auf der anderen Seite
	_klemmt = _klemmt + dt if Vector2(ich.tempo.x, ich.tempo.z).length() < 2.0 and absf(schief) < 1.2 else 0.0
	if _klemmt > 0.35:
		_klemmt = 0.0
		if _vorbei <= -2.0: _seite = -_seite
		_vorbei = 0.9
	_vorbei -= dt
	if _vorbei > 0.0:
		st.laufen = Vector2(_seite, 0.15)
	return d.length() < vor

func _process(dt: float) -> void:
	if _los_messen and welt and welt.is_inside_tree() and Engine.get_process_frames() > 30:
		_messen()
		return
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
	if _spur and int(_t / 2.0) != int((_t - dt) / 2.0):
		print("SPUR %3.0f Phase %d Ort %s Ziel %s v %.1f Hobel %s trocken %.1f glatt %.1f" % [_t, _phase, Vector2(ich.ort.x, ich.ort.z).round(), _weg[mini(_k, _weg.size() - 1)].round() if not _weg.is_empty() else "", Vector2(ich.tempo.x, ich.tempo.z).length(), ich.hobel.an, ich.hobel.trocken, regel.anteil() * 100.0])
	# Hängt er fest, springt er zur Seite
	var hier := Vector2(ich.ort.x, ich.ort.z)
	_fest = _fest + dt if hier.distance_to(_letzter) < 0.8 else 0.0
	if hier.distance_to(_letzter) >= 0.8: _letzter = hier
	_punkt_uhr = _punkt_uhr + dt if _k == _punkt else 0.0
	_punkt = _k
	if (_fest > 2.5 or _punkt_uhr > 6.0) and _phase in [1, 2, 3]:
		_fest = 0.0
		_punkt_uhr = 0.0
		_k += 2
		st.springen = true
	match _phase:
		0 when _schnell:
			_springen()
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
				ich.werkzeug_waehlen(10)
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
			elif _gehen(_weg[_k], 2.4, -0.25, dt):
				_k += 1
		4:
			_sammeln(dt)

## Je Bild ein Stück Bahn in Bögen von 3 m Breite
func _messen() -> void:
	var h := welt.glatthaut
	for art in ["schaum", "hobel"]:
		var summe := 0
		var laengste := 0
		for k in 200:
			var a := Vector2(-20.0 + k * 0.12, 32.0)
			var t := Time.get_ticks_usec()
			if art == "schaum":
				h.einschaeumen(a, a + Vector2(0.12, 0), 3.5)
			else:
				h.hobeln(a - Vector2(0, 1.5), a + Vector2(0, 1.5), a + Vector2(0.12, -1.5), a + Vector2(0.12, 1.5))
			h._zeigen()
			t = Time.get_ticks_usec() - t
			summe += t
			laengste = maxi(laengste, t)
		print("TEMPO %s: %.2f ms je Bild, längstes %.2f ms" % [art, summe / 200000.0, laengste / 1000.0])
	# Mitten in der Rasur speichern und neu laden: alles muss genauso daliegen
	_los_messen = false
	set_process(false)
	var vorher := [hash(h.regel.felder), hash(h._maske), h._teile.size(), h.regel.offen, h.regel.runde]
	Spiel.stand.glattrasur.merge(JSON.parse_string(JSON.stringify(h.als_daten())), true)
	var sz := welt.get_parent()
	sz.free()
	sz = load("res://src/oberflaeche/spielszene.tscn").instantiate()
	welt = sz.get_node("Welt")
	welt.autospieler = self
	get_tree().root.add_child(sz)
	await get_tree().process_frame
	h = welt.glatthaut
	var danach := [hash(h.regel.felder), hash(h._maske), h._teile.size(), h.regel.offen, h.regel.runde]
	print("LADEN %s: %s, glatt %.1f %%, Schaumfelder %d" % ["gleich" if vorher == danach else "VERSCHIEDEN %s" % [vorher], danach, h.regel.anteil() * 100.0, h.regel.schaum])
	get_tree().quit()

func _springen() -> void:
	for mal in 6:
		var r := 43.7 - 2.9 * (_k / 60)
		if r < 19.0 or Spiel.stand.glattrasur.get("abschluss", false):
			print("RASUR %s Runde %d gesprungen bis %.1f %%, %.0f s, Röllchen %d" % [rolle, _runde, welt.glatthaut.regel.anteil() * 100.0, _t, welt.glatthaut._teile.size()])
			_anfangen(4)
			return
		var w := Gelaende.HALBWINKEL + 0.02
		var a := lerpf(-w, w, float(_k % 60) / 60.0)
		var b := lerpf(-w, w, float(_k % 60 + 1) / 60.0)
		var ra := Vector2(sin(a), cos(a))
		var rb := Vector2(sin(b), cos(b))
		welt.glatthaut.hobeln(ra * (r - 1.5), ra * (r + 1.5), rb * (r - 1.5), rb * (r + 1.5))
		_k += 1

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
			_k = 0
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
	if _spur:
		_karte()
		print("KARTE Hindernisse ", welt._hindernisse.map(func(h: Vector3) -> String: return "%.0f|%.0f r%.1f" % [h.x, h.z, h.y]))
	print("ENDE %-9s glatt %d von %d, Felder %s, Maske %s, Röllchen %d, Geld %.0f, stehende Haare %d, Runde %d, Pack %d Zeichen" % [rolle, regel.glatt, regel.gesamt, regel.felder.hex_encode().md5_text().left(8), welt.glatthaut._maske.hex_encode().md5_text().left(8), welt.glatthaut._teile.size(), float(Spiel.stand.glattrasur.get("geld", 0.0)), stehen, Spiel.stand.nieser, JSON.stringify(welt.glatthaut.als_daten()).length()])
	if rolle != "gast": # was auf der Platte liegt, muss dem Bauch gleichen
		Spiel.stand_sofort_sichern()
		var s := Speicher.laden(97)
		var platte: Dictionary = s.glattrasur
		var jetzt: Dictionary = JSON.parse_string(JSON.stringify(Spiel.stand.glattrasur))
		var anders := jetzt.keys().filter(func(k: String) -> bool: return JSON.stringify(platte.get(k)) != JSON.stringify(jetzt[k]))
		print("%s gespeichert: Nieser %d, Geld %.0f, Unterschiede %s" % ["ENDE" if anders.is_empty() and s.nieser == Spiel.stand.nieser else "FEHLER", s.nieser, float(platte.get("geld", 0.0)), anders])
	await get_tree().create_timer(3.0 if rolle == "gastgeber" else 0.5).timeout
	get_tree().quit()
