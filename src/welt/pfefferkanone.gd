class_name Pfefferkanone
extends Node3D
## Die Pfefferkanone am Nabelrand: laden, durchs Fernrohr auf Brunos Nase zielen, schießen.
## Einer zielt, geschossen wird erst, wenn alle am Lager stehen (oder nach einer Minute).

signal getroffen                       # der Pfeffer sitzt in der Nase

enum Z { LEER, LAEDT, GELADEN, FLIEGT }

const ORT := Vector2(-9.0, 28.0)
const RADIUS := 1.75
const PLATZ_R := 3.0                   # so weit wächst ringsum kein Fell
const NAH := 3.1
const LADEN_S := 1.8
const KNALL_AB := 0.24                 # so weit in der Animation geht der Schuss los
const FLUG_S := 2.2
const FLUG_WEIT := 330.0
const TREFFER := deg_to_rad(2.3)       # so genau muss man die Nase treffen
const SICHT := 26.0                    # Blickwinkel im Fernrohr
const WARTEN_S := 60.0                 # so lange wird auf Mitspieler gewartet
const VERSAMMELT := 14.0

var welt: Welt
var zustand := Z.LEER
var schuetze := 0                      # wer am Fernrohr steht, 0 = niemand
var gier := 0.0
var nick := 0.12

var _modell: Node3D
var _rohr: Node3D
var _lafette: Node3D
var _auge: Node3D
var _tubus: Node3D
var _mund: Node3D
var _spieler: AnimationPlayer
var _koerner: Array[Node3D] = []
var _uhr := 0.0
var _geladen_seit := 0.0
var _flug := -1.0
var _flug_von := Vector3.ZERO
var _flug_hin := Vector3.ZERO
var _trifft := false
var _kugel: Node3D
var _spur: GPUParticles3D
var _wolke: GPUParticles3D
var _rueck := Feder.new(120.0, 9.0)
var _wuchs := Feder.new(210.0, 11.0)
var _da := false
var _sende_uhr := 0.0
var _drin := 0.0                       # Überblendung ins Fernrohr

func aufbauen() -> void:
	name = "Pfefferkanone"
	_modell = Modelle.laden("pfefferkanone")
	add_child(_modell)
	_rohr = _modell.find_child("Rohr", true, false)
	_lafette = _modell.find_child("Lafette", true, false)
	_auge = _modell.find_child("Auge", true, false)
	_tubus = _modell.find_child("Fernrohr", true, false)
	_mund = _modell.find_child("Muendung", true, false)
	_spieler = _modell.find_child("AnimationPlayer", true, false)
	for k in 3:
		_koerner.append(_modell.find_child("Korn_%d" % (k + 1), true, false))
		_koerner[k].visible = false
	_kugel = Node3D.new()
	for k in 3:
		var m := (_koerner[k] as MeshInstance3D).duplicate() as MeshInstance3D
		m.visible = true
		m.transform = Transform3D(Basis().scaled(Vector3.ONE * 2.6), Vector3(cos(k * TAU / 3.0), sin(k * TAU / 3.0), 0.0) * 0.22)
		_kugel.add_child(m)
	_kugel.visible = false
	welt.add_child(_kugel)
	_spur = Nieserwetter.wolke(70, 1.6, 0.9, Color(0.32, 0.24, 0.19, 0.75), 1.4, false)
	_kugel.add_child(_spur)
	_wolke = Nieserwetter.wolke(60, 2.6, 16.0, Color(0.36, 0.26, 0.20, 0.7), 15.0, true)
	welt.add_child(_wolke)
	Spiel.werte_geaendert.connect(_erscheinen)
	_da = Spiel.frei("nieser")
	visible = _da
	_modell.rotation.y = 0.0

func hindernis() -> Vector3:
	return Vector3(ORT.x, RADIUS, ORT.y)

func _erscheinen() -> void:
	if Spiel.frei("nieser") and not _da:
		_da = true
		visible = true
		welt.flaum.maehen(_boden(), PLATZ_R)
		welt.hindernis_dazu(hindernis())
		_wuchs.x = Vector3.ONE * -1.0
		Klang.spiele("kanone_laden", global_position, 0.8)
		welt.effekte.zeigen("staub", _boden())
		welt.hinweis.emit("Die Pfefferkanone steht am Nabelrand und schaut auf Brunos Nase.")

func _boden() -> Vector3:
	return Vector3(ORT.x, welt.gelaende.hoehe(ORT.x, ORT.y), ORT.y)

func nah(ort: Vector3) -> bool:
	return _da and zustand != Z.FLIEGT and Vector2(ort.x, ort.z).distance_to(ORT) < NAH and ort.y > -4.0

func zielt() -> bool:
	return schuetze == welt.ich.id and schuetze != 0

