class_name Adminmenue
extends CanvasLayer
## Das Menü des Admin-Modus, rechts am Bildschirm. Nur Knöpfe, was sie tun, steht in admin.gd.
## F1 Menü, F2 Fliegen, F4 Anzeige. Das Spiel läuft daneben weiter, damit man gleich sieht, was passiert.

const BREIT := 640.0
const AN := Color("2d6b52")
const JA_S := 5.0                      # so lange gilt die Rückfrage

var _flaeche: Control
var _aus: Control                      # Erklärung, solange der Modus aus ist
var _an: Control
var _gast: Label
var _nur_chef: Array[Button] = []
var _schalter: Array = []              # [Knopf, Aufruf() -> bool]
var _schichten: HFlowContainer
var _schichtname: Label
var _echt: Label
var _meldung: Label
var _einschalten: Button
var _marke: Label                      # erinnert beim Spielen daran, dass nichts zählt
var _frage: Button = null
var _frage_text := ""
var _frage_uhr := 0.0

func _ready() -> void:
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	_marke_bauen()
	_flaeche = Control.new()
	_flaeche.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flaeche.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flaeche)
	var k := Stil.kasten(Stil.FILZ, 30.0)
	_flaeche.add_child(k)
	k.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE, 26)
	k.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	k.grow_vertical = Control.GROW_DIRECTION_BOTH
	k.custom_minimum_size = Vector2(BREIT, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	k.add_child(v)
	v.add_child(Stil.schrift("Admin-Modus", 36, Stil.GARN, true, 8))
	_aus = _seite_aus()
	v.add_child(_aus)
	_an = _seite_an()
	v.add_child(_an)
	_meldung = _absatz("", 20, Stil.GARN)
	_meldung.custom_minimum_size.y = 28
	v.add_child(_meldung)
	Admin.meldung.connect(func(t: String) -> void: _meldung.text = t)
	Admin.geaendert.connect(_auffrischen)
	Spiel.werte_geaendert.connect(_auffrischen)
	_flaeche.visible = false
	visible = false
	_auffrischen()

func _marke_bauen() -> void:
	var c := CanvasLayer.new() # eigene Ebene: Sie steht auch da, wenn das Menü zu ist
	c.layer = 6
	add_child(c)
	_marke = Stil.schrift("", 20, Stil.GARN, true, 8)
	_marke.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 14)
	_marke.offset_top -= 100.0 # darunter stehen die Zahlen von F3
	_marke.offset_bottom -= 100.0
	_marke.offset_left += 20.0
	_marke.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_marke.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(_marke)

# ---------- Bauen ----------

func _absatz(t: String, groesse: int, farbe := Stil.CREME) -> Label:
	var l := Stil.schrift(t, groesse, farbe)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = BREIT - 60.0
	return l

func _knopf(t: String, tun: Callable, farbe := Stil.FILZ_HELL, chef := true) -> Button:
	var b := Stil.knopf(t, 21, farbe)
	b.focus_mode = Control.FOCUS_NONE # sonst drückt die Leertaste beim Fliegen den letzten Knopf
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_faerben(b, farbe)
	b.pressed.connect(tun)
	if chef:
		_nur_chef.append(b)
	return b

func _faerben(b: Button, farbe: Color) -> void:
	for z: Array in [["normal", farbe], ["hover", farbe.lightened(0.12)], ["pressed", farbe.darkened(0.15)], ["disabled", Stil.FILZ.darkened(0.15)]]:
		var s := Filzkasten.neu(z[1], 14.0)
		s.content_margin_left = 6.0 if b.has_meta("eng") else 14.0
		s.content_margin_right = s.content_margin_left
		s.content_margin_top = 7.0
		s.content_margin_bottom = 10.0
		s.naht_abstand = 5.0
		b.add_theme_stylebox_override(z[0], s)

func _zeile(v: Container, knoepfe: Array) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	for b: Control in knoepfe:
		h.add_child(b)
	v.add_child(h)

func _schalt(t: String, ist: Callable, tun: Callable) -> Button:
	var b := _knopf(t, tun, Stil.FILZ_HELL, false)
	_schalter.append([b, ist])
	return b

func _titel(v: Container, t: String) -> void:
	v.add_child(Stil.schrift(t, 23, Stil.CREME, true))

func _seite_aus() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.add_child(_absatz("Fliegen, alles freischalten, in jede Schicht springen: Hier kannst du dir das ganze Spiel in Ruhe ansehen.", 23))
	v.add_child(_absatz("Dein echter Spielstand wird vorher gesichert. Du spielst auf einer Kopie und kommst mit einem Klick zurück.", 23))
	_einschalten = Stil.knopf("Einschalten", 30)
	_einschalten.focus_mode = Control.FOCUS_NONE
	_einschalten.pressed.connect(func() -> void: Admin.einschalten())
	v.add_child(_einschalten)
	var zu := Stil.knopf("Schließen", 24, Stil.FILZ_HELL)
	zu.focus_mode = Control.FOCUS_NONE
	zu.pressed.connect(schliessen)
	v.add_child(zu)
	return v

