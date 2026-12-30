class_name Sogklang
extends RefCounted
## Der Klang des Saugens und Schießens als ein Instrument.
## Schlucken: Die Töne steigen mit dem Füllstand, man hört also, wie voll der Tank ist. Voll löst sich die Leiter auf.
## Kommt sehr viel auf einmal, werden aus einzelnen Plopps ein dichtes Gerassel im Schlauch.
## Schießen: dieselbe Leiter abwärts. Nach einer langen Salve klingelt die Kasse.

const LEITER: PackedInt32Array = [-5, -3, 0, 2, 4, 7, 9, 12, 14, 16, 19]
const SCHRITTE := 7                                     # so viele Stufen steigt die Leiter von leer bis voll
const VERZIERUNG: PackedInt32Array = [0, 1, 0, 2, 1, 3, 2, 1]
const BETONUNG: PackedFloat32Array = [1.0, 0.62, 0.8, 0.66]
const STOFFE := {2: "schluck_faden", 3: "schluck_kruemel", 4: "schluck_schlamm", 5: "schluck_gummi", 6: "schluck_muenze", 7: "schluck_faden", 9: "schluck_kristall"}
const PLOPP_S := 1.0 / 9.0                              # dichter hört man keine einzelnen Plopps mehr, den Rest macht das Gerassel
const SCHUSS_S := 1.0 / 11.0
const KASSE_PAUSE_S := 0.75                             # so lange nichts getroffen: Die Salve ist zu Ende

var welt: Welt
var _nr := 0
var _uhr := 0.0
var _stille := 9.0              # Sekunden seit dem letzten Schlucker
var _rate := 0.0                # Teile je Sekunde, geglättet
var _zug := 0.0
var _lief := false
var _schuss_uhr := 0.0
var _schuss_rate := 0.0
var _schuss_stille := 9.0
var _treffer := 0
var _treffer_uhr := 9.0
var _treffer_ort := Vector3.ZERO
var _fump_uhr := 0.0
var _kasse_uhr := 0.0
var _gebruell := 0.0

var _salven_nr := 0

func _init(w: Welt) -> void:
	welt = w

static func _ton(stufe: int) -> float:
	return pow(2.0, LEITER[clampi(stufe, 0, LEITER.size() - 1)] / 12.0)

## Ein Teil ist in der Düse verschwunden.
func schlucken(teil: Dictionary, fuellung: float) -> void:
	_rate += 2.0
	if _uhr > 0.0:
		return
	_uhr = PLOPP_S * randf_range(0.85, 1.2)
	var neu := _stille > 0.5
	_stille = 0.0
	_nr = 0 if neu else _nr + 1
	var schicht := Tank.schicht_von(teil["art"])
	var laut: float = 1.0 if neu else BETONUNG[_nr % BETONUNG.size()] * randf_range(0.9, 1.05)
	var ton := _ton(int(fuellung * SCHRITTE) + VERZIERUNG[_nr % VERZIERUNG.size()])
	# Große oder gepresste Brocken machen GLOPP statt plopp
	if Tank.stufe_von(teil["art"]) > 0 or teil["menge"] > 5.0 * Spiel.bal.flocke(schicht) or (schicht >= 4 and _rate < 5.0):
		Klang.spiele_flach("plopp_gross", 0.85 + 0.3 * fuellung, laut)
	else:
		Klang.spiele_flach("plopp_klein", pow(ton, 0.65), laut)
	if _nr % 2 == 0:
		Klang.spiele_flach("plopp_ton", ton, laut * 0.9)
	if STOFFE.has(schicht):
		Klang.spiele_flach(STOFFE[schicht], 1.0 + 0.12 * fuellung, laut)

