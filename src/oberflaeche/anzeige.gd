class_name Anzeige
extends CanvasLayer
## Alles, was beim Spielen auf dem Bildschirm steht.

var welt: Welt

var _wurzel: Control
var _geld_kasten: PanelContainer
var _geld: Label
var _je_minute: Label
var _ziel: Zielzeile
var _hinweis: Label
var _hinweis_kasten: PanelContainer
var _hinweise := Meldungen.new()
var _einblendungen := Meldungen.new()
var menue_offen: Callable = func() -> bool: return false # liegt ein Menü über allem? Setzt die Spielszene
var _aufforderung: PanelContainer
var _aufforderung_text: Label
var _tank: Tankglas
var _kreuz: Fadenkreuz
var _band: Fortschrittsband
var _bestzeit: Label
var _volk: Label                     # Milben und befreite Häuser
var _glatt: Label
var _titel: Label
var _knopf_ecke: PanelContainer
var _wackeln := 0.0
var _geld_zeigt := 0.0
var _geld_feder := Feder.new(320.0, 17.0)
var _banner: Control
var _lehre: Label
var _wunsch: Wunschkarte
var _blatt: Kartenblatt
var _fundkarte: Fundkarte
var _wuensche: Wunschzettel
var _lehre_kasten: PanelContainer
var _uhr := 0.0
var _zieh_ring: Control
var _fernrohr: Fernrohrblick

func _ready() -> void:
	layer = 5
	_wurzel = Control.new()
	_wurzel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wurzel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_wurzel)
	_fernrohr = Fernrohrblick.new()
	_wurzel.add_child(_fernrohr)
	_oben_links()
	_oben_mitte()
	_unten_rechts()
	_mitte()
	_geld_zeigt = Spiel.stand.geld
	Spiel.geld_geaendert.connect(func(_n: float, d: float) -> void: _geld_feder.stoss(Vector3(0, clampf(absf(d) * 0.05 + 1.0, 1.0, 3.2), 0)))
	Spiel.kaufbar_geworden.connect(func(_id: String) -> void: _wackeln = 1.0)
	Spiel.gekauft.connect(_gekauft)
	welt.hinweis.connect(hinweis)
	welt.einblendung.connect(einblenden)
	_lehren = Grundlehren.new(welt, _schon)
	_schicht_lehren = Schichtlehren.new(welt, _schon)
	welt.ich.saugen.geschluckt.connect(func(_t: Dictionary) -> void: _tank.huepfen())
	welt.ich.saugen.tank_voll.connect(func() -> void:
		_tank.warnen()
		_kreuz.warnen())

func _setzen(c: Control, preset: Control.LayoutPreset, versatz: Vector2) -> void:
	_wurzel.add_child(c)
	c.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE)
	c.position += versatz
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _oben_links() -> void:
	var k := Stil.kasten(Stil.FILZ)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -4)
	k.add_child(v)
	_geld = Stil.schrift("0 €", 54, Stil.GARN, true, 10)
	_geld.custom_minimum_size = Vector2(250, 0)
	v.add_child(_geld)
	_je_minute = Stil.schrift("0 € pro Minute", 21, Color(Stil.CREME, 0.85))
	v.add_child(_je_minute)
	_volk = Stil.schrift("", 21, Color(Stil.GARN, 0.95))
	_volk.visible = false
	v.add_child(_volk)
	k.position = Vector2(34, 30)
	_geld_kasten = k
	k.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wurzel.add_child(k)
	_ziel = Zielzeile.new()
	_ziel.position = Vector2(Zielzeile.LINKS, 174)
	_wurzel.add_child(_ziel)

var _oben: VBoxContainer

func _oben_mitte() -> void:
	var v := VBoxContainer.new()
	_oben = v
	v.alignment = BoxContainer.ALIGNMENT_BEGIN # sonst springt der Name, sobald das Band darunter dazukommt
	v.add_theme_constant_override("separation", 2)
	_titel = Stil.schrift("", 27, Stil.CREME, true, 9)
	_titel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_titel)
	_band = Fortschrittsband.new()
	v.add_child(_band)
	_bestzeit = Stil.schrift("", 25, Stil.GARN, true, 9)
	_bestzeit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_bestzeit)
	_glatt = Stil.schrift("", 25, Stil.CREME, true, 9)
	_glatt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_glatt)
	_setzen(v, Control.PRESET_CENTER_TOP, Vector2(0, 26))

func _unten_rechts() -> void:
	_tank = Tankglas.new()
	_tank.spieler = welt.ich
	_setzen(_tank, Control.PRESET_BOTTOM_RIGHT, Vector2(-36, -30))
	_knopf_ecke = Stil.kasten(Stil.KORALLE, 20.0)
	var t := Stil.schrift("Tab: Etwas ist kaufbar!", 24, Stil.CREME, true)
	_knopf_ecke.add_child(t)
	_setzen(_knopf_ecke, Control.PRESET_TOP_RIGHT, Vector2(-36, 34))
	_knopf_ecke.visible = false

