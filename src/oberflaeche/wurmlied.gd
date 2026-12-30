class_name Wurmlied
extends Node
## Das Lied des Ohrwurms (Schicht 16): acht Töne, vorwärts gesungen, mit der Spieluhr rückwärts. Zugriff über Klang.wurm.
## Läuft auf Klang.takt. Damit es niemandem auf die Nerven geht, der wirklich davorsitzt: jede vierte Runde ist anders,
## beim Arbeiten singt er leiser, und nach 40 Sekunden ohne Neues summt er nur noch, jede zweite Runde schweigt er.
## Tonlängen und Reihenfolge stehen auch in werkzeuge/klang/ohrwurm.py.

signal ton(stelle: int, zurueck: bool)  # wenn ein Ton losgeht. stelle 0 bis 7 in der Melodie vorwärts, also immer dieselbe Farbe

const VOR: Array[float] = [0.0, 1.0, 2.0, 3.0, 4.0, 14.0 / 3.0, 5.0, 6.0]
const RUECK: Array[float] = [0.0, 2.0, 3.0, 5.0, 6.0, 7.0, 8.0, 9.0]
const RUNDE_VOR := 8.0
const RUNDE_RUECK := 12.0       # vier Takte zu drei Schlägen, eine Wiege
const FASSUNGEN: Array[String] = ["stimme", "tamburin", "trompete", "band"]
const ANDERS: Array[String] = ["summt", "stockt", "pfeift"]
const RUHIG_NACH_S := 40.0
const VIERTEL_S := 0.72         # schlaflied_gitarre: so lang ist ein Viertel, sieben Strophen zu zwölf Vierteln und eine achte
const ANTWORT := 3              # in dieser Strophe (ab null gezählt) hat das Lied andere Harmonien

var ort: Variant = null         # Vector3 des Kopfes, null = ohne Ort
var arbeitet := false           # jemand saugt, schießt oder kurbelt: er nimmt sich zurück
var _phase := 0
var _an := false
var _zurueck := false
var _anfang := 0.0              # Schlag, auf dem die Runde begonnen hat
var _k := 0
var _runde := 0
var _art := "stimme"
var _ruhe := 0.0
var _laut := 1.0

func singe(an := true) -> void:
	if an and not _an:
		_beginne()
		neues()
	_an = an

## 0 nur Stimme, 1 Tamburin, 2 Trompete, 3 die ganze Band
func phase(nr: int) -> void:
	if nr != _phase:
		_phase = clampi(nr, 0, 3)
		neues()

## Kurbelt gerade jemand? Dann läuft die Melodie ab dem nächsten Schlag von hinten.
func kurbeln(an: bool) -> void:
	if an != _zurueck:
		_zurueck = an
		_beginne()

## Etwas ist passiert (Wabe frei, Ereignis, Kauf): Er singt wieder aus voller Brust.
func neues() -> void:
	_ruhe = 0.0

func _beginne() -> void:
	_anfang = ceilf(Klang.takt.klingt() + 0.05)
	_k = 0
	_runde = 0
	_art = FASSUNGEN[_phase]

## Wie er eine Runde singt. "" = er schweigt.
static func fassung(runde: int, in_phase: int, ruhig: bool) -> String:
	if ruhig:
		return "summt" if runde % 2 == 0 else ""
	return ANDERS[(runde / 4) % ANDERS.size()] if runde % 4 == 3 else FASSUNGEN[in_phase]

func _process(dt: float) -> void:
	if not _an or not Klang.takt.laeuft():
		return
	_ruhe += dt
	var ruhig := _ruhe > RUHIG_NACH_S
	_laut = move_toward(_laut, (0.5 if arbeitet else 1.0) * (0.6 if ruhig else 1.0), dt * 0.8)
	var s := Klang.takt.klingt() + dt * 0.5 / Klang.takt.schlag_s()
	var runde_lang := RUNDE_RUECK if _zurueck else RUNDE_VOR
	if s < _anfang - 2.0 or s > _anfang + runde_lang * 2.0: # die Uhr wurde neu gestellt
		_beginne()
	if s >= _anfang + runde_lang:
		_anfang += runde_lang
		_k = 0
		_runde += 1
		_art = fassung(_runde, _phase, ruhig)
	var wann := RUECK if _zurueck else VOR
	while _k < 8 and s >= _anfang + _wann(wann, _k):
		if s < _anfang + _wann(wann, _k) + 0.3: # nach einem Ruckler wird nichts nachgeholt
			_spiele(_k)
		_k += 1

## In der Runde, in der er stockt, kommt vor dem letzten Ton ein Hickser.
func _wann(wann: Array[float], k: int) -> float:
	return wann[k] + (1.0 if k == 7 and _art == "stockt" and not _zurueck else 0.0)

func _spiele(k: int) -> void:
	var stelle := 7 - k if _zurueck else k
	if _zurueck:
		_klinge("uhr_ton_%d" % k, 0.6 + 0.4 * _laut)
	elif _art != "":
		_klinge("wurm_ton_%s_%d" % [FASSUNGEN[_phase] if _art == "stockt" else _art, k], _laut)
		if k == 6 and _art == "stockt":
			get_tree().create_timer(Klang.takt.schlag_s()).timeout.connect(func() -> void: _klinge("wurm_hick", _laut))
	else:
		return
	ton.emit(stelle, _zurueck)

func _klinge(name: String, staerke: float) -> void:
	if ort is Vector3:
		Klang.spiele(name, ort, 1.0, staerke)
	else:
		Klang.spiele_flach(name, 1.0, staerke)

## Das Konzert bei Mutti: Welcher Ton von schlaflied_mitspiel_<Instrument>_<Ton> passt gerade? So gibt es keinen falschen.
static func mitspielton(seit_s: float) -> int:
	var viertel := seit_s / VIERTEL_S
	var strophe := floori(viertel / 12.0)
	if strophe >= 8:
		return 7
	var im := fposmod(viertel + 0.25, 12.0) # wer einen Hauch zu früh drückt, meint den nächsten Ton
	if strophe == ANTWORT:
		return 7 if im < 9.0 else 6
	var k := 7
	while RUECK[k] > im:
		k -= 1
	return k
