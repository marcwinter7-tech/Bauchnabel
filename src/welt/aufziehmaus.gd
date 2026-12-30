class_name Aufziehmaus
extends Node3D
## Das Spielzeug läuft davon: Eine Blechmaus springt aus einem Haufen und flitzt 40 s durch die Dünen.
## Sie trägt den nächsten fälligen Fund. Wer sie fängt, bekommt ihn, sonst steckt er wieder irgendwo. Der Gastgeber lenkt sie.

const TEMPO := 7.6
const FASST := 1.9                    # mit den Händen
const SOG_WEIT := 6.0
const SOG_S := 0.45                   # so lange muss man sie im Sog halten
const GROSS := 1.35

var welt: Welt
var uhr := 110.0
var da := false
var ort := Vector3.ZERO
var _bild: Node3D
var _ap: AnimationPlayer
var _soll := Vector3.ZERO
var _gier := 0.0
var _rest := 0.0
var _kurve := 0.0
var _kurve_uhr := 0.0
var _spur := 0.0
var _abgleich := 0.0
var _im_sog := 0.0
var _gemeldet := false
var _ende := -1.0                     # gefangen oder abgelaufen, das Bild bleibt noch kurz

func _zahlen() -> Dictionary:
	return Fundgrube.zahlen(Spiel.bal)["aufziehmaus"]

func _process(dt: float) -> void:
	if not da:
		if _ende >= 0.0:
			_ausklingen(dt)
		if Spiel.bin_gastgeber() and not Spiel.stand.unten_offen() and Spiel.laeuft:
			uhr -= dt
			if uhr <= 0.0 and welt.schichtwelt.ruhig() and welt.schichtwelt.funde.liegt == "":
				uhr = float(_zahlen()["alle_s"]) * randf_range(0.95, 1.1)
				var o := _haufen()
				_springt.rpc(o.x, o.z, randf() * TAU)
		return
	_rest -= dt
	if Spiel.bin_gastgeber():
		_lenken(dt)
		_abgleich -= dt
		if Netz.verbunden and _abgleich <= 0.0:
			_abgleich = 0.1
			_lage.rpc(ort.x, ort.z, _gier)
		if _rest <= 0.0:
			_weg.rpc()
			return
	else:
		var v := ort.lerp(_soll, 1.0 - exp(-dt * 11.0))
		ort = Vector3(v.x, 0, v.z)
	_zeigen(dt)
	_fangen(dt)

func _haufen() -> Vector3:
	var frei: Array[Vector3] = []
	for k in welt.schichtwelt.brocken.liste.size():
		if welt.schichtwelt.brocken.liste[k].frei:
			frei.append(welt.schichtwelt.brocken.ort(k))
	return frei.pick_random() if not frei.is_empty() else Vector3(0, 0, 6)

@rpc("authority", "call_local", "reliable")
func _springt(x: float, z: float, gier: float) -> void:
	da = true
	_ende = -1.0
	_gemeldet = false
	_im_sog = 0.0
	ort = Vector3(x, 0, z)
	_soll = ort
	_gier = gier
	_rest = float(_zahlen()["laeuft_s"])
	if _bild == null:
		_bild = Modelle.laden("aufziehmaus")
		_bild.scale = Vector3.ONE * GROSS
		_ap = _bild.find_child("AnimationPlayer", true, false)
		_ap.get_animation("laufen").loop_mode = Animation.LOOP_LINEAR
		add_child(_bild)
	_bild.visible = true
	_ap.play("laufen")
	var o := Vector3(x, welt.gelaende.hoehe(x, z) + 1.0, z)
	welt.effekte.zeigen("muenzen", o)
	Klang.spiele("maus_quiekt", o)
	welt.hinweis.emit("Das Spielzeug läuft davon! Fangt die Maus, sie hat einen Fund dabei.")

@rpc("authority", "call_remote", "unreliable_ordered")
func _lage(x: float, z: float, gier: float) -> void:
	_soll = Vector3(x, 0, z)
	_gier = gier

