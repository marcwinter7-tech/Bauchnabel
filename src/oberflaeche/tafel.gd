class_name Tafel
extends CanvasLayer
## Der Skilltree: ein Stück Filz, auf das Knöpfe genäht werden, geformt wie der Nabel von oben.
## Öffnet mit Tab überall und an den Orten im Lager: oeffnen("muehle") fährt gleich zum Zweig.
## Regeln und Preise stehen in Kaeufe, Lage der Knöpfe in tafel_lage.gd, das Aussehen in tafel_brett.gd.

signal geschlossen

const ZWEIGE: Array[String] = ["sauger", "werkzeuge", "muehle", "bewegung", "milben", "riese", "funde"]
const E := TafelBrett.E
const LEISTE := 176.0          # Breite der Garnrollen links
const HILFE := "Halten: annähen\nZiehen: verschieben\nMausrad: Zoom\nTab: zurück"   # später reicht die letzte Zeile
const ZOOM_MAX := 150.0
const ZOOM_NAH := 56.0

var _wurzel: Control
var _grund: ColorRect
var _mat: ShaderMaterial
var _welt: Node2D
var _bretter: Dictionary = {}
var _brett: TafelBrett
var _schilder: Control
var _zettel: TafelZettel
var _zettel_seite := Vector2.ZERO   # auf welcher Seite des Knopfes er liegt
var _zettel_neu := 0
var _dunkles_schild := StyleBoxFlat.new()
var _runde_marke := StyleBoxFlat.new()
var _angebot: Filzstueck      # Schild unter dem Geld, solange es Rabatt gibt
var _angebot_text: Label
var _angebot_uhr := 0.0
static var _frisch_geniest: Spielstand   # diesem Stand fehlt noch der erste Blick nach dem Nieser
var _geld: Label
var _titel: Label
var _untertitel: Label
var _spulen: VBoxContainer
var _leiste: Filzstueck
var _riesen: HBoxContainer
var _hilfe: Label

var _ort := Vector2.ZERO      # Blickpunkt in Tafel-Einheiten
var _zoom := 60.0             # Bildpunkte je Einheit
var _ziel_ort := Vector2.ZERO
var _ziel_zoom := 60.0
var _zieht := false
var _zieh_weg := 0.0
var _aktiv: TafelKnopf
var _halten_taste := false
var _zeigt := 0.0
var _geld_gezeigt := 0.0
var _gezeigt: Dictionary = {}  # Brett -> zuletzt gezeigte Schicht
var _tasten := false           # Auswahl kommt von Tasten, nicht von der Maus
var _blende: Tween

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	set_process(false)
	_wurzel = Control.new()
	_wurzel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wurzel.mouse_filter = Control.MOUSE_FILTER_STOP
	_wurzel.gui_input.connect(_eingabe)
	add_child(_wurzel)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://src/oberflaeche/tafel_grund.gdshader")
	_mat.set_shader_parameter("filz", load("res://assets/tafel/filz.png"))
	_grund = ColorRect.new()
	_grund.material = _mat
	_grund.set_anchors_preset(Control.PRESET_FULL_RECT)
	_grund.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wurzel.add_child(_grund)
	_welt = Node2D.new()
	_wurzel.add_child(_welt)
	_schilder = Control.new()
	_schilder.set_anchors_preset(Control.PRESET_FULL_RECT)
	_schilder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_schilder.draw.connect(_schilder_malen)
	_wurzel.add_child(_schilder)
	_dunkles_schild.bg_color = Color("2b1220")
	_dunkles_schild.set_corner_radius_all(9)
	_runde_marke.shadow_color = Color(0, 0, 0, 0.45)
	_runde_marke.shadow_size = 3
	_runde_marke.shadow_offset = Vector2(1, 2)
	_rahmen_bauen()
	Spiel.runde_neu.connect(func(n: int) -> void: _frisch_geniest = Spiel.stand if n > 0 else null)
	Spiel.zurueckgekauft.connect(_zurueckgekauft)
	_zettel = TafelZettel.bauen()
	_zettel.visible = false
	_wurzel.add_child(_zettel)
	Spiel.geld_geaendert.connect(func(_n: float, _d: float) -> void: auffrischen())
	Spiel.werte_geaendert.connect(auffrischen)
	Spiel.gekauft.connect(_gekauft)
	Spiel.stand_ersetzt.connect(func() -> void:
		_gezeigt.clear()
		if visible: _brett_waehlen(_bestes_brett(), true))

