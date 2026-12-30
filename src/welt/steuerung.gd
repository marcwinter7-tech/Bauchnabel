class_name Steuerung
extends RefCounted
## Was ein Spieler gerade tun will. Kommt von Tastatur und Maus oder vom automatischen Spieler.

var laufen := Vector2.ZERO    # x rechts, y vorwärts
var dreh := Vector2.ZERO      # Blickbewegung in diesem Bild, Bogenmaß
var springen := false         # nur im Bild des Drückens
var springen_halten := false  # gehalten: Kaugummiblase
var saugen := false
var schiessen := false
var benutzen := false         # gehalten
var benutzen_neu := false     # nur im Bild des Drückens
var pressen := false          # gehalten: Handpresse
var rutschen := false         # gehalten: Wollsocken
var trichter_neu := false     # nur im Bild des Drückens
var zahl := 0                 # nur im Bild des Drückens: 1 bis 3, für die Wahl beim Glückskeks
var werfen_neu := false       # nur im Bild des Drückens: Sprengbrause
var pumpe_neu := false       # nur im Bild des Drückens: Tauchpumpe werfen oder holen
var kitzeln_neu := false     # nur im Bild des Drückens
var blasen := false          # gehalten: Rückspülung (gleiche Taste wie Kitzeln)
var haken := false            # gehalten: Angelhaken
var brille_neu := false       # nur im Bild des Drückens: Röntgenbrille
var klatschen_neu := false    # nur im Bild des Drückens: beim Feilschen einschlagen
var hammer_neu := false       # nur im Bild des Drückens: Fund versteigern
var milbe_neu := false       # nur im Bild des Drückens: Reitmilbe rufen, auf- und absteigen
var feder_neu := false        # nur im Bild des Drückens: Schwungspeicher loslassen
var luft := false             # gehalten: Überdruck
var seil := false             # gehalten: Rotzrakete
var werkzeug := 0             # 0 nichts, 1 Sauger, 2 Löser, 3 und 4 = Mausrad vor und zurück, 5 Feder, 6 Angel, 7 Umbau, 8 Milbenpfeife

func von_eingabe(maus: Vector2) -> void:
	var gefangen := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	laufen = Vector2.ZERO
	dreh = Vector2.ZERO
	springen = false; springen_halten = false; saugen = false; schiessen = false; benutzen = false; benutzen_neu = false
	seil = false; luft = false; blasen = false; haken = false; brille_neu = false; feder_neu = false; hammer_neu = false; klatschen_neu = false; milbe_neu = false
	pressen = false; rutschen = false; trichter_neu = false; werfen_neu = false; pumpe_neu = false; kitzeln_neu = false; zahl = 0
	werkzeug = 0
	if not gefangen:
		return
	laufen = Input.get_vector("links", "rechts", "zurueck", "vor")
	var f: float = 0.0022 * float(Einstellungen.hole("maus"))
	dreh = Vector2(-maus.x * f, -maus.y * f * (-1.0 if Einstellungen.hole("maus_umkehren") else 1.0))
	springen = Input.is_action_just_pressed("springen")
	springen_halten = Input.is_action_pressed("springen")
	saugen = Input.is_action_pressed("saugen")
	schiessen = Input.is_action_pressed("schiessen")
	benutzen = Input.is_action_pressed("benutzen")
	pressen = Input.is_action_pressed("pressen")
	seil = Input.is_action_pressed("seil")
	haken = Input.is_action_pressed("haken")
	luft = Input.is_action_pressed("luft")
	brille_neu = Input.is_action_just_pressed("brille")
	feder_neu = Input.is_action_just_pressed("schwungfeder")
	hammer_neu = Input.is_action_just_pressed("hammer")
	klatschen_neu = Input.is_action_just_pressed("klatschen")
	milbe_neu = Input.is_action_just_pressed("reitmilbe")
	rutschen = Input.is_action_pressed("rutschen")
	trichter_neu = Input.is_action_just_pressed("trichter")
	zahl = 0
	for k in 3:
		if Input.is_physical_key_pressed(KEY_1 + k):
			zahl = k + 1
	werfen_neu = Input.is_action_just_pressed("werfen")
	pumpe_neu = Input.is_action_just_pressed("pumpe")
	kitzeln_neu = Input.is_action_just_pressed("kitzeln")
	blasen = Input.is_action_pressed("kitzeln")
	benutzen_neu = Input.is_action_just_pressed("benutzen")
	if Input.is_action_just_pressed("werkzeug_1"):
		werkzeug = 1
	elif Input.is_action_just_pressed("werkzeug_2"):
		werkzeug = 2
	elif Input.is_action_just_pressed("werkzeug_feder"):
		werkzeug = 5
	elif Input.is_action_just_pressed("werkzeug_angel"):
		werkzeug = 6
	elif Input.is_action_just_pressed("werkzeug_umbau"):
		werkzeug = 7
	elif Input.is_action_just_pressed("werkzeug_pfeife"):
		werkzeug = 8
	elif Input.is_action_just_pressed("werkzeug_weiter"):
		werkzeug = 3
	elif Input.is_action_just_pressed("werkzeug_zurueck"):
		werkzeug = 4

static func tasten_anlegen() -> void:
	var t := {
		"vor": [KEY_W, KEY_UP], "zurueck": [KEY_S, KEY_DOWN], "links": [KEY_A, KEY_LEFT], "rechts": [KEY_D, KEY_RIGHT],
		"springen": [KEY_SPACE], "benutzen": [KEY_E], "tafel": [KEY_TAB], "menue": [KEY_ESCAPE],
		"pressen": [KEY_F], "rutschen": [KEY_SHIFT], "trichter": [KEY_T], "werfen": [KEY_G], "zurueckkaufen": [KEY_R], "seil": [KEY_Q], "pumpe": [KEY_V], "brille": [KEY_X], "haken": [KEY_Y], "schwungfeder": [KEY_B], "hammer": [KEY_H], "klatschen": [KEY_K], "reitmilbe": [KEY_N], "kitzeln": [KEY_C], "werkzeug_feder": [KEY_3], "werkzeug_angel": [KEY_4], "werkzeug_umbau": [KEY_5], "werkzeug_pfeife": [KEY_6], "werkzeug_1": [KEY_1], "werkzeug_2": [KEY_2],
	}
	for name: String in t:
		if not InputMap.has_action(name):
			InputMap.add_action(name, 0.3)
			for k: Key in t[name]:
				var e := InputEventKey.new()
				if k == KEY_Y: # auf deutschen Tastaturen liegt Y woanders: hier zählt die Beschriftung
					e.keycode = k
				else:
					e.physical_keycode = k
				InputMap.action_add_event(name, e)
	for paar: Array in [["saugen", MOUSE_BUTTON_LEFT], ["schiessen", MOUSE_BUTTON_RIGHT], ["luft", MOUSE_BUTTON_MIDDLE], ["werkzeug_zurueck", MOUSE_BUTTON_WHEEL_UP], ["werkzeug_weiter", MOUSE_BUTTON_WHEEL_DOWN]]:
		if not InputMap.has_action(paar[0]):
			InputMap.add_action(paar[0])
		var e := InputEventMouseButton.new()
		e.button_index = paar[1]
		InputMap.action_add_event(paar[0], e)