func _mitte() -> void:
	_kreuz = Fadenkreuz.new()
	_kreuz.spieler = welt.ich
	_kreuz.custom_minimum_size = Vector2(60, 60)
	_setzen(_kreuz, Control.PRESET_CENTER, Vector2.ZERO)
	var lachen := Lachfalte.new()
	lachen.welt = welt
	lachen.custom_minimum_size = Vector2(200, 220)
	lachen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_setzen(lachen, Control.PRESET_CENTER, Vector2.ZERO)
	_aufforderung = Stil.kasten(Color(Stil.FILZ, 0.94), 18.0)
	_aufforderung_text = Stil.schrift("", 25, Stil.CREME, true)
	_aufforderung.add_child(_aufforderung_text)
	_setzen(_aufforderung, Control.PRESET_CENTER, Vector2(0, 120))
	_aufforderung.visible = false
	_hinweis_kasten = Stil.kasten(Color(Stil.FILZ, 0.94), 22.0)
	_hinweis = Stil.schrift("", 27, Stil.CREME, true)
	_hinweis_kasten.add_child(_hinweis)
	_setzen(_hinweis_kasten, Control.PRESET_CENTER_TOP, Vector2(0, 150))
	_hinweis_kasten.visible = false
	_lehre_kasten = Stil.kasten(Color("7a2f1c"), 22.0)
	_lehre = Stil.schrift("", 27, Stil.CREME, true)
	_lehre_kasten.add_child(_lehre)
	_setzen(_lehre_kasten, Control.PRESET_CENTER_BOTTOM, Vector2(0, -70))
	_lehre_kasten.visible = false
	_wunsch = Wunschkarte.new()
	_wurzel.add_child(_wunsch)
	_fundkarte = Fundkarte.new()
	_setzen(_fundkarte, Control.PRESET_CENTER_RIGHT, Vector2(-36, 0))
	_fundkarte.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_fundkarte.grow_vertical = Control.GROW_DIRECTION_BOTH
	_wuensche = Wunschzettel.new()
	_wuensche.welt = welt
	_wuensche.position = Vector2(34, 222)
	_wurzel.add_child(_wuensche)
	_blatt = Kartenblatt.new()
	_blatt.welt = welt
	_setzen(_blatt, Control.PRESET_BOTTOM_LEFT, Vector2(36, -36))

const BREIT := 1150.0                   # breitere Kästen lägen über Geld und Wunschzettel am Rand

## Hängen links Wünsche der Milben, bleibt in der Mitte weniger Platz.
func _platz(sonst: float) -> float:
	return minf(sonst, _wurzel.size.x - 2.0 * (_wuensche.position.x + _wuensche.size.x + 50.0)) if _wuensche.haengt() else sonst

func _umbrochen(l: Label, text: String, breit := BREIT) -> String:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return Stil.umbrochen(l, text, breit)

## Solange der Basar offen ist, liegt sein Schild über allem.
func fundkarte_verdecken(weg: bool) -> void:
	_fundkarte.visible = not weg

func hinweis(text: String) -> void:
	if welt.erklaert != "": # gehört zu dem Kauf, der gerade bestätigt wird, siehe _gekauft
		_kauftext = text
		return
	_hinweise.melden("", text)

func _hinweis_zeichnen(dt: float, zu: bool) -> void:
	_hinweise.schritt(dt, zu)
	var m := _hinweise.jetzt
	_hinweis_kasten.visible = not m.is_empty()
	if m.is_empty():
		return
	if not is_same(m, _hinweis_da):
		_hinweis_da = m
		_hinweis.text = _umbrochen(_hinweis, Riese.beim_namen(m["text"]), _platz(BREIT))
		_mittig(_hinweis_kasten, 0.0)
		_hinweis_kasten.position.y = 214.0 if _hinweis_kasten.position.x < 500.0 else 150.0 # lange Sätze reichen bis unter das Geld
	_hinweis_kasten.modulate.a = clampf(_hinweise.rest() * 2.0, 0.0, 1.0)

var _hinweis_da: Dictionary = {}
var _kauftext := ""

## Ein Tröpfchen ist gefangen: Zähler links, beim letzten die Belohnung groß.
func hatschi(schon: int, alle: int) -> void:
	var gesamt := Spiel.stand.hatschi_gesamt
	if schon < alle:
		hinweis("Hatschi %d von %d" % [schon, alle])
	else:
		_hinweise.leeren()
		einblenden("%d Hatschis" % gesamt, "Für immer +%d %% Geld. Und ein Kraut im Lager trinkt sie." % roundi((Nieser.geldbonus(Spiel.bal, Spiel.stand) - 1.0) * 100.0))

func _mittig(c: Control, plus: float) -> void:
	c.reset_size()
	c.position.x = (_wurzel.size.x - c.size.x) * 0.5 + plus

func einblenden(titel: String, unter: String) -> void:
	_einblendungen.melden(titel, unter, true)

func _einblendung_zeichnen(dt: float, zu: bool) -> void:
	_einblendungen.schritt(dt, zu)
	var m := _einblendungen.jetzt
	if not is_same(m, _banner_da):
		_banner_da = m
		if is_instance_valid(_banner):
			_banner.queue_free()
			_banner = null
		if not m.is_empty():
			_banner_bauen(m["titel"], m["text"])
	if is_instance_valid(_banner):
		_banner.modulate.a = clampf(float(m["alter"]) / 0.18, 0.0, 1.0) * clampf(_einblendungen.rest() / 0.7, 0.0, 1.0)

var _banner_da: Dictionary = {}

