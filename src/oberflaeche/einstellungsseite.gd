class_name Einstellungsseite
extends Control
## Das Einstellungsfenster: links das Filzschild mit vier Seiten, rechts bleibt das Spiel zu sehen, damit man jede Änderung
## an der Grafik sofort beurteilen kann. Unten steht immer, was der Regler unter der Maus tut.

signal zu

const BREIT := 1080.0
const SEITEN := ["Grafik", "Bildschirm", "Ton", "Maus und Kamera"]
const SCHLUESSEL := [ # was "Zurücksetzen" auf jeder Seite anfasst
	["qualitaet", "grafik_eigen", "helligkeit", "kontrast", "farbkraft"],
	["fensterart", "fenstergroesse", "bildschirm", "bildsperre", "fps_grenze", "fps_hintergrund", "zaehler"],
	["taktring", "taktkreis", "klang_versatz_ms"], # dazu alles mit laut_ und ton_
	["maus", "maus_umkehren", "sichtfeld", "wackeln", "atmen", "ruhiger_horizont", "ruhiger_flug", "dichter_boden"],
]
const FPS := [0, 30, 40, 50, 60, 75, 90, 100, 120, 144, 165, 200, 240]
const FPS_HINTEN := [0, 15, 30, 60]
const GRAFIKGRUPPEN := [
	["Haare und Fell", ["haarwald", "haar_nah", "fell", "haarschatten"]],
	["Licht und Schatten", ["schatten", "schattenweite", "lampenschatten", "ssao", "leuchten", "haut"]],
	["Schärfe und Feinheiten", ["aufloesung", "hochrechnen", "kanten", "formen", "texturen", "teilchen", "flocken"]],
]
const TIPPER := 8                  # so oft klickt man beim Mittippen
const EINFLUSS := ["", "wenig", "mittel", "viel"]

static var _letzte := 0            # beim nächsten Öffnen geht es dort weiter

var _nr := 0
var _reiter: Array[Button] = []
var _rollen: ScrollContainer
var _liste: VBoxContainer
var _hilfe_titel: Label
var _hilfe: Label
var _zurueck: Button
var _sicher := false
var _bilder: Label
var _bilderschild: Filzstueck
var _uhr := 0.0
var _auffrischer: Array[Callable] = []

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var schild := Filzstueck.neu(Stil.FILZ, 30.0, Vector4(40, 26, 40, 30))
	add_child(schild)
	schild.set_anchors_preset(PRESET_LEFT_WIDE)
	schild.offset_left = 40; schild.offset_top = 36; schild.offset_right = 40 + BREIT; schild.offset_bottom = -36
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	schild.add_child(v)
	var kopf := HBoxContainer.new()
	kopf.add_theme_constant_override("separation", 10)
	v.add_child(kopf)
	var titel := Stil.schrift("Einstellungen", 40, Stil.CREME, true, 8)
	titel.size_flags_horizontal = SIZE_EXPAND_FILL
	kopf.add_child(titel)
	for i in SEITEN.size():
		var b := Stil.knopf(SEITEN[i], 23, Stil.FILZ_HELL)
		b.pressed.connect(zeigen.bind(i))
		kopf.add_child(b)
		_reiter.append(b)
	_rollen = ScrollContainer.new()
	_rollen.size_flags_vertical = SIZE_EXPAND_FILL
	_rollen.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rollen.follow_focus = true
	_leiste(_rollen.get_v_scroll_bar())
	v.add_child(_rollen)
	_liste = VBoxContainer.new()
	_liste.size_flags_horizontal = SIZE_EXPAND_FILL
	_liste.add_theme_constant_override("separation", 2)
	var platz := MarginContainer.new() # Luft neben der Rolleiste
	platz.size_flags_horizontal = SIZE_EXPAND_FILL
	platz.add_theme_constant_override("margin_right", 14)
	platz.add_child(_liste)
	_rollen.add_child(platz)
	var zettel := Filzstueck.neu(Color("efe0c2"), 18.0, Vector4(26, 14, 26, 16), Color("b5532f"))
	zettel.custom_minimum_size.y = 176
	v.add_child(zettel)
	var h := VBoxContainer.new()
	h.add_theme_constant_override("separation", 2)
	zettel.add_child(h)
	_hilfe_titel = Stil.schrift("", 29, Stil.TINTE, true)
	h.add_child(_hilfe_titel)
	_hilfe = Stil.schrift("", 26, Color("55321f"))
	_hilfe.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h.add_child(_hilfe)
	var fuss := HBoxContainer.new()
	fuss.add_theme_constant_override("separation", 16)
	v.add_child(fuss)
	var fertig := Stil.knopf("Fertig", 28)
	fertig.custom_minimum_size.x = 240
	fertig.pressed.connect(schliessen)
	fuss.add_child(fertig)
	_zurueck = Stil.knopf("", 22, Stil.FILZ_HELL)
	_zurueck.pressed.connect(_zuruecksetzen)
	fuss.add_child(_zurueck)
	_bilderschild = Filzstueck.neu(Stil.FILZ, 18.0, Vector4(28, 14, 28, 16))
	_bilderschild.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	_bilderschild.grow_horizontal = GROW_DIRECTION_BEGIN
	_bilderschild.offset_right = -40; _bilderschild.offset_left = -40; _bilderschild.offset_top = 36
	add_child(_bilderschild)
	_bilder = Stil.schrift("", 26, Stil.CREME, true)
	_bilderschild.add_child(_bilder)
	Einstellungen.geaendert.connect(_auffrischen)
	zeigen(_letzte)