func _rahmen_bauen() -> void:
	var links := Filzstueck.neu(Color("164e57"), 24.0, Vector4(30, 14, 34, 18))
	links.position = Vector2(34, 30)
	links.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wurzel.add_child(links)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -4)
	links.add_child(v)
	_titel = Stil.schrift("", 38, Stil.CREME, true)
	v.add_child(_titel)
	_untertitel = Stil.schrift("", 24, Color("f2c79a"))
	v.add_child(_untertitel)
	_riesen = HBoxContainer.new()
	_riesen.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_riesen.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_riesen.offset_right = -40; _riesen.offset_left = -40; _riesen.offset_top = 150
	_riesen.add_theme_constant_override("separation", 14)
	_wurzel.add_child(_riesen)
	var rechts := Filzstueck.neu(Color("b8432a"), 24.0, Vector4(34, 14, 34, 20))
	rechts.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	rechts.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	rechts.offset_right = -34; rechts.offset_left = -34; rechts.offset_top = 30
	rechts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wurzel.add_child(rechts)
	_geld = Stil.schrift("", 50, Color("ffe2a0"), true)
	rechts.add_child(_geld)
	_angebot = Filzstueck.neu(Color("d3361f"), 20.0, Vector4(22, 8, 22, 12))
	_angebot.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_angebot.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_angebot.offset_right = -34; _angebot.offset_left = -34; _angebot.offset_top = 142
	_angebot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_angebot_text = Stil.schrift("", 26, Color("fff3d6"), true)
	_angebot.add_child(_angebot_text)
	_wurzel.add_child(_angebot)
	_leiste = Filzstueck.neu(Color("123f47"), 24.0, Vector4(12, 18, 12, 14))
	_leiste.position = Vector2(34, 150)
	_wurzel.add_child(_leiste)
	_spulen = VBoxContainer.new()
	_spulen.add_theme_constant_override("separation", 0)
	_leiste.add_child(_spulen)
	for z in ZWEIGE:
		var s := TafelSpule.new()
		s.zweig = z
		s.pressed.connect(func() -> void: zum_zweig(z))
		_spulen.add_child(s)
	var unten := Filzstueck.neu(Color("123f47"), 18.0, Vector4(24, 14, 26, 16))
	unten.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	unten.grow_vertical = Control.GROW_DIRECTION_BEGIN
	unten.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	unten.offset_right = -34; unten.offset_left = -34; unten.offset_bottom = -20; unten.offset_top = -20
	unten.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wurzel.add_child(unten)
	_hilfe = Stil.schrift(HILFE, 23, Color(Stil.CREME, 0.9))
	unten.add_child(_hilfe)

# ---------- Öffnen und Schließen ----------

func umschalten() -> void:
	if visible: schliessen()
	else: oeffnen()

func oeffnen(zweig := "") -> void:
	if visible and zweig != "":
		zum_zweig(zweig)
		return
	visible = true
	set_process(true)
	_zieht = false
	_halten_taste = false
	_waehlen(null)
	_geld_gezeigt = Spiel.stand.geld
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Klang.spiele_flach("tafel_auf")
	_brett_waehlen(_bestes_brett(), true)
	_abfallen_zeigen()
	if zweig != "":
		zum_zweig(zweig)
		_ort = _ziel_ort
	_wurzel.modulate.a = 0.0
	_zoom = _ziel_zoom * 0.86
	if _blende:
		_blende.kill()
	_blende = create_tween()
	_blende.tween_property(_wurzel, "modulate:a", 1.0, 0.16)
	# Die 3D-Welt ist verdeckt, sie muss nicht mitgezeichnet werden
	_blende.tween_callback(func() -> void: get_viewport().disable_3d = true)

