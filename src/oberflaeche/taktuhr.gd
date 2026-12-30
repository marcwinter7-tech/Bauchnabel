class_name Taktuhr
extends Node
## Rockos Herzschlag: eine Musik aus mehreren Spuren und dazu die Uhr, an der Boden, Licht, Milben und Werkzeuge hängen.
## Gelesen wird die Abspielposition des Tons, nicht die Bildzeit. Ohne Musik (Regler auf null) läuft sie still weiter.
## Zugriff über Klang.takt. Zahlen im Block "takt" der balancing.json.

signal geschlagen(nr: int)      # kommt, wenn man den Schlag hört, für alles Sichtbare. nr % 4 == 3 ist die Vier
signal gleich(nr: int)          # kommt so viel früher, dass ein jetzt gestarteter Klang genau auf dem Schlag sitzt

const SPUREN := {
	11: ["musik_11_bass", "musik_11_schlagzeug", "musik_11_gitarre", "musik_11_klatschen"],
	12: ["musik_12_bass", "musik_12_schlagzeug", "musik_12_streicher", "musik_12_gitarre"],
	13: ["ring_brummt_0", "ring_brummt_1", "ring_brummt_2", "ring_brummt_3", "ring_brummt_4"],
	14: ["musik_14_1", "musik_14_2", "musik_14_3", "musik_14_4", "musik_14_5", "musik_14_6", "musik_14_7", "musik_14_8", "musik_14_9", "musik_14_10"],
	15: ["musik_15_bass", "musik_15_trommel", "musik_15_gitarre", "musik_15_chor"],
	16: ["musik_16_bass", "musik_16_tamburin", "musik_16_blech", "musik_16_band", "musik_16_nacht"],
	17: ["musik_17_kern", "musik_17_melodie", "musik_17_bass", "musik_17_wiegt"],
	18: ["musik_18_melodie", "musik_18_bass", "musik_18_pah", "musik_18_zweite", "musik_18_triller", "musik_18_trommel", "musik_18_suedhang"],
	19: ["musik_19_streicher", "musik_19_floete", "musik_19_hoch", "musik_19_glanz"],
	20: ["musik_20_teppich", "musik_20_haar", "musik_20_keks", "musik_20_schlamm", "musik_20_gummi", "musik_20_muenzen", "musik_20_laternen", "musik_20_glut", "musik_20_salz", "musik_20_watte", "musik_20_spray", "musik_20_glitzer", "musik_20_tapete"],
	21: ["musik_21_0_muehle", "musik_21_1_haar", "musik_21_2_filz", "musik_21_3_kruemel", "musik_21_4_schlamm", "musik_21_5_gummi", "musik_21_6_muenzen", "musik_21_7_milben", "musik_21_8_schlote", "musik_21_9_salz", "musik_21_10_glocken", "musik_21_11_gitarre", "musik_21_12_glitzer", "musik_21_13_ring", "musik_21_14_boxen", "musik_21_15_wiese", "musik_21_16_wurm", "musik_21_17_klavier", "musik_21_18_drehorgel", "musik_21_19_wolken", "musik_21_20_sterne"],
}
## Der Refrain aus Schicht 11, auf dem Ring in Buchstaben: auf welchem Schlag von 16 jeder seinen Ton hat
const REFRAIN := [0.0, 1.0, 2.0, 3.5, 4.0, 5.0, 8.0, 9.0, 10.0, 11.5, 12.0, 13.0]
const SPRUNG_S := 0.08          # weiter daneben wird gesprungen, darunter sanft nachgezogen
const DUMPF_HZ := 260.0

const GEWERTET_BIS := 16        # danach ist die Musik nur Musik: kein Takt-Bonus mehr

var gewertet := true            # zählen Treffer? Wer den Takt mitnehmen darf, setzt es nach starte() wieder auf wahr
var buchstaben := 0             # so viele Töne des Refrains sind auf dem Ring schon frei
var _bpm := 0.0                 # 0 = es schlägt nichts
var _lang := 0.0                # Länge der Schleife in s
var _zeit := 0.0                # gehörte Zeit seit dem ersten Schlag
var _nr := -1
var _nr_gleich := -1
var _halb := -1
var _spieler := AudioStreamPlayer.new()
var _strom: AudioStreamSynchronized
var _soll: Array[float] = []
var _ist: Array[float] = []
var _klar := 1.0
var _klar_soll := 1.0

