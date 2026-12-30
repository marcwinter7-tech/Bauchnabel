class_name Muehle
extends Node3D
## Die Fusselmühle: Trichter, Räder, Münzen und die Spieluhr. Rechnet kein Geld, zeigt nur, was Spiel bucht.

const HOEHE := 3.3       # Trichteröffnung über dem Boden
# Eigene kleine Melodie in Halbtönen über dem Grundton, zwei Teile zu 16 Tönen
const MELODIE: PackedInt32Array = [0, 7, 4, 7, 9, 7, 4, 2, 0, 4, 7, 12, 11, 7, 9, 7, 5, 9, 12, 9, 7, 4, 7, 2, 4, 5, 2, -1, 0, 4, 2, 0]
const ZWEITE: PackedInt32Array = [-12, -5, -12, -5, -7, -3, -8, -5, -12, -8, -5, 0, -5, -8, -7, -5]

var welt: Welt
var ruhe := Vector3.ZERO
var _modell: Node3D
var _raeder: Array[Node3D] = []

var _trichter: Node3D
var _tempo := 0.6
var _quetsch := Feder.new(320.0, 13.0)
var _ton := 0
var _summe := 0.0
var _summe_uhr := 0.0
var _zahl: Label3D
var _zahl_feder := Feder.new(300.0, 16.0)
var _muenz_uhr := 0.0
var _ton_uhr := 0.0
var _warteschlange := 0

func _ready() -> void:
	var pfad := "res://assets/modelle/muehle.glb"
	if ResourceLoader.exists(pfad):
		_modell = (load(pfad) as PackedScene).instantiate()
		for n in _modell.find_children("*", "Node3D", true, false):
			var name := (n as Node).name.to_lower()
			if name.begins_with("rad") or name.begins_with("schwungrad") or name.begins_with("zahnrad"):
				_raeder.append(n)
			elif name.begins_with("trichter") and _trichter == null:
				_trichter = n
	else:
		_platzhalter()
	add_child(_modell)
	_zahl = Label3D.new()
	_zahl.font = load("res://assets/schriften/anzeige.tres") if ResourceLoader.exists("res://assets/schriften/anzeige.tres") else null
	_zahl.font_size = 150
	_zahl.outline_size = 36
	_zahl.modulate = Color("ffd98a")
	_zahl.outline_modulate = Color("3a1a10")
	_zahl.pixel_size = 0.008
	_zahl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_zahl.no_depth_test = true
	_zahl.position = Vector3(0, HOEHE + 2.6, 0)
	_zahl.visible = false
	add_child(_zahl)
	Spiel.gutgeschrieben.connect(_gutschrift)

func _platzhalter() -> void:
	_modell = Node3D.new()
	Platzhalter.teil(_modell, Platzhalter.zylinder(1.3, 1.7, 2.0), Platzhalter.mat(Color("efe3cc")), Vector3(0, 1.0, 0))
	_trichter = Platzhalter.teil(_modell, Platzhalter.zylinder(2.5, 0.8, 1.4, 20), Platzhalter.mat(Color("c8913f"), 1.0, 0.3), Vector3(0, 2.6, 0))
	for s: float in [-1.0, 1.0]:
		var r := Platzhalter.teil(_modell, Platzhalter.zylinder(1.0, 1.0, 0.25, 10), Platzhalter.mat(Color("0f5c63")), Vector3(1.75 * s, 1.2, 0), Vector3(0, 0, PI / 2))
		_raeder.append(r)

func _gutschrift(betrag: float, menge: float, schwung: float) -> void:
	_summe = (_summe if _summe_uhr > 0.0 else 0.0) + betrag
	_summe_uhr = 1.1
	_zahl.text = "+" + Zahlen.geld(_summe)
	_zahl.visible = true
	_zahl_feder.stoss(Vector3(0, 2.4, 0))
	_quetsch.stoss(Vector3(0, -minf(1.2 + menge * 0.4, 3.0), 0))
	_warteschlange = mini(_warteschlange + 1, 3)
	if _muenz_uhr <= 0.0:
		_muenz_uhr = lerpf(0.16, 0.07, schwung)
		welt.effekte.zeigen("muenzen", ruhe + Vector3(0, 1.3, 1.5))
		Klang.spiele("muenze", global_position, randf_range(0.95, 1.1), 0.7)

func _spieluhr(schwung: float) -> void:
	var halb := MELODIE[_ton % MELODIE.size()]
	Klang.spiele("spieluhr", global_position + Vector3.UP * 2.0, pow(2.0, halb / 12.0), 0.8 + 0.2 * schwung)
	if schwung > 0.75 and _ton % 2 == 0:
		Klang.spiele("spieluhr", global_position + Vector3.UP * 2.0, pow(2.0, ZWEITE[(_ton / 2) % ZWEITE.size()] / 12.0), 0.7)
	_ton += 1

func _process(dt: float) -> void:
	position = ruhe + Vector3.UP * welt.gelaende.versatz(ruhe.x, ruhe.z)
	var schwung := Spiel.muehlenwerk.schwung
	_muenz_uhr -= dt
	_ton_uhr -= dt
	if _warteschlange > 0 and _ton_uhr <= 0.0:
		_warteschlange -= 1
		_ton_uhr = lerpf(0.17, 0.095, schwung)
		_spieluhr(schwung)
	var treffer := 1.0 if Spiel.muehlenwerk.seit_treffer < 0.4 else 0.0
	_tempo = lerpf(_tempo, 0.6 + 2.4 * treffer + 11.0 * schwung, 1.0 - exp(-dt * 2.5))
	for k in _raeder.size():
		_raeder[k].rotate_object_local(Vector3.UP, _tempo * dt * (1.0 if k % 2 == 0 else -1.6))
	var q := _quetsch.schritt(dt).y
	if _trichter:
		_trichter.scale = Vector3(1.0 - q * 0.35, 1.0 + q * 0.8, 1.0 - q * 0.35)
	_modell.position.y = sin(Time.get_ticks_msec() * 0.03) * 0.012 * schwung
	Klang.schleife("muehle", 0.25 + 0.6 * schwung if global_position.distance_to(welt.ich.position) < 30.0 else 0.0, 0.8 + 0.5 * schwung)
	_summe_uhr -= dt
	var g := 1.0 + _zahl_feder.schritt(dt).y
	_zahl.scale = Vector3.ONE * clampf(g, 0.6, 1.7)
	_zahl.modulate.a = clampf(_summe_uhr * 2.5 + 0.6, 0.0, 1.0)
	_zahl.outline_modulate.a = _zahl.modulate.a
	if _summe_uhr < -0.3:
		_zahl.visible = false