func schliessen() -> void:
	if not visible:
		return
	if _blende:
		_blende.kill()
	get_viewport().disable_3d = false
	_loslassen()
	visible = false
	set_process(false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Klang.spiele_flach("tafel_zu")
	geschlossen.emit()

func _exit_tree() -> void:
	if get_viewport():
		get_viewport().disable_3d = false

# ---------- Bretter ----------

func _brett_von(nr: int) -> TafelBrett:
	if not _bretter.has(nr):
		var b := TafelBrett.neu(nr, _mat)
		b.visible = false
		_welt.add_child(b)
		for k: TafelKnopf in b.knoepfe.values():
			k.fertig_genaeht.connect(func(x: TafelKnopf) -> void: Spiel.kaufen(x.id))
			k.stich_gesetzt.connect(func(x: TafelKnopf, n: int) -> void:
				Klang.spiele_flach("naht_stich", [1.0, 1.122, 1.26, 1.498][clampi(n - 1, 0, 3)] * minf(1.0 + 0.06 * (x.tempo - 1.0), 1.5))
				b.delle(x.position, 0.28))
			k.abgerissen.connect(func(x: TafelKnopf) -> void:
				Klang.spiele_flach("naht_auf", 0.8 + 0.3 * randf())
				_flusen(x.position, Color("f1e4c8"))
				b.delle(x.position, 0.5))
			k.aufgetrennt.connect(func(_x: TafelKnopf) -> void: Klang.spiele_flach("naht_auf"))
		_bretter[nr] = b
	return _bretter[nr]

func _bestes_brett() -> int:
	var nr := 1
	for u in Spiel.bal.upgrades:
		if int(u["schicht"]) <= Spiel.stand.tiefste:
			nr = maxi(nr, int(u["tafel"]["brett"]))
	return nr

func _brett_waehlen(nr: int, springen: bool) -> void:
	for b: TafelBrett in _bretter.values():
		b.visible = false
		b.set_process(false)
	_brett = _brett_von(nr)
	_brett.visible = true
	_brett.set_process(true)
	_loslassen()
	var schicht := maxi(_brett.lage.offen(Spiel.stand.tiefste), _brett.lage.schichten[0])
	var alt := int(_gezeigt.get(nr, schicht))
	_gezeigt[nr] = schicht
	_brett.auffrischen()
	if alt < schicht:
		_brett.durchbruch(alt, schicht)
	else:
		_brett.schicht_setzen(schicht)
		_brett.fussel_legen()
	var ziel := _naechster_kauf("")
	_ziel_zoom = _grundzoom()
	_ziel_ort = ziel.position / E if ziel else Vector2.ZERO
	if springen:
		_ziel_ort = _begrenzt(_ziel_ort, _ziel_zoom)
		_ort = _ziel_ort
		_zoom = _ziel_zoom
	_kopf_auffrischen()
	_spulen_auffrischen()

func _kopf_auffrischen() -> void:
	var name: String = TafelBrett.NAMEN[_brett.lage.brett]
	_titel.text = ("%ss Nabel" % name) if _brett.lage.brett < 3 else "Der größte Nabel"
	var s: int = clampi(Spiel.stand.tiefste, _brett.lage.schichten[0], _brett.lage.schichten[-1])
	var sname := ""
	for d: Dictionary in Spiel.bal.roh.get("schichten", []):
		if int(d["nr"]) == s:
			sname = d["name"]
	var genaeht := 0
	var ab := 0
	for k: TafelKnopf in _brett.knoepfe.values():
		if k.stufe > 0: genaeht += 1
		elif k.ist_abgefallen(): ab += 1
	_untertitel.text = "Schicht %d: %s  ·  %d %s angenäht" % [s, sname, genaeht, "Knopf" if genaeht == 1 else "Knöpfe"]
	if ab > 0:
		_untertitel.text = "Schicht %d: %s\n%d %s angenäht, %d abgefallen" % [s, sname, genaeht, "Knopf" if genaeht == 1 else "Knöpfe", ab]
	_leiste.position.y = 180.0 if ab > 0 else 150.0
	_rabatt_auffrischen()
	_hilfe.text = HILFE if Spiel.stand.stufen.size() < 12 else "Tab: zurück"
	(_hilfe.get_parent() as Control).reset_size()
	var hoechstes := _bestes_brett()
	if _riesen.get_child_count() != (hoechstes if hoechstes > 1 else 0):
		for c in _riesen.get_children(): c.queue_free()
		if hoechstes > 1:
			for i in range(1, hoechstes + 1):
				var b := Stil.knopf(TafelBrett.NAMEN[i], 24, Color("1c5a62"))
				b.focus_mode = Control.FOCUS_NONE
				b.pressed.connect(func() -> void: _brett_waehlen(i, true))
				_riesen.add_child(b)

func _rabatt_auffrischen() -> void:
	var rabatt := 1.0 - Kaeufe.angebot(Spiel.bal, Spiel.stand)
	_angebot.visible = rabatt > 0.05
	_angebot_text.text = "Sonderangebot: −%d % auf neue Knöpfe".replace(" % ", " %% ") % mini(99, int(rabatt * 100.0))
	_angebot.reset_size()
	_riesen.offset_top = 210.0 if _angebot.visible else 150.0

func _spulen_auffrischen() -> void:
	var zahl: Dictionary = {}
	var gibt: Dictionary = {}
	for k: TafelKnopf in _brett.knoepfe.values():
		if k.visible: gibt[k.u["zweig"]] = true
		if k.ist_kaufbar(): zahl[k.u["zweig"]] = int(zahl.get(k.u["zweig"], 0)) + 1
	for s: TafelSpule in _spulen.get_children():
		s.setzen(int(zahl.get(s.zweig, 0)), gibt.has(s.zweig))
	_leiste.reset_size.call_deferred()

func auffrischen() -> void:
	if not visible or _brett == null:
		return
	_brett.auffrischen(true)
	_kopf_auffrischen()
	_spulen_auffrischen()
	if _aktiv:
		if _aktiv.visible: _zettel.zeigen(_aktiv)
		else: _waehlen(null)

func _gekauft(id: String, _stufe: int) -> void:
	if not visible or _brett == null or not _brett.knoepfe.has(id):
		return
	var k: TafelKnopf = _brett.knoepfe[id]
	k.festziehen()
	k.tempo = minf(k.tempo * 1.25, 4.0) if k.halten else 1.0
	_brett.delle(k.position, 1.0)
	_flusen(k.position, k.garn)
	Klang.spiele_flach("naht_fest")
	Klang.spiele_flach("kauf")

## "Alles zurückkaufen": Was wieder da ist, schnalzt der Reihe nach fest.
func _zurueckgekauft(_anzahl: int) -> void:
	if not visible or _brett == null:
		return
	auffrischen()
	var nr := 0
	for k: TafelKnopf in _brett.knoepfe.values():
		if k.mehrfach and k.visible and k.stufe > 0:
			k.festziehen_nach(nr * 0.09)
			nr += 1

## Der erste Blick auf die Tafel nach dem Nieser: Die Stufenknöpfe reißen ab, das Können bleibt.
func _abfallen_zeigen() -> void:
	if _frisch_geniest != Spiel.stand:
		return
	_frisch_geniest = null
	var nr := 0
	for k: TafelKnopf in _brett.knoepfe.values():
		if k.visible and k.ist_abgefallen():
			k.abfallen_nach(0.7 + nr * 0.13)
			nr += 1

func _flusen(ort: Vector2, garn: Color) -> void:
	var p := CPUParticles2D.new()
	p.texture = TafelKnopf.bild("flocke")
	p.position = ort
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = 22
	p.lifetime = 0.9
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE_SURFACE
	p.emission_sphere_radius = 70.0
	p.direction = Vector2.UP
	p.spread = 180.0
	p.gravity = Vector2(0, 140)
	p.initial_velocity_min = 60.0
	p.initial_velocity_max = 230.0
	p.damping_min = 120.0
	p.damping_max = 200.0
	p.angular_velocity_min = -200.0
	p.angular_velocity_max = 200.0
	p.angle_max = 360.0
	p.scale_amount_min = 0.3
	p.scale_amount_max = 0.85
	var g := Gradient.new()
	g.colors = PackedColorArray([garn.lightened(0.45), Color(garn.lightened(0.3), 0.0)])
	p.color_ramp = g
	_brett.add_child(p)
	p.emitting = true
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)