func _leiste(b: VScrollBar) -> void:
	b.custom_minimum_size.x = 16
	for paar: Array in [["scroll", Filzbedienung.RILLE], ["grabber", Stil.GARN.darkened(0.25)], ["grabber_highlight", Stil.GARN], ["grabber_pressed", Stil.GARN]]:
		var s := StyleBoxFlat.new()
		s.bg_color = paar[1]
		s.set_corner_radius_all(8)
		s.content_margin_left = 6; s.content_margin_right = 6
		b.add_theme_stylebox_override(paar[0], s)

func oeffnen() -> void:
	visible = true
	zeigen(_nr)

func schliessen() -> void:
	visible = false
	Einstellungen.sichern()
	zu.emit()

func _input(e: InputEvent) -> void:
	if is_visible_in_tree() and (e.is_action_pressed("menue") or e.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		schliessen()

func _process(dt: float) -> void:
	_bilderschild.visible = Spiel.laeuft and _nr <= 1
	_uhr -= dt
	if _uhr <= 0.0 and is_visible_in_tree():
		_uhr = 0.3
		_bilder.text = "%d Bilder je Sekunde" % roundi(Engine.get_frames_per_second())

func zeigen(nr: int) -> void:
	_nr = nr
	_letzte = nr
	_sicher = false
	_auffrischer.clear()
	for k in _liste.get_children():
		_liste.remove_child(k)
		k.queue_free()
	for i in _reiter.size():
		var f := Stil.KORALLE if i == nr else Stil.FILZ_HELL
		_reiter[i].add_theme_stylebox_override("normal", Filzkasten.neu(f, 18.0))
		_reiter[i].add_theme_stylebox_override("hover", Filzkasten.neu(f.lightened(0.12), 18.0))
	_rollen.scroll_vertical = 0
	[_seite_grafik, _seite_bildschirm, _seite_ton, _seite_maus][nr].call()
	_zurueck.text = "Diese Seite zurücksetzen"
	_auffrischen()

func _auffrischen() -> void:
	for a in _auffrischer:
		a.call()

func _zuruecksetzen() -> void:
	if not _sicher:
		_sicher = true
		_zurueck.text = "Wirklich? Noch einmal klicken"
		return
	var neu := {}
	for k: String in Einstellungen.STANDARD:
		if k in SCHLUESSEL[_nr] or (_nr == 2 and (k.begins_with("laut_") or k.begins_with("ton_"))):
			var v: Variant = Einstellungen.STANDARD[k]
			neu[k] = v.duplicate() if v is Dictionary else v
	Einstellungen.mehrere_setzen(neu)
	zeigen(_nr)

# ---------- Bausteine ----------

func _erklaeren(titel: String, text: String) -> void:
	_hilfe_titel.text = titel
	_hilfe.text = text

func _ueberschrift(t: String) -> void:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_top", 14 if _liste.get_child_count() > 0 else 2)
	m.add_theme_constant_override("margin_left", 12)
	m.add_theme_constant_override("margin_bottom", 4)
	m.add_child(Stil.schrift(t, 27, Stil.GARN, true))
	_liste.add_child(m)

## Eine Zeile: Name, wahlweise wie viel es ausmacht, Bedienteil. Unter der Maus wird sie heller und erklärt sich.
func _zeile(name: String, text: String, teil: Filzbedienung, last := 0, dazu: Control = null) -> Label:
	var p := PanelContainer.new()
	var ruhe := StyleBoxFlat.new()
	ruhe.bg_color = Color(1, 1, 1, 0.0)
	ruhe.set_corner_radius_all(12)
	ruhe.content_margin_left = 12; ruhe.content_margin_right = 14
	ruhe.content_margin_top = 2; ruhe.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", ruhe)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.mouse_filter = MOUSE_FILTER_PASS
	p.add_child(h)
	var l := Stil.schrift(name, 23)
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(l)
	if last > 0:
		var k := Control.new()
		k.custom_minimum_size = Vector2(62, 30)
		k.size_flags_vertical = SIZE_SHRINK_CENTER
		k.mouse_filter = MOUSE_FILTER_IGNORE
		k.draw.connect(func() -> void:
			for i in 3:
				k.draw_circle(Vector2(11 + i * 19, 15), 6.5, Stil.GARN if i < last else Color(1, 1, 1, 0.12), true, -1.0, true))
		h.add_child(k)
		text += " Bringt %s." % EINFLUSS[last]
	if dazu:
		h.add_child(dazu)
	teil.custom_minimum_size.x = maxf(teil.custom_minimum_size.x, 470.0 if dazu == null else 420.0)
	teil.size_flags_vertical = SIZE_SHRINK_CENTER
	h.add_child(teil)
	var an := func() -> void:
		ruhe.bg_color = Color(1, 1, 1, 0.07)
		_erklaeren(name, text)
	p.mouse_entered.connect(an)
	teil.mouse_entered.connect(an)
	teil.focus_entered.connect(an)
	for w: Control in [p, teil]:
		w.mouse_exited.connect(func() -> void: ruhe.bg_color = Color(1, 1, 1, 0.0))
	teil.focus_exited.connect(func() -> void: ruhe.bg_color = Color(1, 1, 1, 0.0))
	_liste.add_child(p)
	return l

func _regler(schluessel: String, name: String, text: String, von: float, bis: float, schritt: float, als_text := Callable(), probe := "") -> void:
	var r := Filzregler.new()
	r.von = von; r.bis = bis; r.schritt = schritt
	r.normal = float(Einstellungen.STANDARD[schluessel])
	if als_text.is_valid():
		r.als_text = als_text
	r.gezogen.connect(func(w: float) -> void: Einstellungen.setzen(schluessel, w))
	_auffrischer.append(func() -> void: r.wert = Einstellungen.hole(schluessel))
	if probe != "":
		r.losgelassen.connect(func() -> void: Klang.spiele_flach(probe))
	_zeile(name, text, r)

func _schalter(schluessel: String, name: String, text: String) -> void:
	var s := Filzschalter.new()
	s.an = Einstellungen.hole(schluessel)
	s.umgelegt.connect(func(an: bool) -> void:
		Klang.spiele_flach("ui_klick")
		Einstellungen.setzen(schluessel, an))
	_auffrischer.append(func() -> void:
		if s.an != Einstellungen.hole(schluessel): s.an = Einstellungen.hole(schluessel))
	_zeile(name, text, s)

## werte = was gespeichert wird, in derselben Reihenfolge wie die Namen
func _wahl(schluessel: String, name: String, text: String, namen: Array, werte: Array) -> void:
	var w := Filzwahl.new()
	w.namen = PackedStringArray(namen)
	w.gewaehlt.connect(func(i: int) -> void: Einstellungen.setzen(schluessel, werte[i]))
	_auffrischer.append(func() -> void: w.nr = maxi(0, werte.find(Einstellungen.hole(schluessel))))
	_zeile(name, text, w)

# ---------- Seiten ----------

func _seite_grafik() -> void:
	_erklaeren("Grafik", "Such dir oben eine Stufe aus oder stell unten jede Sache einzeln ein. Die gelben Punkte zeigen, wie viel eine Sache gegen Ruckeln hilft: drei Punkte bringen am meisten.")
	_ueberschrift("Grafikstufe")
	var stufen := HBoxContainer.new()
	stufen.add_theme_constant_override("separation", 10)
	var knoepfe: Dictionary = {}
	for st: int in Grafik.REIHE:
		var b := Stil.knopf(Grafik.NAMEN[st], 25, Stil.FILZ_HELL)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void: Grafik.stufe_waehlen(st))
		b.mouse_entered.connect(func() -> void: _erklaeren(Grafik.NAMEN[st], Grafik.TEXTE[st]))
		stufen.add_child(b)
		knoepfe[st] = b
	_liste.add_child(stufen)
	var stand := Stil.schrift("", 24, Color(Stil.CREME, 0.8))
	stand.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_liste.add_child(stand)
	var gezeigt := [-1]
	_auffrischer.append(func() -> void:
		var jetzt := Grafik.stufe()
		stand.text = "Eingestellt: " + Grafik.beschreibung()
		if gezeigt[0] != jetzt:
			gezeigt[0] = jetzt
			for st: int in knoepfe:
				var f := Stil.KORALLE if st == jetzt else Stil.FILZ_HELL
				knoepfe[st].add_theme_stylebox_override("normal", Filzkasten.neu(f, 18.0))
				knoepfe[st].add_theme_stylebox_override("hover", Filzkasten.neu(f.lightened(0.12), 18.0)))
	for g: Array in GRAFIKGRUPPEN:
		_ueberschrift(g[0])
		for k: String in g[1]:
			var e: Dictionary = Grafik.EINZEL[k]
			var w := Filzwahl.new()
			w.namen = PackedStringArray(e["wahl"].map(func(x: Array) -> String: return x[0]))
			w.gewaehlt.connect(func(i: int) -> void: Grafik.waehlen(k, i))
			var l := _zeile(e["name"], e["text"], w, e["last"])
			_auffrischer.append(func() -> void:
				w.nr = Grafik.platz(k)
				l.add_theme_color_override("font_color", Stil.GARN if Einstellungen.hole("grafik_eigen").has(k) else Stil.CREME)) # selbst geändert
	_ueberschrift("Farben")
	_regler("helligkeit", "Helligkeit", "Macht das ganze Bild heller oder dunkler. Hilft, wenn es dir tief im Nabel zu dunkel ist.", 0.6, 1.6, 0.05)
	_regler("kontrast", "Kontrast", "Wie stark sich Hell und Dunkel unterscheiden.", 0.7, 1.3, 0.05)
	_regler("farbkraft", "Farbkraft", "Wie kräftig die Farben leuchten.", 0.0, 1.6, 0.05)