func _ready() -> void:
	_spieler.bus = &"Rocko"
	add_child(_spieler)

## Beginnt die Musik einer Schicht. seit_s: so lange läuft sie beim Gastgeber schon.
func starte(schicht: int, seit_s := 0.0) -> void:
	stopp()
	var t: Dictionary = Spiel.bal.roh["takt"]
	if not SPUREN.has(schicht):
		return
	_strom = AudioStreamSynchronized.new()
	_strom.stream_count = SPUREN[schicht].size()
	for k in _strom.stream_count:
		var s := load("res://assets/klaenge/%s.ogg" % SPUREN[schicht][k]) as AudioStreamOggVorbis
		s.loop = true
		_strom.set_sync_stream(k, s)
		_strom.set_sync_stream_volume(k, -60.0)
		_lang = s.get_length()
		_soll.append(1.0 if k == 0 else 0.0) # die erste Spur ist immer da
		_ist.append(0.0)
	_bpm = float(t["bpm"][str(schicht)])
	gewertet = schicht <= GEWERTET_BIS
	_zeit = seit_s
	_nr = floori(schlag()) - 1 if seit_s <= 0.0 else floori(schlag())
	_nr_gleich = _nr
	_halb = _nr * 2 + 1
	_spieler.stream = _strom
	_spieler.play(fposmod(seit_s, _lang))

func stopp() -> void:
	_spieler.stop()
	_bpm = 0.0
	_soll.clear()
	_ist.clear()
	_klar = 1.0
	_klar_soll = 1.0

## So lange schlägt sie schon. Der Gastgeber schickt es mit, damit alle dieselbe Vier haben.
func seit_s() -> float:
	return _zeit

var folgt_ton := true                 # aus nur im Zeitraffer der Prüfläufe, dort läuft der Ton viel langsamer als das Spiel

func laeuft() -> bool:
	return _bpm > 0.0

## Wie laut jede Spur sein soll, 0 bis 1, Reihenfolge wie in SPUREN. Gleitet von selbst.
func spuren(staerken: Array) -> void:
	for k in mini(staerken.size(), _soll.size()):
		_soll[k] = clampf(staerken[k], 0.0, 1.0)

## Schicht 13: blendet zwischen den fünf Reinheiten des Rings über, 0 rostig bis 1 blank.
func ring(sauber: float) -> void:
	var x := clampf(sauber, 0.0, 1.0) * 4.0
	for k in _soll.size():
		_soll[k] = sqrt(maxf(0.0, 1.0 - absf(x - k)))

## Schicht 12: 0 klingt wie durch Schlamm, 1 offen.
func klar(wie: float) -> void:
	_klar_soll = clampf(wie, 0.0, 1.0)

# ---------- Fragen an die Uhr ----------
## Zeit seit dem ersten Schlag in Schlägen, so wie man sie hört. 6,5 = genau zwischen dem siebten und achten.
func schlag() -> float:
	return _zeit * _bpm / 60.0

func schlag_s() -> float:
	return 60.0 / _bpm if _bpm > 0.0 else 1.0

## Bei welchem Schlag ein Klang zu hören wäre, der jetzt losgeht.
func klingt() -> float:
	return (_zeit + vorlauf_s()) * _bpm / 60.0

## 0 auf dem Schlag, wächst bis 1 kurz vor dem nächsten. Für Bodenring, Fadenkreuz, Licht.
func phase() -> float:
	return fposmod(schlag(), 1.0)

## 0 bis 3, die Vier ist 3.
func zaehlzeit() -> int:
	return posmod(floori(schlag()), 4)

## Sekunden bis zum nächsten Schlag, der auf zeit fällt (0 bis 3), oder bis zum nächsten überhaupt (-1).
func bis(zeit := -1) -> float:
	var s := schlag()
	return ((ceilf(s) if zeit < 0 else ceilf((s - zeit) / 4.0) * 4.0 + zeit) - s) * schlag_s()

