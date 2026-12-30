class_name BildFahrt
extends Finalebild
## Bild 3: Durch alles zurück. Der Ring ist ein Aufzug, alle fahren darauf durch jede Schicht, die sie geräumt haben.
## In jeder kommt ein Instrument zur selben Melodie dazu. Auf dem Ring kann man laufen, hüpfen und nach allem greifen.

const START := -139.0
const ANLAUF_S := 6.0                 # vom Nestboden bis zum Loch im Boden von Schicht 9
const OBEN := 3.0
const RING_R := 4.05
const LAUF := 3.4                     # Meter je Sekunde auf dem Ring
const SPRUNG := 5.2
const FALL := 11.0
const GREIF_ALLE := 0.16

## Je Schicht: Klang und Effekt beim Greifen, Stärke des Schubs (1 = gleichmäßig), Schwanken
const SCHICHT := {
	9: ["salz_ton_%d", "eisstaub", 0.35, 0.3],
	8: ["schlot_puff_%d", "gaswoelkchen", 0.95, 1.0],
	7: ["milbe_murmelt", "konfetti", 0.3, 0.35],
	6: ["muenze", "muenzen", 0.35, 0.4],
	5: ["faden_boing", "kaugummi", 1.0, 1.6],
	4: ["schlamm_blase", "seife", 0.4, 0.6],
	3: ["brause_bumm", "funken", 0.5, 0.5],
	2: ["fussel_faellt", "flusen", 0.35, 0.4],
	1: ["haar_knickt", "schnipsel", 0.5, 0.3],
}

var ring: Node3D
var klein := KleinerFussel.new()
var rueck := Rueckblick.new()
var dauer := 100.0
var hoehe := START
var tempo := 0.0
var _winkel := 0.0                    # eigener Platz auf dem Ring
var _hopp := 0.0
var _hopp_v := 0.0
var _schwank := Feder.new(26.0, 3.2)
var _seile: Array[Seil] = []
var _schicht := 10
var _greif := 0.0
var _toene := 0
var _licht := OmniLight3D.new()

func beginnen() -> void:
	dauer = float(Urnest.zahlen(Spiel.bal)["finale"]["fahrt_s"])
	var nest := welt.schichtwelt.nest if welt.schichtwelt else null
	if nest:
		nest.figur.visible = false
		nest.ring.visible = false
		nest.process_mode = Node.PROCESS_MODE_DISABLED
	ring = Modelle.laden("ehering")
	(ring.find_child("Kollision", true, false) as Node3D).visible = false
	add_child(ring)
	ring.add_child(klein)
	klein.position = Vector3(0, 0.6, RING_R)
	klein.rotation.y = PI
	klein.muetze_auf(true)
	klein.ruhe("sitzen", 0.0)
	_licht.light_color = Color("ffc877")
	_licht.light_energy = 2.6
	_licht.omni_range = 13.0
	_licht.position.y = 1.8
	ring.add_child(_licht)
	for k in 4:
		var s := Seil.new()
		s.dicke = 0.06
		add_child(s)
		_seile.append(s)
	rueck.welt = welt
	add_child(rueck)
	_winkel = PI + (mein_platz() - 1) * 0.55
	welt.ich.sitzt = true
	ring.position = Vector3(0, START, 0)
	_spieler_setzen(0.0)
	welt.ich.blicke_zu(ring.position + Vector3(0, 6.0, RING_R))
	Klang.spiele_flach("hauruck")
	Klang.spiele("faden_dehnt", ring.position, 0.7)
	f.orchester = 1

## Wo der Ring zur Zeit t ist. Jede Schicht dauert gleich lang, hat aber ihr eigenes Gefühl.
func hoehe_bei(t: float) -> float:
	if t < ANLAUF_S:
		return lerpf(START, -126.0, pow(t / ANLAUF_S, 2.2))
	var je := (dauer - ANLAUF_S) / 9.0
	var u := (t - ANLAUF_S) / je
	var nr := 9 - int(u)
	if nr < 1:
		return OBEN
	var unten := -14.0 * nr
	var oben := unten + 14.0 if nr > 1 else OBEN
	u -= int(u)
	var schub: float = SCHICHT[nr][2]
	return lerpf(unten, oben, u + schub * 0.145 * sin(u * TAU))

func schicht_bei(t: float) -> int:
	return 10 if t < ANLAUF_S else clampi(9 - int((t - ANLAUF_S) / ((dauer - ANLAUF_S) / 9.0)), 1, 9)