# ---------- Blick ----------

func _grundzoom() -> float:
	var g := _wurzel.size
	var passt := g.y / (2.0 * _brett.bauch() + 0.3)
	var nah := ZOOM_NAH * g.y / 1080.0
	return passt if passt > nah * 0.86 else nah

func _kleinster_zoom() -> float:
	return minf(_grundzoom(), (_wurzel.size.y - 120.0) / (2.0 * _brett.bauch() + 1.4))

func _begrenzt(p: Vector2, zoom: float) -> Vector2:
	var weit := Vector2.ONE * (_brett.bauch() + 0.2) - _wurzel.size * 0.5 / zoom
	weit += Vector2.ONE * smoothstep(0.0, 1.5, weit.y)
	return Vector2(clampf(p.x, -maxf(weit.x, 0.0), maxf(weit.x, 0.0)), clampf(p.y, -maxf(weit.y, 0.0), maxf(weit.y, 0.0)))

func zum_zweig(zweig: String) -> void:
	var k := _naechster_kauf(zweig)
	if k == null:
		return
	_tasten = true
	_waehlen(k)
	_ziel_zoom = maxf(_ziel_zoom, _grundzoom())
	_ziel_ort = _begrenzt(k.position / E, _ziel_zoom)
	Klang.spiele_flach("ui_klick")

