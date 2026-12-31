extends Node
## Eine laufende Partie: Welt, Anzeige, Tafel und Pausenmenü.

const ENDE_NACH_S := 6.0 # so lange nach dem letzten Durchbruch kommt der Rückblick

@onready var welt: Welt = $Welt
var anzeige: Anzeige
var tafel: Tafel
var pause: Pausenmenue
var ende: Endtafel
var wurz: Nieswurztafel
var umbau: Umbautafel
var milbenkarte: Milbenkarte
var basarkarte: Basarkarte
var admin: Adminmenue
var _ende_gezeigt := false
var _ende_uhr := 0.0
var _war_kino := false

func _ready() -> void:
	Steuerung.tasten_anlegen()
	Admin.szene = self
	add_child(Knallbild.new())
	anzeige = Anzeige.new()
	anzeige.welt = welt
	add_child(anzeige)
	welt.eingetaucht.connect(func() -> void: add_child(Schlammblende.new()))
	var atem := Atemblende.new()
	atem.welt = welt
	add_child(atem)
	welt.verrusst.connect(func() -> void: add_child(Russblende.new()))
	welt.geplatzt.connect(func() -> void: add_child(Kaugummiblende.new()))
	tafel = Tafel.new()
	add_child(tafel)
	var rueck := Rueckkauf.new()
	rueck.welt = welt
	rueck.tafel = tafel
	add_child(rueck)
	wurz = Nieswurztafel.new()
	add_child(wurz)
	umbau = Umbautafel.new()
	add_child(umbau)
	milbenkarte = Milbenkarte.new()
	add_child(milbenkarte)
	basarkarte = Basarkarte.new()
	add_child(basarkarte)
	anzeige.menue_offen = func() -> bool: return [pause, tafel, wurz, umbau, milbenkarte, basarkarte, admin].any(func(t: CanvasLayer) -> bool: return t and t.visible)
	basarkarte.visibility_changed.connect(func() -> void: anzeige.fundkarte_verdecken(basarkarte.visible))
	admin = Adminmenue.new()
	add_child(admin)
	pause = Pausenmenue.new()
	add_child(pause)
	pause.zum_admin.connect(func() -> void:
		pause.schliessen()
		admin.oeffnen())
	ende = Endtafel.new()
	add_child(ende)
	pause.zum_menue.connect(_zum_menue)
	pause.einstellungen_offen.connect(func(ja: bool) -> void: anzeige.visible = not ja and not Admin.anzeige_weg) # freie Sicht auf die Grafik
	ende.zum_menue.connect(_zum_menue)
	ende.von_vorn.connect(welt.finale.weiter)
	welt.finale.abspann.connect(func() -> void:
		_menues_zu()
		ende.nach_bruno())
	_ende_gezeigt = Riese.schluss(Spiel.bal, Spiel.stand)
	Spiel.runde_neu.connect(func(_h: int) -> void: _neu_aufbauen.call_deferred())
	if welt.autospieler == null:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Netz.getrennt.connect(func(grund: String) -> void:
		pause.oeffnen(grund))
	if Netz.verbunden and not Spiel.bin_gastgeber():
		Netz.eigene_welt_steht()
		welt.welt_anfragen.rpc(welt.gebaute_schicht()) # der Gastgeber schickt die Welt, alle zeigen ihr Werkzeug
	if Spiel.frische_hatschis > 0:
		_nach_dem_nieser()
	if Spiel.stand.spielzeit < 1.0 and Spiel.stand.schicht_nr == 1:
		if is_instance_valid(Ladebild.da):
			await Ladebild.da.weg
		get_tree().create_timer(0.8).timeout.connect(func() -> void:
			anzeige.einblenden("Der Haardschungel", "Ganz unten im Nabel steckt Brunos Ehering. Heute ist Hochzeit."))

## Ein Mitspieler kann den großen Moment auslösen, während man noch auf die Knopftafel schaut.
func _menues_zu() -> void:
	for t: CanvasLayer in [pause, tafel, wurz, umbau, milbenkarte, basarkarte]:
		if t.visible:
			t.call("schliessen")

func _kino() -> bool:
	return welt.anfall.kino() or welt.schichtwelt != null and welt.schichtwelt.orgel != null and welt.schichtwelt.orgel.kino()

func _zum_menue() -> void:
	Spiel.nieser_still_vollenden() # wer mitten im Nieser geht, hat trotzdem geniest
	Spiel.sichern()
	Spiel.laeuft = false
	Admin.vergessen()
	Netz.trennen()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	get_tree().change_scene_to_file.call_deferred("res://src/oberflaeche/start.tscn")

