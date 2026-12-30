class_name Finale
extends Node3D
## Das Ende eines Riesen in mehreren Bildern. Hier steht Brunos Finale: acht Bilder vom letzten Büschel bis zum Sprung
## auf Rocko. Rockos Finale (rockosfinale.gd) ändert nur, was anders ist. Der Gastgeber zählt die Bilder weiter,
## Uhr und Ereignisse laufen bei allen gleich. Beim Laden beginnt das zuletzt gespeicherte Bild von vorn.

const ABGLEICH_S := 2.0
const HALTEN_S := 1.2                 # so lange alle die Leertaste halten, dann ist das Bild übersprungen

var welt: Welt
var bild := 0                         # 0 = läuft nicht
var t := 0.0
var vorher := 0.0
var akt: Finalebild
var reisgeld := 0.0                   # wird erst ganz am Ende gutgeschrieben, damit Laden nichts verdoppelt
var ton: Dictionary = {}               # Dauergeräusch -> [Stärke, Tonhöhe], bis das Bild wechselt
var blende := Finaleblende.new()
var spricht := false
var orchester := 0                    # so viele Instrumente der Fahrtmusik klingen
var _orchester_ist: Array[float] = []
var _senden := 0.0
var _halten: Dictionary = {}          # Spieler -> hält die Leertaste
var _halte_uhr := 0.0
var _hielt := false
var _gesehen := false

## Das Finale des Riesen, bei dem man gerade ist
static func passendes() -> Finale:
	return RockosFinale.new() if Riese.bei_rocko() else Finale.new()

# ---------- Was jeder Riese anders macht ----------

func bilder() -> int:
	return 8

func _neues(nr: int) -> Finalebild:
	match nr:
		1: return BildKlein.new()
		2: return BildMuetze.new()
		3: return BildFahrt.new()
		4: return BildFinger.new()
		5: return BildAufwachen.new()
		6: return BildHochzeit.new()
		7: return BildAndenken.new()
	return BildSprung.new()

## Ist es so weit, dass das erste Bild beginnt?
func _beginnt() -> bool:
	return welt.schichtwelt.nest and welt.schichtwelt.nest.akt >= Urnest.KLEIN

## Ab diesem Bild ist tief unten niemand mehr.
func _oben_ab() -> int:
	return 4

## Diese Bilder darf man überspringen, wenn man sie auf diesem Rechner schon einmal gesehen hat.
func _springbar() -> Array:
	return [2, 3, 4, 5, 6, 8]

func _gesehen_datei() -> String:
	return "user://finale_gesehen"

# ---------- Ablauf ----------

func aufbauen(w: Welt) -> void:
	welt = w
	name = "Finale"
	add_child(blende)
	_orchester_ist.resize(10)
	_gesehen = FileAccess.file_exists(_gesehen_datei())

## Im Finale spricht nur das Finale selbst, alle anderen Hinweise schweigen solange (anzeige.gd).
func hinweis(text: String) -> void:
	spricht = true
	welt.hinweis.emit(text)
	spricht = false

func laeuft() -> bool:
	return bild > 1

func packen() -> Dictionary:
	return {"bild": bild, "reis": reisgeld}

## Beim Laden: das Bild beginnt noch einmal von vorn.
func wieder(d: Dictionary) -> void:
	if int(d.get("bild", 0)) > 0:
		reisgeld = float(d.get("reis", 0.0))
		_zeigen(int(d["bild"]))

func weiter() -> void:
	if Spiel.bin_gastgeber():
		if bild >= bilder():
			_schluss.rpc()
		else:
			_zeigen.rpc(bild + 1)
			Spiel.sichern()

func starten() -> void:
	if Spiel.bin_gastgeber() and bild == 0:
		_zeigen.rpc(1)

@rpc("authority", "call_local", "reliable")
func _zeigen(nr: int) -> void:
	if akt:
		akt.enden()
		akt.haltung("")
		akt.queue_free()
	for n: String in ton:
		Klang.schleife(n, 0.0)
	ton.clear()
	bild = nr
	t = 0.0
	vorher = 0.0
	_halten.clear()
	akt = _neues(nr)
	akt.name = "Bild%d" % nr
	akt.f = self
	akt.welt = welt
	add_child(akt)
	if nr >= _oben_ab():
		_nest_schlafen()
	akt.beginnen()