## Der günstigste bezahlbare Knopf, sonst der nächste, auf den man spart.
func _naechster_kauf(zweig: String) -> TafelKnopf:
	var bester: TafelKnopf = null
	var wert := INF
	for k: TafelKnopf in _brett.knoepfe.values():
		if not k.visible or (zweig != "" and k.u["zweig"] != zweig):
			continue
		var w := 1e90
		match k.status:
			Kaeufe.Status.KAUFBAR: w = Kaeufe.preis(Spiel.bal, Spiel.stand, k.id) * (0.6 if k.u["art"] != "zahl" else 1.0)
			Kaeufe.Status.ZU_TEUER: w = 1e60 + Kaeufe.preis(Spiel.bal, Spiel.stand, k.id)
			Kaeufe.Status.RAETSEL: w = 1e85
		if w < wert:
			wert = w
			bester = k
	return bester

func _bildmitte() -> Vector2:
	return _wurzel.size * 0.5 + Vector2(LEISTE * 0.5, 0.0)

func _zur_tafel(p: Vector2) -> Vector2:
	return (p - _bildmitte()) / _zoom + _ort

func _zum_bild(p: Vector2) -> Vector2:
	return (p - _ort) * _zoom + _bildmitte()

# ---------- Bedienung ----------

func _eingabe(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		var m := e as InputEventMouseButton
		if m.button_index == MOUSE_BUTTON_WHEEL_UP and m.pressed: _zoomen(1.14, m.position)
		elif m.button_index == MOUSE_BUTTON_WHEEL_DOWN and m.pressed: _zoomen(1.0 / 1.14, m.position)
		elif m.button_index == MOUSE_BUTTON_LEFT:
			if m.pressed:
				_tasten = false
				var k := _brett.naechster(_zur_tafel(m.position) * E)
				_waehlen(k)
				if k: _druecken(k)
				else: _zieht = true
			else:
				_zieht = false
				_loslassen()
		elif m.button_index in [MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_RIGHT]:
			_zieht = m.pressed
	elif e is InputEventMouseMotion:
		var b := e as InputEventMouseMotion
		if _zieht:
			_ziel_ort = _begrenzt(_ziel_ort - b.relative / _zoom, _ziel_zoom)
			_ort = _begrenzt(_ort - b.relative / _zoom, _zoom)
		elif b.relative.length() > 0.5:
			_tasten = false
			var k := _brett.naechster(_zur_tafel(b.position) * E)
			if k != _aktiv:
				if _aktiv and _aktiv.halten and k == null and _aktiv.position.distance_to(_zur_tafel(b.position) * E) < 1.3 * E:
					return
				_loslassen()
				_waehlen(k)

func _unhandled_key_input(e: InputEvent) -> void:
	if not visible:
		return
	for paar: Array in [["ui_left", Vector2.LEFT], ["ui_right", Vector2.RIGHT], ["ui_up", Vector2.UP], ["ui_down", Vector2.DOWN]]:
		if e.is_action_pressed(paar[0], true):
			_weiter(paar[1])
			get_viewport().set_input_as_handled()
			return
	var k := e as InputEventKey
	if k and k.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] and not k.echo:
		if k.pressed and _aktiv:
			_halten_taste = true
			_druecken(_aktiv)
		elif not k.pressed:
			_loslassen()
		get_viewport().set_input_as_handled()

func _weiter(richtung: Vector2) -> void:
	_tasten = true
	var von := _aktiv.position if _aktiv else _ort * E
	var bester: TafelKnopf = null
	var wert := INF
	for k: TafelKnopf in _brett.knoepfe.values():
		if not k.visible or k == _aktiv:
			continue
		var d := k.position - von
		var vor := d.dot(richtung)
		if vor < 20.0:
			continue
		var w := d.length() + absf(d.dot(richtung.orthogonal())) * 1.6
		if w < wert:
			wert = w
			bester = k
	if bester:
		_loslassen()
		_waehlen(bester)
		_ziel_ort = _begrenzt(bester.position / E, _ziel_zoom)

func _zoomen(f: float, um: Vector2) -> void:
	var fest := (um - _bildmitte()) / _ziel_zoom + _ziel_ort
	_ziel_zoom = clampf(_ziel_zoom * f, _kleinster_zoom(), ZOOM_MAX * _wurzel.size.y / 1080.0)
	_ziel_ort = _begrenzt(fest - (um - _bildmitte()) / _ziel_zoom, _ziel_zoom)

func _waehlen(k: TafelKnopf) -> void:
	if k == _aktiv:
		return
	if _aktiv:
		_aktiv.gewaehlt = false
	_aktiv = k
	_zettel_neu = 3
	_zettel.visible = k != null
	if k:
		k.gewaehlt = true
		k.get_parent().move_child(k, -1)
		_zettel.zeigen(k)
		Klang.spiele_flach("ui_drueber", 1.0, 0.5)

