class_name Rauschzugabe
extends RefCounted
## Was bei Rocko im Kitzelrausch dazukommt. Gänsehaut: Der Boden wölbt sich zu Hügeln, alles Lose rollt in die Täler und zum Trichter.
## Ohrwurmkur: Alle Milben summen ein anderes Lied, Rocko wippt mit dem Fuß, die Höhle schaukelt, und der Ohrwurm ist beleidigt.
## Wird von kitzelrausch.gd geführt.

const HUEGEL_M := 0.42
const ROLLT_S := 0.7
const WIEGE_S := 3.4                  # einmal hin und her
const WIEGE_GRAD := 2.6
const WIEGE_RUHIG_GRAD := 0.5         # mit "Weniger Wackeln"
const SUMMT_S := 5.0

var welt: Welt
var _rollt := 0.0
var _wippt := 0
var _hin := 0

func _init(w: Welt) -> void:
	welt = w

func beginnt() -> void:
	_rollt = 0.0
	_wippt = 0
	if Spiel.frei("gaensehaut"):
		Klang.spiele_flach("faden_boing", 0.6, 0.7)
	if Spiel.frei("ohrwurmkur"):
		Klang.spiele_flach("milben_summen_an")
		welt.hinweis.emit("Alle Milben summen Rocko ein anderes Lied vor. Der Ohrwurm ist beleidigt.")

## t: Zeit im Rausch. an: 0 bis 1, am Anfang und Ende weich
func schritt(dt: float, t: float, an: float) -> void:
	if Spiel.frei("gaensehaut"):
		_gaensehaut(dt, an)
	if Spiel.frei("ohrwurmkur"):
		_kur(t, an)

func vorbei() -> void:
	welt.gelaende.gaensehaut = 0.0

func _gaensehaut(dt: float, an: float) -> void:
	welt.gelaende.gaensehaut = HUEGEL_M * an
	_rollt -= dt
	if _rollt > 0.0 or an < 0.4 or welt.schichtwelt == null:
		return
	_rollt = ROLLT_S
	var feld := welt.fusselfeld
	for k in range(1, feld.trichter.size()): # eines der Täler führt zum Trichter
		var o := feld.trichter[k]
		_hin += 1
		var a := _hin * 2.4
		var von := o + Vector3(sin(a), 0, cos(a)) * 7.0
		feld.stossen(von, 5.5, (o - von) * 0.75 + Vector3.UP * 3.0)
		welt.schichtwelt.trichter.getroffen(k - 1, 30.0)
	var ich := welt.ich
	if ich.im_nabel(): # rundherum hüpft es auch
		var b := randf() * TAU
		var p := ich.ort + Vector3(sin(b), 0, cos(b)) * randf_range(2.0, 6.0)
		feld.stossen(p, 2.5, Vector3(randf_range(-1, 1), 3.6, randf_range(-1, 1)))

func _kur(t: float, an: float) -> void:
	var grad := WIEGE_GRAD if Einstellungen.hole("wackeln") else WIEGE_RUHIG_GRAD
	if welt.ich.im_nabel():
		welt.ich.schunkeln += deg_to_rad(sin(t * TAU / WIEGE_S) * grad) * an
	var nr := int(t / WIEGE_S * 2.0)
	if nr != _wippt and an > 0.5: # der Fuß
		_wippt = nr
		welt.ich.wackeln(0.22)
		Klang.spiele_flach("landen", 0.45, 0.6)