func _seite_bildschirm() -> void:
	_erklaeren("Bildschirm", "Hier geht es um das Fenster und darum, wie viele Bilder je Sekunde das Spiel höchstens zeigt.")
	_ueberschrift("Bilder je Sekunde")
	_wahl("fps_grenze", "FPS-Begrenzung", "Mehr Bilder je Sekunde zeichnet das Spiel nicht. Eine Grenze macht das Bild oft gleichmäßiger, und der Lüfter bleibt leiser.",
		FPS.map(func(f: int) -> String: return "Keine Grenze" if f == 0 else "%d FPS" % f), FPS)
	_wahl("bildsperre", "Bildsperre (VSync)", "Verhindert, dass das Bild beim Drehen waagerecht zerreißt. Adaptiv schaltet sie ab, wenn es ruckelt. Schnell reagiert flotter, braucht aber mehr Leistung.",
		["Aus", "An", "Adaptiv", "Schnell"], [0, 1, 2, 3])
	_wahl("fps_hintergrund", "FPS im Hintergrund", "Gilt, solange ein anderes Programm vorn ist. Spart Strom.",
		FPS_HINTEN.map(func(f: int) -> String: return "Wie im Spiel" if f == 0 else "%d FPS" % f), FPS_HINTEN)
	_wahl("zaehler", "Bildzähler", "Zeigt unten links, wie flüssig das Spiel läuft. Ausführlich gibt es ihn im Spiel auch mit F3.", ["Aus", "Nur die Zahl", "Ausführlich"], [0, 1, 2])
	_ueberschrift("Fenster")
	_wahl("fensterart", "Anzeige", "Vollbild ist bequem, weil man leicht zu anderen Programmen wechselt. Echtes Vollbild kann etwas schneller sein.",
		["Vollbild", "Echtes Vollbild", "Fenster"], [Einstellungen.VOLLBILD, Einstellungen.VOLLBILD_ALLEIN, Einstellungen.FENSTER])
	var gr := Einstellungen.FENSTERGROESSEN
	_wahl("fenstergroesse", "Fenstergröße", "Gilt nur, wenn die Anzeige auf Fenster steht. Größer als dein Bildschirm wird es nie.",
		gr.map(func(g: Vector2i) -> String: return "%d x %d" % [g.x, g.y]), range(gr.size()))
	var schirme := DisplayServer.get_screen_count()
	if schirme > 1:
		_wahl("bildschirm", "Bildschirm", "Auf welchem Bildschirm das Spiel läuft.",
			["Automatisch"] + range(schirme).map(func(i: int) -> String: return "Bildschirm %d" % (i + 1)), [-1] + range(schirme))