func _druecken(k: TafelKnopf) -> void:
	if k.ist_kaufbar():
		k.halten = true
		k.tempo = 1.0
	elif k.getauscht:
		Spiel.waehlen(k.u["wahlgruppe"], k.id)
		_brett.delle(k.position, 0.6)
		Klang.spiele_flach("ui_klick")
	elif k.status != Kaeufe.Status.FERTIG:
		k.schuetteln()
		Klang.spiele_flach("ui_nein")

func _loslassen() -> void:
	_halten_taste = false
	if _aktiv:
		_aktiv.halten = false
		_aktiv.tempo = 1.0

# ---------- Jedes Bild ----------

func _process(dt: float) -> void:
	if _brett == null:
		return
	if _brett.bewegt_sich():
		_ziel_zoom = _grundzoom()
		_ziel_ort = _begrenzt(_ziel_ort, _ziel_zoom)
	var f := 1.0 - exp(-dt * 11.0)
	_zoom = lerpf(_zoom, _ziel_zoom, f)
	_ort = _ort.lerp(_ziel_ort, f)
	var m := _zum_bild(Vector2.ZERO)
	_welt.position = m
	_welt.scale = Vector2.ONE * _zoom / E
	_brett.namen_groesse(clampf(roundf(38.0 * _wurzel.size.y / 1080.0 / _zoom * 8.0) / 8.0, 1.0, 1.75))
	_mat.set_shader_parameter("mitte", m)
	_mat.set_shader_parameter("px", _zoom)
	_mat.set_shader_parameter("bild", _wurzel.size)
	_geld_gezeigt = lerpf(_geld_gezeigt, Spiel.stand.geld, 1.0 - exp(-dt * 14.0))
	if absf(_geld_gezeigt - Spiel.stand.geld) < maxf(1.0, Spiel.stand.geld * 0.002):
		_geld_gezeigt = Spiel.stand.geld
	_geld.text = Zahlen.geld(_geld_gezeigt)
	_angebot_uhr -= dt
	if _angebot_uhr < 0.0:   # der Rabatt wächst von selbst weiter
		_angebot_uhr = 1.0
		if _angebot.visible or Kaeufe.angebot(Spiel.bal, Spiel.stand) < 0.95:
			auffrischen()
	_schilder.queue_redraw()
	if _aktiv:
		_zettel_legen()

## Der Zettel liegt dort neben dem Knopf, wo er die wenigsten anderen Knöpfe verdeckt.
func _zettel_legen() -> void:
	var p := _zum_bild(_aktiv.position / E)
	var r := (_aktiv.radius() + 0.45) * _zoom
	var g := _zettel.size
	if _zettel_neu > 0:   # die ersten Bilder, bis die Größe feststeht; danach bleibt er liegen
		_zettel_neu -= 1
		var ziel := (_aktiv.position / E - _ziel_ort) * _ziel_zoom + _bildmitte()
		var wert := INF
		for s: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(1, 0.8), Vector2(-1, 0.8), Vector2(1, -0.8), Vector2(-1, -0.8), Vector2(0, 1), Vector2(0, -1)]:
			var feld := Rect2(_zettel_ort(ziel, r, g, s), g)
			var w := 40.0 * absf(s.y) * 0.1
			if feld.grow(-4.0).intersects(Rect2(ziel - Vector2(r, r) * 0.7, Vector2(r, r) * 1.4)):
				w += 200.0
			for k: TafelKnopf in _brett.knoepfe.values():
				if k.visible and k != _aktiv and feld.grow(0.5 * _zoom).has_point((k.position / E - _ziel_ort) * _ziel_zoom + _bildmitte()):
					w += 1.0 if k.stufe > 0 or k.status == Kaeufe.Status.RAETSEL else 4.0
			if w < wert:
				wert = w
				_zettel_seite = s
	_zettel.position = _zettel_ort(p, r, g, _zettel_seite)

func _zettel_ort(p: Vector2, r: float, g: Vector2, seite: Vector2) -> Vector2:
	var o := p - g * 0.5 + Vector2(seite.x * (r + g.x * 0.5), seite.y * (g.y * 0.5 if seite.x != 0.0 else r + g.y * 0.5))
	return Vector2(clampf(o.x, 216.0, _wurzel.size.x - g.x - 24.0), clampf(o.y, 24.0, _wurzel.size.y - g.y - 24.0)).round()

