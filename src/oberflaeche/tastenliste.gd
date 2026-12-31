class_name Tastenliste
extends PanelContainer
## Neben dem Pausenmenü: alle Tasten, die man gerade gebrauchen kann. Was noch nicht gekauft ist, steht nicht da.

## Taste, was sie tut, und welcher Kauf dafür nötig ist ("" = von Anfang an)
const TASTEN := [
	["W, A, S, D", "laufen", ""], ["Leertaste", "springen", ""], ["Linke Maustaste", "Werkzeug benutzen", ""], ["Rechte Maustaste", "in die Mühle werfen", ""],
	["Tab", "Knopftafel mit allen Käufen", ""], ["E", "benutzen, was vor dir ist", ""],
	["1 und 2", "Sauger, zweites Werkzeug", "handsauger"], ["Mausrad", "Werkzeug wechseln", "handsauger"],
	["R", "Stufen zurückkaufen", "nieser"],
	["F halten", "Tankinhalt pressen", "handpresse"], ["Umschalt halten", "Hänge hinunterrutschen", "wollsocken"],
	["T", "zweiten Trichter aufstellen", "zweiter_fangtrichter"], ["Leertaste, 2-mal", "Doppelsprung", "doppelsprung"],
	["G", "Sprengbrause werfen", "sprengbrause"], ["Q halten", "Rotzrakete spannen", "rotzrakete"],
	["V", "Tauchpumpe werfen, holen", "tauchpumpe"], ["3", "Kitzelfeder", "kitzelfeder"], ["C", "Bruno kitzeln", "kitzelfeder"], ["4", "Fusselangel", "fusselangel"],
	["C halten", "pusten statt saugen", "rueckspuelung"], ["Umschalt und T", "Schleimrutsche", "schleimrutsche"], ["5", "Umbau", "umbau"],
	["X", "Röntgenbrille", "roentgenbrille"], ["Y halten", "Angelhaken", "angelhaken"], ["B", "Schwung freigeben", "schwungspeicher"], ["H", "Fund versteigern", "versteigerung"],
	["6", "Milbenpfeife", "milbenpfeife"], ["N", "Reitmilbe", "reitmilbe"], ["K", "beim Feilschen einschlagen", "zunft_der_haendler"],
	["Mausrad drücken", "Luft anhalten", "ueberdruck"],
]

var _gitter: GridContainer

static func zeilen() -> Array[Array]:
	var raus: Array[Array] = []
	for z: Array in TASTEN:
		if _da(z[2]):
			raus.append(z)
	return raus

static func _da(id: String) -> bool:
	match id:
		"": return true
		"nieser": return Spiel.stand.nieser > 0
		"umbau": return not Spiel.stand.umbauten.is_empty()
	return Kaeufe.stufe(Spiel.stand, id) > 0

func _init() -> void:
	add_theme_stylebox_override("panel", Stil.kasten(Stil.FILZ, 26.0).get_theme_stylebox("panel"))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	add_child(v)
	v.add_child(Stil.schrift("Deine Tasten", 30, Stil.CREME, true, 6))
	_gitter = GridContainer.new()
	_gitter.columns = 2
	_gitter.add_theme_constant_override("h_separation", 20)
	_gitter.add_theme_constant_override("v_separation", 2)
	v.add_child(_gitter)

func fuellen() -> void:
	for c in _gitter.get_children():
		_gitter.remove_child(c)
		c.queue_free()
	for z in zeilen():
		_gitter.add_child(Stil.schrift(z[0], 20, Stil.GARN, true))
		_gitter.add_child(Stil.schrift(z[1], 20, Stil.CREME))
	reset_size()
