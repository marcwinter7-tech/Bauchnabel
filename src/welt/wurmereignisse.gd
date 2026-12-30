class_name Wurmereignisse
extends Node3D
## Was in der Höhle des Ohrwurms von selbst passiert: Refrain, Schluckauf, die taktlosen Milben, Rockos Finger im Ohr
## und die alte Kassette. Nie zwei zugleich, der Gastgeber entscheidet.

enum E {NICHTS, REFRAIN, SCHLUCKAUF, TAKTLOS, FINGER}
enum K {NEIN, LIEGT, GENOMMEN}

const ANFANG_S := [150.0, 300.0]      # erster Refrain, erster Schluckauf
const HICK_S := 1.7
const RUETTELT_S := [2.5, 5.5, 8.5, 11.5]
const JE_RUCK := 3                    # Waben, die bei jedem Ruck einen Schub verlieren, zusammen zwölf

var welt: Welt
var hoehle: Wurmhoehle
var art := E.NICHTS
var uhr := 0.0
var refrain_in: float = ANFANG_S[0]
var schluckauf_in: float = ANFANG_S[1]
var taktlos_in := 45.0
var finger_vorbei := false
var kassette := K.NEIN
var _kassette_ort := Vector3.ZERO
var _kassette_bild: Node3D
var _hicks := 0
var _zuckt := 0.0
var _dumpf: AudioEffectLowPassFilter
var _dumpf_bus := -1
var _wippt := 0.0

func aufbauen(w: Welt, h: Wurmhoehle, d: Dictionary) -> void:
	welt = w
	hoehle = h
	name = "Wurmereignisse"
	auspacken(d)

func packen() -> Dictionary:
	return {"refrain": snappedf(refrain_in, 1.0), "schluckauf": snappedf(schluckauf_in, 1.0), "finger": finger_vorbei, "kassette": kassette, "kassette_ort": [snappedf(_kassette_ort.x, 0.01), snappedf(_kassette_ort.z, 0.01)]}

func auspacken(d: Dictionary) -> void:
	refrain_in = float(d.get("refrain", refrain_in))
	schluckauf_in = float(d.get("schluckauf", schluckauf_in))
	finger_vorbei = d.get("finger", false)
	kassette = int(d.get("kassette", K.NEIN))
	var o: Array = d.get("kassette_ort", [0.0, 0.0])
	_kassette_ort = Vector3(o[0], 0, o[1])
	_kassette_zeigen()

func laeuft() -> bool:
	return art != E.NICHTS

## Er denkt nach und kriecht nicht. Lenken lässt er sich trotzdem.
func liegt_still() -> bool:
	return art == E.TAKTLOS

func miene() -> String:
	match art:
		E.REFRAIN: return "staunen" if uhr < 1.6 else "stolz"
		E.SCHLUCKAUF: return "peinlich"
		E.TAKTLOS: return "beleidigt" if uhr < 3.0 else "lauschen"
		E.FINGER: return "staunen"
	return ""

## So hell leuchten alle Waben bei jedem Ton mit
func glanz() -> float:
	return 1.0 if art == E.REFRAIN else 0.22

func zucken() -> float:
	return _zuckt

func _zahlen() -> Dictionary:
	return Ohrwurm.zahlen(Spiel.bal)

func _process(dt: float) -> void:
	_zuckt = maxf(0.0, _zuckt - dt * 3.0)
	_kassette_drehen(dt)
	if Spiel.bin_gastgeber() and Spiel.laeuft and not Spiel.stand.unten_offen():
		refrain_in -= dt
		schluckauf_in -= dt
		taktlos_in -= dt
		if welt.schichtwelt.ruhig() and not welt.kitzel.lacht() and not welt.anfall.laeuft and not Spiel.ist_bereit():
			_auswaehlen()
	if art == E.NICHTS:
		return
	var vorher := uhr
	uhr += dt
	match art:
		E.REFRAIN: _refrain(vorher)
		E.SCHLUCKAUF: _schluckauf()
		E.TAKTLOS: _taktlos(vorher)
		E.FINGER: _finger(vorher)

