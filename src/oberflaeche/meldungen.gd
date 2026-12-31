class_name Meldungen
extends RefCounted
## Welche Meldung gerade auf dem Schirm steht und welche noch wartet. Nur die Regeln, gezeichnet wird in anzeige.gd.
## Lange Sätze bleiben so lange stehen, wie man zum Lesen braucht. Was haltbar ist (Erklärungen zu einem Kauf),
## wartet, solange die Knopftafel oder ein anderes Menü alles verdeckt.

const MINDESTENS_S := 4.5
const HINSCHAUEN_S := 0.7
const ZEICHEN_JE_S := 16.0
const LANG_AB := 45                     # ab so vielen Zeichen verdrängt ihn der nächste erst, wenn man ihn lesen konnte
const VERFALL_S := 5.0                  # so lange darf etwas warten, das nur gerade eben zählt
const BEKANNT_AB := 4                   # beim vierten Mal kennt man den Satz
const BEKANNT_S := 1.8

var jetzt: Dictionary = {}              # titel, text, haltbar, dauer, lesen, alter, wartet
var _schlange: Array[Dictionary] = []
var _oft: Dictionary = {}
var _ziffern := RegEx.create_from_string("[0-9][0-9.,]*")

static func lesezeit(text: String) -> float:
	return HINSCHAUEN_S + text.length() / ZEICHEN_JE_S

func melden(titel: String, text: String, haltbar := false) -> void:
	var lesen := lesezeit(titel + text)
	var n := {"titel": titel, "text": text, "haltbar": haltbar, "lesen": lesen, "dauer": maxf(MINDESTENS_S, lesen + 0.6), "alter": 0.0, "wartet": 0.0}
	if not haltbar and text.length() < LANG_AB:
		var muster := _ziffern.sub(text, "#", true)
		_oft[muster] = int(_oft.get(muster, 0)) + 1
		if _oft[muster] >= BEKANNT_AB:
			n["dauer"] = BEKANNT_S
	if not jetzt.is_empty() and jetzt["alter"] < jetzt["lesen"] and jetzt["text"] != text and (jetzt["haltbar"] or (jetzt["text"] as String).length() >= LANG_AB):
		if not haltbar: # von den eiligen wartet nur die neueste
			_schlange = _schlange.filter(func(m: Dictionary) -> bool: return m["haltbar"])
		_schlange.append(n)
	else:
		jetzt = n

## verdeckt: ein Menü liegt über allem, niemand kann lesen
func schritt(dt: float, verdeckt: bool) -> void:
	for m in _schlange:
		m["wartet"] += dt
	_schlange = _schlange.filter(func(m: Dictionary) -> bool: return m["haltbar"] or m["wartet"] < VERFALL_S)
	if jetzt.is_empty():
		_weiter()
		return
	if verdeckt and jetzt["haltbar"]:
		return
	jetzt["alter"] += dt
	if jetzt["alter"] >= jetzt["dauer"] or not _schlange.is_empty() and jetzt["alter"] >= jetzt["lesen"]:
		_weiter()

func rest() -> float:
	return 0.0 if jetzt.is_empty() else float(jetzt["dauer"] - jetzt["alter"])

func leeren() -> void:
	jetzt = {}
	_schlange.clear()

func _weiter() -> void:
	jetzt = {} if _schlange.is_empty() else _schlange.pop_front()
