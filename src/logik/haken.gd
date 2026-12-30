class_name Haken
extends RefCounted
## Regeln des Angelhakens: wann er losfliegt, wann man losgelassen hat, wie man nach dem Zug weiterfliegt.

const FLUG := 60.0                    # Meter je Sekunde
const ANTIPPEN_S := 0.25              # wer die Taste nur antippt, wird bis zum Ende gezogen
const DA := 1.7                       # so nah am Ziel ist der Zug vorbei

static func zahlen(bal: Balancing) -> Dictionary:
	return bal.roh["fundgrube"]["haken"]

## Tempo nach dem Loslassen mitten im Zug: im Bogen weiter
static func bogen(richtung: Vector3, zug: float) -> Vector3:
	var v := richtung * zug
	return Vector3(v.x, maxf(v.y, 0.0) * 0.7 + 5.5, v.z)