func _auswaehlen() -> void:
	var da := Spiel.stand.anteil(Spiel.bal)
	if kassette == K.NEIN and da >= float(_zahlen()["kassette_ab"]):
		_kassette_suchen()
	elif not finger_vorbei and da >= float(_zahlen()["finger_ab"]):
		_starten.rpc(E.FINGER)
	elif refrain_in <= 0.0:
		refrain_in = float(_zahlen()["refrain"]["alle_s"])
		_starten.rpc(E.REFRAIN)
	elif schluckauf_in <= 0.0:
		schluckauf_in = float(_zahlen()["schluckauf"]["alle_s"])
		_starten.rpc(E.SCHLUCKAUF)
	elif taktlos_in <= 0.0 and Spiel.frei("taktlos"):
		taktlos_in = float(_zahlen()["taktlos"]["alle_s"])
		_starten.rpc(E.TAKTLOS)

@rpc("authority", "call_local", "reliable")
func _starten(was: E) -> void:
	art = was
	uhr = 0.0
	_hicks = 0
	match was:
		E.REFRAIN:
			welt.hinweis.emit("Er holt tief Luft. Alle singen mit!")
			Klang.wurm.neues()
		E.TAKTLOS:
			Klang.spiele_flach("milben_falsch", 1.0, 0.8)
			hoehle.gang.leicht = 2.2
		E.FINGER:
			finger_vorbei = true
			Klang.spiele_flach("finger_ohr")
			welt.hinweis.emit("Rocko hört ihn auch. Er steckt sich den Finger ins Ohr und rüttelt!")
			_dumpf_an()

func _enden() -> void:
	art = E.NICHTS
	hoehle.gang.leicht = 1.0
	_dumpf_aus()

## Alles singt mit: Die Waben leuchten hell, überall fliegt Glitzer.
func _refrain(vorher: float) -> void:
	hoehle.figur.prall = 1.0 + 0.16 * sin(clampf(uhr / 1.8, 0.0, 1.0) * PI)
	if vorher < 1.8 and uhr >= 1.8:
		Klang.spiele_flach("jubel_40", 1.0, 0.5)
	if int(uhr / 1.5) != int(vorher / 1.5):
		var a := randf() * TAU
		welt.effekte.zeigen("konfetti" if randf() < 0.4 else "glitzer", Vector3(sin(a) * 8.0, hoehle.kopf().y + 3.0, cos(a) * 8.0))
		Klang.spiele("chor_antwort", hoehle.kopf(), 1.0, 0.35)
	if uhr >= float(_zahlen()["refrain"]["dauer_s"]):
		_enden()

## Hick! Er zuckt, und was auf und neben ihm liegt, fliegt Richtung Trichter.
func _schluckauf() -> void:
	var nr := int(uhr / HICK_S)
	if nr > _hicks:
		_hicks = nr
		_zuckt = 0.9
		hoehle.figur.hickst()
		Klang.spiele("wurm_hick", hoehle.kopf())
		var liste := welt.schichtwelt.trichter.liste
		for k in range(0, 16, 3):
			var o := hoehle.orte[k]
			var zu := Vector3(liste[0].x, 0, liste[0].z) - o * Vector3(1, 0, 1)
			for i in welt.fusselfeld.im_kegel(o, Vector3.UP, 3.4, -1.0):
				welt.fusselfeld.zupfen(i, zu.normalized() * randf_range(3.0, 6.5) + Vector3.UP * randf_range(2.5, 4.5))
	if uhr >= float(_zahlen()["schluckauf"]["dauer_s"]):
		Klang.spiele("wurm_seufzt", hoehle.kopf(), 1.1, 0.7)
		_enden()

func _taktlos(vorher: float) -> void:
	for s: float in [1.6, 3.1]:
		if vorher < s and uhr >= s:
			Klang.spiele_flach("milben_falsch", 1.0, 0.7)
	if vorher < 4.2 and uhr >= 4.2:
		Klang.spiele("wurm_seufzt", hoehle.kopf())
	if uhr >= float(_zahlen()["taktlos"]["liegt_s"]):
		_enden()

