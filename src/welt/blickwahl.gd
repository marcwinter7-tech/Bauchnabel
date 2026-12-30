class_name Blickwahl
extends RefCounted
## Taste E meint immer das, was man ansieht. Stehen mehrere Sachen zum Benutzen in Reichweite, gewinnt die in Blickrichtung,
## und was hinter einem steht, wird gar nicht erst angeboten.

const VORNE := 0.55                   # so weit darf es neben der Blickmitte stehen (rund 57 Grad)
const ANGESEHEN := 0.85               # Der Schlitten steht oft im Weg, ihn muss man wirklich ansehen (rund 32 Grad, auch nach unten)
const DICHT := 1.3                    # wer daran klebt, muss nicht mehr hinsehen

var welt: Welt
var _bild := -1
var _was := ""

func _init(w: Welt) -> void:
	welt = w

func ist(was: String) -> bool:
	if Engine.get_process_frames() != _bild:
		_bild = Engine.get_process_frames()
		_was = _suchen()
	return _was == was

func _suchen() -> String:
	var ich := welt.ich
	if ich.sitzt or ich.gebunden or welt.schichtwelt and welt.schichtwelt.e_vergeben(ich.ort):
		return ""
	var bester := VORNE if _schaut_selbst() else -INF # der Automat schaut dorthin, wo er arbeitet
	var wahl := ""
	var da := _in_reichweite(ich.ort)
	for was: String in da:
		var g := _gewicht(ich, da[was])
		if g > bester:
			bester = g
			wahl = was
	return wahl

func _gewicht(ich: Spieler, ziel: Vector3) -> float:
	var hin := Vector2(ziel.x - ich.ort.x, ziel.z - ich.ort.z)
	var b := ich.blick()
	var dot := Vector2(b.x, b.z).normalized().dot(hin.normalized())
	return maxf(dot, VORNE + 0.01) if hin.length() < DICHT else dot

## Der Automat schaut dorthin, wo er arbeitet. Die Bilder von werkzeuge/bild.gd sollen zeigen, was ein Mensch sieht.
func _schaut_selbst() -> bool:
	return welt.autospieler == null or welt.autospieler.has_meta("schaut")

func _angesehen(ziel: Vector3) -> bool:
	return not _schaut_selbst() or welt.ich.blick().dot((ziel - welt.ich.auge()).normalized()) > ANGESEHEN

func _in_reichweite(p: Vector3) -> Dictionary:
	var l := {}
	if welt.volk.basar.nah(p):
		l["basar"] = welt.volk.basar.stand(p)
	if welt.seilbahn.nah(p):
		l["bahn"] = welt.seilbahn.mast(p)
	var sw := welt.schichtwelt
	if sw == null:
		return l
	if sw.glueck.nah(p):
		l["keks"] = sw.glueck.ort
	if sw.schlitten.nah(p) and _angesehen(sw.schlitten.ort + Vector3.UP * 0.5):
		l["schlitten"] = sw.schlitten.ort
	if sw.bohnen and sw.bohnen.bereit() and sw.bohnen.nah(p):
		l["bohne"] = sw.bohnen._platz
	var f := sw.fahrzeug_nah(p)
	if f:
		l["fahrzeug"] = f.ort
	if sw.rakete.nah(p):
		l["feuerwerk"] = sw.rakete.ort()
	var nr := sw.trichter.in_der_naehe(p)
	if nr >= 0:
		l["halm"] = Vector3(sw.trichter.liste[nr].x, 0, sw.trichter.liste[nr].z)
	return l