func _banner_bauen(titel: String, unter: String) -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	unter = Riese.beim_namen(unter)
	var a := Stil.schrift(Riese.beim_namen(titel), 78, Stil.GARN, true, 22)
	var b := Stil.schrift(unter, 32, Stil.CREME, false, 12)
	b.text = _umbrochen(b, unter, _platz(1300.0))
	for l: Label in [a, b]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	_wurzel.add_child(v)
	_banner = v
	v.reset_size()
	v.position = Vector2((_wurzel.size.x - v.size.x) * 0.5, _wurzel.size.y * 0.24)
	v.pivot_offset = v.size * 0.5
	v.scale = Vector2.ONE * 0.6
	v.modulate.a = 0.0
	v.create_tween().tween_property(v, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _gekauft(id: String, stufe: int) -> void:
	var u: Dictionary = Spiel.bal.nach_id[id]
	var wie := _kauftext # wie man es benutzt, hat die Welt gerade gesagt
	_kauftext = ""
	if u["art"] == "zahl":
		hinweis("%s %d" % [u["name"], stufe] if int(u["stufen"]) > 1 else str(u["name"]))
	elif wie != "":
		einblenden(u["name"], ohne_namen(wie, u["name"]))
	elif not menue_offen.call(): # wer auf der Knopftafel kauft, hat den Text gerade auf dem Zettel gelesen
		einblenden(u["name"], u["text"])

## "Harke: an einen Brocken gehen" steht schon unter der Überschrift "Fusselharke", dann reicht "An einen Brocken gehen".
static func ohne_namen(satz: String, name: String) -> String:
	var vorn := satz.get_slice(": ", 0)
	if vorn == satz or not vorn.to_lower() in name.to_lower():
		return satz
	var rest := satz.substr(vorn.length() + 2)
	return rest[0].to_upper() + rest.substr(1)

func _process(dt: float) -> void:
	_wurzel.visible = not (welt.anfall.kino() or welt.schichtwelt and welt.schichtwelt.orgel and welt.schichtwelt.orgel.kino())
	_fernrohr.staerke = welt.kanone.fernrohr_anteil()
	_fernrohr.gold = move_toward(_fernrohr.gold, 1.0 if welt.kanone.zielt() and welt.kanone.auf_nase() else 0.0, dt * 7.0)
	_uhr += dt
	var st := Spiel.stand
	# Die Zahl läuft schnell nach, bleibt aber nie hinter dem echten Stand zurück
	_geld_zeigt = lerpf(_geld_zeigt, st.geld, 1.0 - exp(-dt * 14.0))
	if absf(_geld_zeigt - st.geld) < 0.5:
		_geld_zeigt = st.geld
	_geld.text = Zahlen.geld(_geld_zeigt)
	_geld.pivot_offset = Vector2(0, _geld.size.y * 0.5)
	_geld.scale = Vector2.ONE * (1.0 + _geld_feder.schritt(dt).y * 0.12)
	_glatt.text = welt.glatthaut.zeile()
	_glatt.visible = _glatt.text != ""
	_ruhig_uhr -= dt
	if _ruhig_uhr <= 0.0:
		_ruhig_uhr = RUHIG_S
		_ruhiges_zeigen()
	# Steht die große Geldzahl der Mühle genau hinter dem Schichtnamen, macht der Name kurz Platz
	var verdeckt := welt.muehle.zahl_im_bild().intersects(_oben.get_global_rect().grow(6.0))
	_oben.modulate.a = move_toward(_oben.modulate.a, 0.0 if verdeckt else 1.0, dt * (9.0 if verdeckt else 2.5))
	_titel.rotation = sin(_uhr * 47.0) * 0.012 if welt.vorwarnung > 0.0 else 0.0
	var zu: bool = menue_offen.call()
	_hinweis_zeichnen(dt, zu)
	_einblendung_zeichnen(dt, zu)
	_ziel.position.y = maxf(174.0, _geld_kasten.position.y + _geld_kasten.size.y + 8.0) # die Milben machen den Kasten eine Zeile höher
	_ziel.weisen(welt.ich, _ziel_ort())
	_ziel.visible = _ziel.text != "" and not _ziel_verdeckt()
	_wunsch.zeigen(welt.schnuppen if not welt.schnuppen.wahl.is_empty() else welt.schichtwelt.glueck if welt.schichtwelt else null, dt)
	if _wunsch.visible:
		_mittig(_wunsch, 0.0)
		_wunsch.position.y = _wurzel.size.y * 0.5 - 40.0
	_blatt.zeigen(welt.schichtwelt.karte if welt.schichtwelt else null, dt)
	_fundkarte.zeigen(dt)
	_wuensche.zeigen()
	_wuensche.position.y = maxf(222.0, _ziel.position.y + _ziel.size.y + 10.0)
	_aufforderung_zeigen()
	if welt.gebaute_schicht() == Spiel.stand.schicht_nr: # beim Durchbruch zählt der Stand beim Gast ein Bild früher weiter als die Welt
		_lehre_zeigen()
	_finale_zeigen()
	_wackeln = maxf(0.0, _wackeln - dt * 0.9)
	_knopf_ecke.pivot_offset = _knopf_ecke.size * 0.5
	_knopf_ecke.rotation = sin(_uhr * 26.0) * 0.07 * _wackeln

## Im Finale bleibt nur stehen, was man gerade braucht: Aufforderung und Hinweis.
func _finale_zeigen() -> void:
	var an := welt.finale.laeuft()
	if an == _im_finale and not an:
		return
	_im_finale = an
	for n: Control in [_geld_kasten, _knopf_ecke, _titel, _tank, _band]:
		n.visible = not an
	for n: Control in [_lehre_kasten, _wunsch]:
		n.visible = n.visible and not an
	_kreuz.visible = not welt.ich.ansicht.ruht # wer nur schaut, braucht kein Fadenkreuz

var _im_finale := false

const RUHIG_S := 0.12
var _ruhig_uhr := 0.0

## Was sich nicht jedes Bild ändert: Dafür werden alle Upgrades durchgesehen, das reicht achtmal je Sekunde.
func _ruhiges_zeigen() -> void:
	var st := Spiel.stand
	_je_minute.text = Zahlen.geld(Spiel.euro_pro_minute()) + " pro Minute" + ("\n" + Himmelslager.regenzeile() if Spiel.frei("regenmuehle") else "")
	_volk.visible = st.milben > 0.0
	if _volk.visible:
		var stadt := welt.schichtwelt.stadt if welt.schichtwelt else null
		_volk.text = "%s Milben" % Zahlen.kurz(floorf(st.milben)) + (", %d von %d Häusern hell" % [stadt.befreite(), stadt.plan.size()] if stadt else "")
	_titel.text = "Schicht %d: %s" % [st.schicht_nr, Spiel.bal.schicht(st.schicht_nr)["name"]]
	_band.setzen(st.anteil(Spiel.bal))
	_bestzeit.visible = Stoppuhr.laeuft()
	if _bestzeit.visible:
		var noch := Stoppuhr.rest()
		_bestzeit.text = "Bestzeit %s, noch %s" % [Stoppuhr.uhr(st.bestzeit[st.schicht_nr]), Stoppuhr.uhr(noch)] if noch > 0.0 else "Bestzeit %s ist vorbei" % Stoppuhr.uhr(st.bestzeit[st.schicht_nr])
		_bestzeit.modulate = Color.WHITE if noch > 0.0 else Color(1, 1, 1, 0.55)
	# Erst zeigen, wenn es etwas bedeutet: Tempo ab dem ersten Kauf, Fortschritt ab der ersten sichtbaren Lücke
	_je_minute.visible = not st.stufen.is_empty() and Spiel.euro_pro_minute() >= 1.0
	_band.visible = st.anteil(Spiel.bal) >= 0.01 and not welt.finale.laeuft()
	_ziel_zeigen()
	var kaufbar := false
	for u in Spiel.bal.upgrades:
		if Kaeufe.status(Spiel.bal, st, u["id"]) == Kaeufe.Status.KAUFBAR:
			kaufbar = true
			break
	_knopf_ecke.visible = kaufbar

func _ziel_schnitt() -> String:
	return "" if welt.schichtwelt and welt.schichtwelt.schnitt and welt.schichtwelt.schnitt.kino() else "Saugt die fünf alten Spiegel frei und dreht sie zur Mitte!"

func _ziel_zeigen() -> void:
	var st := Spiel.stand
	if welt.finale.laeuft():
		_ziel.zeigen(welt.finale.akt.ziel() if welt.finale.akt else "")
		return
	if Spiel.ist_bereit():
		_ziel.zeigen({1: "Zieht am leuchtenden Wurzelhaar!", 2: "Zieht an den leuchtenden Fadenenden!", 3: "Hämmert die glühenden Risse auf!" if Spiel.frei("hammer") or Spiel.frei("sprengbrause") else "Kauft den Presslufthammer für die glühenden Risse!",
			4: "Zieht unten an der Kette des Stöpsels!", 5: "Pustet unten die letzte Kaugummihaut auf!", 6: "Rollt die Riesenmurmel in den Messingring!",
			7: _ziel_fest(), 8: welt.schichtwelt.orgel.ziel() if welt.schichtwelt and welt.schichtwelt.orgel else "", 9: _ziel_schnitt(),
			10: "Das Mützchen! Setzt es ihm auf.", 19: "Bringt dem Amboss zwölf Blitze!" if welt.schichtwelt and welt.schichtwelt.wolken and welt.schichtwelt.wolken.amboss.phase <= Amboss.P.SAMMELN else ""}.get(st.schicht_nr, ""))
		return
	if _am_seil():
		_ziel.zeigen(welt.schichtwelt.nest.tau.ziel())
		return
	if welt.anfall.laeuft or welt.ich.flug.erstes_mal(): # beim ersten Fliegen hat niemand eine Aufgabe
		_ziel.zeigen("")
		return
	# Vor dem Sprung: Wer den Nieser übersieht, kommt in der neuen Schicht kaum voran
	if Spiel.kann_niesen():
		_ziel.zeigen(Riese.beim_namen("Durch den Halm nach oben, zur Pfefferkanone" if welt.ich.im_nabel() else "Bruno in der Nase kitzeln: Pfefferkanone am Nabelrand"))
		return
	if Nieser.bereit(Spiel.bal, st) and not Spiel.frei("nieser"): # ohne die Kanone kommt der Nieser nie
		_ziel_kauf("pfefferkanone" if Kaeufe.stufe(st, "hungriger_bauch") > 0 else "hungriger_bauch")
		return
	if is_instance_valid(welt.hatschis) and welt.hatschis.fehlen() > 0:
		_ziel.zeigen("Fangt die leuchtenden Hatschis: noch %d" % welt.hatschis.fehlen())
		return
	if _nieswurz_wartet():
		_ziel.zeigen("Im Lager den Nieswurz gießen: %d Hatschis" % st.hatschi_frei)
		return
	if st.schicht_nr > st.tiefste and not welt.ich.im_nabel():
		_ziel.zeigen("Springt in den Nabel, zu Schicht %d!" % st.schicht_nr)
		return
	if Spiel.wunsch_rest() > 0.0:
		_ziel.zeigen("%s %d Sekunden" % [Riese.beim_namen(Spiel.wunsch_text()), ceili(Spiel.wunsch_rest())], false)
		return
	if st.umschlag > 0.0:
		_ziel.zeigen("Auf dem Tisch im Lager liegt ein Umschlag für euch")
		return
	var id := Kaeufe.naechstes_ziel(Spiel.bal, st)
	if id == "":
		_ziel.zeigen("")
		return
	if st.schicht_nr == 8 and st.unten_offen():
		_ziel.zeigen("Noch eine Schicht bis zum nächsten Nieser", false)
	elif Kaeufe.stufe(st, id) >= Kaeufe.hoechststufe(Spiel.bal, st, id) and not st.unten_offen() and st.anteil(Spiel.bal) > 0.3 and Kaeufe.preis(Spiel.bal, st, id) > st.geld: # alles Neue ist gekauft, jetzt zählt nur noch das Aufräumen
		_ziel.zeigen("Weiter aufräumen: noch %d %%, dann geht es tiefer" % ceili((1.0 - st.anteil(Spiel.bal)) * 100.0), false)
	else:
		_ziel_kauf(id)

## Beim ersten Mal weiß niemand, wofür Hatschis gut sind.
func _nieswurz_wartet() -> bool:
	return Spiel.stand.nieswurz.is_empty() and Spiel.stand.hatschi_frei >= int(Nieser.knoten(Spiel.bal, Nieser.BLUEHT[0])["preis"]) and welt.nieswurz.visible and not welt.ich.im_nabel()

func _ziel_kauf(id: String) -> void:
	var fehlt := Kaeufe.preis(Spiel.bal, Spiel.stand, id) - Spiel.stand.geld
	var name: String = Spiel.bal.nach_id[id]["name"]
	_ziel.zeigen("Noch %s: %s" % [Zahlen.geld(ceilf(fehlt)), name] if fehlt > 0.0 else "Kaufbar: %s" % name, false)

## Lange Hinweise und Namen großer Käufe reichen bis nach links: So lange macht das Ziel Platz.
func _ziel_verdeckt() -> bool:
	var r := _ziel.get_global_rect().grow(8.0)
	if _hinweis_kasten.visible and _hinweis_kasten.get_global_rect().intersects(r):
		return true
	if is_instance_valid(_banner):
		for l: Label in _banner.get_children():
			var breit := l.get_theme_font("font").get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
			if Rect2((_wurzel.size.x - breit) * 0.5, _banner.position.y + l.position.y, breit, l.size.y).intersects(r):
				return true
	return false

## Beim Tauziehen im Nest geht das Seil allem anderen vor.
func _am_seil() -> bool:
	return welt.ich.im_nabel() and welt.schichtwelt != null and welt.schichtwelt.nest != null and welt.schichtwelt.nest.tau.an

## Der nächste Trichter, durch dessen Halm es nach oben geht
func _halm() -> Variant:
	var best: Variant = null
	for t in welt.fusselfeld.trichter:
		if best == null or t.distance_squared_to(welt.ich.ort) < (best as Vector3).distance_squared_to(welt.ich.ort):
			best = t
	return best

## Der Ort zum Ziel, das gerade links steht, oder null
func _ziel_ort() -> Variant:
	var st := Spiel.stand
	if welt.finale.bild > 0 and welt.finale.akt:
		return welt.finale.akt.wohin()
	var sw := welt.schichtwelt
	if Spiel.ist_bereit():
		var orte: Array[Vector3] = []
		if st.schicht_nr == 1:
			orte = [welt.pfropf.haar_ort()]
		elif sw and sw.knoten:
			for k in 3:
				if not sw.knoten.geloest[k]:
					orte.append(sw.knoten.ende_ort(k))
		elif sw and sw.chip:
			for k in 5:
				if sw.chip.offen(k):
					orte.append(sw.chip.riss_ort(k))
		elif sw and sw.stoepsel:
			return sw.stoepsel.griff() if sw.stoepsel.offen() else null
		elif sw and sw.blase:
			return sw.blase.gipfel() if sw.blase.offen() else null
		elif sw and sw.murmel:
			return sw.murmel.mitte() if sw.murmel.offen() else null
		elif sw and sw.fest:
			return sw.fest.wohin(welt.ich.ort)
		elif sw and sw.orgel:
			return sw.orgel.wohin(welt.ich.ort)
		elif sw and sw.schnitt:
			return sw.schnitt.wohin(welt.ich.ort)
		elif sw and sw.nest:
			return sw.nest.figur.ort
		orte.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(welt.ich.ort) < b.distance_squared_to(welt.ich.ort))
		return null if orte.is_empty() else orte[0]
	if _am_seil():
		return sw.nest.tau.wohin(welt.ich.ort)
	if welt.anfall.laeuft:
		return null
	if welt.ich.im_nabel(): # wer oben etwas zu tun hat, muss erst einmal hinauf
		return _halm() if Spiel.kann_niesen() else null
	if Spiel.kann_niesen():
		return welt.kanone.position
	if _nieswurz_wartet() and (not is_instance_valid(welt.hatschis) or welt.hatschis.fehlen() == 0):
		return welt.nieswurz.position
	if st.schicht_nr > st.tiefste:
		return Vector3.ZERO
	return null

