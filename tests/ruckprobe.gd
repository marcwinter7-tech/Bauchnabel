extends Node
## Sucht ruckartige Bewegungen: startet eine andere Prüfung und schaut dabei jeder Figur, jedem Tier und jeder Maschine mit Bewegungen zu.
## Gemeldet werden harte Schnitte (Haltung springt von einem Bild aufs nächste), Figuren, die herumspringen oder sich schlagartig drehen,
## und Bewegungen, die stehen bleiben, obwohl die Figur weiterläuft.
## godot --headless --path . --fixed-fps 60 res://tests/ruckprobe.tscn -- probe=durchspielen schicht=6 sekunden=240

const DREH := 0.22                    # Bogenmaß in einem Bild über das hinaus, was davor und danach war
const WEG := 0.05                     # dasselbe in Metern, für Teile einer Figur

class Beob:
	var ap: AnimationPlayer
	var figur: Node3D
	var name := ""
	var teile: Array[Node3D] = []
	var alt: Array = []                # je Teil: letzter Transform, letzter und vorletzter Schritt (Drehung, Weg)
	var ganz: Array = []
	var jetzt := ""
	var war := ""
	var sicht := 0
	var steht := 0.0
	var gross := 1.0

var _b: Dictionary = {}
var _uhr := 0.0
var _t := 0.0
var _funde: Dictionary = {}

func _ready() -> void:
	process_priority = 2000 # nach allen anderen
	var probe := "durchspielen"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("probe="):
			probe = a.trim_prefix("probe=")
	(func() -> void: get_tree().root.add_child((load("res://tests/%s.tscn" % probe) as PackedScene).instantiate())).call_deferred()

func _process(dt: float) -> void:
	_t += dt
	_uhr -= dt
	if _uhr <= 0.0:
		_uhr = 0.5
		for ap: AnimationPlayer in get_tree().root.find_children("*", "AnimationPlayer", true, false):
			if not _b.has(ap):
				_neu(ap)
	for ap: Variant in _b.keys():
		if not is_instance_valid(ap):
			_b.erase(ap)
		else:
			_schauen(_b[ap], dt)

func _neu(ap: AnimationPlayer) -> void:
	var b := Beob.new()
	b.ap = ap
	var w := ap.get_node_or_null(ap.root_node)
	b.figur = w as Node3D
	_b[ap] = b
	if b.figur == null:
		return
	var o: Node = w
	while o and o.scene_file_path == "" and o != get_tree().root:
		o = o.get_parent()
	b.name = o.scene_file_path.get_file().get_basename() if o and o.scene_file_path != "" else String(w.name)
	var schon := {}
	for a in ap.get_animation_list():
		var an := ap.get_animation(a)
		for i in an.get_track_count():
			var n := w.get_node_or_null(NodePath(an.track_get_path(i).get_concatenated_names())) as Node3D
			if n and not schon.has(n) and not n is Skeleton3D:
				schon[n] = true
				b.teile.append(n)
				b.alt.append([n.transform, 0.0, 0.0, 0.0, 0.0])

func _schauen(b: Beob, dt: float) -> void:
	if b.figur == null or not is_instance_valid(b.figur) or not b.figur.is_visible_in_tree():
		b.sicht = 0
		return
	b.sicht += 1
	var name := String(b.ap.current_animation)
	if name != b.jetzt:
		b.war = b.jetzt
		b.jetzt = name
	for i in b.teile.size():
		var n := b.teile[i]
		if is_instance_valid(n):
			_vergleich(b, b.alt[i], n.transform, "%s: %s nach %s" % [b.name, b.war if b.war != "" else "(steht)", b.jetzt if b.jetzt != "" else "(steht)"], String(n.name), WEG)
	var g := b.figur.global_transform
	if b.ganz.is_empty():
		b.ganz = [g, 0.0, 0.0, 0.0, 0.0]
	var vorher: Vector3 = (b.ganz[0] as Transform3D).origin
	_vergleich(b, b.ganz, g, "%s: ganze Figur springt (%s)" % [b.name, b.jetzt], "", 0.35)
	var schnell := Vector2(vorher.x - g.origin.x, vorher.z - g.origin.z).length() / maxf(dt, 0.001) # auf und ab geht es mit dem Bauch
	b.steht = b.steht + dt if schnell > 0.8 and not b.ap.is_playing() else 0.0
	if b.steht > 0.5:
		_merken("%s: gleitet erstarrt durch die Welt (zuletzt %s)" % [b.name, b.ap.assigned_animation], b.steht, "")

func _vergleich(b: Beob, a: Array, jetzt: Transform3D, was: String, teil: String, weg_grenze: float) -> void:
	var alt: Transform3D = a[0]
	if alt == jetzt and a[1] == 0.0 and a[2] == 0.0:
		return
	var d := 0.0
	var gr := minf(alt.basis.get_scale().abs().x, jetzt.basis.get_scale().abs().x)
	if gr > 0.05:
		d = Quaternion(alt.basis.orthonormalized()).angle_to(Quaternion(jetzt.basis.orthonormalized()))
	var w := alt.origin.distance_to(jetzt.origin) if gr > 0.05 else 0.0
	if b.sicht > 3:
		if a[1] - maxf(d, a[3]) > DREH:
			_merken(was, rad_to_deg(a[1] - maxf(d, a[3])), teil + " Grad")
		if a[2] - maxf(w, a[4]) > weg_grenze:
			_merken(was, (a[2] - maxf(w, a[4])) * 100.0, teil + " cm")
	a[3] = a[1]; a[4] = a[2]; a[1] = d; a[2] = w; a[0] = jetzt

func _merken(was: String, wie: float, wo: String) -> void:
	if not _funde.has(was):
		_funde[was] = [0, 0.0, "", _t]
	_funde[was][0] += 1
	if wie > _funde[was][1]:
		_funde[was][1] = wie
		_funde[was][2] = wo
		_funde[was][3] = _t

func _exit_tree() -> void:
	var namen := _funde.keys()
	namen.sort()
	for n: String in namen:
		print("RUCK %4dx  höchstens %6.1f %-26s %s  bei %.1f s" % [_funde[n][0], _funde[n][1], _funde[n][2], n, _funde[n][3]])
	print("RUCKPROBE fertig, %d Arten" % _funde.size())
