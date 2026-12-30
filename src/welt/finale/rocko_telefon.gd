class_name RockoTelefon
extends Finalebild
## Bild 1: Das Telefon. Die Höhle kippt, Rocko setzt sich auf. Durch Haut und Leder hört man, wie er seine Mutter anruft.
## Wer sich an den Rillen festhält, steht ruhig, die anderen rutschen ein Stück. Weh tut es niemandem.

const KIPPT := 2.2
const LAUT_GRAD := 25.0
const TUTET := [6.0, 9.4, 12.8]
const LACHT := 40.6
const DAUER := 46.0
## Wann, Klang, Untertitel, Sekunden
const GESPRAECH := [
	[16.4, "rocko_telefon_0", "„Ja, Mutti?“", 2.2],
	[18.8, "mutti_telefon_0", "", 0.0],
	[23.0, "rocko_telefon_1", "„Ich weiß, wie spät es ist.“", 3.0],
	[26.2, "mutti_telefon_1", "", 0.0],
	[29.4, "rocko_telefon_2", "„Nein, nichts passiert.“", 3.0],
	[33.0, "rocko_telefon_3", "„Sag mal. Hast du noch was vom Kartoffelsalat?“", 6.4],
	[39.4, "mutti_telefon_1", "", 0.0],
]

var haelt := false
var _neig := Feder.new(5.0, 3.2)
var _rutscht := 0.0

func beginnen() -> void:
	var ich := welt.ich
	if not ich.im_nabel() or ich.ort.y > -100.0:
		var p := Vector2(3.0 + 1.4 * mein_platz(), 9.0)
		hinsetzen(Vector3(p.x, welt.gelaende.hoehe(p.x, p.y), p.y), Vector3(0, -112.0, 0))
	f.hinweis("Rocko macht die Augen auf.")
	Klang.spiele_flach("rums", 0.45, 0.8)

func schritt(dt: float) -> void:
	var t := f.t
	if jetzt(KIPPT):
		Klang.spiele_flach("sofa", 0.7)
		welt.einblendung.emit("Festhalten!", "Er setzt sich auf.")
	var soll := LAUT_GRAD * smoothstep(KIPPT, KIPPT + 5.0, t) + 5.0 * sin(t * 0.55) * smoothstep(8.0, 12.0, t)
	var mal := 1.0 if Einstellungen.hole("wackeln") else 0.2
	_neig.ziel = Vector3(deg_to_rad(soll) * -0.25, 0, deg_to_rad(soll) * 0.9) * mal
	welt.ich.schieflage = _neig.schritt(dt)
	for w: float in TUTET:
		if jetzt(w):
			Klang.spiele_flach("telefon_tutet", 0.9, 0.7)
	for g: Array in GESPRAECH:
		if jetzt(g[0]):
			Klang.spiele_flach(g[1], 1.0, 0.45 if String(g[1]).begins_with("mutti") else 1.0)
			if g[2] != "":
				f.blende.untertitel(g[2], g[3])
	_beben(dt)
	_halten(dt)
	if t > DAUER - 1.2:
		f.blende.farbe(Color("140a08"), 1.0, 1.1)
	if t >= DAUER and Spiel.bin_gastgeber():
		f.weiter()

## Er spricht, und der Boden zittert mit. Am Ende lacht er, da bebt alles.
func _beben(_dt: float) -> void:
	var t := f.t
	var stark := 0.0
	for g: Array in GESPRAECH:
		if g[2] != "" and t > g[0] and t < g[0] + float(g[3]):
			stark = 0.10
	if jetzt(LACHT):
		Klang.spiele_flach("rocko_hihi", 0.9, 0.8)
	if t > LACHT and t < LACHT + 3.4:
		stark = 0.38 * (1.0 - smoothstep(LACHT + 1.8, LACHT + 3.4, t))
		if int(t * 5.0) != int(f.vorher * 5.0):
			welt.ich.wackeln(0.5)
	welt.gelaende.luft = stark * absf(sin(t * 15.0))

func _halten(dt: float) -> void:
	var ich := welt.ich
	var soll := f.t > KIPPT - 0.5 and ich.steuerung.benutzen
	if soll != haelt:
		haelt = soll
		ich.sitzt = soll
		if soll:
			Klang.spiele_flach("harke_haken", 1.2, 0.7)
	_rutscht -= dt
	if not haelt and f.t > KIPPT + 2.0 and _rutscht < 0.0 and ich.am_boden and Einstellungen.hole("wackeln"):
		_rutscht = 1.7
		ich.schleudern(Vector3(-3.4, 1.8, 0.8))
		Klang.spiele_flach("rutschen", 1.0, 0.4)

func aufforderung() -> String:
	if f.t < KIPPT - 0.4 or f.t > 15.0:
		return ""
	return "Gut festgehalten" if haelt else "E halten: An den Rillen festhalten"

func benutzen() -> bool:
	return true

func enden() -> void:
	welt.ich.sitzt = false
	welt.ich.schieflage = Vector3.ZERO
	welt.gelaende.luft = 0.0