## Preise in Bildgröße, damit sie bei jedem Zoom scharf und lesbar bleiben.
## Bezahlbares zuerst; was herausgezoomt ein anderes Schild treffen würde, bleibt weg.
func _schilder_malen() -> void:
	var mass := _wurzel.size.y / 1080.0
	var gr := int(clampf(_zoom * 0.42, 21.0 * mass, 32.0 * mass))
	var belegt: Array[Rect2] = []
	for runde in 3:
		for k: TafelKnopf in _brett.knoepfe.values():
			if not k.visible or k.da < 0.9 or k.naht > 0.0 or k.haengt_noch():
				continue
			var p := _zum_bild(k.position / E)
			if not Rect2(Vector2.ZERO, _wurzel.size).grow(140.0).has_point(p):
				continue
			p.y += k.radius() * 0.8 * _zoom
			match runde:
				0: if k.status == Kaeufe.Status.KAUFBAR: _preisschild(k, p, gr, belegt)
				1: if k.status == Kaeufe.Status.ZU_TEUER: _preisschild(k, p, gr, belegt)
				2: if k.wartet_auf_nieser: _nieserschild(k, p, int(gr * 0.86), belegt)
	if _zoom > 33.0 * mass:
		for k: TafelKnopf in _brett.knoepfe.values():
			if k.visible and k.da >= 0.9:
				_marke(k, _zum_bild(k.position / E) + Vector2(-0.76, -0.76) * k.radius() * _zoom, gr)

## Sucht unter dem Knopf (oder auch darüber) den Platz, an dem ein Schild am wenigsten von den
## Nachbarn verdeckt. Es darf dafür zur Seite rutschen, hängt aber immer noch am eigenen Knopf.
## Leeres Rechteck: kein Platz, ohne ein anderes Schild zu überdecken.
func _schildplatz(k: TafelKnopf, p: Vector2, groesse: Vector2, gr: int, belegt: Array[Rect2], auch_oben: bool) -> Rect2:
	var weit := k.radius() * _zoom
	var nachbarn: Array[Rect2] = []
	for n: TafelKnopf in _brett.knoepfe.values():
		if n == k or not n.visible or n.status == Kaeufe.Status.RAETSEL:
			continue
		var halb := Vector2.ONE * n.radius() * _zoom * 0.66
		var m := _zum_bild(n.position / E)
		if absf(m.x - p.x) < weit * 5.0 and absf(m.y - p.y) < weit * 4.0:
			nachbarn.append(Rect2(m - halb, halb * 2.0))
	for hoch: float in ([0.0, -weit * 1.6 - gr * 0.5] if auch_oben else [0.0]):
		var bestes := Rect2()
		var beste_note := INF
		for schub: float in [0.0, -0.3, 0.3, -0.6, 0.6, -0.9, 0.9]:
			var r := Rect2(p + Vector2(schub * weit - groesse.x * 0.5, hoch - gr * 0.4), groesse)
			if belegt.any(func(x: Rect2) -> bool: return x.intersects(r)):
				continue
			var note := absf(schub) * weit * gr * 0.12
			for n in nachbarn:
				note += n.intersection(r).get_area()
			if note < beste_note:
				beste_note = note
				bestes = r
		if beste_note < INF:
			belegt.append(bestes)
			return bestes
	return Rect2()