## Text am Bildschirm, wenn man davor steht
func aufforderung() -> String:
	if zielt():
		if zustand == Z.LEER:
			return "Daneben! E: Absteigen und neu laden"
		if not auf_nase():
			return "Mit der Maus auf Brunos Nase zielen"
		var fehlen := fehlende()
		return "Linke Maustaste: FEUER!" if fehlen == 0 else "Noch %d am Weg zum Lager …" % fehlen
	if not Spiel.kann_niesen():
		return "Brunos Nase kitzelt erst zu %d %%" % int(Nieser.reiz(Spiel.bal, Spiel.stand) * 100.0)
	if zustand == Z.LEER:
		return "E: Pfeffer laden"
	if zustand == Z.LAEDT:
		return ""
	return "E: Durchs Fernrohr zielen" if schuetze == 0 else "Hier zielt schon jemand"

## E gedrückt
func benutzen() -> void:
	if zielt():
		_zielen_bitte(false)
	elif not Spiel.kann_niesen():
		Klang.spiele_flach("ui_nein")
		welt.hinweis.emit("Räumt erst die Schicht, dann kitzelt es richtig.")
	elif zustand == Z.LEER:
		_laden_bitte()
	elif zustand == Z.GELADEN and schuetze == 0:
		_zielen_bitte(true)

func auf_nase() -> bool:
	return _richtung().angle_to(BrunosGesicht.richtung()) < TREFFER

func _richtung() -> Vector3:
	return Vector3(-sin(gier) * cos(nick), sin(nick), -cos(gier) * cos(nick))

## Wie viele Mitspieler noch nicht am Lager sind. Nach einer Minute wartet niemand mehr.
func fehlende() -> int:
	if _geladen_seit > WARTEN_S:
		return 0
	var n := 0
	for id: int in welt.spieler:
		var s: Spieler = welt.spieler[id]
		if Vector2(s.ort.x, s.ort.z).distance_to(Gelaende.LAGER) > VERSAMMELT or s.ort.y < -4.0:
			n += 1
	return n

# ---------- Netz: der Gastgeber entscheidet ----------

func _laden_bitte() -> void:
	if Spiel.bin_gastgeber(): _laden_anfrage()
	else: _laden_anfrage.rpc_id(1)

@rpc("any_peer", "call_remote", "reliable")
func _laden_anfrage() -> void:
	if Spiel.bin_gastgeber() and zustand == Z.LEER and Spiel.kann_niesen():
		_laden.rpc()

@rpc("authority", "call_local", "reliable")
func _laden() -> void:
	zustand = Z.LAEDT
	_uhr = 0.0
	_geladen_seit = 0.0
	for k in _koerner: k.visible = true
	_spieler.play("laden")
	Klang.spiele("kanone_laden", global_position)
	welt.hinweis.emit("Alle zum Lager! Gleich niest Bruno.")

func _zielen_bitte(an: bool) -> void:
	if Spiel.bin_gastgeber(): _zielen_anfrage(an)
	else: _zielen_anfrage.rpc_id(1, an)

@rpc("any_peer", "call_remote", "reliable")
func _zielen_anfrage(an: bool) -> void:
	var wer := welt._absender()
	if Spiel.bin_gastgeber() and ((an and schuetze == 0 and zustand == Z.GELADEN) or (not an and schuetze == wer)):
		_schuetze_setzen.rpc(wer if an else 0)

@rpc("authority", "call_local", "reliable")
func _schuetze_setzen(wer: int) -> void:
	schuetze = wer
	if zielt():
		# zeigt am Anfang neben die Nase, damit man wirklich zielen muss
		gier = (0.13 if randf() < 0.5 else -0.13) + randf_range(-0.03, 0.03)
		nick = 0.13
		welt.ich.fuehren(_fernrohr)
		Klang.spiele_flach("werkzeug_ziehen")
	elif welt.ich.gefuehrt == _fernrohr:
		welt.ich.loslassen()

@rpc("any_peer", "call_remote", "unreliable_ordered")
func _richten(g: float, n: float) -> void:
	gier = g
	nick = n

func _feuer_bitte() -> void:
	if Spiel.bin_gastgeber(): _feuer_anfrage(gier, nick)
	else: _feuer_anfrage.rpc_id(1, gier, nick)

@rpc("any_peer", "call_remote", "reliable")
func _feuer_anfrage(g: float, n: float) -> void:
	if not Spiel.bin_gastgeber() or zustand != Z.GELADEN or welt._absender() != schuetze or fehlende() > 0:
		return
	gier = g
	nick = n
	_feuer.rpc(g, n, auf_nase())

@rpc("authority", "call_local", "reliable")
func _feuer(g: float, n: float, trifft: bool) -> void:
	gier = g
	nick = n
	_trifft = trifft
	zustand = Z.FLIEGT
	_uhr = 0.0
	_flug = -KNALL_AB
	for k in _koerner: k.visible = false
	_spieler.play("schuss")

# ---------- Jeder Frame ----------