## Eine Flocke hat den Sauger verlassen.
func schiessen(fuellung: float, mit_hand: bool) -> void:
	_schuss_rate += 2.0
	if mit_hand:
		Klang.spiele_flach("werfen")
	elif Spiel.frei("taktmuehle"): # in Salven klingt nur die ganze Salve
		pass
	elif _schuss_uhr <= 0.0:
		_schuss_uhr = SCHUSS_S
		var laut := 1.0 if _schuss_stille > 0.4 else randf_range(0.6, 0.78)
		Klang.spiele_flach("schuss", (0.86 + 0.34 * fuellung) * (1.0 + 0.2 * Spiel.muehlenwerk.schwung), laut)
	_schuss_stille = 0.0
	if fuellung <= 0.0 and not mit_hand and _schuss_rate > 6.0:
		Klang.spiele_flach("tank_leer")

## Taktmühle: Eine ganze Salve hat den Sauger verlassen. Auf dem Schlag klingt sie doppelt so satt.
func salve(auf_dem_schlag: bool) -> void:
	_salven_nr = (_salven_nr + 1) % 4
	Klang.spiele_flach(("salve_schlag_%d" if auf_dem_schlag else "salve_neben_%d") % _salven_nr, 1.0, 1.0 if auf_dem_schlag else 0.8)

## Eine eigene Flocke ist in Trichter oder Mühle gelandet.
func treffen(ort: Vector3) -> void:
	_treffer += 1
	_treffer_uhr = 0.0
	_treffer_ort = ort
	if _fump_uhr <= 0.0:
		_fump_uhr = 0.085
		Klang.spiele("trichter_fump", ort)

func schritt(dt: float) -> void:
	var s := welt.ich.saugen
	var f := s.fuellung()
	_uhr -= dt
	_stille += dt
	_schuss_uhr -= dt
	_schuss_stille += dt
	_fump_uhr -= dt
	_kasse_uhr -= dt
	_rate *= exp(-2.0 * dt)
	_schuss_rate *= exp(-2.0 * dt)
	if s.an and not _lief and s.anlauf < 0.4:
		Klang.spiele_flach("sauger_an")
	elif _lief and not s.an and s.anlauf > 0.5:
		Klang.spiele_flach("sauger_aus")
	_lief = s.an
	_zug = lerpf(_zug, 1.0 if s.an and (_stille < 0.25 or s.zieht()) else 0.0, 1.0 - exp(-7.0 * dt))
	# Schalldämpfer: Mit Platz im Tank flüstert er nur, randvoll brüllt er
	var laut := 1.0
	if Spiel.frei("schalldaempfer"):
		_gebruell = move_toward(_gebruell, 1.0 if f >= float(Glitzermoor.zahlen(Spiel.bal)["schalldaempfer"]["laut_ab"]) else 0.0, dt * 3.0)
		laut = lerpf(0.35, 1.7, _gebruell)
		if s.an and _gebruell > 0.5:
			welt.ich.wackeln(0.2)
	Klang.schleife("sauger", laut * s.anlauf * (0.85 + 0.15 * _zug), 0.72 + 0.28 * s.anlauf + 0.3 * f)
	Klang.schleife("sauger_zug", laut * s.anlauf * _zug * 0.9, 0.85 + 0.25 * _zug + 0.25 * f)
	Klang.schleife("sauger_futter", smoothstep(8.0, 34.0, _rate) * s.anlauf, 0.88 + 0.3 * f)
	Klang.schleife("schuss_strom", smoothstep(4.0, 18.0, _schuss_rate) if _schuss_stille < 0.3 else 0.0, 0.9 + 0.3 * f)
	_salve(dt)

func _salve(dt: float) -> void:
	_treffer_uhr += dt
	if _treffer == 0 or _treffer_uhr < KASSE_PAUSE_S:
		return
	if _treffer >= 8 and _kasse_uhr <= 0.0:
		_kasse_uhr = 3.0
		Klang.spiele("kasse_gross" if _treffer >= 45 else "kasse_klein", _treffer_ort)
	_treffer = 0