func schritt(dt: float) -> void:
	var h := hoehe_bei(f.t)
	tempo = (h - hoehe) / maxf(dt, 0.001) if hoehe != START else 0.0
	hoehe = h
	var nr := schicht_bei(f.t)
	if nr != _schicht:
		_schicht = nr
		_neue_schicht(nr)
	var w: float = SCHICHT[nr][3] if nr < 10 else 0.2
	_schwank.ziel = Vector3(sin(f.t * 0.9) * 0.05, 0, cos(f.t * 0.7) * 0.05) * w
	var s := _schwank.schritt(dt)
	ring.transform = Transform3D(Basis.from_euler(Vector3(s.x, f.t * 0.05, s.z)), Vector3(sin(f.t * 0.5) * 0.4 * w, h + s.y * 0.4, cos(f.t * 0.37) * 0.4 * w))
	for k in 4:
		var o := (ring.find_child("Seil_%d" % (k + 1), true, false) as Node3D).global_position
		_seile[k].spannen(Vector3(o.x * 0.1, minf(h + 26.0, 24.0), o.z * 0.1), o, 0.9, dt)
	_spieler_setzen(dt)
	_greifen(dt)
	rueck.zeigen(nr, h, f.t)
	Klang.schleife("wind", 0.25 + 0.05 * clampf(tempo, 0.0, 8.0), 0.8 + 0.06 * clampf(tempo, 0.0, 8.0))
	if f.t > dauer - 1.6:
		f.blende.farbe(Color("fff2d8"), 1.0, 1.5) # das Morgenlicht blendet
	if f.t >= dauer and Spiel.bin_gastgeber():
		f.weiter()

func _neue_schicht(nr: int) -> void:
	f.orchester = 11 - nr
	Klang.hall(0.35 if nr > 2 else 0.1)
	var stark: float = SCHICHT[nr][3]
	_schwank.stoss(Vector3(randf_range(-0.2, 0.2), 0.6, randf_range(-0.2, 0.2)) * stark)
	welt.ich.kopfstoss(Vector3(0, -1.2 * stark, 0))
	klein.tut(["winken", "schauen", "winken"][nr % 3])
	klein.quiek(1.1 + 0.03 * (9 - nr), 0.7)
	rueck.gruessen(nr)

## Laufen auf dem Ring: vor und zurück geht im Kreis, der Blick entscheidet, welche Richtung vorn ist.
func _spieler_setzen(dt: float) -> void:
	var s := welt.ich
	var auf := Vector3(sin(_winkel), 0, cos(_winkel))
	var rund := Vector3(cos(_winkel), 0, -sin(_winkel))
	var vorn := Vector3(-sin(s.gier), 0, -cos(s.gier))
	var wunsch := vorn * s.steuerung.laufen.y + Vector3(-vorn.z, 0, vorn.x) * s.steuerung.laufen.x
	_winkel += wunsch.dot(rund) * LAUF * dt / RING_R
	if s.steuerung.springen and _hopp <= 0.0:
		_hopp_v = SPRUNG
		Klang.spiele_flach("springen", 1.0, 0.6)
	_hopp_v -= FALL * dt
	_hopp = maxf(0.0, _hopp + _hopp_v * dt)
	if _hopp == 0.0 and _hopp_v < -2.0:
		_schwank.stoss(Vector3(auf.z, -0.3, -auf.x) * 0.12)
		Klang.spiele("ring_antwort_%d" % (_toene % 8), ring.position, 1.0, 0.5)
		_toene += 1
	_hopp_v = maxf(_hopp_v, 0.0) if _hopp == 0.0 else _hopp_v
	var p := ring.global_transform * (auf * RING_R) + Vector3.UP * (0.6 + _hopp) if ring.is_inside_tree() else Vector3(0, START, 0)
	s.ort = p
	s.sitzt = true

## Linke Maustaste: nach dem greifen, was vorbeizieht. Alles klingt.
func _greifen(dt: float) -> void:
	_greif -= dt
	var s := welt.ich
	if not s.steuerung.saugen or _greif > 0.0 or _schicht > 9:
		return
	_greif = GREIF_ALLE
	f.sagen("greift", [s.auge() + s.blick() * randf_range(3.5, 6.0) + Vector3.UP * tempo * 0.2, randi() % 1000])

func gesagt(_wer: int, was: String, wert: Variant) -> void:
	if was != "greift" or _schicht > 9:
		return
	var o: Vector3 = wert[0]
	var name: String = SCHICHT[_schicht][0]
	if name.contains("%"):
		name = name % (int(wert[1]) % 5)
	Klang.spiele(name, o, 0.9 + 0.05 * (int(wert[1]) % 8), 0.6)
	welt.effekte.zeigen(SCHICHT[_schicht][1], o)

func aufforderung() -> String:
	return "Linke Maustaste: nach allem greifen.  Laufen und Springen geht auch" if f.t > 9.0 and f.t < 15.0 else ""

func enden() -> void:
	welt.ich.sitzt = false
	Klang.schleife("wind", 0.0)
	Klang.hall(0.0)
