class_name Nieserblende
extends CanvasLayer
## Das weiße Bild beim Großen Nieser. Hängt über der Spielszene und bleibt, während darunter die neue Welt entsteht.

signal klar                           # die neue Welt ist zu sehen

const WEISS := Color("fff6e6")
const MINDESTENS := 2.6               # so lange steht "Gesundheit."
const WORT_S := 5.2
const AUF_S := 3.2
const RING := [2.9, 5.6, 9.4]         # nur nach dem vierten Nieser: Bruno murmelt, tastet, schläft weiter

static var da: Nieserblende = null

var _flaeche: ColorRect
var _welle: ColorRect
var _wort: Label
var _uhr := -1.0                      # ab dem weißen Bild
var _neu_seit := -1
var _bilder := 0
var _bis := MINDESTENS

static func holen(baum: SceneTree) -> Nieserblende:
	if not is_instance_valid(da):
		da = Nieserblende.new()
		baum.root.add_child(da)
	return da

func _ready() -> void:
	layer = 90
	_welle = ColorRect.new()
	_welle.set_anchors_preset(Control.PRESET_FULL_RECT)
	_welle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://src/oberflaeche/druckwelle.gdshader")
	_welle.material = m
	_welle.visible = false
	add_child(_welle)
	_flaeche = ColorRect.new()
	_flaeche.color = Color(WEISS, 0.0)
	_flaeche.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flaeche.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flaeche)
	_wort = Stil.schrift("Gesundheit.", 64, Color("c98d6a"), true)
	_wort.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wort.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wort.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_wort.modulate.a = 0.0
	_wort.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_wort)
	Spiel.runde_neu.connect(_neue_welt)
	Netz.getrennt.connect(func(_g: String) -> void: _weg())

func weiss(anteil: float) -> void:
	if _uhr < 0.0:
		_flaeche.color.a = clampf(anteil, 0.0, 1.0)

## Druckwelle ab dem Knall: ein Ring läuft von der Nase übers Bild, alles zieht Streifen.
func welle(mitte: Vector2, her: float) -> void:
	_welle.visible = her >= 0.0 and _uhr < 0.0
	if _welle.visible:
		var m := _welle.material as ShaderMaterial
		m.set_shader_parameter("mitte", mitte)
		m.set_shader_parameter("her", her)
		m.set_shader_parameter("breit", _welle.size.x / maxf(1.0, _welle.size.y))

## Ganz weiß: ab jetzt läuft die Blende allein weiter. dunkel: nach dem Finale, da ist das Bild schon schwarz und niemand sagt Gesundheit.
## wort: Bei Bruno beginnt es nach dem Finale von vorn, dann steht das statt "Gesundheit." da.
func halten(dunkel := false, wort := "") -> void:
	if _uhr < 0.0:
		if dunkel:
			_flaeche.color = Color("0a0709")
			_wort.text = wort
			_wort.add_theme_font_size_override("font_size", 46)
		_bis = WORT_S if wort != "" else MINDESTENS
		_uhr = 0.0
		_welle.visible = false
		_flaeche.color.a = 1.0

## Beim Mitspieler kann die neue Welt einen Wimpernschlag vor dem Ende seines eigenen Niesers ankommen. Der alte wird dann
## abgebaut und ruft halten() nicht mehr, das Bild bliebe für immer weiß.
func _neue_welt(_hatschis: int) -> void:
	_neu_seit = 0
	halten()

func _weg() -> void:
	if da == self:
		da = null
	queue_free()

func _process(dt: float) -> void:
	if not Spiel.laeuft:
		_weg()
		return
	if _uhr < 0.0:
		return
	_uhr += minf(dt, 0.05)
	_wort.modulate.a = smoothstep(0.5, 1.3, _uhr) * (1.0 - smoothstep(_bis - 0.3, _bis + 0.5, _uhr))
	var bis := _bis
	if Spiel.stand.nieser == 4 and _bis == MINDESTENS and not Spiel.stand.bruno_fertig:
		bis = RING[2]
		_ring(dt)
	if _neu_seit >= 0:
		_neu_seit += 1
	if (_neu_seit > 12 and _uhr > bis) or _uhr > 25.0:
		_bilder += 1
		if _bilder == 1:
			klar.emit()
			Klang.spiele_flach("schnief", 1.0, 1.0)
		_flaeche.color.a = move_toward(_flaeche.color.a, 0.0, minf(dt, 0.05) / AUF_S)
		if _flaeche.color.a <= 0.0:
			_weg()

## „… der Ring …“ Zum ersten Mal wissen alle, worum es geht.
func _ring(dt: float) -> void:
	if _neu_seit < 0 or _uhr < MINDESTENS + 0.5:
		return
	if _uhr - minf(dt, 0.05) < RING[0] and _uhr >= RING[0]:
		Klang.spiele_flach("bruno_ring")
	var zwei: bool = _uhr > RING[1]
	_wort.text = "Er tastet über den Nachttisch. Da ist nichts." if zwei else "„… der Ring …“"
	_wort.add_theme_font_size_override("font_size", 40 if zwei else 64)
	var her: float = _uhr - (RING[1] if zwei else RING[0])
	var ende: float = RING[2] if zwei else RING[1]
	_wort.modulate.a = smoothstep(0.0, 0.7, her) * (1.0 - smoothstep(ende - 0.6, ende, _uhr))
