class_name Nabelraum
extends Node3D
## Der Raum einer Schicht im Nabel: Licht der Tiefe, Strahl von oben, Laternen an der Wand. Aussehen: assets/look.gd.

const STRAHL_WIEGEN := deg_to_rad(1.4) # so weit wandert der Strahl mit dem Atem

const STRAHL_KRAFT := 0.35               # oben scheint die Sonne noch mit herein, sonst wird der helle Boden weiß

var welt: Welt
var _licht: Dictionary
var _strahl_ruhe: Basis
var _laternen_ruhe: Array[float] = []

func aufbauen(w: Welt, t: Thema) -> void:
	welt = w
	Look.tiefe_setzen(t.nr)
	_licht = Look.nabel_licht(self, t.nr)
	_licht["strahl"].light_energy *= STRAHL_KRAFT if t.nr == 2 else 1.0
	_strahl_ruhe = _licht["strahl"].basis
	for l: OmniLight3D in _licht["laternen"]:
		_laternen_ruhe.append(l.position.y)

func _process(_dt: float) -> void:
	var g := welt.gelaende
	var a := g.atem_phase - 0.6
	_licht["strahl"].basis = Basis(Vector3.RIGHT, sin(a) * STRAHL_WIEGEN) * Basis(Vector3.BACK, cos(a * 0.7) * STRAHL_WIEGEN) * _strahl_ruhe
	for i in _laternen_ruhe.size():
		var l: OmniLight3D = _licht["laternen"][i]
		l.position.y = _laternen_ruhe[i] + g.versatz(l.position.x, l.position.z)
