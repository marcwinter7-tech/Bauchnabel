extends Node
## Auftrag „Wir ziehen um!“: Von überall in der Milbenstadt muss das Klavier dem Spieler nachkommen, auch um oder über Häuser.
## godot --headless --path . res://tests/klavier.tscn
var welt: Welt
var n := 0
func _ready() -> void:
	Steuerung.tasten_anlegen(); Spiel.neues_spiel(97); Ausgangsstand.setzen(7); Spiel.speichern_erlaubt = false
	var s := (load("res://src/oberflaeche/spielszene.tscn") as PackedScene).instantiate()
	welt = s.get_node("Welt"); welt.autospieler = self; add_child(s)
func _process(_dt: float) -> void:
	n += 1
	if n != 60: return
	set_process(false)
	var b := welt.schichtwelt.brett
	var plan: Array = Look.stadtplan()
	seed(5)
	var gut := 0; var zeiten := []
	for v in 200:
		var o := b._freier_ort(4.0, 6.6) if v % 2 == 0 else b._freier_ort(10.6, 12.6)
		var q := Vector3.ZERO
		for k in 100: # der Spieler steht irgendwo 5 bis 8,5 m daneben, vor den Häusern
			var a := randf() * TAU; var r: float = [6.0, 10.4, 14.1][randi() % 3]
			q = Vector3(sin(a) * r, 0, cos(a) * r); q.y = b._hoch(q.x, q.z)
			var d := Vector2(q.x - o.x, q.z - o.z).length()
			if d > 5.0 and d < 8.5 and absf(q.y - o.y) < 5.0: break
		welt.ich.ort = q
		var z := {"nr": 900 + v, "art": "umzug", "fort": 0.0, "ort": o, "ziel": Vector3(0, 0, 900)}
		var t := 0.0
		while t < 30.0 and Vector2(z["ort"].x - q.x, z["ort"].z - q.z).length() > 2.7:
			b._klavier(z, 1.0 / 30); t += 1.0 / 30
		if t < 30.0: gut += 1; zeiten.append(t)
		else: print("HÄNGT ", o, " Spieler ", q, " jetzt ", z)
	zeiten.sort()
	print("KLAVIER %d von 200 kommen an, Mitte %.1f s, längste %.1f s" % [gut, zeiten[zeiten.size() / 2], zeiten[-1]])
	get_tree().quit(0 if gut == 200 else 1)