## Wie lange warten, damit ein Klang genau auf dem nächsten Rasterpunkt sitzt? teile je Schlag: 1 Viertel, 2 Achtel, 4 Sechzehntel.
func raster(teile := 1) -> float:
	var s := klingt() * teile
	return (floorf(s + 0.02) + 1.0 - s) / teile * schlag_s()

## Wie gut sitzt ein Treffer genau jetzt? 0 daneben, 1 im Takt, 2 genau.
func treffer() -> int:
	return bewerten(_zeit, _bpm, float(Spiel.bal.roh["takt"]["fenster_s"]), float(Spiel.bal.roh["takt"]["genau_s"])) if laeuft() and gewertet else 0

## Gehört der Treffer zur Vier? Zählt auch, wenn er kurz davor oder danach kam.
func auf_der_vier() -> bool:
	return treffer() > 0 and posmod(roundi(schlag()), 4) == 3

static func bewerten(zeit: float, bpm: float, fenster: float, genau: float) -> int:
	var s := zeit * bpm / 60.0
	var daneben := absf(s - roundf(s)) * 60.0 / bpm
	return 2 if daneben <= genau else 1 if daneben <= fenster else 0

## So lange dauert es, bis ein jetzt gestarteter Klang zu hören ist.
func vorlauf_s() -> float:
	return AudioServer.get_output_latency() + AudioServer.get_time_to_next_mix() + _versatz_ms() / 1000.0

## Kopfhörer ohne Kabel kommen oft eine Viertelsekunde zu spät. Das stellt jeder an seinem Rechner ein.
func _versatz_ms() -> float:
	return float(Spiel.bal.roh["takt"]["klang_versatz_ms"]) + float(Einstellungen.hole("klang_versatz_ms"))

## Kürzester Weg von ist nach soll auf einem Kreis der Länge lang.
static func kreisweg(ist: float, soll: float, lang: float) -> float:
	return fposmod(soll - ist + lang * 0.5, lang) - lang * 0.5

# ---------- Lauf ----------
func _process(dt: float) -> void:
	if not laeuft():
		return
	_zeit += dt
	if _spieler.playing and folgt_ton:
		var ton := _spieler.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
		ton -= _versatz_ms() / 1000.0
		var weg := kreisweg(_zeit, ton, _lang)
		_zeit += weg if absf(weg) > SPRUNG_S else weg * minf(1.0, dt * 4.0)
	_lautstaerken(dt)
	var nr := floori(schlag())
	if nr > _nr: # nach einem Ruckler nur der letzte, nichts wird nachgeholt
		_nr = nr
		geschlagen.emit(nr)
	var dann := klingt() + dt * 0.5 / schlag_s()
	if floori(dann) > _nr_gleich:
		_nr_gleich = floori(dann)
		gleich.emit(_nr_gleich)
	var halb := floori(dann * 2.0)
	if halb > _halb:
		_halb = halb
		var k := REFRAIN.find(posmod(halb, 32) * 0.5)
		if k >= 0 and k < buchstaben and _strom.stream_count == 5:
			Klang.spiele_flach("buchstabe_%d" % k, 1.0, 0.35)

func _lautstaerken(dt: float) -> void:
	for k in _soll.size():
		_ist[k] = move_toward(_ist[k], _soll[k], dt * (1.2 if _soll[k] > _ist[k] else 0.6))
		_strom.set_sync_stream_volume(k, maxf(-60.0, linear_to_db(maxf(0.001, _ist[k]))))
	_spieler.volume_db = linear_to_db(maxf(0.001, Klang.musik.platz()))
	_klar = move_toward(_klar, _klar_soll, dt * 0.5)
	var bus := AudioServer.get_bus_index(&"Rocko")
	AudioServer.set_bus_effect_enabled(bus, 0, _klar < 0.999)
	(AudioServer.get_bus_effect(bus, 0) as AudioEffectLowPassFilter).cutoff_hz = DUMPF_HZ * pow(18000.0 / DUMPF_HZ, _klar)