func _finger(vorher: float) -> void:
	var stark := sin(clampf(uhr / float(_zahlen()["finger_s"]), 0.0, 1.0) * PI)
	welt.ich.wackeln(0.12 * stark * float(welt.ich.im_nabel()))
	if _dumpf:
		_dumpf.cutoff_hz = lerpf(9000.0, 420.0, smoothstep(0.0, 0.35, stark))
	for s: float in RUETTELT_S:
		if vorher < s and uhr >= s:
			welt.ich.wackeln(0.9)
			for k in 5:
				var a := randf() * TAU
				welt.effekte.zeigen("staub", Vector3(sin(a) * 13.0, hoehle.kopf().y + randf() * 5.0, cos(a) * 13.0))
			if Spiel.bin_gastgeber():
				hoehle.waben.ruetteln(JE_RUCK, hoehle.kopf())
	if uhr >= float(_zahlen()["finger_s"]):
		_enden()

## Wie unter Wasser: ein Filter auf allem, nur solange der Finger im Ohr steckt
func _dumpf_an() -> void:
	if _dumpf:
		return
	_dumpf = AudioEffectLowPassFilter.new()
	_dumpf.cutoff_hz = 9000.0
	_dumpf_bus = AudioServer.get_bus_index("Master")
	AudioServer.add_bus_effect(_dumpf_bus, _dumpf)

func _dumpf_aus() -> void:
	if _dumpf == null:
		return
	for k in range(AudioServer.get_bus_effect_count(_dumpf_bus) - 1, -1, -1):
		if AudioServer.get_bus_effect(_dumpf_bus, k) == _dumpf:
			AudioServer.remove_bus_effect(_dumpf_bus, k)
	_dumpf = null

func _exit_tree() -> void:
	_dumpf_aus()

# ---------- Die alte Kassette ----------

## Sie fällt aus der Wabe, an der gerade gearbeitet wurde.
func _kassette_suchen() -> void:
	var o := hoehle.hinterteil() * Vector3(1, 0, 1)
	var weit := clampf(o.length(), 6.0, 13.0)
	_kassette_faellt.rpc(o.normalized().rotated(Vector3.UP, 0.35) * weit)

@rpc("authority", "call_local", "reliable")
func _kassette_faellt(o: Vector3) -> void:
	kassette = K.LIEGT
	_kassette_ort = o
	_kassette_zeigen()
	Klang.spiele("fund", _kassette_mitte())
	welt.hinweis.emit("Aus einer Wabe ist etwas herausgefallen.")

func _kassette_zeigen() -> void:
	if kassette == K.LIEGT and _kassette_bild == null:
		_kassette_bild = WurmPlatzhalter.holen("kassette_mutti")
		add_child(_kassette_bild)
	elif kassette != K.LIEGT and _kassette_bild:
		_kassette_bild.queue_free()
		_kassette_bild = null

func _kassette_mitte() -> Vector3:
	return Vector3(_kassette_ort.x, welt.gelaende.hoehe(_kassette_ort.x, _kassette_ort.z) + 0.8, _kassette_ort.z)

func _kassette_drehen(dt: float) -> void:
	if _kassette_bild:
		_wippt += dt
		_kassette_bild.position = _kassette_mitte() + Vector3.UP * (0.08 * sin(_wippt * 2.0) + welt.gelaende.versatz(_kassette_ort.x, _kassette_ort.z))
		_kassette_bild.rotation.y = 0.6 * sin(_wippt * 0.7) + atan2(welt.ich.ort.x - _kassette_ort.x, welt.ich.ort.z - _kassette_ort.z)

func _nah() -> bool:
	return kassette == K.LIEGT and _kassette_mitte().distance_to(welt.ich.auge()) < 3.0

func aufforderung() -> String:
	return "E: Kassette mitnehmen" if _nah() else ""

func benutzen() -> bool:
	if _nah():
		_nehmen.rpc()
		return true
	return false

@rpc("any_peer", "call_local", "reliable")
func _nehmen() -> void:
	if kassette != K.LIEGT:
		return
	kassette = K.GENOMMEN
	_kassette_zeigen()
	Klang.spiele("fund_nehmen", _kassette_mitte())
	Spiel.stand.rocko["kassette"] = 1 # 1 im Lager, 2 schon gehört
	if welt._absender() == welt.ich.id:
		welt.hinweis.emit("Eine alte Kassette. Auf der Umbaubank kann man sie abspielen." if Spiel.frei("umbaubank") else "Eine alte Kassette, beschriftet in Kinderschrift.")
