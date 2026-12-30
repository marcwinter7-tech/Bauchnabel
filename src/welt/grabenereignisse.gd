class_name Grabenereignisse
extends Node3D
func aufbauen(_w: Welt, _g: Graben, _d: Dictionary) -> void:
	pass
func packen() -> Dictionary: return {}
func auspacken(_d: Dictionary) -> void: pass
func laeuft() -> bool: return false
func dunkel() -> bool: return false
func aufforderung(_i: Spieler) -> String: return ""
func benutzen(_s: Steuerung) -> bool: return false
func hindernis_weg(p: Vector3, _r: float) -> Vector3: return p
