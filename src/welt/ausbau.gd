class_name Ausbau
extends Node
## Macht Käufe im Lager sichtbar: Teile namens kauf_<id> oder kauf_<id>_<stufe> erscheinen erst mit dem Kauf.

const ABGESCHAFFT := ["haarkatapult"] # steckt noch im Modell der Hütte

var _teile: Array = []      # [Node3D, id, Stufe, Zielgröße, Feder oder null]

func _ready() -> void:
	Spiel.werte_geaendert.connect(func() -> void: _abgleichen(true))
	Spiel.stand_ersetzt.connect(func() -> void: _abgleichen(false))

func aufnehmen(modell: Node) -> void:
	for n: Node in modell.find_children("kauf_*", "Node3D", true, false):
		var t := str(n.name).trim_prefix("kauf_")
		var stufe := 1
		var ende := t.get_slice("_", t.get_slice_count("_") - 1)
		if not Spiel.bal.nach_id.has(t) and ende.is_valid_int():
			stufe = int(ende)
			t = t.left(t.length() - ende.length() - 1)
		if Spiel.bal.nach_id.has(t):
			_teile.append([n, t, stufe, (n as Node3D).scale, null])
		else:
			(n as Node3D).visible = false
			if t not in ABGESCHAFFT:
				push_warning("Ausbau: unbekannter Kauf im Modell: " + str(n.name))
	_abgleichen(false)

func _abgleichen(mit_schwung: bool) -> void:
	for t: Array in _teile:
		var n: Node3D = t[0]
		var da := Kaeufe.stufe(Spiel.stand, t[1]) >= int(t[2])
		if da and not n.visible and mit_schwung:
			var f := Feder.new(210.0, 11.0)
			f.x = Vector3.ONE * -1.0
			t[4] = f
		n.visible = da
		if not mit_schwung:
			n.scale = t[3]

func _process(dt: float) -> void:
	for t: Array in _teile:
		if t[4] != null:
			var f: Feder = t[4]
			(t[0] as Node3D).scale = (t[3] as Vector3) * maxf(0.02, 1.0 + f.schritt(dt).x)
			if f.x.length() + f.v.length() < 0.004:
				(t[0] as Node3D).scale = t[3]
				t[4] = null