func _seite_ton() -> void:
	_erklaeren("Ton", "Zieh an einem Knopf und lass los, dann hörst du ein Beispiel. Der kleine Strich zeigt, wie es gedacht ist.")
	_ueberschrift("Das Wichtigste")
	_regler("laut_gesamt", "Gesamtlautstärke", "Macht alles auf einmal lauter oder leiser.", 0.0, 1.0, 0.05, Callable(), "plopp_gross")
	_regler("laut_musik", "Musik", "Die Musik im Menü und im Spiel.", 0.0, 1.0, 0.05)
	_regler("laut_effekte", "Alle Geräusche", "Alle Geräusche zusammen. Darunter kannst du jede Sorte einzeln einstellen.", 0.0, 1.0, 0.05, Callable(), "plopp_gross")
	if Spiel.stand != null and Spiel.stand.schicht_nr >= 16: # vorher wüsste niemand, wovon die Rede ist
		_regler("laut_ohrwurm", "Ohrwurm", "Das Lied des Ohrwurms.", 0.0, 1.0, 0.05)
	_ueberschrift("Einzelne Geräusche")
	for g: Array in Klanggruppen.LISTE:
		_regler("laut_" + g[0], g[1], g[2] + " 100 % ist wie gedacht, bis 150 % geht es lauter.", 0.0, 1.5, 0.05, Callable(), g[3])
	if Spiel.stand != null and Spiel.stand.tiefste >= 11:
		_rockos_takt()
	_ueberschrift("Ausgabe")
	var geraete := AudioServer.get_output_device_list()
	_wahl("ton_geraet", "Tongerät", "Worüber der Ton kommt. Standard ist das Gerät, das Windows gerade benutzt.",
		Array(geraete).map(func(n: String) -> String: return "Standard" if n == "Default" else n), Array(geraete))
	_schalter("ton_nacht", "Nachtmodus", "Laute Stellen werden leiser und leise etwas lauter. Gut, wenn nebenan jemand schläft.")
	_schalter("ton_hall", "Hall im Nabel", "Tief im Nabel hallt es. Ohne Hall klingt alles trockener und näher.")
	_schalter("ton_mono", "Mono", "Beide Ohren hören dasselbe. Gut, wenn du nur einen Kopfhörer im Ohr hast.")
	_schalter("ton_hintergrund", "Ton im Hintergrund", "Aus: Es wird still, sobald ein anderes Programm vorn ist.")