func _process(dt: float) -> void:
	if not _da:
		return
	var b := _boden()
	position = b + Vector3.UP * (welt.gelaende.versatz(ORT.x, ORT.y) - 0.14)
	_modell.scale = Vector3.ONE * maxf(0.02, 1.0 + _wuchs.schritt(dt).x)
	_uhr += dt
	if zustand == Z.LAEDT and _uhr >= LADEN_S:
		zustand = Z.GELADEN
	elif zustand == Z.GELADEN:
		_geladen_seit += dt
	if zustand == Z.GELADEN and schuetze != 0 and not welt.spieler.has(schuetze): # Schütze hat das Spiel verlassen
		schuetze = 0
	if zielt():
		var st := welt.ich.steuerung
		gier = clampf(gier + st.dreh.x * 0.42, -0.5, 0.5)
		nick = clampf(nick + st.dreh.y * 0.42, 0.0, 0.62)
		if st.saugen and zustand == Z.GELADEN and auf_nase() and fehlende() == 0:
			_feuer_bitte()
		_sende_uhr += dt
		if Netz.verbunden and _sende_uhr > 0.06:
			_sende_uhr = 0.0
			_richten.rpc(gier, nick)
	var zurueck := _rueck.schritt(dt).z
	# Zielen und Rückstoß liegen über der Animation des Rohrs
	_lafette.rotation.y = lerp_angle(_lafette.rotation.y, gier, 1.0 - exp(-dt * 18.0))
	_rohr.rotation.x = lerp_angle(_rohr.rotation.x, nick, 1.0 - exp(-dt * 18.0)) + zurueck * 0.06
	_tubus.visible = not (zielt() and _drin > 0.7) # sonst schaut man von innen gegen die Linse
	_fliegen(dt)

## Die Kamera sitzt am Fernrohr. Es wiegt sich mit Brunos Atem, deshalb muss man ruhig nachführen.
func _fernrohr(dt: float, k: Camera3D) -> void:
	_drin = minf(1.0, _drin + dt / 0.45)
	var auf := 1.0 - pow(1.0 - _drin, 3.0)
	var ms := Time.get_ticks_msec() * 0.001
	var wiegen := Vector2(sin(ms * 0.9), sin(ms * 1.37 + 1.0)) * 0.006
	var ziel := Transform3D(Basis.from_euler(Vector3(nick + wiegen.y + _rueck.x.z * 0.02, gier + wiegen.x, 0.0)), _auge.global_position)
	k.global_transform = k.global_transform.interpolate_with(ziel, auf) if _drin < 1.0 else ziel
	k.fov = lerpf(k.fov, SICHT, auf)
	k.near = 30.0 if _drin >= 0.9 else 0.04 # Haare kurz vor der Linse wären nur im Weg

## 0 = frei, 1 = ganz im Fernrohr. Daraus macht die Anzeige den runden Ausschnitt.
func fernrohr_anteil() -> float:
	return smoothstep(0.4, 1.0, _drin) if zielt() else 0.0

func _fliegen(dt: float) -> void:
	if not zielt():
		_drin = 0.0
	if zustand != Z.FLIEGT:
		return
	var vorher := _flug
	_flug += dt
	if vorher < 0.0 and _flug >= 0.0:
		_flug_von = _mund.global_position
		_flug_hin = _flug_von + _richtung() * FLUG_WEIT
		if _trifft:
			_flug_hin = _flug_von + (BrunosGesicht.richtung() + Vector3(0, -0.012, 0)).normalized() * FLUG_WEIT
		_kugel.visible = true
		_spur.emitting = true
		_rueck.stoss(Vector3(0, 0, 26.0))
		Klang.spiele_flach("kanone_schuss")
		Klang.spiele_flach("pfeffer_flug")
		welt.effekte.zeigen("staub", _boden() + Vector3(0, 2, -2))
		welt.effekte.zeigen("staub", _boden() + Vector3(0, 1.5, -3))
		welt.ich.wackeln(1.2)
	if _flug < 0.0:
		return
	var t := minf(_flug / FLUG_S, 1.0)
	var weg := 1.0 - pow(1.0 - t, 2.2) # schnell los, in der Ferne scheinbar langsamer
	_kugel.global_position = _flug_von.lerp(_flug_hin, weg) + Vector3.UP * sin(t * PI) * 9.0
	_kugel.scale = Vector3.ONE * (1.0 + weg * 5.0) # sonst verschwindet er auf halbem Weg im Dunst
	_kugel.rotation = Vector3(_flug * 9.0, _flug * 5.0, 0)
	if t >= 1.0 and _kugel.visible:
		_kugel.visible = false
		_spur.emitting = false
		_wolke.global_position = _flug_hin
		_wolke.restart()
		Klang.spiele_flach("pfeffer_pff")
		if _trifft:
			getroffen.emit()
		else:
			_danebengegangen()

func _danebengegangen() -> void:
	zustand = Z.LEER
	welt.hinweis.emit("Knapp daneben! Bruno brummt nur. Neu laden.")
	Klang.spiele_flach("nase_schnieft", 0.8)
	if Spiel.bin_gastgeber():
		_schuetze_setzen.rpc(0)

## Der Anfall übernimmt, das Fernrohr wird frei.
func fertig() -> void:
	schuetze = 0
	if welt.ich.gefuehrt == _fernrohr:
		welt.ich.loslassen()