func _seite_an() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_echt = _absatz("", 19, Color(Stil.CREME, 0.85))
	v.add_child(_echt)
	_gast = _absatz("Schichten, Geld und Skilltree steuert, wer das Spiel geöffnet hat. Fliegen und Anzeige hast du für dich.", 20, Stil.GARN)
	v.add_child(_gast)

	_titel(v, "Ansehen")
	_zeile(v, [
		_schalt("Fliegen  (F2)", func() -> bool: return Admin.fliegt, func() -> void: Admin.flug_setzen(not Admin.fliegt)),
		_schalt("Anzeige weg  (F4)", func() -> bool: return Admin.anzeige_weg, func() -> void: Admin.anzeige_setzen(not Admin.anzeige_weg)),
		_schalt("Hände weg", func() -> bool: return Admin.haende_weg, func() -> void: Admin.haende_setzen(not Admin.haende_weg))])
	v.add_child(_absatz("Fliegen: WASD, Leertaste hoch, Umschalt runter, Mausrad Tempo", 18, Color(Stil.CREME, 0.75)))
	var zeiten := []
	for z: float in Admin.ZEITEN:
		var t: String = {0.0: "Halt", 0.25: "¼", 0.5: "½", 1.0: "Normal", 2.0: "2×", 4.0: "4×"}[z]
		zeiten.append(_schalt(t, func() -> bool: return Admin.zeit == z, func() -> void: Admin.zeit_setzen(z)))
	_zeile(v, [Stil.schrift("Zeit", 19, Color(Stil.CREME, 0.85))] + zeiten)

	_titel(v, "Hinkommen")
	_schichtname = _absatz("", 19, Color(Stil.CREME, 0.85))
	v.add_child(_schichtname)
	_schichten = HFlowContainer.new()
	_schichten.add_theme_constant_override("h_separation", 6)
	_schichten.add_theme_constant_override("v_separation", 6)
	v.add_child(_schichten)
	schichten_zeigen(Adminwerk.gebaute())
	var ruhe := _schalt("Helfer ruhen", func() -> bool: return Admin.helfer_ruhen, func() -> void: Admin.helfer_setzen(not Admin.helfer_ruhen))
	_nur_chef.append(ruhe)
	_zeile(v, [_knopf("Zum Lager", Admin.zum_lager, Stil.FILZ_HELL, false), _knopf("In den Nabel", Admin.hinunter, Stil.FILZ_HELL, false), ruhe])
	var fertig := _knopf("Schicht fertig räumen", func() -> void: pass)
	fertig.pressed.connect(func() -> void: _mit_frage(fertig, Spiel.stand.schicht_nr + 1, Admin.fertig_raeumen))
	var durch := _knopf("Gleich durchbrechen", func() -> void: pass)
	durch.pressed.connect(func() -> void: _mit_frage(durch, Spiel.stand.schicht_nr + 1, Admin.durchbrechen))
	_zeile(v, [fertig, durch])

	_titel(v, "Freischalten")
	var voll := _knopf("Ganzen Skilltree freischalten", Admin.skilltree_voll, Stil.KORALLE)
	_zeile(v, [voll, _knopf("Skilltree leeren", Admin.skilltree_leer)])
	_zeile(v, [_knopf("Alle Umbauten und Nieswurz", Admin.extras_voll), _knopf("50 Knöpfe und Hatschis", Admin.knoepfe_geben)])
	_zeile(v, [_knopf("+1 Mio. €", func() -> void: Admin.geld_geben(1e6)), _knopf("+1 Mrd. €", func() -> void: Admin.geld_geben(1e9)), _knopf("Geld mal 1.000", func() -> void: Admin.geld_geben(maxf(1000.0, Spiel.stand.geld * 999.0)))])

	_titel(v, "Auslösen")
	_zeile(v, [_knopf("Großer Nieser", func() -> void:
		schliessen()
		Admin.niesen()), _knopf("Bruno lacht", Admin.lachen), _knopf("Magen knurrt", Admin.knurren)])
	_zeile(v, [_knopf("T-Shirt-Nacht", Admin.nacht), _knopf("Goldregen im Lager", Admin.gold)])

	var luft := Control.new()
	luft.custom_minimum_size.y = 6
	v.add_child(luft)
	_zeile(v, [_knopf("Zurück zu meinem echten Spiel", Admin.zurueck, Stil.KORALLE)])
	_zeile(v, [_knopf("Menü schließen  (F1)", schliessen, Stil.FILZ_HELL, false)])
	return v