func _ziel_fest() -> String:
	var fest := welt.schichtwelt.fest if welt.schichtwelt else null
	if fest == null:
		return ""
	match fest.phase:
		Strassenfest.P.TANZ: return "Holt die Milben zur Polonaise: %d von %d Gruppen" % [fest.anzahl(), Strassenfest.GRUPPEN]
		Strassenfest.P.BALKON: return "Tanzt zum Balkon der Königin!"
		Strassenfest.P.DREHEN: return "Dreht den Schlüssel in der Luke!"
	return ""

var zeigt_reitmilbe := false            # nichts anderes will gerade die Taste E

func _aufforderung_zeigen() -> void:
	var t := ""
	if welt.finale.aufforderung() != "" or welt.finale.laeuft():
		t = welt.finale.aufforderung()
	elif welt.pfropf.kann_ziehen(welt.ich.ort):
		t = "E halten: Am Wurzelhaar ziehen" if welt.pfropf.zug < 0.02 else "Zieh!  %d %%" % int(welt.pfropf.zug * 100.0)
	elif welt.anfall.laeuft:
		t = welt.anfall.aufforderung()
	elif welt.kanone.zielt() or welt.kanone.nah(welt.ich.ort):
		t = welt.kanone.aufforderung()
	elif welt.lager.umschlag and welt.lager.umschlag.nah(welt.ich.ort):
		t = welt.lager.umschlag.aufforderung()
	elif welt.lager.zuwachs.friseur and welt.lager.zuwachs.friseur.nah(welt.ich.ort):
		t = welt.lager.zuwachs.friseur.aufforderung()
	elif welt.lager.zuwachs.turm and welt.lager.zuwachs.turm.nah(welt.ich.ort):
		t = welt.lager.zuwachs.turm.aufforderung()
	elif welt.himmelslager.aufforderung() != "":
		t = welt.himmelslager.aufforderung()
	elif welt.nieswurz.nah(welt.ich.ort):
		t = "E: Nieswurz gießen (%d Hatschis)" % Spiel.stand.hatschi_frei if Spiel.stand.hatschi_frei > 0 else "E: Nieswurz ansehen"
	elif welt.lager.nachttisch and welt.lager.nachttisch.nah(welt.ich.ort):
		t = welt.lager.nachttisch.aufforderung()
	elif welt.leine.aufforderung() != "":
		t = welt.leine.aufforderung()
	elif welt.bank.nah(welt.ich.ort):
		t = welt.bank.aufforderung()
	elif welt.schichtwelt and welt.schichtwelt.orgel and welt.schichtwelt.orgel.laeuft() and welt.schichtwelt.orgel.aufforderung() != "":
		t = welt.schichtwelt.orgel.aufforderung()
	elif Spiel.frei("kitzelrausch") and welt.kitzel.regel.voll(welt.kitzel.zahlen()):
		t = "C: Bruno kitzeln!" if welt.kitzel.fenster() <= 0.0 else "C: Gleich noch einmal! Das wird ein Lachanfall"
	elif welt.ich.werkzeug == "angel" and welt.ich.im_nabel() and not welt.ich.sitzt and welt.ich.angel.aufforderung() != "":
		t = welt.ich.angel.aufforderung()
	elif welt.ich.werkzeug == "feder" and not welt.ich.feder.an and welt.kitzel.regel.pause <= 0.0:
		t = "Linke Maustaste: über nackte Haut streichen"
	elif welt.lager.an_tafel(welt.ich.ort, welt.ich.blick()):
		t = "E: Werkstatt öffnen"
	elif welt.schrubbi.nah(welt.ich) >= 0:
		t = welt.schrubbi.aufforderung(welt.schrubbi.nah(welt.ich))
	elif welt.lager.zuwachs.museum.kreisel_nah(welt.ich.ort):
		t = "E: Auf den Kreisel setzen"
	elif welt.lager.zuwachs.laternen and welt.lager.zuwachs.laternen.nah(welt.ich.ort) >= 0:
		t = "E: An der Laterne zupfen"
	elif welt.lager.zuwachs.sternwarte and (welt.lager.zuwachs.sternwarte.schaut or welt.lager.zuwachs.sternwarte.nah(welt.ich.ort)):
		t = welt.lager.zuwachs.sternwarte.aufforderung()
	elif welt.schichtwelt and not welt.schichtwelt.trichter.faehrt(welt.ich.id):
		var sw := welt.schichtwelt
		var faden := sw.knoten.ende_nah(welt.ich.ort) if sw.knoten else -1
		if faden >= 0:
			t = "E halten: Am Faden ziehen" if sw.knoten.zug[faden] < 0.02 else "Zieh!  %d %%" % int(sw.knoten.zug[faden] * 100.0)
		elif sw.nest and sw.nest.tau.nah(welt.ich.ort) >= 0:
			t = sw.nest.tau.aufforderung()
		elif welt.ich.druck.zustand == Ueberdruck.Z.HAELT:
			t = "Luft anhalten …  %d" % ceili((1.0 - welt.ich.druck.anteil()) * 3.0)
		elif welt.ich.saugen.ladung > 0.0:
			t = "Alles auf einmal …  %d %%" % int(welt.ich.saugen.ladung * 100.0)
		elif sw.nest and _nest_aufforderung() != "":
			t = _nest_aufforderung()
		elif welt.ich.presse.fortschritt > 0.02:
			t = "Pressen …  %d %%" % int(welt.ich.presse.fortschritt * 100.0)
		elif sw.wolken and sw.wolken.aufforderung(welt.ich) != "":
			t = sw.wolken.aufforderung(welt.ich)
		elif sw.moor and sw.moor.aufforderung(welt.ich) != "":
			t = sw.moor.aufforderung(welt.ich)
		elif sw.piercing and sw.piercing.aufforderung(welt.ich) != "":
			t = sw.piercing.aufforderung(welt.ich)
		elif sw.zimmer and sw.zimmer.aufforderung() != "":
			t = sw.zimmer.aufforderung()
		elif welt.ich.beutel.aussen and welt.ich.beutel.ziel >= 0:
			t = "Falten …  %d %%" % int(sw.brocken.liste[welt.ich.beutel.ziel].arbeit * 100.0)
		elif sw.festplatz and sw.festplatz.aufforderung(welt.ich) != "":
			t = sw.festplatz.aufforderung(welt.ich)
		elif sw.stoepsel and sw.stoepsel.nah(welt.ich.ort):
			t = sw.stoepsel.aufforderung()
		elif sw.blase and sw.blase.nah(welt.ich.ort):
			t = sw.blase.aufforderung()
		elif sw.haarspray and sw.haarspray.tolle.aufforderung() != "":
			t = sw.haarspray.tolle.aufforderung()
		elif sw.gross and sw.gross.nah(welt.ich.ort) >= 0:
			t = sw.gross.aufforderung()
		elif sw.trommel.nah(welt.ich.ort) and sw.trommel.aufforderung() != "":
			t = sw.trommel.aufforderung()
		elif sw.karte and sw.karte.nah(welt.ich.ort):
			t = sw.karte.aufforderung()
		elif sw.murmel and sw.murmel.nah(welt.ich.ort):
			t = sw.murmel.aufforderung()
		elif sw.fest and sw.fest.nah(welt.ich.ort):
			t = sw.fest.aufforderung()
		elif sw.ereignisse and sw.ereignisse.tanz_nah(welt.ich.ort):
			t = "E: Mittanzen"
		elif sw.brett and sw.brett.aufforderung() != "":
			t = sw.brett.aufforderung()
		elif sw.licht and _salz_aufforderung() != "":
			t = _salz_aufforderung()
		elif sw.muehlen.nah(welt.ich.ort) and not welt.ich.sitzt and sw.muehlen.aufforderung(welt.ich.ort) != "":
			t = "E: " + sw.muehlen.aufforderung(welt.ich.ort)
		elif welt.ich.frost.ziel >= 0 and sw.hoehle:
			var kl := sw.brocken as Klumpen
			if kl.gefroren(welt.ich.frost.ziel):
				t = "Glas! Rechte Maustaste: zerschlagen"
			elif welt.ich.frost.an or welt.ich.frost.gemerkt > 0.0:
				t = "Einfrieren …  %d %%" % int(welt.ich.frost.gemerkt * 100.0)
		elif sw.schlote and _schlot_aufforderung() != "":
			t = _schlot_aufforderung()
		elif sw.see and sw.see.ente.schatz_nah(welt.ich.ort):
			t = "E: In die Ente greifen"
		elif welt.ich.schaum.ziel >= 0 and (welt.ich.schaum.an or sw.brocken.liste[welt.ich.schaum.ziel].arbeit > 0.0):
			t = "Einschäumen …  %d %%" % int(sw.brocken.liste[welt.ich.schaum.ziel].arbeit * 100.0)
		elif welt.ich.harke.an and welt.ich.harke.ziel >= 0:
			t = "Lösen …  %d %%" % int(sw.brocken.liste[welt.ich.harke.ziel].arbeit * 100.0)
		elif welt.ich.werkzeug == "harke" and welt.ich.harke.ziel >= 0:
			t = "Linke Maustaste halten und zurücklaufen"
		elif welt.ich.hammer.riss >= 0:
			t = "Riss aufhämmern …  %d %%" % int(sw.chip.arbeit[welt.ich.hammer.riss] * 100.0)
		elif welt.ich.hammer.an and welt.ich.hammer.ziel >= 0:
			t = "Knacken …  %d %%" % int(sw.brocken.liste[welt.ich.hammer.ziel].arbeit * 100.0)
		elif welt.ich.sitzt or sw.schlitten.mein_platz() >= 0:
			t = ""
		elif welt.blickwahl.ist("keks"):
			t = "E: Glückskeks knacken"
		elif welt.blickwahl.ist("fahrzeug"):
			var wagen := sw.fahrzeug_nah(welt.ich.ort)
			t = wagen.anrede() if wagen else "" # der Blick ist einen Moment älter als der Ort
		elif welt.blickwahl.ist("schlitten"):
			t = "E: In den Chips-Schlitten steigen"
		elif welt.blickwahl.ist("feuerwerk"):
			t = "E: Rakete anzünden"
		elif welt.blickwahl.ist("halm"):
			t = "E: Durch den Halm nach oben" if not sw.laeufer_rufbar() else "E: Nach oben.  Umschalt und E: Laufsauger rufen"
	var frei := t == "" and not welt.finale.laeuft()
	if frei and welt.seilbahn.aufforderung() != "":
		t = welt.seilbahn.aufforderung()
	if frei and t == "" and welt.blickwahl.ist("basar"):
		t = "E: Basar ansehen"
	zeigt_reitmilbe = frei and t == "" and welt.reitmilbe.aufforderung() != ""
	if zeigt_reitmilbe:
		t = welt.reitmilbe.aufforderung()
	t = Riese.beim_namen(t)
	_aufforderung.visible = t != ""
	if t != "" and t != _aufforderung_text.text:
		_aufforderung_text.text = t
		_mittig(_aufforderung, 0.0)
	# beim Trommeln muss man das Fell sehen, dann rutscht der Kasten nach unten
	var trommelt := welt.schichtwelt != null and welt.schichtwelt.trommel.dabei()
	_aufforderung.position.y = _wurzel.size.y * 0.5 + (330.0 if trommelt else 120.0)

