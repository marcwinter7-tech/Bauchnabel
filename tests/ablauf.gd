extends Node
## Klickt sich durch das echte Spiel: Menü, neues Spiel, Werkstatt, Kauf, Pause, Speichern, Weiterspielen.
## Benutzt Platz 0 und bricht darum ab, wenn dort schon ein Spielstand liegt.

var fehler := 0

func pruefe(name: String, ja: bool) -> void:
	print(("ok      " if ja else "FEHLER  ") + name)
	if not ja: fehler += 1

func _ready() -> void:
	if Speicher.vorhanden(0) and not OS.get_cmdline_user_args().has("ueberschreiben"):
		print("Abbruch: Platz 0 ist belegt."); get_tree().quit(2); return
	Speicher.loeschen(0)
	_ablauf.call_deferred()

func warte(s: float) -> void:
	await get_tree().create_timer(s).timeout

func knopf(text: String, wurzel: Node = null) -> Button:
	for b: Button in (wurzel if wurzel else get_tree().root).find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and b.text.begins_with(text): return b
	return null

func taste(aktion: String) -> void:
	for an: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = aktion; e.pressed = an
		Input.parse_input_event(e)
		await get_tree().process_frame

func _ablauf() -> void:
	# sich selbst aus der aktuellen Szene lösen, damit Szenenwechsel den Test nicht löschen
	var baum := get_tree()
	baum.current_scene = null
	baum.change_scene_to_file("res://src/oberflaeche/start.tscn")
	await warte(0.5)
	pruefe("Menü ohne Weiterspielen", knopf("Weiterspielen") == null and knopf("Neues Spiel") != null)
	knopf("Einstellungen").pressed.emit()
	await warte(0.2)
	knopf("Neues Spiel").pressed.emit()
	await warte(1.5)
	var sz := baum.current_scene
	pruefe("Spiel läuft", sz.get("welt") is Welt and Spiel.laeuft)
	Spiel._gutschrift(200.0, 10.0, 0.0, 200.0)
	await taste("tafel")
	await warte(0.4)
	pruefe("Tab öffnet die Werkstatt", (sz.get("tafel") as CanvasLayer).visible)
	var karten := (sz.get("tafel") as Node).find_children("*", "Button", true, false)
	pruefe("Karten sind da (%d)" % karten.size(), karten.size() >= 5)
	for k: Button in karten:
		if k.get("id") == "handsauger": k.pressed.emit()
	await warte(0.3)
	pruefe("Handsauger gekauft", Kaeufe.stufe(Spiel.stand, "handsauger") == 1 and is_equal_approx(Spiel.stand.geld, 188.0))
	pruefe("Sauger in der Hand", (sz.get("welt") as Welt).ich.werkzeug == "sauger")
	await taste("tafel")
	await warte(0.4)
	pruefe("Tab schließt sie", not (sz.get("tafel") as CanvasLayer).visible)
	await taste("menue")
	await get_tree().process_frame
	pruefe("Esc macht Pause", baum.paused)
	knopf("Weiterspielen").pressed.emit()
	pruefe("weiter", not baum.paused)
	await taste("menue")
	knopf("Speichern und zum").pressed.emit()
	await warte(0.8)
	pruefe("Weiterspielen steht im Menü", knopf("Weiterspielen") != null)
	knopf("Weiterspielen").pressed.emit()
	await warte(1.0)
	pruefe("Stand ist wieder da", is_equal_approx(Spiel.stand.geld, 188.0) and Kaeufe.stufe(Spiel.stand, "handsauger") == 1)
	await taste("menue")
	knopf("Für Mitspieler").pressed.emit()
	await warte(0.2)
	pruefe("offen für Mitspieler", Netz.verbunden)
	knopf("Speichern und zum").pressed.emit()
	await warte(0.6)
	knopf("Neues Spiel").pressed.emit()
	pruefe("Neues Spiel fragt nach", knopf("Wirklich neu") != null)
	Speicher.loeschen(0)
	print("ABLAUF: %d Fehler" % fehler)
	baum.quit(1 if fehler else 0)