func _rockos_takt() -> void:
	_ueberschrift("Rockos Takt")
	_schalter("taktring", "Ring am Boden", "Bei jedem Schlag läuft ein Ring über den Boden.")
	_schalter("taktkreis", "Kreis am Fadenkreuz", "Ein Kreis um das Fadenkreuz zeigt, wann der nächste Schlag kommt.")
	_regler("klang_versatz_ms", "Klang kommt zu spät", "Kabellose Kopfhörer hinken oft etwas hinterher. Am leichtesten geht es mit dem Knopf darunter.", -50.0, 350.0, 5.0, func(x: float) -> String: return "%d ms" % roundi(x))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	var k := Stil.knopf("Im Takt mittippen", 22, Stil.FILZ_HELL)
	h.add_child(k)
	var l := Stil.schrift("Klick %d-mal genau dann, wenn du den Schlag hörst." % TIPPER, 21, Color(Stil.CREME, 0.8))
	h.add_child(l)
	_liste.add_child(h)
	var getippt: Array[float] = []
	k.button_down.connect(func() -> void:
		if not Klang.takt.laeuft():
			l.text = "Das geht nur, solange Rockos Musik läuft."
			return
		getippt.append(neben_ms(Klang.takt.schlag(), Klang.takt.schlag_s()))
		l.text = "Noch %d-mal" % (TIPPER - getippt.size())
		if getippt.size() >= TIPPER:
			var ms := clampf(float(Einstellungen.hole("klang_versatz_ms")) + mitte(getippt), -50.0, 350.0)
			Einstellungen.setzen("klang_versatz_ms", ms)
			getippt.clear()
			l.text = "Fertig: %d Millisekunden." % roundi(ms))

