class_name Finalebild
extends Node3D
## Ein Bild aus dem Finale eines Riesen. Jedes lässt sich einzeln anspielen: beginnen() stellt alles hin, was es braucht.

var f: Finale
var welt: Welt

## Alles aufbauen. Spieler, die woanders stehen, werden hierher gesetzt.
func beginnen() -> void:
	pass

func schritt(_dt: float) -> void:
	pass

## Aufräumen, bevor das nächste Bild kommt
func enden() -> void:
	pass

func aufforderung() -> String:
	return ""

## E wurde gedrückt. true = verbraucht
func benutzen() -> bool:
	return false

## Nachricht eines Spielers, kommt bei allen an, siehe Finale.sagen()
func gesagt(_wer: int, _was: String, _wert: Variant) -> void:
	pass

## Nachzügler bekommen das hier, sobald sie dazukommen
func packen() -> Dictionary:
	return {}

func auspacken(_d: Dictionary) -> void:
	pass

## Ab hier lässt sich das Bild nicht mehr überspringen, auch wenn man es schon kennt.
func ganz_ansehen() -> bool:
	return false

## Wie die anderen dabei aussehen. "" = wie immer
func haltung(name: String, wer: Array = []) -> void:
	for s: Spieler in welt.spieler.values():
		if s.figur:
			s.figur.haltung = name if wer.is_empty() or s.id in wer else ""

func jetzt(wann: float) -> bool:
	return f.vorher < wann and f.t >= wann

## Den eigenen Spieler an einen Ort setzen
func hinsetzen(ort: Vector3, schau: Vector3) -> void:
	var s := welt.ich
	s.gebunden = false
	s.ort = ort
	s.tempo = Vector3.ZERO
	if schau != Vector3.INF:
		s.blicke_zu(schau)

## Platz des eigenen Spielers unter allen, 0 bis 3
func mein_platz() -> int:
	var l := welt.spieler.keys()
	l.sort()
	return maxi(0, l.find(welt.ich.id))
