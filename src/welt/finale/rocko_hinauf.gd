class_name RockoHinauf
extends Finalebild
## Bild 2: Hinauf. Rocko steht auf, und die Schwerkraft macht den Rest: Der Nabel liegt quer, man läuft, rutscht und purzelt hinaus,
## an allen sechs Schichten vorbei. Jeder Spieler hat seinen eigenen Platz im Gang, zurückbleiben kann niemand.

const WO := Vector3(300.0, -118.0, 90.0)
const DAUER := 50.0
const AN := 1.2
const VOR := 10.0                     # so weit darf man vorauslaufen
const ZURUECK := 7.0
const LAUF := 6.5
const QUER := 1.1                     # Bogenmaß je Sekunde
const PURZELT := [13.0, 25.5, 38.0]
const PURZEL_S := 1.5
const FALL := 16.0

var gang := Nabeltunnel.new()
var x := 0.0                          # Weg im Gang
var _w := 0.0                         # Winkel an der Wand, 0 = unten
var _tempo := 0.0
var _hopp := 0.0
var _hopp_v := 0.0
var _glas_x := 6.0

func beginnen() -> void:
	f.blende.farbe(Color("140a08"), 0.0, 1.2)
	gang.position = WO
	add_child(gang)
	_w = (mein_platz() - 1.5) * 0.22
	x = 3.0
	welt.ich.sitzt = true
	welt.ich.gier = 0.0
	welt.ich.nick = 0.0
	_setzen(0.0)
	welt.einblendung.emit("Er steht auf.", "Raus hier!")
	Klang.spiele_flach("rums", 0.5)
	f.glas_holen().visible = true
	f.glas.wurm.miene = "staunen"

func soll(t: float) -> float:
	return 4.0 + (Nabeltunnel.LANG - 4.0) * smoothstep(0.0, 1.0, clampf((t - AN) / (DAUER - AN - 1.5), 0.0, 1.0)) * 0.55 + (Nabeltunnel.LANG - 4.0) * 0.45 * clampf((t - AN) / (DAUER - AN - 1.5), 0.0, 1.0)

func schritt(dt: float) -> void:
	var t := f.t
	_laufen(dt)
	gang.bewegen(dt, x)
	_purzeln(t)
	_glas_rollt(dt)
	Klang.schleife("wind", 0.2 + 0.05 * _tempo, 0.8 + 0.03 * _tempo)
	if t > DAUER - 1.6:
		f.blende.farbe(Color("0a0d16"), 1.0, 1.5)
	if t >= DAUER and Spiel.bin_gastgeber():
		f.weiter()

func _laufen(dt: float) -> void:
	var st := welt.ich.steuerung
	var wohin := soll(f.t)
	var v := (soll(f.t + 0.1) - wohin) * 10.0 + st.laufen.y * LAUF
	if x > wohin + VOR:
		v = minf(v, (soll(f.t + 0.1) - wohin) * 10.0)
	x = maxf(x + v * dt, wohin - ZURUECK)
	x = minf(x, Nabeltunnel.LANG + 2.0)
	_tempo = lerpf(_tempo, v, 1.0 - exp(-dt * 5.0))
	_w += st.laufen.x * QUER * dt
	_w -= _w * dt * 0.9 # die Rinne zieht einen wieder nach unten
	_w = clampf(_w, -1.2, 1.2)
	if st.springen and _hopp <= 0.0:
		_hopp_v = 6.4
		Klang.spiele_flach("springen", 1.0, 0.6)
	_hopp_v -= FALL * dt
	_hopp = maxf(0.0, _hopp + _hopp_v * dt)
	if _hopp == 0.0:
		_hopp_v = maxf(_hopp_v, 0.0)
	_setzen(dt)

func _setzen(_dt: float) -> void:
	var s := welt.ich
	s.sitzt = true
	var holper := 0.12 * absf(sin(x * 1.3))
	s.ort = WO + Nabeltunnel.ort(x, _w, 0.5 + _hopp + holper)

## Dreimal verliert man den Halt und macht eine Rolle.
func _purzeln(t: float) -> void:
	var dreh := 0.0
	for w: float in PURZELT:
		if jetzt(w):
			Klang.spiele_flach("rutsche_%d" % (int(w) % 2), 1.0, 0.8)
			_hopp_v = 5.0
			welt.ich.kopfstoss(Vector3(0, -1.0, 0))
		if t > w and t < w + PURZEL_S:
			dreh = smoothstep(0.0, 1.0, (t - w) / PURZEL_S)
	var mal := 1.0 if Einstellungen.hole("wackeln") else 0.0
	var schraeg := Vector3(0.04 * sin(t * 1.9), 0, -_w * 0.5 + 0.05 * sin(t * 1.3)) * (1.0 if mal > 0.0 else 0.2)
	welt.ich.schieflage = schraeg + Vector3(0, 0, dreh * TAU * mal)

## Das Einmachglas hüpft voraus, der Wurm winkt mit dem Hinterteil.
func _glas_rollt(dt: float) -> void:
	_glas_x = lerpf(_glas_x, x + 5.0 + 1.2 * sin(f.t * 0.7), 1.0 - exp(-dt * 3.0))
	var h := absf(sin(_glas_x * 0.9))
	f.glas.global_position = WO + Nabeltunnel.ort(_glas_x, 0.18 * sin(f.t * 0.9), 0.15 + 0.7 * h)
	f.glas.rotation = Vector3(0.18 * sin(f.t * 5.0), PI + 0.5 * sin(f.t * 0.8), 0.2 * sin(f.t * 4.1))
	f.glas.winkt = smoothstep(0.2, 0.6, sin(f.t * 0.6))
	if h < 0.12 and absf(sin((_glas_x - _tempo * dt) * 0.9)) >= 0.12:
		Klang.spiele("glas_klappert", f.glas.global_position, 1.1, 0.4)

func aufforderung() -> String:
	return "Laufen, lenken, springen. Rausfallen geht von selbst" if f.t > 3.0 and f.t < 9.0 else ""

func enden() -> void:
	welt.ich.sitzt = false
	welt.ich.schieflage = Vector3.ZERO
	Klang.schleife("wind", 0.0)