## Nach der Fahrt nach oben rechnet und zeichnet die Schicht nicht mehr mit.
func _nest_schlafen() -> void:
	var sw := welt.schichtwelt
	if sw and sw.process_mode != Node.PROCESS_MODE_DISABLED:
		sw.process_mode = Node.PROCESS_MODE_DISABLED
		for n in sw.get_children(): # nur die Nabelwand bleibt, in die sieht man von oben hinein
			if n != sw.raum and "visible" in n:
				n.visible = false
		sw.raum.process_mode = Node.PROCESS_MODE_ALWAYS
		welt.fusselfeld.leeren()

@rpc("authority", "call_local", "reliable")
func _schluss() -> void:
	var d := FileAccess.open(_gesehen_datei(), FileAccess.WRITE)
	if d:
		d.store_string("ja")
	akt.enden()
	akt.haltung("")
	bild = 0
	set_process(false)
	Nieserblende.holen(get_tree()).halten(true)
	if Spiel.bin_gastgeber():
		_abschluss()

## Was der Gastgeber ganz am Ende bucht
func _abschluss() -> void:
	Spiel.bonus_geben(reisgeld)
	Spiel.umzug_vollenden()

func _process(dt: float) -> void:
	_musik(dt)
	if bild == 0:
		if Spiel.bin_gastgeber() and Spiel.laeuft and welt.schichtwelt and _beginnt():
			starten()
		return
	vorher = t
	t += dt
	akt.schritt(dt)
	for n: String in ton:
		Klang.schleife(n, ton[n][0], ton[n][1])
	if bild > 1:
		_ueberspringen(dt)
	if Netz.verbunden and Spiel.bin_gastgeber():
		_senden += dt
		if _senden > ABGLEICH_S:
			_senden = 0.0
			_uhr.rpc(bild, t)

@rpc("authority", "call_remote", "unreliable_ordered")
func _uhr(nr: int, zeit: float) -> void:
	if nr == bild and absf(zeit - t) > 0.35 and zeit > t: # zurück geht es nie, sonst liefe etwas doppelt
		t = zeit

## Wer erst jetzt dazukommt, steigt im laufenden Bild ein.
func nachholen(wer: int) -> void:
	if bild > 0:
		_einsteigen.rpc_id(wer, bild, akt.packen(), reisgeld)

@rpc("authority", "call_remote", "reliable")
func _einsteigen(nr: int, d: Dictionary, reis: float) -> void:
	reisgeld = reis
	_zeigen(nr)
	akt.auspacken(d)

# ---------- Nachrichten der Bilder ----------

## Alle erfahren es, auch man selbst. Jedes Bild entscheidet in gesagt(), was es bedeutet.
func sagen(was: String, wert: Variant = null) -> void:
	_gesagt.rpc(bild, was, wert)

@rpc("any_peer", "call_local", "reliable")
func _gesagt(nr: int, was: String, wert: Variant) -> void:
	if nr == bild and akt:
		akt.gesagt(welt._absender(), was, wert)

func aufforderung() -> String:
	if bild == 0:
		return ""
	var a := akt.aufforderung()
	return a if a != "" or not _darf_springen() or t < 2.0 or t > 7.0 else "Leertaste halten: Bild überspringen"

func benutzen() -> bool:
	return bild > 0 and akt.benutzen()

# ---------- Überspringen ----------

func _darf_springen() -> bool:
	return _gesehen and bild in _springbar() and not akt.ganz_ansehen()

func _ueberspringen(dt: float) -> void:
	if not _darf_springen():
		return
	var h := welt.ich.steuerung.springen_halten
	if h != _hielt:
		_hielt = h
		_haelt.rpc(h)
	if Spiel.bin_gastgeber():
		var alle := welt.spieler.keys().all(func(id: int) -> bool: return _halten.get(id, false))
		_halte_uhr = _halte_uhr + dt if alle and t > 1.0 else 0.0
		if _halte_uhr > HALTEN_S:
			_halte_uhr = 0.0
			weiter()

@rpc("any_peer", "call_local", "reliable")
func _haelt(an: bool) -> void:
	_halten[welt._absender()] = an

# ---------- Musik ----------

## Dieselbe Melodie in zehn Spuren: Jede Schicht legt ein Instrument dazu.
func _musik(dt: float) -> void:
	for k in 10:
		var soll := 1.0 if k < orchester else 0.0
		if soll == 0.0 and _orchester_ist[k] == 0.0:
			continue
		_orchester_ist[k] = move_toward(_orchester_ist[k], soll, dt / 1.2)
		Klang.schleife("fahrt_%d" % (k + 1), _orchester_ist[k])

func _exit_tree() -> void:
	for k in 10:
		Klang.schleife("fahrt_%d" % (k + 1), 0.0)
	if bild > 0:
		if akt:
			akt.enden()
		Einstellungen.verstummen(0.0)