## Erklärt nur, was gerade neu ist, und verschwindet, sobald es klappt. Die ersten Handgriffe stehen in grundlehren.gd.
var _lehren: Grundlehren
var _schicht_lehren: Schichtlehren
var _schon: Dictionary = {}           # was schon einmal benutzt wurde, liegt auch im Spielstand

## Pupsschlote: was die Taste oder die Maus gerade bewirkt
func _schlot_aufforderung() -> String:
	var s := welt.ich
	var sw := welt.schichtwelt
	if not s.im_nabel():
		return ""
	if sw.schlote.surft:
		return "E: Loslassen" if s.ort.y < Schlote.DECKE - 9.0 else ""
	if s.sitzt:
		return ""
	if welt.blickwahl.ist("bohne") or welt.blickwahl.ist("") and sw.bohnen.nah(s.ort) and not sw.bohnen.bereit():
		return sw.bohnen.aufforderung()
	if Spiel.frei("schlotsurfen") and sw.schlote.auf_schlot(s.ort) >= 0 and not s.ballon.an:
		return "Gleich pufft er. Genau dann Leertaste!"
	if s.werkzeug == "gasballon":
		if s.ballon.ladung > 0.0:
			return "Voll! Loslassen" if s.ballon.ladung >= 1.0 else "Füllen …  %d %%" % int(s.ballon.ladung * 100.0)
		if s.ballon.kein_gas > 0.0:
			return "Hier ist kein Gas. Näher an einen Schlot oder eine Wolke"
	elif s.werkzeug == "blubberbombe" and s.blubber.laedt():
		return "Aufschäumen …  %d %%" % int(s.blubber.ladung * 100.0)
	return ""