## Sie flieht vor dem Nächsten, schlägt dabei Haken und bleibt zum Ende hin immer öfter stehen: Das Uhrwerk läuft ab.
func _lenken(dt: float) -> void:
	_kurve_uhr -= dt
	if _kurve_uhr <= 0.0:
		_kurve_uhr = randf_range(0.5, 1.3)
		_kurve = randf_range(-1.3, 1.3)
	var weg := Vector3.ZERO
	for s: Spieler in welt.spieler.values():
		var d := (ort - s.ort) * Vector3(1, 0, 1)
		if d.length() < 9.0:
			weg += d.normalized() * (1.0 - d.length() / 9.0)
	var hin := Vector3(sin(_gier), 0, cos(_gier)).rotated(Vector3.UP, _kurve * dt * 2.0) + weg * dt * 5.0
	var aussen := Vector2(ort.x, ort.z).length() - (Masse.rand - 3.5)
	if aussen > 0.0:
		hin -= Vector3(ort.x, 0, ort.z).normalized() * dt * (4.0 + aussen * 6.0)
	hin = (hin * Vector3(1, 0, 1)).normalized()
	_gier = atan2(hin.x, hin.z)
	var muede := clampf(_rest / 12.0, 0.45, 1.0) * (0.55 if _im_sog > 0.0 else 1.0)
	ort += hin * TEMPO * muede * dt
	ort = welt.schichtwelt.hindernis_weg(Vector3(ort.x, welt.gelaende.hoehe(ort.x, ort.z), ort.z), 0.5)

func _zeigen(dt: float) -> void:
	var g := welt.gelaende
	ort.y = g.hoehe(ort.x, ort.z)
	var hin := Vector3(sin(_gier), 0, cos(_gier))
	var auf := (g.hoehe(ort.x + hin.x * 0.7, ort.z + hin.z * 0.7) - g.hoehe(ort.x - hin.x * 0.7, ort.z - hin.z * 0.7)) / 1.4
	_bild.position = _bild.position.lerp(ort + Vector3.UP * (g.versatz(ort.x, ort.z) + 0.05 + absf(sin(_rest * 13.0)) * 0.12), 1.0 - exp(-dt * 22.0))
	_bild.rotation = Vector3(lerp_angle(_bild.rotation.x, -atan(auf), 1.0 - exp(-dt * 9.0)), lerp_angle(_bild.rotation.y, _gier, 1.0 - exp(-dt * 12.0)), sin(_rest * 26.0) * 0.08)
	_ap.speed_scale = clampf(_rest / 12.0, 0.5, 1.3)
	Klang.schleife("maus_schnurrt", clampf(1.0 - ort.distance_to(welt.ich.ort) / 18.0, 0.0, 1.0), clampf(_rest / 14.0, 0.6, 1.15))
	_spur -= dt
	if _spur <= 0.0:
		_spur = 0.28
		welt.effekte.zeigen("muenzen", ort + Vector3.UP * 0.4)

## Jeder prüft nur sich selbst: Hände, Sauger, Magnet oder Haken
func _fangen(dt: float) -> void:
	var s := welt.ich
	if _gemeldet or s.sitzt:
		return
	var d := ort + Vector3.UP * 0.5 - s.auge()
	var gezogen := (s.saugen.an or s.magnet.an) and d.length() < SOG_WEIT and s.blick().dot(d.normalized()) > 0.93
	_im_sog = _im_sog + dt if gezogen else maxf(0.0, _im_sog - dt)
	if Vector2(ort.x - s.ort.x, ort.z - s.ort.z).length() < FASST and absf(ort.y - s.ort.y) < 2.5 or _im_sog > SOG_S or welt.haken.trifft(ort + Vector3.UP * 0.5, 1.3):
		_gemeldet = true
		_gefangen_melden.rpc_id(1)

@rpc("any_peer", "call_local", "reliable")
func _gefangen_melden() -> void:
	if Spiel.bin_gastgeber() and da:
		_gefangen.rpc()

@rpc("authority", "call_local", "reliable")
func _gefangen() -> void:
	da = false
	_ende = 0.0
	_ap.speed_scale = 1.0
	_ap.play("gefangen")
	Klang.schleife("maus_schnurrt", 0.0)
	Klang.spiele("maus_quiekt", ort, 1.25)
	welt.effekte.zeigen("funken", ort + Vector3.UP)
	welt.effekte.zeigen("muenzen", ort + Vector3.UP)
	welt.hinweis.emit("Gefangen!")
	if Spiel.bin_gastgeber():
		welt.schichtwelt.funde.vorziehen(ort.x, ort.z)

@rpc("authority", "call_local", "reliable")
func _weg() -> void:
	da = false
	_ende = 0.0
	_ap.speed_scale = 1.0
	_ap.play("umkippen")
	Klang.schleife("maus_schnurrt", 0.0)
	Klang.spiele("maus_quiekt", ort, 0.7)
	welt.hinweis.emit("Die Maus ist abgelaufen und versinkt. Ihr Fund steckt jetzt wieder in einem Haufen.")

func _ausklingen(dt: float) -> void:
	_ende += dt
	if _ende > 1.4:
		_bild.position.y -= dt * 1.4
	if _ende > 2.6:
		_bild.visible = false
		_ende = -1.0
