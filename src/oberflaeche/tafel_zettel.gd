class_name TafelZettel
extends Filzstueck
## Der Zettel neben dem Knopf: Name, was er bringt (in echten Zahlen), Preis und was noch fehlt.

const WERTE := {
	"saugkraft": ["Saugkraft", ""], "tank": ["Platz im Tank", ""], "schluckgroesse": ["Schluckt Größe", ""], "saug_reichweite": ["Reichweite", " m"],
	"saug_winkel_grad": ["Breite des Sogs", "°"], "schussrate": ["Schüsse je Sekunde", ""], "loesekraft": ["Schnittkraft", ""], "mahd_breite": ["Breite der Bahn", " m"],
	"lauftempo": ["Lauftempo", " m/s"], "preis": ["Geld je Fussel", "x"], "schwung_bonus_max": ["Volles Tempo zahlt", "%"], "schwung_haltezeit_s": ["Schwung hält", " s"],
	"fangtrichter": ["Fangtrichter", ""], "fusionsstufe": ["Pressstufe", ""], "ereignis_menge": ["Fusseln beim Knurren", "x"], "rausch_dauer_s": ["Kitzelrausch", " s"],
	"helfer_tempo": ["Tempo der Helfer", "x"], "milben_platz": ["Platz für Milben", ""], "milben_leistung": ["Leistung der Milben", "x"], "milben_wachstum": ["Milben vermehren sich", "x"],
	"roboter": ["Roboter", ""], "groesse": ["Alles am Sauger", "x"], "schwung_je_fussel": ["Schwung je Treffer", "%"], "gold_bonus": ["Goldglück", "%"], "funde_bonus": ["Fundglück", "%"],
}
const ART := {"neu": "Neu", "zahl": "Mehrere Stufen", "verhalten": "Verändert, wie es sich spielt"}

var _name: Label
var _art: Label
var _text: Label
var _werte: GridContainer
var _preis: Label
var _hinweis: Label
var _alt: Label              # Zeile unter dem Preis: warum er anders ist als sonst
var _id := ""

static func bauen() -> TafelZettel:
	var z := TafelZettel.new()
	z.farbe = Color("efe0c2")
	z.radius = 22.0
	z.naht = Color("c8552f")
	var b := StyleBoxEmpty.new()
	b.content_margin_left = 30; b.content_margin_right = 30; b.content_margin_top = 24; b.content_margin_bottom = 26
	z.add_theme_stylebox_override("panel", b)
	return z

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(v)
	_art = Stil.schrift("", 18, Color("a5452a"))
	v.add_child(_art)
	_name = Stil.schrift("", 34, Stil.TINTE, true)
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name.add_theme_constant_override("line_spacing", -6)
	v.add_child(_name)
	_text = Stil.schrift("", 22, Color("55321f"))
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_text)
	_werte = GridContainer.new()
	_werte.columns = 2
	_werte.add_theme_constant_override("h_separation", 16)
	_werte.add_theme_constant_override("v_separation", 2)
	v.add_child(_werte)
	var luft := Control.new()
	luft.custom_minimum_size.y = 4
	v.add_child(luft)
	_preis = Stil.schrift("", 32, Color("a5452a"), true)
	v.add_child(_preis)
	_alt = Stil.schrift("", 20, Color("a5452a"))
	_alt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_alt)
	_hinweis = Stil.schrift("", 20, Color("6f4a34"))
	_hinweis.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_hinweis)
	for l: Label in [_name, _text, _alt, _hinweis]:
		l.custom_minimum_size.x = 380