## Ein Knopf je gebauter Schicht. Die letzte zeigt nur ein Fragezeichen, bis jemand sie wirklich sehen will.
func schichten_zeigen(liste: Array[int]) -> void:
	for b: Button in _schichten.get_children():
		_nur_chef.erase(b)
		_schalter = _schalter.filter(func(s: Array) -> bool: return s[0] != b)
		b.queue_free()
	for nr in liste:
		var b := _knopf(str(nr), func() -> void: pass)
		b.set_meta("eng", true)
		b.custom_minimum_size.x = 48.0 # elf in einer Reihe, damit später alle 21 passen
		b.size_flags_horizontal = Control.SIZE_FILL
		b.set_meta("nr", nr)
		b.pressed.connect(func() -> void: _mit_frage(b, nr, Admin.zur_schicht.bind(nr)))
		b.mouse_entered.connect(func() -> void: _schichtname.text = _name_von(nr))
		b.mouse_exited.connect(_schichtname_normal)
		_schalter.append([b, func() -> bool: return Spiel.stand.schicht_nr == nr])
		_schichten.add_child(b)
	_auffrischen()

func _name_von(nr: int) -> String:
	if Admin.braucht_ja(nr):
		return "Eine Überraschung. Ein Klick fragt erst noch einmal nach."
	return "Schicht %d: %s, %s" % [nr, Spiel.bal.schicht(nr)["name"], "noch im Bau" if Riese.baustelle(Spiel.bal, nr) else "frisch von oben"]

func _schichtname_normal() -> void:
	_schichtname.text = "Du bist in Schicht %d: %s. Klick auf eine Zahl:" % [Spiel.stand.schicht_nr, Spiel.bal.schicht(Spiel.stand.schicht_nr)["name"]]

## Was das Ende verrät, braucht einen zweiten Klick.
func _mit_frage(b: Button, nr: int, tun: Callable) -> void:
	if not Admin.braucht_ja(nr):
		tun.call()
	elif _frage == b:
		_frage_weg()
		Admin.aufgedeckt = true
		_auffrischen()
		tun.call()
	else:
		_frage_weg()
		_frage = b
		_frage_text = b.text
		_frage_uhr = JA_S
		b.text = "Ende verraten?"
		Admin.sagen("Das zeigt das Ende des Spiels. Noch ein Klick zum Verraten.")

func _frage_weg() -> void:
	if is_instance_valid(_frage):
		_frage.text = _frage_text
	_frage = null

# ---------- Zeigen ----------

func _auffrischen() -> void:
	if _an == null or Spiel.stand == null:
		return
	var chef := Spiel.bin_gastgeber()
	_aus.visible = not Admin.an
	_an.visible = Admin.an
	_gast.visible = not chef
	_einschalten.visible = chef
	if not chef and not Admin.an:
		_meldung.text = "Einschalten kann ihn nur, wer das Spiel geöffnet hat."
	_echt.visible = chef
	_echt.text = "Das ist eine Kopie. Dein echtes Spiel liegt sicher: %s" % Admin.echt_text
	for b in _nur_chef:
		b.disabled = not chef
	for s: Array in _schalter:
		var ja: bool = (s[1] as Callable).call()
		if not s[0].has_meta("ja") or s[0].get_meta("ja") != ja:
			(s[0] as Button).set_meta("ja", ja)
			_faerben(s[0], AN if ja else Stil.FILZ_HELL)
	for b: Button in _schichten.get_children():
		if b != _frage and b.has_meta("nr"):
			b.text = "?" if Admin.braucht_ja(int(b.get_meta("nr"))) else str(b.get_meta("nr"))
	_schichtname_normal()
	_marke.visible = Admin.an and not Admin.anzeige_weg
	_marke.text = "ADMIN-MODUS   F1 Menü   F2 " + ("Landen" if Admin.fliegt else "Fliegen") + "   F4 Anzeige"

func umschalten() -> void:
	if visible: schliessen()
	else: oeffnen()

func oeffnen() -> void:
	_meldung.text = ""
	_auffrischen()
	visible = true
	_flaeche.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func schliessen() -> void:
	_frage_weg()
	visible = false
	_flaeche.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _process(dt: float) -> void:
	if _frage:
		_frage_uhr -= dt if Admin.zeit > 0.0 else Admin.echt_dt
		if _frage_uhr <= 0.0:
			_frage_weg()

func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo or not k.keycode in [KEY_F1, KEY_F2, KEY_F4] or k.alt_pressed or Admin.baut:
		return
	var sz := Admin.szene
	if sz == null or is_instance_valid(Ladebild.da) or Admin._tafel_offen() or (sz.get("welt") as Welt).anfall.kino():
		return
	match k.keycode:
		KEY_F1: umschalten()
		KEY_F2: Admin.flug_setzen(not Admin.fliegt)
		KEY_F4: Admin.anzeige_setzen(not Admin.anzeige_weg)
	get_viewport().set_input_as_handled()
