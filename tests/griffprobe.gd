extends Node
## Springt ein Werkzeug beim Nehmen, Benutzen, Loslassen oder Wechseln von einem Bild aufs nächste? Misst Hände und Werkzeug vor dem Auge.
## godot --headless --path . --fixed-fps 60 res://tests/griffprobe.tscn [-- nur=schere,sauger schicht=9]

const GRENZE := 0.02                  # so viele Meter darf ein Bild aus der Reihe tanzen

var welt: Welt
var _namen: Array = Griffablauf.ALLE.duplicate()
var _nr := -1
var _t := -2.0
var _alt: Dictionary = {}             # Knoten -> [Ort, letzter Schritt, vorletzter Schritt, Bewegung zu dieser Zeit]
var _funde: Dictionary = {}
var _gespielt: Array = []
var _vor := ""
var _fehler := 0
var _schicht := 10

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("nur="):
			_namen = Array(a.trim_prefix("nur=").split(","))
		elif a.begins_with("schicht="):
			_schicht = int(a.trim_prefix("schicht="))
	Steuerung.tasten_anlegen()
	Spiel.speichern_erlaubt = false
	Spiel.neues_spiel(98)
	Ausgangsstand.setzen(_schicht)
	var sz := (load("res://src/oberflaeche/spielszene.tscn") as PackedScene).instantiate()
	welt = sz.get_node("Welt")
	welt.autospieler = self
	add_child(sz)
	process_priority = 1000

func schritt(_dt: float) -> void:
	pass

func _process(dt: float) -> void:
	if welt.ich == null or welt.schichtwelt == null:
		return
	_t += dt
	if _nr < 0 and _t < 0.0:
		return
	if _nr < 0 or _t >= Griffablauf.DAUER:
		_bilanz()
		_nr += 1
		if _nr >= _namen.size():
			print("GRIFFPROBE fertig, %d Sprünge" % _fehler)
			get_tree().quit(int(_fehler > 0))
			set_process(false)
			return
		_t = 0.0
		Griffablauf.hin(welt, _namen[_nr])
		Griffablauf.nehmen(welt.ich, _namen[_nr])
	Griffablauf.schritt(welt.ich, _t)
	_messen()

func _messen() -> void:
	var a := welt.ich.ansicht
	var m := a._modelle.get(a.aktuell) as Node3D
	if m == null:
		return
	var ap := a._animationen.get(a.aktuell) as AnimationPlayer
	var jetzt := String(ap.current_animation) if ap else ""
	if jetzt != _vor:
		_vor = jetzt
		_gespielt.append("%s@%.2f" % [jetzt, _t])
	var kam := a.global_transform.affine_inverse()
	for n: Node3D in m.find_children("*", "Node3D", true, false):
		if not n.is_visible_in_tree() or not (n is MeshInstance3D) or (n as MeshInstance3D).mesh == null or n.global_basis.x.length_squared() < 0.0004:
			_alt.erase(n)
			continue
		var kiste := (n as MeshInstance3D).mesh.get_aabb()
		var tr := kam * n.global_transform
		var punkte := [tr * kiste.get_center(), tr * kiste.position, tr * kiste.end]
		if _alt.has(n):
			var alt: Array = _alt[n]
			var d := 0.0
			for i in 3:
				d = maxf(d, (punkte[i] as Vector3).distance_to(alt[0][i]))
			# der mittlere von drei Schritten springt, die Nachbarn nicht
			if alt.size() > 2 and alt[1] - maxf(d, alt[2]) > GRENZE:
				var wo := "%s %s %.2f" % [a.aktuell, alt[3], _t]
				if not _funde.has(wo) or _funde[wo][0] < alt[1] - maxf(d, alt[2]):
					_funde[wo] = [alt[1] - maxf(d, alt[2]), n.name]
			_alt[n] = [punkte, d, alt[1] if alt.size() > 1 else 0.0, _vor]
		else:
			_alt[n] = [punkte, 0.0, 0.0, _vor]

func _bilanz() -> void:
	if _nr < 0:
		return
	print("%s  %s" % [_namen[_nr], " ".join(_gespielt)])
	for wo: String in _funde:
		print("   Sprung %4.1f cm  %s  (%s)" % [_funde[wo][0] * 100.0, wo, _funde[wo][1]])
	_fehler += _funde.size()
	_funde.clear()
	_gespielt.clear()