func zeigen(k: TafelKnopf) -> void:
	var neu := _id != k.id
	_id = k.id
	var u := k.u
	var zweig := str(Spiel.bal.roh.get("zweige", {}).get(u["zweig"], u["zweig"]))
	_name.text = u["name"]
	_text.text = u["text"]
	_text.visible = true
	_art.text = zweig + "  ·  " + str(ART.get(u["art"], ""))
	if k.mehrfach:
		_art.text = "%s  ·  Stufe %d von %d" % [zweig, k.stufe, k.stufen]
		if k.ueber > 0:
			_art.text = "%s  ·  Stufe %d + %d Überstufe%s" % [zweig, k.stufen, k.ueber, "" if k.ueber == 1 else "n"]
	elif int(u.get("nach_nieser", 0)) > 0:
		_art.text = zweig + "  ·  Nieserknopf"
	_alt.visible = false
	if k.art == "wahl":
		_art.text = zweig + "  ·  Entweder oder"
	for c in _werte.get_children():
		_werte.remove_child(c)
		c.queue_free()
	_preis.visible = true
	_preis.add_theme_color_override("font_color", Color("a5452a"))
	match k.status:
		Kaeufe.Status.RAETSEL:
			_name.text = "???"
			_text.visible = false
			_preis.visible = false
			if k.wartet_auf_nieser:
				_art.text = zweig + "  ·  Nieserknopf"
				_hinweis.text = "Steckt noch in der Nase. Fliegt beim nächsten Großen Nieser heraus."
				_ende(neu)
				return
			var fehlt: Array = (u["braucht"] as Array).filter(func(b: String) -> bool: return Kaeufe.stufe(Spiel.stand, b) <= 0)
			_hinweis.text = "Näh zuerst an: " + ", ".join(fehlt.map(func(b: String) -> String: return str(Spiel.bal.nach_id[b]["name"])))
		Kaeufe.Status.FERTIG:
			_preis.visible = k.art == "wahl"
			if k.art == "wahl":
				_preis.text = "Liegt bereit" if k.getauscht else "Eingesteckt"
				_hinweis.text = "Anklicken zum Umstecken, kostet nichts." if k.getauscht else "Umstecken geht jederzeit und kostet nichts."
			else:
				_hinweis.text = "Alle Stufen angenäht." if k.mehrfach else "Angenäht."
			_wirkung(u, 0)
		Kaeufe.Status.KAUFBAR:
			_preis.text = k.preis_text
			_preis.add_theme_color_override("font_color", Color("2c7a45"))
			_hinweis.text = "Gedrückt halten zum Annähen"
			if k.art == "wahl":
				_hinweis.text = "Gedrückt halten zum Annähen. Du bezahlst nur einmal und bekommst beide."
			_preisgrund(k)
			_wirkung(u, 1)
		_:
			_preis.text = k.preis_text
			var rest := Kaeufe.preis(Spiel.bal, Spiel.stand, k.id) - Spiel.stand.geld
			_hinweis.text = "Es fehlen noch " + Zahlen.geld(ceilf(rest))
			var je := Spiel.euro_pro_minute()
			if je > 0.0 and rest / je < 60.0:
				var min_ := rest / je
				_hinweis.text += ", etwa " + ("unter 1 Minute" if min_ < 1.0 else ("1 Minute" if min_ < 1.5 else "%d Minuten" % roundi(min_)))
			_wirkung(u, 1)
	if k.status == Kaeufe.Status.ZU_TEUER:
		_preisgrund(k)
	_ende(neu)

## Warum der Preis anders ist als sonst: Rückkauf, Sonderangebot oder Überstufe
func _preisgrund(k: TafelKnopf) -> void:
	if k.alt_preis_text != "":
		_alt.visible = true
		_alt.text = "Sonderangebot statt " + k.alt_preis_text
	elif k.ist_rueckkauf():
		_alt.visible = true
		_alt.text = "Rückkauf fast geschenkt: Du hattest schon %d Stufe%s." % [k.hoechst, "" if k.hoechst == 1 else "n"]
	elif k.wird_ueberstufe():
		_alt.visible = true
		_alt.text = "Überstufe: kostet jedes Mal das Vierfache."
		if Riese.geht_tiefer(Spiel.bal, Spiel.stand.tiefste):
			_alt.text += " Die nächste Schicht bringt wieder normale Stufen."

func _ende(neu: bool) -> void:
	reset_size()
	(func() -> void: reset_size()).call_deferred()
	if neu:
		pivot_offset = Vector2(0, 60)
		scale = Vector2(0.94, 0.94)
		modulate.a = 0.0
		var t := create_tween().set_parallel()
		t.tween_property(self, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(self, "modulate:a", 1.0, 0.09)

## Rechnet die echte Wirkung aus: Werte jetzt und mit einer Stufe mehr.
func _wirkung(u: Dictionary, mehr: int) -> void:
	var stand := Spiel.stand
	var id: String = u["id"]
	var jetzt := Spiel.werte()
	var dann := jetzt
	if mehr > 0:
		var alt: Variant = stand.stufen.get(id)
		var gruppe: String = u.get("wahlgruppe", "")
		var wahl: Dictionary = stand.spieler_daten(Spiel.profil)["wahl"]
		var alte_wahl: Variant = wahl.get(gruppe)
		stand.stufen[id] = Kaeufe.stufe(stand, id) + mehr
		if gruppe != "":
			wahl[gruppe] = id
		dann = Kaeufe.werte(Spiel.bal, stand, Spiel.profil)
		if alt == null: stand.stufen.erase(id)
		else: stand.stufen[id] = alt
		if gruppe != "":
			if alte_wahl == null: wahl.erase(gruppe)
			else: wahl[gruppe] = alte_wahl
	for e: Dictionary in u["wirkung"]:
		var name: String = e["wert"]
		if not WERTE.has(name):
			continue
		var a := float(jetzt.get(name, 1.0 if e["op"] == "mal" else 0.0))
		var b := float(dann.get(name, a))
		_werte.add_child(Stil.schrift(WERTE[name][0], 21, Color("7a5238")))
		var art: String = WERTE[name][1]
		var zahl := Stil.schrift(_wert(b, art) if mehr == 0 or is_equal_approx(a, b) else "%s  →  %s" % [_wert(a, art), _wert(b, art)], 23, Stil.TINTE, true)
		_werte.add_child(zahl)

static func _wert(x: float, art: String) -> String:
	match art:
		"%":
			return ("+%.1f %%" % (x * 100.0)).replace(".0 ", " ").replace(".", ",")
		"x":
			return "×" + _zahl(x)
	return _zahl(x) + art

static func _zahl(x: float) -> String:
	if x >= 30.0 or is_equal_approx(x, roundf(x)):
		return Zahlen.kurz(roundf(x))
	return (("%.1f" if x >= 10.0 else "%.2f") % x).trim_suffix("0").replace(".", ",")