## So viele Millisekunden nach dem nächstgelegenen Schlag wurde geklickt. Vorher ist unter null.
static func neben_ms(schlag: float, schlag_s: float) -> float:
	return (schlag - roundf(schlag)) * schlag_s * 1000.0

## Der mittlere Wert: Ein einzelner Fehlklick zählt nicht.
static func mitte(werte: Array[float]) -> float:
	var l := werte.duplicate()
	l.sort()
	return (l[(l.size() - 1) / 2] + l[l.size() / 2]) * 0.5

func _seite_maus() -> void:
	_erklaeren("Maus und Kamera", "Wie du dich umschaust und wie sehr sich das Bild dabei bewegt.")
	_ueberschrift("Maus")
	_regler("maus", "Mausgeschwindigkeit", "Wie schnell du dich umschaust.", 0.2, 3.0, 0.05)
	_schalter("maus_umkehren", "Hoch und runter umkehren", "Maus nach vorn schaut dann nach unten, wie im Flugzeug.")
	_ueberschrift("Kamera")
	_regler("sichtfeld", "Blickwinkel", "Wie viel du zur Seite siehst. Ein großer Winkel kostet etwas Leistung. Hilft auch, wenn dir beim Spielen schwindlig wird.", 65.0, 105.0, 1.0, func(x: float) -> String: return "%d°" % roundi(x))
	_schalter("wackeln", "Kamera wackelt mit", "Bei Stößen und beim Nieser wackelt das Bild. Aus ist ruhiger.")
	_schalter("atmen", "Bauch atmet", "Der Boden hebt und senkt sich langsam. Aus, wenn dir davon schwindlig wird.")
	if Spiel.stand != null and Spiel.stand.tiefste >= 13:
		_schalter("ruhiger_horizont", "Ruhiger Horizont", "Am Piercingring läufst du auch kopfüber. Mit diesem Schalter bleibt das Bild dabei aufrecht. An, wenn dir davon schwindlig wird.")
	_schalter("ruhiger_flug", "Ruhiger Flug", "Beim Fliegen legt sich das Bild nicht in die Kurve.")
	if Spiel.stand != null and Spiel.stand.tiefste >= 19: # so hoch ist man erst über den Wolken
		_schalter("dichter_boden", "Dichter Boden", "Legt in großer Höhe einen Dunst unter dich. Hilft bei Höhenangst.")