func _preisschild(k: TafelKnopf, p: Vector2, gr: int, belegt: Array[Rect2]) -> void:
	var schrift := Stil.anzeige()
	var geht := k.status == Kaeufe.Status.KAUFBAR
	var b := schrift.get_string_size(k.preis_text, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x
	var pfeil := gr * 1.05 if k.ist_rueckkauf() else 0.0
	var klein := int(gr * 0.8)
	var alt := schrift.get_string_size(k.alt_preis_text, HORIZONTAL_ALIGNMENT_LEFT, -1, klein).x if k.alt_preis_text != "" else 0.0
	var neben := alt + gr * 0.55 if alt > 0.0 else 0.0
	var breit := b + pfeil + neben
	var r := _schildplatz(k, p, Vector2(breit + gr * 1.24, gr * 1.34), gr, belegt, geht)
	if not r.has_area():
		return
	p = Vector2(r.get_center().x, r.position.y + gr * 0.4)
	var farbe := Color("e9d9bd")
	if geht:
		farbe = Color("7c2c14")
		if k.ist_rueckkauf():
			farbe = Color("155443")
			_etikett(r, Color("c9ecd8"), Color("2d8a68"))
		elif alt > 0.0:
			farbe = Color("fff3d6")
			_etikett(r, Color("d3361f"), Color("ffd98a"))
		else:
			_etikett(r, Color("f8ecd2"), Color("d2562f"))
	else:
		_dunkles_schild.border_color = Color("ff7a52") if alt > 0.0 else Color("6fc7a4")
		_dunkles_schild.set_border_width_all(2 if alt > 0.0 or k.ist_rueckkauf() else 0)
		_schilder.draw_style_box(_dunkles_schild, r)
	var x := p.x - breit * 0.5
	if pfeil > 0.0:
		_rueckpfeil(Vector2(x + gr * 0.34, p.y + gr * 0.28), gr * 0.31, farbe)
	if alt > 0.0:
		var blass := Color(farbe, 0.85)
		_schilder.draw_string(schrift, Vector2(x, p.y + gr * 0.53), k.alt_preis_text, HORIZONTAL_ALIGNMENT_LEFT, -1, klein, blass)
		_schilder.draw_line(Vector2(x - 3.0, p.y + gr * 0.36), Vector2(x + alt + 3.0, p.y + gr * 0.18), farbe, maxf(2.0, gr * 0.065), true)
	_schilder.draw_string(schrift, Vector2(x + pfeil + neben, p.y + gr * 0.62), k.preis_text, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, farbe)

## "Schon einmal gehabt": ein Pfeil im Kreis
func _rueckpfeil(m: Vector2, r: float, f: Color) -> void:
	_schilder.draw_arc(m, r, -PI * 0.75, PI * 0.8, 20, f, r * 0.42, true)
	var s := m + Vector2.from_angle(-PI * 0.75) * r
	_schilder.draw_colored_polygon(PackedVector2Array([s + Vector2(-0.75, 0.75) * r, s + Vector2(-0.6, -0.85) * r, s + Vector2(0.85, 0.35) * r]), f)

func _nieserschild(k: TafelKnopf, p: Vector2, gr: int, belegt: Array[Rect2]) -> void:
	var schrift := Stil.anzeige()
	var text := "Nächster Nieser"
	var b := schrift.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x
	var r := _schildplatz(k, p, Vector2(b + gr * 1.24, gr * 1.34), gr, belegt, false)
	if r.has_area():
		p = Vector2(r.get_center().x, r.position.y + gr * 0.4)
		_etikett(r, Color("33561f"), Color("b9dc84"))
		_schilder.draw_string(schrift, p + Vector2(-b * 0.5, gr * 0.62), text, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, Color("eaf6cf"))

## Links oben am Knopf: Stufe als Zahl, Überstufen golden daneben, Tropfen für Nieserknöpfe.
func _marke(k: TafelKnopf, p: Vector2, gr: int) -> void:
	var schrift := Stil.anzeige()
	if not k.mehrfach:
		if int(k.u.get("nach_nieser", 0)) > 0 and not k.wartet_auf_nieser and k.status != Kaeufe.Status.RAETSEL:
			TafelKnopf.tropfen_malen(_schilder, p, gr * 0.72, 1.0)
		return
	if k.stufe <= 0:
		return
	var g := int(gr * 0.86)
	var teile: Array = [[str(k.stufe - k.ueber), Color("f8ecd2"), Color("6b2413")]]
	if k.ueber > 0:
		teile.append(["+%d" % k.ueber, Color("f0b429"), Color("4a2205")])
	var x := p.x
	for i in teile.size():
		var b := schrift.get_string_size(teile[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, g).x
		var r := Rect2(Vector2(x - g * 0.72 if i == 0 else x, p.y - g * 0.66), Vector2(maxf(b + g * 0.6, g * 1.32), g * 1.32))
		_runde_marke.bg_color = teile[i][1]
		_runde_marke.set_corner_radius_all(int(g * 0.66))
		_schilder.draw_style_box(_runde_marke, r)
		_schilder.draw_string(schrift, Vector2(r.get_center().x - b * 0.5, p.y + g * 0.35), teile[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, g, teile[i][2])
		x = r.end.x + 2.0

## Kleines Webetikett, wie es in Kleidung eingenäht ist
func _etikett(r: Rect2, stoff: Color, garn: Color) -> void:
	_schilder.draw_rect(Rect2(r.position + Vector2(2, 4), r.size), Color(0, 0, 0, 0.35))
	_schilder.draw_rect(r, stoff)
	_schilder.draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.12)), stoff.lightened(0.3))
	for x: float in [r.position.x + 3.0, r.end.x - 3.0]:
		_schilder.draw_dashed_line(Vector2(x, r.position.y + 2), Vector2(x, r.end.y - 2), garn, 2.0, 4.0)
