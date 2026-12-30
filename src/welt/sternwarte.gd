class_name Sternwarte
extends Node3D
## Die Sternwarte im Lager, nach Schicht 9: Durch das Fernrohr sieht man Brunos Zimmer. Der Wecker geht wirklich.
## Gehört zu lagerausbau.gd. Schauen kann jeder für sich, mehrere stellen sich nacheinander an.

const NAH := 1.7
const START_UHR := 6.0                 # so spät war es, als der Putztrupp anfing. Ab da läuft die echte Spielzeit
const ANFANG := Vector2(0.66, 0.62)    # beim ersten Blick sieht man Wecker und Foto
## Worauf man schaut: [Stelle im Bild, Umkreis, was darunter steht]
const DINGE := [
	[Vector2(0.589, 0.616), 0.13, "Brunos Wecker. Er geht richtig."],
	[Vector2(0.72, 0.42), 0.15, "Bruno und seine Braut."],
	[Vector2(0.78, 0.74), 0.08, "Eine Ringschachtel. Sie ist leer."],
	[Vector2(0.27, 0.40), 0.24, "Der gute Anzug. Frisch gebügelt."],
]

var welt: Welt
var haus: Node3D
var schaut := false

var _auge: Node3D
var _kuppel: Node3D
var _rohr: Node3D
var _bogen: MultiMeshInstance3D
var _glas: ColorRect
var _zeile: Label
var _auf := 0.0
var _blick := ANFANG
var _zoom := 1.0
var _zoom_soll := 1.0
var _dreht := 0.0
var _wohin := Vector2.ZERO             # so stand man vorher
var _gesehen := {}
var _satz := -1
var _satz_da := 0.0

func aufbauen() -> void:
	_auge = haus.find_child("Fernrohr", true, false)
	_kuppel = haus.find_child("Kuppel", true, false)
	_rohr = haus.find_child("Rohr", true, false)
	var o: Vector2 = Lagerausbau.TEILE["sternwarte"][0]
	_bogen = Look.lager_regenbogen(self, o, func(x: float, z: float) -> float: return welt.gelaende.hoehe(x, z))

func nah(p: Vector3) -> bool:
	return p.y > Gelaende.LIPPE and Vector2(p.x - _auge.global_position.x, p.z - _auge.global_position.z).length() < NAH

func benutzen() -> void:
	if schaut:
		_fertig()
		return
	schaut = true
	_wohin = Vector2(welt.ich.gier, welt.ich.nick)
	_blick = ANFANG
	_zoom = 1.0
	_zoom_soll = 1.0
	_satz = -1
	_glas_holen()
	Klang.spiele_flach("harke_haken", 1.5, 0.5)
	welt.ich.fuehren(_kamera)

func _fertig() -> void:
	schaut = false
	welt.ich.loslassen()
	welt.ich.gebunden = false
	welt.ich.gier = _wohin.x
	welt.ich.nick = _wohin.y
	Klang.spiele_flach("harke_haken", 1.3, 0.4)

func _glas_holen() -> void:
	if _glas:
		return
	var ebene := CanvasLayer.new()
	ebene.layer = 40
	add_child(ebene)
	_glas = Look.fernrohr_bauen(ebene, START_UHR)
	_zeile = Stil.schrift("", 30, Color("ffe6b8"), true)
	_zeile.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_zeile.offset_top = -92.0
	_zeile.offset_bottom = -40.0
	_zeile.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zeile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ebene.add_child(_zeile)

static func uhrzeit(spielzeit: float) -> float:
	return fposmod(START_UHR + spielzeit / 3600.0, 12.0)

## Das Auge gleitet ans Okular, dann öffnet sich das Bild.
func _kamera(dt: float, k: Camera3D) -> void:
	k.global_transform = k.global_transform.interpolate_with(_auge.global_transform.orthonormalized(), 1.0 - exp(-dt * 9.0))

func _process(dt: float) -> void:
	_bogen.visible = welt.nacht.dunkel() < 0.5 and not welt.ich.im_nabel()
	if _kuppel: # sie folgt ganz langsam dem Tag
		_kuppel.rotation.y = 0.35 * sin(Spiel.stand.spielzeit * 0.01)
	if schaut:
		welt.ich.gebunden = true
		if welt.anfall.laeuft:
			_fertig()
	_auf = move_toward(_auf, 1.0 if schaut else 0.0, dt * (1.6 if schaut else 4.0))
	if _glas == null:
		return
	_glas.visible = _auf > 0.01
	_zeile.visible = _glas.visible
	if not _glas.visible:
		return
	if schaut:
		_schauen(dt)
	var m := _glas.material as ShaderMaterial
	var hier := _blick + Vector2(sin(Spiel.stand.spielzeit * 0.9), cos(Spiel.stand.spielzeit * 1.3)) * 0.003
	m.set_shader_parameter("blick", hier.clamp(Vector2.ZERO, Vector2.ONE))
	m.set_shader_parameter("zoom", _zoom)
	m.set_shader_parameter("scharf", clampf(1.0 - _dreht, 0.0, 1.0) * smoothstep(0.35, 1.0, _auf))
	m.set_shader_parameter("auf", smoothstep(0.35, 1.0, _auf))
	m.set_shader_parameter("uhrzeit", uhrzeit(Spiel.stand.spielzeit))
	_glas.modulate.a = smoothstep(0.0, 0.35, _auf)

func _schauen(dt: float) -> void:
	var st := welt.ich.steuerung
	_blick = (_blick + Vector2(-st.dreh.x, -st.dreh.y) * 0.55 / _zoom).clamp(Vector2.ZERO, Vector2.ONE)
	if st.werkzeug in [3, 4]: # Mausrad dreht am Ring, kurz ist alles unscharf
		_zoom_soll = clampf(_zoom_soll * (1.25 if st.werkzeug == 3 else 0.8), 1.0, 3.0)
		_dreht = 0.8
		Klang.spiele_flach("barometer_klick", 1.4, 0.5)
	_zoom = lerpf(_zoom, _zoom_soll, 1.0 - exp(-dt * 6.0))
	_dreht = move_toward(_dreht, 0.0, dt * 1.7)
	var mitte := _mitte()
	var neu := -1
	for i in DINGE.size():
		if mitte.distance_to(DINGE[i][0]) < float(DINGE[i][1]):
			neu = i
			break
	if neu != _satz:
		_satz_da = move_toward(_satz_da, 0.0, dt * 4.0)
		if _satz_da <= 0.0:
			_satz = neu
	else:
		_satz_da = move_toward(_satz_da, 1.0 if neu >= 0 else 0.0, dt * 2.5)
	if _satz >= 0:
		_gesehen[_satz] = true
		_zeile.text = DINGE[_satz][2]
	elif _gesehen.size() == DINGE.size():
		_zeile.text = "Heute ist die Hochzeit. Und ihm fehlt der Ring."
		_satz_da = 1.0
	_zeile.modulate.a = _satz_da * _auf

## Bildstelle in der Mitte des Glases, gerechnet wie im Shader
func _mitte() -> Vector2:
	var e := Vector2(0.5 / 1.543, 0.5) * 0.98 / _zoom
	return e + (Vector2.ONE - e * 2.0) * _blick

func aufforderung() -> String:
	return "Maus: umschauen   Mausrad: näher heran   E: fertig" if schaut else "E: Durchs Fernrohr schauen"