## Das Weiß reißt auf: erst Ruhe, dann der Merksatz, dann die Hatschis.
func _nach_dem_nieser() -> void:
	var n := Spiel.frische_hatschis
	Spiel.frische_hatschis = 0
	welt.nach_dem_nieser(n)
	welt.hatschis.gefangen.connect(anzeige.hatschi)
	if is_instance_valid(Nieserblende.da):
		await Nieserblende.da.klar
		Einstellungen.verstummen(0.0)
	if not is_inside_tree():
		return
	if Riese.bei_rocko() and not Spiel.stand.rocko.get("angekommen", false):
		await _ankommen(Rockoankunft.new())
	elif Riese.bei_groesstem() and not Spiel.stand.groesster.get("angekommen", false):
		await _ankommen(Riesenankunft.new())
	await get_tree().create_timer(1.8, false).timeout
	anzeige.einblenden("Angenäht ist angenäht.", "Nur die Stufen fallen ab. Alles, was ihr könnt, bleibt.")
	await get_tree().create_timer(2.2, false).timeout
	if is_instance_valid(welt.hatschis):
		welt.hatschis.los()
	if Spiel.stand.goldschicht > 0:
		await get_tree().create_timer(4.0, false).timeout
		anzeige.einblenden("Goldener Staub", "Diese Runde ist Schicht %d vergoldet: %s." % [Spiel.stand.goldschicht, Spiel.bal.schicht(Spiel.stand.goldschicht)["name"]])

## Der Umzug zum nächsten Riesen, einmal je Spielstand
func _ankommen(a: Node) -> void:
	a.set("welt", welt)
	add_child(a)
	a.call("aufbauen")
	await Signal(a, "fertig")

## Nach dem Großen Nieser steht eine frische Welt da. Der Name bleibt, damit sich alle Mitspieler wiederfinden.
func _neu_aufbauen() -> void:
	var eltern := get_parent()
	var neu: Node = load("res://src/oberflaeche/spielszene.tscn").instantiate()
	neu.get_node("Welt").autospieler = welt.autospieler
	neu.name = name
	var war_szene := get_tree().current_scene == self
	var baum := get_tree()
	eltern.remove_child(self)
	queue_free()
	eltern.add_child(neu)
	if war_szene:
		baum.current_scene = neu

func _process(dt: float) -> void:
	if _kino() != _war_kino:
		_war_kino = not _war_kino
		if _war_kino:
			_menues_zu()
	if not _ende_gezeigt and Riese.schluss(Spiel.bal, Spiel.stand):
		_ende_uhr += dt
		if _ende_uhr > ENDE_NACH_S:
			_ende_gezeigt = true
			ende.oeffnen()

func _unhandled_input(e: InputEvent) -> void:
	if ende.visible:
		return
	if admin.visible:
		if e.is_action_pressed("menue"):
			admin.schliessen()
			get_viewport().set_input_as_handled()
		return
	if pause.visible and e.is_action_pressed("menue"): # auch mitten im Nieser: Beim Wechsel in ein anderes Fenster geht die Pause von selbst auf
		pause.schliessen()
		get_viewport().set_input_as_handled()
		return
	if _kino():
		return
	if milbenkarte.visible or basarkarte.visible:
		return
	for t: CanvasLayer in [wurz, umbau]:
		if t.visible:
			if e.is_action_pressed("tafel") or e.is_action_pressed("menue") or e.is_action_pressed("benutzen"):
				t.call("schliessen")
				get_viewport().set_input_as_handled()
			return
	if e.is_action_pressed("tafel") and not pause.visible and not welt.finale.laeuft():
		tafel.umschalten()
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("menue"):
		if tafel.visible:
			tafel.schliessen()
		else:
			pause.umschalten()
		get_viewport().set_input_as_handled()
	elif welt.finale.laeuft():
		return
	elif e.is_action_pressed("benutzen"):
		if tafel.visible:
			tafel.schliessen()
		elif not pause.visible and not welt.ich.gebunden and welt.lager.umschlag and welt.lager.umschlag.nah(welt.ich.ort):
			Spiel.umschlag_oeffnen()
		elif not pause.visible and not welt.ich.gebunden and welt.lager.zuwachs.friseur and welt.lager.zuwachs.friseur.nah(welt.ich.ort):
			welt.lager.zuwachs.friseur.benutzen()
		elif not pause.visible and not welt.ich.gebunden and welt.lager.zuwachs.turm and welt.lager.zuwachs.turm.nah(welt.ich.ort):
			welt.lager.zuwachs.turm.benutzen()
		elif not pause.visible and not welt.ich.gebunden and welt.nieswurz.nah(welt.ich.ort) and not welt.anfall.laeuft:
			wurz.oeffnen()
		elif not pause.visible and not welt.ich.gebunden and welt.leine.nummer() >= 0:
			welt.leine.benutzen()
		elif not pause.visible and not welt.ich.gebunden and not welt.ich.sitzt and welt.bank.nah(welt.ich.ort) and not welt.anfall.laeuft:
			umbau.oeffnen()
		elif not pause.visible and welt.blickwahl.ist("basar"):
			basarkarte.oeffnen()
		elif not pause.visible and welt.lager.an_tafel(welt.ich.ort, welt.ich.blick()):
			tafel.oeffnen()
		elif not pause.visible and not welt.ich.gebunden and welt.reitmilbe.nah(welt.ich.ort) and anzeige.zeigt_reitmilbe:
			milbenkarte.oeffnen(welt.reitmilbe.daten(welt.ich.id))

func _notification(was: int) -> void:
	if was == NOTIFICATION_APPLICATION_FOCUS_OUT and not is_instance_valid(Ladebild.da) and welt and welt.autospieler == null and not Netz.verbunden and pause and not pause.visible and not tafel.visible and not wurz.visible and not umbau.visible and not milbenkarte.visible and not basarkarte.visible and not ende.visible and not admin.visible:
		pause.oeffnen()
