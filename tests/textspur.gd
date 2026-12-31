class_name Textspur
extends Node
## Schreibt mit, was beim Spielen auf dem Schirm zu lesen ist: wann, wie lange, und ob die Zeit zum Lesen reichte.
## Eingebaut in durchspielen.tscn mit texte=1.

const ZEICHEN_JE_S := 17.0              # so schnell liest man Untertitel bequem
const HINSCHAUEN_S := 0.7

var anzeige: Anzeige
var wirklich := 0.0                     # Bildschirmzeit, läuft auch weiter, wenn die Spielzeit steht
var _seit: Dictionary = {}              # Art -> [Text, Beginn, Spielzeit]
var _ziffern := RegEx.create_from_string("[0-9][0-9.,]*")

func _jetzt() -> Dictionary:
	var a := anzeige
	var b := ""
	if is_instance_valid(a._banner):
		b = "%s / %s" % [(a._banner.get_child(0) as Label).text, (a._banner.get_child(1) as Label).text]
	return {
		"Banner": b,
		"Hinweis": a._hinweis.text if a._hinweis_kasten.visible else "",
		"Lehre": a._lehre.text if a._lehre_kasten.visible else "",
		"Taste": a._aufforderung_text.text if a._aufforderung.visible else "",
		"Ziel": a._ziel.text + (" (Pfeil)" if a._ziel.pfeil.visible else "") if a._ziel.visible else "",
		"Ecke": "Etwas ist kaufbar" if a._knopf_ecke.visible else "",
	}

func _process(dt: float) -> void:
	wirklich += dt
	if not is_instance_valid(anzeige) or not anzeige.is_inside_tree():
		return
	var n := _jetzt()
	for art: String in n:
		var t := (n[art] as String).replace("\n", " ")
		var alt: Array = _seit.get(art, ["", 0.0, 0.0])
		if _ziffern.sub(t, "#", true) == _ziffern.sub(alt[0], "#", true):
			continue
		if alt[0] != "":
			var d: float = wirklich - alt[1]
			var kurz: bool = art in ["Banner", "Hinweis"] and d < HINSCHAUEN_S + (alt[0] as String).length() / ZEICHEN_JE_S
			print("TEXT %2d:%02d %-7s %5.1f s %s%s" % [int(alt[2]) / 60, int(alt[2]) % 60, art, d, "ZU KURZ " if kurz else "", alt[0]])
		_seit[art] = [t, wirklich, Spiel.stand.spielzeit]