## Salzkristalle: was die Taste oder die Maus gerade bewirkt
func _salz_aufforderung() -> String:
	var s := welt.ich
	var sw := welt.schichtwelt
	if not s.im_nabel() or s.sitzt or sw.schnitt.kino():
		return ""
	if sw.schnitt.aufforderung() != "":
		return sw.schnitt.aufforderung()
	if sw.licht.staender_nah(s.ort):
		return "E: Laserpointer vom Ständer nehmen"
	if s.werkzeug == "taschenspiegel" and s.handspiegel.haelt < 0 and sw.licht.spiegel.im_blick(s.auge(), s.blick(), Taschenspiegel.REICHT) >= 0:
		return "Linke Maustaste halten: drehen.  Rechte Maustaste: zurücknehmen"
	if s.werkzeug == "lichtsense" and s.sense.laedt():
		return "Aufladen …  %d %%" % int(s.sense.ladung * 100.0)
	if s.laser.an and sw.licht.dunkel:
		return "Batterie leer"
	return ""

## Nest des Urfussels: wie weit das Glas geladen und das Büschel gelöst ist
func _nest_aufforderung() -> String:
	var s := welt.ich
	var br := welt.schichtwelt.brocken
	if s.glas.an():
		return "Wirf! Loslassen" if s.glas.anteil() >= 1.0 else "Der Sturm wird wild …  %d %%" % int(s.glas.anteil() * 100.0)
	var k := br.im_blick(s.auge(), s.blick(), 5.0)
	if k >= 0 and br.liste[k].arbeit > 0.0 and s.steuerung.saugen and s.werkzeug != "sauger":
		return "Lösen …  %d %%" % int(br.liste[k].arbeit * 100.0)
	return ""

