class_name Mitspielfeld
extends VBoxContainer
## Im Pausenmenü: das eigene Spiel für Freunde öffnen, im selben WLAN und übers Internet, mit den Adressen zum Kopieren.

const GRUEN := Color("2d6b52")

var _auf: Button
var _kasten: PanelContainer
var _daheim: Array = []          # [Beschriftung, Knopf] der Zeile
var _draussen: Array = []
var _hinweis: Label

func _ready() -> void:
	add_theme_constant_override("separation", 12)
	_auf = Stil.knopf("Mit Freunden spielen", 26, GRUEN)
	_auf.pressed.connect(_aufmachen)
	add_child(_auf)
	_kasten = Stil.kasten(Stil.FILZ.darkened(0.3), 20.0)
	add_child(_kasten)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	var rand := MarginContainer.new()
	for s: String in ["left", "right", "top", "bottom"]: rand.add_theme_constant_override("margin_" + s, 8)
	_kasten.add_child(rand)
	rand.add_child(v)
	_daheim = _zeile(v, "Im selben WLAN")
	_draussen = _zeile(v, "Übers Internet")
	_hinweis = Stil.schrift("", 20, Stil.GARN)
	_hinweis.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hinweis.custom_minimum_size.x = 540
	v.add_child(_hinweis)
	(_daheim[1] as Button).pressed.connect(func() -> void: _kopieren(_daheim))
	(_draussen[1] as Button).pressed.connect(func() -> void:
		if Netz.freigabe.lage == Freigabe.OFFEN: _kopieren(_draussen)
		else: Netz.freigabe.oeffnen())
	Netz.freigabe.geaendert.connect(fuellen)
	fuellen()

static func _zeile(v: Control, name: String) -> Array:
	var z := HBoxContainer.new()
	z.add_theme_constant_override("separation", 14)
	v.add_child(z)
	var n := Stil.schrift(name, 22, Stil.GARN)
	n.custom_minimum_size.x = 190
	z.add_child(n)
	var a := Stil.schrift("", 26, Stil.CREME)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	z.add_child(a)
	var k := Stil.knopf("Kopieren", 20, GRUEN)
	z.add_child(k)
	return [a, k]

func _aufmachen() -> void:
	if not Netz.verbunden and Netz.gastgeber_werden() != OK:
		_auf.text = "Das geht gerade nicht. Läuft das Spiel zweimal?"
		return
	get_tree().paused = false
	fuellen()

func _kopieren(z: Array) -> void:
	DisplayServer.clipboard_set((z[0] as Label).text)
	(z[1] as Button).text = "Kopiert!"
	await get_tree().create_timer(1.5).timeout
	fuellen()

func fuellen() -> void:
	var offen := Netz.verbunden and Spiel.bin_gastgeber()
	_auf.visible = not offen
	_auf.text = "Mit Freunden spielen"
	_kasten.visible = offen
	if not offen:
		return
	var f := Netz.freigabe
	var hier := Freigabe.heimadressen()
	(_daheim[0] as Label).text = f.daheim if f.daheim != "" else hier[0] if not hier.is_empty() else "kein Heimnetz gefunden"
	(_daheim[1] as Button).text = "Kopieren"
	(_daheim[1] as Button).visible = f.daheim != "" or not hier.is_empty()
	(_draussen[0] as Label).text = {Freigabe.ZU: "noch zu", Freigabe.SUCHT: "Der Router wird gefragt …", Freigabe.OFFEN: f.adresse}.get(f.lage, "ging nicht")
	var k := _draussen[1] as Button
	k.text = {Freigabe.ZU: "Öffnen", Freigabe.SUCHT: "Öffnen", Freigabe.OFFEN: "Kopieren"}.get(f.lage, "Nochmal")
	k.disabled = f.lage == Freigabe.SUCHT
	_hinweis.text = {
		Freigabe.OFFEN: "Offen! Schick die Adresse deinen Freunden. Sie klicken im Hauptmenü auf „Bei Freunden mitspielen“. Zu ist es wieder, wenn du ins Hauptmenü gehst.",
		Freigabe.KEIN_ROUTER: "Dein Router meldet sich nicht. Bei einer FRITZ!Box muss unter Heimnetz, Netzwerk, Netzwerkeinstellungen „Statusinformationen über UPnP übertragen“ an sein. Oder ein Freund öffnet sein Spiel und du kommst zu ihm.",
		Freigabe.ABGELEHNT: "Dein Router erlaubt es nicht. Bei einer FRITZ!Box: Internet, Freigaben, diesen PC auswählen und „Selbstständige Portfreigaben erlauben“ ankreuzen.",
		Freigabe.KEINE_ADRESSE: "Dein Anschluss hat keine eigene Internetadresse, darum kommt von außen niemand herein. Lass einen Freund sein Spiel öffnen, dann trittst du bei ihm bei.",
	}.get(f.lage, "Fragt Windows nach der Firewall, klick auf „Zulassen“. Für Freunde außerhalb von deinem WLAN klick auf „Öffnen“.")
