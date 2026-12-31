extends Node
## Messspur von Brunos Hand oder dem Blick beim Großen Nieser: Wo ruckt etwas von einem Bild aufs nächste?
## godot --headless --path . --fixed-fps 60 res://tests/handfolge.tscn -- was=finger|nieser [schicht=2] [halten=1]

var welt: Welt
var _was := "finger"
var _halten := false
var _an := false
var _uhr := 0.0
var _t := 0.0
var _alt: Array = []                   # die letzten drei Bilder
var _liste: Array = []

func _ready() -> void:
	var nr := 2
	for a in OS.get_cmdline_user_args():
		if a.begins_with("was="):
			_was = a.trim_prefix("was=")
		elif a.begins_with("schicht="):
			nr = int(a.trim_prefix("schicht="))
		elif a == "halten=1":
			_halten = true
	Steuerung.tasten_anlegen()
	Spiel.speichern_erlaubt = false
	Spiel.neues_spiel(98)
	Ausgangsstand.setzen(nr)
	var sz := (load("res://src/oberflaeche/spielszene.tscn") as PackedScene).instantiate()
	welt = sz.get_node("Welt")
	welt.autospieler = self
	add_child(sz)
	process_priority = 1000

func schritt(_dt: float) -> void:
	welt.ich.steuerung.benutzen = _halten and _an and welt.anfall.t > 5.2

func _process(dt: float) -> void:
	if welt.ich == null or welt.schichtwelt == null:
		return
	_uhr += dt
	if not _an:
		if _uhr < 2.0:
			return
		_an = true
		if _was == "finger":
			welt.schichtwelt.finger.starten()
		else:
			welt.ich.ort = Vector3(-3.4, welt.gelaende.hoehe(-3.4, 31.0), 31.0)
			Spiel.nieser_beginnt.emit()
		return
	_t += dt
	var jetzt: Array
	if _was == "finger":
		var b: Hand = welt.schichtwelt.finger._bild
		if b == null or not b.visible:
			_ende()
			return
		var z := b.transform * b.glied(2)
		jetzt = [["Kuppe m", z * Hand.KUPPE, 0.12], ["Handgelenk m", b.transform * Hand.HANDGELENK, 0.25], ["Drehung Grad", b.basis.get_euler() * 57.3, 0.6], ["Gelenke Grad", b.beuge * 57.3, 2.0], ["Arm Grad", Vector3(b.gelenk, b.faust, b.daumen) * 57.3, 0.6]]
	else:
		if not welt.anfall.laeuft or welt.anfall.t > Niesanfall.ENDE - 0.1:
			_ende()
			return
		_t = welt.anfall.t
		var k := welt.ich.kamera
		var b := k.global_basis
		jetzt = [["Blick m", k.global_position, 0.04], ["Blick Grad", -b.z * 57.3, 0.5], ["Neigung Grad", b.x * 57.3, 0.5], ["Sichtfeld Grad", Vector3(k.fov, 0, 0), 0.4], ["Bauch m", Vector3(welt.gelaende.luft, 0, 0), 0.03]]
	_alt.append(jetzt)
	if _alt.size() < 4:
		return
	for i in jetzt.size(): # Ruck: Der Schritt passt weder zum vorigen noch zum nächsten
		var a: Vector3 = _alt[1][i][1] - _alt[0][i][1]
		var m: Vector3 = _alt[2][i][1] - _alt[1][i][1]
		var n: Vector3 = _alt[3][i][1] - _alt[2][i][1]
		var ruck := minf((m - a).length(), (m - n).length()) if true else 0.0
		var knick := (m - a).length()
		if ruck > jetzt[i][2] or knick > jetzt[i][2] * 3.0:
			_liste.append([_t - dt, jetzt[i][0], ruck, knick])
	_alt.pop_front()

func _ende() -> void:
	for l: Array in _liste:
		print("%6.2f s  %-15s Sprung %6.2f  Knick %6.2f" % l)
	print("HANDFOLGE fertig, %d Stellen" % _liste.size())
	set_process(false)
	get_tree().quit()