var _lehre_text := ""
## Nebensachen wie Kitzelfeder und Angel: einmal zeigen, dann nie wieder, auch nicht nach dem nächsten Start.
const NEBENBEI_S := 12.0
var _neben_uhr: Dictionary = {}
var _liest := 0.0                       # so viel Zeit hatte man in diesem Bild zum Lesen

func _nebenbei(was: String, text: String) -> String:
	if (Einstellungen.hole("gelernt") as Dictionary).has(was):
		return ""
	_neben_uhr[was] = float(_neben_uhr.get(was, 0.0)) + _liest
	if _neben_uhr[was] > NEBENBEI_S:
		_gelernt(was)
	return text

func _gelernt(was: String) -> void:
	var alles: Dictionary = Einstellungen.hole("gelernt")
	if not alles.has(was):
		alles = alles.duplicate()
		alles[was] = true
		Einstellungen.merken("gelernt", alles)

func _lehre_zeigen() -> void:
	var st := Spiel.stand
	_lehren.mitschreiben(get_process_delta_time())
	if _schon.size() != st.gelernt.size(): # was einmal sitzt, wird auch nach dem Laden nicht wieder erklärt
		_schon.merge(st.gelernt)
		st.gelernt.merge(_schon)
	var s := welt.ich
	var t := ""
	if st.stufen.is_empty() and st.verdient < 40.0 and st.hatschi_gesamt == 0 and not (Einstellungen.hole("gelernt") as Dictionary).is_empty(): # ganz neues Spiel: alles wieder erklären
		Einstellungen.merken("gelernt", {})
	_liest = 0.0 if _aufforderung.visible or menue_offen.call() else get_process_delta_time()
	t = _lehren.anfang()
	if t != "":
		pass
	elif Spiel.frei("handsauger") and not Spiel.frei("rasierer") and welt.haare_gefaellt == 0 and st.zeit_seit_sauger > 25.0:
		t = "2 drücken: Schere nehmen" if not s.werkzeug in ["schere", "rasierer"] else "An ein großes Haar gehen, linke Maustaste: schneiden"
	elif st.schicht_nr == 1 and st.nieser == 0 and welt.haare_gefaellt > 8 and welt.haare_gesaugt == 0 and s.werkzeug not in ["hobel", "schaum"]:
		t = "1 drücken: Sauger nehmen" if s.werkzeug != "sauger" else "Linke Maustaste halten: die gefallenen Haare einsaugen"
	elif st.schicht_nr == 2 and float(st.lage()["zeit"]) > 4.0 and not Spiel.stand.unten_offen():
		if not s.im_nabel() and float(st.lage()["geraeumt"]) <= 0.0:
			t = "In den Nabel springen! Man landet weich."
		elif s.im_nabel() and float(st.lage()["geraeumt"]) <= 0.0 and s.saugen.fuellung() > 0.6:
			t = "In den roten Fangtrichter schießen, der Halm bringt alles zur Mühle"
		elif Spiel.frei("harke") and s.im_nabel() and s.werkzeug != "harke" and st.lage()["zeit"] < 150.0 and not _schon.has("harke"):
			t = "2 drücken: Fusselharke nehmen und einen großen Brocken lösen"
	else:
		t = _schicht_lehren.lehre(_liest)
	if t == "" and not Spiel.ist_bereit() and not s.sitzt and _einblendungen.jetzt.is_empty(): # nie am Ende einer Schicht, und nicht dasselbe zweimal zugleich
		t = _lehren.koennen(_liest)
	if t == "" and not Spiel.ist_bereit() and not s.sitzt:
		if Spiel.frei("kitzelrausch"):
			t = _nebenbei("feder", "3 drücken: Kitzelfeder nehmen")
		if t == "" and Spiel.frei("angel") and s.im_nabel():
			t = _nebenbei("angel", "4 drücken: Fusselangel nehmen")
	if s.werkzeug in ["feder", "angel"]:
		_gelernt(s.werkzeug)
	if s.harke.an:
		_schon["harke"] = true
	_lehre_kasten.visible = t != "" and not _aufforderung.visible
	if t != "" and t != _lehre_text:
		_lehre_text = t
		_lehre.text = _umbrochen(_lehre, t, _platz(BREIT))
		_mittig(_lehre_kasten, 0.0)
