class_name Ansicht
extends Node3D
## Hände und Werkzeug vor der Kamera. Lädt die Blender-Modelle samt Animationen
## und legt darüber: Trägheit, Laufwippen, Rückstoß, Zittern, Landen.

const DATEI := {"hand": "haende", "harke": "fusselharke", "hammer": "meissel", "schaum": "schaumkanone", "frost": "frostsprueher", "feder": "kitzelfeder", "angel": "fusselangel", "pfeife": "milbenpfeife", "hobel": "rasierhobel", "peitsche": "nasenhaarpeitsche", "kamm": "stielkamm", "sprayfackel": "haarsprayfackel", "discolaser": "haende", "fahne": "milbenfahne"} # wenn das Modell anders heißt als das Werkzeug
const LAGE := {"rucksacksauger": Vector3(0.10, -0.155, -0.08), "fusselharke": Vector3(0.05, -0.11, 0.05), "magnet": Vector3(0.09, -0.10, -0.02)} # tiefer und weiter weg, damit das Bild frei bleibt
const KLEINER := {"rucksacksauger": 0.76, "magnet": 0.82} # um den Griff herum verkleinert, sonst füllt er das halbe Bild
const BLANK := ["Messing", "Kupfer", "Stahl", "Petrol", "Altgold"] # das wird beim Vergolden golden
const GRIFF := Vector3(0.2, -0.25, -0.4)
const SCHNITT_S := 0.4 # so lang ist die Animation der Schere
const EINBLICK := 55.0 # Blickwinkel, mit dem die Werkzeuge gezeichnet werden

var ruht := false                      # die Hände liegen im Schoß, wenn es nur etwas zu schauen gibt
var _gesenkt := 0.0
var spieler: Spieler
var aktuell := ""

var _modelle: Dictionary = {}      # Name -> Node3D
var _animationen: Dictionary = {}  # Name -> AnimationPlayer
var _muendung: Dictionary = {}     # Name -> Node3D
var _traeg := Feder.new(90.0, 11.0)
var _rueck := Feder.new(260.0, 17.0)
var _dreh := Feder.new(220.0, 15.0)
var _hoch := 1.0                   # 1 = weggesteckt, 0 = oben
var _naechstes := ""
var _uhr := 0.0
var _griff := 0.0
var _lupe: MeshInstance3D
var _sauger: SaugerTeile
var _halter: Node3D
var _getragen: Node3D              # Fussel in der leeren Hand

func _ready() -> void:
	_halter = Node3D.new()
	add_child(_halter)
	Spiel.gekauft.connect(_gekauft)
	spieler.gelandet.connect(func(w: float) -> void: _rueck.stoss(Vector3(0, -minf(w * 0.09, 0.9), 0)))

func _modell(name: String) -> Node3D:
	if _modelle.has(name):
		return _modelle[name]
	var datei: String = "rucksacksauger" if name == "sauger" and Spiel.stand.stufen.get("rucksacksauger", 0) > 0 else DATEI.get(name, name)
	var m: Node3D
	m = WolkenPlatzhalter.gabel_in_haenden() if name == "blitzgabel" else FestivalPlatzhalter.lampe_in_der_hand(name == "mottenschwarm") if name in Mottenzug.LAMPEN else Beutelwerk.werkzeug(datei) if name in Lochbeutel.NAMEN else GrabenPlatzhalter.in_haenden(datei) if name in ["basskanone", "donnerwolke"] else Look.werkzeug_laden(datei)
	_halter.add_child(m)
	var klein: float = KLEINER.get(datei, 1.0)
	m.scale *= klein
	m.position = m.position * klein + GRIFF * (1.0 - klein) + LAGE.get(datei, Vector3.ZERO)
	if name == "sauger":
		_sauger = SaugerTeile.new(spieler, m)
		Laufrad.anbauen(spieler, m)
		var schlauch := m.find_child("Schlauch", true, false) as Node3D
		if schlauch: # läuft weiter rechts über die Schulter statt quer durchs Bild
			var hier := _halter.global_basis # gedreht wird vor dem Auge, egal wohin man beim Auspacken gerade schaut
			schlauch.global_basis = hier * Basis(Vector3.BACK, -0.8) * (hier.inverse() * schlauch.global_basis).scaled(Vector3.ONE * 0.8)
	var gurt := m.find_child("Gurte", true, false) as Node3D
	if gurt: # sein abgeschnittenes Ende hinge sonst links unten im Bild
		gurt.visible = false
	m.visible = false
	_modelle[name] = m
	if name in Andenken.meister(Spiel.stand, Spiel.profil):
		vergolden(name)
	var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap:
		_animationen[name] = ap
	var mp := m.find_child("Spitze" if name == "angel" else "Muendung*", true, false) as Node3D
	if name == "angel":
		(m.find_child("Schwimmer", true, false) as Node3D).visible = false # fliegt als eigenes Teil an der Schnur
	if mp:
		_muendung[name] = mp
		if name == "sauger":
			_lupe_anbauen(mp)
	return m

## Meisterwerkzeug: Alles Blanke und Lackierte wird golden, Griffe, Garn und Glas bleiben, wie sie sind.
func vergolden(name: String) -> void:
	if not _modelle.has(name):
		return
	for n: MeshInstance3D in _modelle[name].find_children("*", "MeshInstance3D", true, false):
		if n.mesh == null:
			continue
		for i in n.mesh.get_surface_count():
			var m := n.mesh.surface_get_material(i)
			var stoff := m.resource_name if m else ""
			if BLANK.any(func(b: String) -> bool: return stoff.begins_with(b)):
				n.set_surface_override_material(i, Look.stoff("Meistergold", true))

## Steckt etwas vorn an den Rüssel des Saugers (Wolkenbausch).
func vorn_anstecken(was: Node3D) -> void:
	var mp := _muendung.get("sauger") as Node3D
	if mp and was.get_parent() != mp:
		if was.get_parent():
			was.get_parent().remove_child(was)
		mp.add_child(was)

## Tröpfchenlupe: ein Niestropfen hängt vor dem Rüssel
func _lupe_anbauen(an: Node3D) -> void:
	_lupe = MeshInstance3D.new()
	var k := SphereMesh.new()
	k.radius = 0.14
	k.height = 0.16
	_lupe.mesh = k
	_lupe.rotation.x = PI * 0.5
	_lupe.position = Vector3(0.05, -0.05, 0.17)
	_lupe.scale = Vector3(1.25, 1.0, 0.7)
	_lupe.material_override = Look.stoff("Hatschi")
	_lupe.visible = Spiel.frei("troepfchenlupe")
	an.add_child(_lupe)

## Der Rucksacksauger ersetzt den Handsauger: neues Modell, frisch gezogen.
func _gekauft(id: String, _stufe := 1) -> void:
	if id == "troepfchenlupe" and is_instance_valid(_lupe):
		_lupe.visible = true
	if id != "rucksacksauger" or not _modelle.has("sauger"):
		return
	(_modelle["sauger"] as Node3D).queue_free()
	for d: Dictionary in [_modelle, _animationen, _muendung]:
		d.erase("sauger")
	if aktuell == "sauger":
		aktuell = ""
		wechseln("sauger")

func wechseln(name: String) -> void:
	_naechstes = name
	if aktuell == "":
		_zeigen(name)
	elif _animationen.has(aktuell):
		_spiele("wegstecken")

func _zeigen(name: String) -> void:
	if _modelle.has(aktuell):
		_modelle[aktuell].visible = false
	aktuell = name
	_naechstes = ""
	_modell(name).visible = true
	_hoch = 1.0
	_spiele("ziehen")
	Klang.spiele_flach("werkzeug_ziehen")

func _spiele(anim: String, ueber := 0.08) -> void:
	var ap: AnimationPlayer = _animationen.get(aktuell)
	if ap and ap.has_animation(anim) and ap.current_animation != anim:
		ap.play(anim, ueber)

func greifen() -> void:
	_griff = 0.45
	var ap: AnimationPlayer = _animationen.get(aktuell)
	if ap and ap.has_animation("aufheben"):
		ap.stop()
		ap.play("aufheben", 0.05)

func schnippen() -> void:
	var ap: AnimationPlayer = _animationen.get(aktuell)
	if ap and ap.has_animation("benutzen"):
		ap.stop()
		ap.play("benutzen", 0.03, SCHNITT_S / Spiel.wert("schnitt_dauer_s"))

## Einmal spielen, dann wieder Ruhe
func anim(name: String) -> void:
	var ap: AnimationPlayer = _animationen.get(aktuell)
	if ap and ap.has_animation(name):
		ap.stop()
		ap.play(name, 0.03)
		ap.queue("ruhe")

## Ein Schuss: der Sauger ruckt, die Hand wirft.
func schuss() -> void:
	var ap: AnimationPlayer = _animationen.get(aktuell)
	if ap == null:
		return
	for a: String in ["stoss", "werfen"]:
		if ap.has_animation(a):
			ap.stop()
			ap.play(a, 0.04)
			ap.queue("ruhe")

var _beule: AnimationPlayer

## Kaugummi steckt im Schlauch: Die Beule sitzt am Rohr und bläht sich ("verstopfen"), dann schießt sie heraus ("frei").
func beule(anim: String) -> void:
	var m: Node3D = _modelle.get("sauger")
	var d := m.find_child("Duese", true, false) as Node3D if m else null
	if d == null:
		return
	if not is_instance_valid(_beule):
		var n := Modelle.laden("sauger_verstopft")
		d.add_child(n)
		_beule = n.find_child("AnimationPlayer", true, false)
		_beule.animation_finished.connect(func(a: StringName) -> void: n.visible = a != &"frei")
	(_beule.get_parent() as Node3D).visible = true
	_beule.stop()
	_beule.play(anim)

var _arm: Node3D                   # Garnrolle mit Angelhaken am linken Unterarm
var _arm_ap: AnimationPlayer
var _arm_zeit := 0.0
var _brille: Node3D
var _brille_ap: AnimationPlayer
var _brille_uhr := 9.0
var _brille_an := false

## Der linke Arm schießt den Angelhaken. Solange er im Bild ist, lässt die linke Hand das Werkzeug los.
func haken(anim: String) -> void:
	if _arm == null:
		_arm = Look.werkzeug_laden("angelhaken")
		_halter.add_child(_arm)
		_arm_ap = _arm.find_child("AnimationPlayer", true, false)
		_arm_ap.get_animation("einholen").loop_mode = Animation.LOOP_LINEAR
	_arm_zeit = 0.45 if anim == "gefangen" else 9.0
	_arm.visible = true
	(_arm.find_child("Haken", true, false) as Node3D).visible = anim != "einholen"
	_arm_ap.stop()
	_arm_ap.play(anim)

var _wurf: Node3D                  # die linke Hand mit der Glitzerbombe
var _wurf_ap: AnimationPlayer

## Die linke Hand wirft, die rechte behält ihr Werkzeug. Nach WURF_LOS_S ist das Glas aus der Hand.
const WURF_LOS_S := 0.18
func bombe() -> void:
	if _wurf == null:
		_wurf = Look.werkzeug_laden("glitzerbombe_hand")
		_halter.add_child(_wurf)
		_wurf_ap = _wurf.find_child("AnimationPlayer", true, false)
	_wurf_ap.stop()
	_wurf_ap.play("werfen")

func _wurf_zeigen() -> void:
	if _wurf == null:
		return
	_wurf.visible = _wurf_ap.is_playing()
	(_wurf.find_child("Glas", true, false) as Node3D).visible = _wurf_ap.is_playing() and _wurf_ap.current_animation_position < WURF_LOS_S

func haken_welt() -> Vector3:
	var kam := spieler.kamera
	if _arm == null:
		return kam.global_position - kam.global_basis.z
	return _in_welt((_arm.find_child("Leine", true, false) as Node3D).global_position)

func _arm_zeigen(dt: float) -> void:
	if _arm == null:
		_linke_hand(true)
		return
	_arm_zeit -= dt
	_arm.visible = _arm_zeit > 0.0
	if _arm_ap.current_animation == "schuss" and _arm_ap.current_animation_position > 0.1:
		(_arm.find_child("Haken", true, false) as Node3D).visible = false
	_linke_hand(not _arm.visible)

var _links_da := true
func _linke_hand(da: bool) -> void:
	da = da and not (_wurf and _wurf_ap.is_playing())
	if da and _links_da:
		return
	_links_da = da
	for m: Node3D in _modelle.values():
		for n: Node3D in m.find_children("*HandL", "Node3D", true, false):
			n.visible = da

## Ein ganzer Haufen verschwindet im Walfischmaul: Die Wölbung läuft den Schlauch entlang.
func maul_schluckt() -> void:
	if _sauger:
		_sauger.schlucken()
	rueckstoss(Vector3(0, 0.4, 1.8), Vector3(1.0, 0, 0))

## Pappbrille auf- und absetzen. Sitzt sie, sieht man nur noch ihren Rand.
func brille(an: bool) -> void:
	if _brille == null:
		_brille = Look.werkzeug_laden("roentgenbrille")
		get_parent().add_child(_brille)
		_brille_ap = _brille.find_child("AnimationPlayer", true, false)
	_brille_an = an
	_brille_uhr = 0.0
	_brille_ap.stop()
	_brille_ap.play("aufsetzen" if an else "absetzen")

func _brille_zeigen(dt: float) -> void:
	if _brille == null:
		return
	_brille_uhr += dt
	var sitzt := _brille_an and _brille_uhr >= Roentgen.AUF_S
	_brille.visible = sitzt or _brille_uhr < 0.45
	for n: MeshInstance3D in _brille.find_children("*", "MeshInstance3D", true, false):
		n.visible = (n.name == "Aufgesetzt") == sitzt
		if n.name == "Aufgesetzt":
			var g := get_viewport().get_visible_rect().size
			n.scale.x = maxf(0.6, g.x / maxf(g.y, 1.0) / 1.78)

func rueckstoss(v: Vector3, dreh := Vector3.ZERO) -> void:
	_rueck.stoss(v)
	_dreh.stoss(dreh)

func _process(dt: float) -> void:
	_uhr += dt
	var st := spieler.steuerung
	# Wechsel: altes Werkzeug sinkt, neues kommt hoch
	if _naechstes != "" and _naechstes != aktuell:
		_hoch = move_toward(_hoch, 1.0, dt / 0.14)
		if _hoch >= 1.0:
			_zeigen(_naechstes)
	else:
		_naechstes = ""
		var trommelt := spieler.welt.schichtwelt != null and spieler.welt.schichtwelt.trommel.dabei() # da schwingen die Schlägel
		_hoch = move_toward(_hoch, 1.0 if trommelt else 0.0, dt / 0.26)
	_traeg.ziel = Vector3(st.dreh.x / maxf(dt, 0.001) * 0.011, -st.dreh.y / maxf(dt, 0.001) * 0.009, 0).limit_length(0.09)
	_traeg.schritt(dt)
	_rueck.schritt(dt)
	_dreh.schritt(dt)
	var l := spieler.laufanteil()
	var ph := spieler.schrittphase() * PI
	var wippen := Vector3(cos(ph) * 0.012, -absf(sin(ph)) * 0.018, 0) * l
	var atem := Vector3(0, sin(_uhr * 1.7) * 0.0035, 0)
	var auf := 1.0 - pow(1.0 - _hoch, 3.0) # schnell weg, weich an
	var zittern := Vector3.ZERO
	if spieler.saugen.anlauf > 0.0:
		var voll := 0.4 + 0.8 * spieler.saugen.fuellung()
		zittern = Vector3(sin(_uhr * 83.0), sin(_uhr * 97.0 + 1.0), 0) * 0.0022 * spieler.saugen.anlauf * voll
	if spieler.schneiden.anlauf > 0.0:
		zittern += Vector3(sin(_uhr * 120.0), cos(_uhr * 133.0), 0) * (0.0016 + 0.004 * spieler.schneiden.last) * spieler.schneiden.anlauf
	if spieler.gabel.ton > 0.0:
		zittern += Vector3(sin(_uhr * 88.0), cos(_uhr * 101.0), 0) * 0.0035 * spieler.gabel.ton
	if spieler.hammer.an:
		zittern += Vector3(sin(_uhr * 140.0), cos(_uhr * 151.0), sin(_uhr * 90.0) * 2.0) * 0.003 * spieler.hammer.tempo()
	if _griff > 0.0:
		_griff -= dt
	_gesenkt = move_toward(_gesenkt, 1.0 if ruht else 0.0, dt / 0.9)
	position = _traeg.x + _rueck.x * 0.1 + wippen + atem + zittern + Vector3(0.05, -0.55, 0.12) * auf + Vector3(0.1, -1.1, 0.1) * smoothstep(0.0, 1.0, _gesenkt)
	rotation = Vector3(_dreh.x.x * 0.1 - auf * 0.7 - _traeg.x.y * 0.9, _dreh.x.y * 0.1 + _traeg.x.x * 1.1, _dreh.x.z * 0.1 - _traeg.x.x * 0.8)
	_animieren(dt)

func _animieren(dt: float) -> void:
	_arm_zeigen(dt)
	_wurf_zeigen()
	_brille_zeigen(dt)
	if aktuell == "sauger" and _sauger:
		_sauger.schritt(dt)
	elif aktuell == "rasierer":
		for k in 3:
			var n := _modelle["rasierer"].find_child("kauf_klinge_%d" % (k + 1), true, false) as Node3D
			n.visible = int(Spiel.stand.stufen.get("klinge", 0)) > k
	elif aktuell == "hammer":
		var wahl := spieler.hammer.meissel()
		for n: String in ["Zahnstocher", "kauf_breitmeissel", "kauf_spitzmeissel"]:
			(_modelle["hammer"].find_child(n, true, false) as Node3D).visible = n == ("kauf_" + wahl if wahl != "" else "Zahnstocher")
	elif aktuell == "schaum":
		var art := spieler.schaum.art()
		for n: String in ["Schaum", "Schaum_dick", "Schaum_flut", "kauf_dicker_schaum", "kauf_flutschaum"]:
			var teil := _modelle["schaum"].find_child(n, true, false) as Node3D
			if teil:
				teil.visible = n == {"dicker_schaum": "Schaum_dick", "flutschaum": "Schaum_flut"}.get(art, "Schaum") or n == "kauf_" + art
	elif aktuell == "frost":
		_reif(dt)
	elif aktuell == "magnet":
		var art := Kaeufe.gewaehlt(Spiel.bal, Spiel.stand, Spiel.profil, "magnet")
		for n: String in ["greifstrahl", "magnetsturm"]:
			(_modelle["magnet"].find_child("kauf_" + n, true, false) as Node3D).visible = art == n
	elif aktuell == "eislawine":
		_reif_zeigen(_modelle["eislawine"], spieler.lawine.an, dt)
	elif aktuell in ["wirbelglas", "schatztornado"]:
		_glas_zeigen()
	elif aktuell == "splitterschlag":
		_laden_zeigen()
	elif aktuell == "gasballon":
		_ballon_fuellen(_modelle["gasballon"], spieler.ballon.ladung)
	elif aktuell == "zuender":
		var wahl := spieler.ballon.wahl()
		for n: String in ["der_grosse_rums", "knallfroesche"]:
			(_modelle["zuender"].find_child("kauf_" + n, true, false) as Node3D).visible = wahl == n
	elif aktuell == "blubberbombe":
		_blubbern_zeigen()
	elif aktuell == "lichtsense":
		_sense_zeigen()
	elif aktuell == "laserpointer":
		var wahl := spieler.laser.wahl()
		for n: String in ["prisma", "brennglas"]:
			(_modelle["laserpointer"].find_child("kauf_" + n, true, false) as Node3D).visible = wahl == n
	elif aktuell == "milben_mineure": # der Sack ist unterwegs, bis der nächste geladen ist
		(_modelle[aktuell].find_child("Koerper", true, false) as Node3D).visible = spieler.mineure.laedt <= 0.0
	elif aktuell == "discokugel": # hängt die Kugel, ist die Hand leer
		for n: String in ["Lampion", "Seil"]:
			(_modelle[aktuell].find_child(n, true, false) as Node3D).visible = not spieler.kugelwerfer.eigene_haengt()
	elif aktuell in ["stimmgabel", "klangprisma"]:
		_gabeln()
	elif aktuell in ["basskanone", "donnerwolke"]:
		_kanone_zeigen()
	elif aktuell == "blitzgabel":
		for k in 3:
			var b := _modelle["blitzgabel"].find_child("Blitz_%d" % (k + 1), true, false) as MeshInstance3D
			b.visible = k < spieler.blitzgabel.glas.size() or k == spieler.blitzgabel.glas.size() and spieler.blitzgabel.fang > 0.05
			(b.material_override as ShaderMaterial).set_shader_parameter("waechst", 1.1 if k < spieler.blitzgabel.glas.size() else spieler.blitzgabel.fang)
			b.rotation.y = _uhr * (2.2 + k) + k
			b.position.y = 0.012 * sin(_uhr * 5.0 + k * 2.0)
	elif aktuell in Lochbeutel.NAMEN: # hängt er draußen, halten die Hände nur noch die Schnur
		var bt := _modelle[aktuell].find_child("Beutel", true, false) as Node3D
		if bt:
			bt.visible = not spieler.beutel.aussen
	elif aktuell == "hand":
		_hand_fuellen(_animationen.get("hand"))
	elif aktuell == "hobel":
		_hobeln(dt)
		return
	elif aktuell == "fahne":
		var fa: AnimationPlayer = _animationen["fahne"]
		fa.get_animation("schwenken").loop_mode = Animation.LOOP_LINEAR
		if _naechstes == "" and not fa.is_playing():
			_spiele("schwenken", 0.15)
		return
	var ap: AnimationPlayer = _animationen.get(aktuell)
	var laeuft: bool = {"sauger": spieler.saugen.an, "harke": spieler.harke.an, "hammer": spieler.hammer.an, "schaum": spieler.schaum.an or spieler.schaum.ladung > 0.0, "frost": spieler.frost.an, "magnet": spieler.magnet.an, "feder": spieler.feder.an, "eislawine": spieler.lawine.anlauf > 0.0, "pfeife": spieler.pfeife.an, "splitterschlag": false, "blitzgabel": spieler.blitzgabel.an, "milben_mineure": false, "gasballon": spieler.ballon.an and spieler.ballon.ladung < 1.0, "zuender": false, "blubberbombe": false, "lichtsense": false, "laserpointer": spieler.laser.an, "taschenspiegel": spieler.handspiegel.haelt >= 0, "peitsche": false, "kamm": false, "sprayfackel": spieler.fackel.an, "discokugel": spieler.kugelwerfer.an, "discolaser": false, "wirbelglas": spieler.glas.an(), "schatztornado": spieler.glas.an(), "stimmgabel": spieler.gabel.an, "klangprisma": spieler.gabel.an, "basskanone": false, "donnerwolke": false, "beutel": spieler.beutel.aussen, "zuckerwattenmaschine": spieler.beutel.aussen, "mottenlampe": spieler.mottenlampe.an, "mottenschwarm": spieler.mottenlampe.an}.get(aktuell, spieler.schneiden.laeuft)
	if aktuell not in ["wirbelglas", "schatztornado"]:
		ap.speed_scale = spieler.hammer.tempo() if aktuell == "hammer" and jetzt_benutzt(ap) else 1.0
	var jetzt := ap.current_animation
	if aktuell == "angel": # die Angel sagt selbst, was die Hände tun
		if _naechstes == "" and not ap.is_playing():
			_spiele({Angel.Z.WARTET: "warten", Angel.Z.BEISST: "warten", Angel.Z.DRILL: "drill"}.get(spieler.angel.zustand, "ruhe"), 0.15)
		return
	if aktuell in ["sauger", "rasierer", "harke", "hammer", "schaum", "frost", "magnet", "feder", "eislawine", "pfeife", "gasballon", "laserpointer", "taschenspiegel", "sprayfackel", "wirbelglas", "schatztornado", "stimmgabel", "klangprisma", "blitzgabel", "beutel", "zuckerwattenmaschine"]:
		if laeuft and jetzt not in ["start", "benutzen", "lang"]:
			_spiele("start")
			if ap.has_animation("benutzen"):
				ap.queue("benutzen")
			elif ap.has_animation("lang"):
				ap.queue("lang")
		elif not laeuft and jetzt in ["start", "benutzen", "lang"]:
			_spiele("stopp")
			if ap.has_animation("ruhe"):
				ap.queue("ruhe")
	if _naechstes == "" and (not ap.is_playing() or jetzt in ["ruhe", "halten"]):
		_spiele("halten" if aktuell == "hand" and spieler.tank.menge > 0.0 and ap.has_animation("halten") else "ruhe", 0.2)

## Basskanone: Die Membran zieht sich mit jedem Schlag ein Stück weiter zurück und schnellt beim Schuss nach vorn.
var _membran := 0.0

func _kanone_zeigen() -> void:
	var ap: AnimationPlayer = _animationen[aktuell]
	var voll := spieler.kanone.geladen()
	if spieler.kanone.an:
		if ap.current_animation != "aufladen":
			ap.play("aufladen", 0.1)
		ap.seek(voll * ap.get_animation("aufladen").length * 0.99, true)
	elif ap.current_animation == "aufladen":
		_spiele("ruhe", 0.2)
	var stufen := floorf(voll * 4.0) / 4.0 + 0.25 * smoothstep(0.0, 0.35, fmod(voll * 4.0, 1.0)) if voll < 1.0 else 1.0
	var soll := 0.055 * stufen + 0.004 * sin(_uhr * 70.0) * voll if spieler.kanone.an else -0.05 * exp(-ap.current_animation_position * 9.0) * cos(ap.current_animation_position * 40.0) if ap.current_animation == "los" else 0.004 * sin(_uhr * 1.7)
	_membran = lerpf(_membran, soll, 0.5)
	var m: Node3D = _modelle[aktuell]
	(m.find_child("Membran", true, false) as Node3D).position.z = -0.13 + _membran
	(m.find_child("Kolben", true, false) as Node3D).position.z = -0.10 + _membran * 4.2
	for i in 4:
		(m.find_child("Lampe_%d" % i, true, false) as Node3D).visible = spieler.kanone.an and voll * 4.0 > i + 0.08

## Stimmgabel: Die Zinken beben, je länger man hält, desto mehr. Der gewählte Aufsatz sitzt daran.
func _gabeln() -> void:
	var m: Node3D = _modelle[aktuell]
	var art := Stimmgabel.art_von(Spiel.profil)
	(m.find_child("kauf_tief", true, false) as Node3D).visible = art == "tiefer_ton"
	(m.find_child("kauf_hoch", true, false) as Node3D).visible = art == "hoher_ton"
	var zinken := m.find_child("Zinken", true, false) as Node3D
	zinken.rotation.y = 0.05 * spieler.gabel.ton * sin(_uhr * 95.0)
	var prisma := m.find_child("Prisma", true, false) as Node3D
	if prisma:
		prisma.rotation.y = _uhr * (1.5 + 8.0 * spieler.gabel.ton)

## Rasierhobel: ansetzen, schieben, abheben. Angesetzt liegt die Klinge auf der Haut, egal wohin man schaut.
var _angesetzt := 0.0

func _hobeln(dt: float) -> void:
	var m: Node3D = _modelle["hobel"]
	var ap: AnimationPlayer = _animationen["hobel"]
	var h := spieler.hobel
	ap.get_animation("schieben").loop_mode = Animation.LOOP_LINEAR
	var jetzt := ap.current_animation
	ap.speed_scale = lerpf(0.25, 1.25, h.schub()) if jetzt == "schieben" else 1.0
	if h.an and jetzt not in ["ansetzen", "schieben"]:
		_spiele("ansetzen")
		ap.queue("schieben")
	elif not h.an and jetzt in ["ansetzen", "schieben"]:
		_spiele("abheben")
		ap.queue("ruhe")
	elif _naechstes == "" and not ap.is_playing():
		_spiele("ruhe", 0.2)
	(m.find_child("Schaumrolle", true, false) as Node3D).visible = h.schaum > 0.25
	_angesetzt = move_toward(_angesetzt, 1.0 if h.an else 0.0, dt / 0.2)
	# Die Klinge liegt im Modell 23,5 Grad unter der Blicklinie. Gedreht wird um das Auge, bis sie genau dort aufliegt, wo gehobelt wird.
	var d := Rasierhobel.abstand()
	var p := spieler.ort + Vector3(-sin(spieler.gier), 0, -cos(spieler.gier)) * d
	var tief := spieler.auge().y - spieler.welt.gelaende.hoehe(p.x, p.z)
	var ab := atan2(tief, d) + spieler.nick
	var im_bild := atan(tan(clampf(ab, -1.4, 1.4)) / weitung(spieler.kamera.fov))
	var dreh := (HOBEL_AB - im_bild) * smoothstep(0.0, 1.0, _angesetzt) + clampf(-spieler.nick * 0.35, -0.3, 0.3) * (1.0 - _angesetzt)
	m.transform = Transform3D(Basis(Vector3.RIGHT, dreh)) * _hobel_ruhe(m)

const HOBEL_AB := deg_to_rad(23.5)

func _hobel_ruhe(m: Node3D) -> Transform3D:
	if not m.has_meta("ruhe"):
		m.set_meta("ruhe", m.transform)
	return m.get_meta("ruhe")

## Um so viel weiter ist das echte Blickfeld als das der Werkzeuge.
static func weitung(sichtfeld: float) -> float:
	return tan(deg_to_rad(sichtfeld) * 0.5) / tan(deg_to_rad(EINBLICK) * 0.5)

## Frostsprüher: Düse nach Wahl, und je länger man sprüht, desto mehr Reif sitzt auf Dose und Handschuhen.
var _reif_dick := 0.15

func _reif(dt: float) -> void:
	var m: Node3D = _modelle["frost"]
	var art := spieler.frost.art()
	(m.find_child("Duese", true, false) as Node3D).visible = art == ""
	for n: String in ["eisnebel", "eislanze"]:
		(m.find_child("kauf_" + n, true, false) as Node3D).visible = art == n
	_muendung["frost"] = m.find_child({"eisnebel": "Muendung_nebel", "eislanze": "Muendung_lanze"}.get(art, "Muendung"), true, false)
	_reif_zeigen(m, spieler.frost.an, dt)

## Rauhreif auf Dose und Handschuhen, wächst beim Sprühen
func _reif_zeigen(m: Node3D, kalt: bool, dt: float) -> void:
	_reif_dick = move_toward(_reif_dick, 1.0 if kalt else 0.15, dt * (0.16 if kalt else 0.07))
	for n: MeshInstance3D in m.find_children("Reif*", "MeshInstance3D", true, false):
		var s := n.get_active_material(0) as ShaderMaterial
		if s:
			s.set_shader_parameter("staerke", _reif_dick)

## Wirbelglas: ein großes, ein doppeltes oder das normale. Je voller, desto wilder klappert der Deckel.
func _glas_zeigen() -> void:
	var m: Node3D = _modelle[aktuell]
	var art := spieler.glas.art()
	var endung: String = {"riesenruessel": "_R", "zwillingssturm": "_Z"}.get(art, "")
	for n: Node3D in m.find_children("*", "Node3D", true, false):
		var name_ := String(n.name)
		if name_ in ["kauf_riesenruessel", "kauf_zwillingssturm"]:
			n.visible = name_ == "kauf_" + art
		elif name_ == "Glas":
			n.visible = endung == ""
		else:
			for teil: String in ["Deckel", "Kram", "Wirbel"]:
				if name_ == teil:
					n.visible = endung == ""
				elif name_.begins_with(teil + "_"):
					n.visible = endung != "" and name_.begins_with(teil + endung)
	var ap: AnimationPlayer = _animationen[aktuell]
	if ap.current_animation == "benutzen":
		ap.speed_scale = 0.8 + 1.0 * spieler.glas.anteil()

## Splitterschlag: Beim Laden steht die Animation genau so weit wie die Ladung.
func _laden_zeigen() -> void:
	var ap: AnimationPlayer = _animationen["splitterschlag"]
	if spieler.splitter.laedt():
		if ap.current_animation != "aufladen":
			ap.play("aufladen", 0.1)
		ap.seek(spieler.splitter.ladung * ap.get_animation("aufladen").length * 0.99, true)
	elif ap.current_animation == "aufladen":
		_spiele("ruhe", 0.2)

## Der Ballon in der Hand: schlaff, voll, prall. Er schwingt seiner Füllung weich hinterher.
var _ballon_ist := 0.0

func _ballon_fuellen(m: Node3D, ladung: float) -> void:
	_ballon_ist = lerpf(_ballon_ist, ladung, 1.0 - exp(-get_process_delta_time() * (9.0 if ladung > _ballon_ist else 22.0)))
	var b := m.find_child("Ballon", true, false) as MeshInstance3D
	var voll := smoothstep(0.0, 0.7, _ballon_ist)
	var prall := smoothstep(0.6, 1.0, _ballon_ist) + 0.05 * sin(_uhr * 9.0) * _ballon_ist
	for paar: Array in [["voll", voll], ["prall", maxf(0.0, prall)]]:
		var nr := b.find_blend_shape_by_name(paar[0])
		if nr >= 0:
			b.set_blend_shape_value(nr, paar[1])

## Blubberbombe: Beim Laden steht die Animation so weit wie die Ladung.
func _blubbern_zeigen() -> void:
	var ap: AnimationPlayer = _animationen["blubberbombe"]
	if spieler.blubber.laedt():
		if ap.current_animation != "aufladen":
			ap.play("aufladen", 0.1)
		ap.seek(spieler.blubber.ladung * ap.get_animation("aufladen").length * 0.99, true)
	elif ap.current_animation == "aufladen":
		_spiele("ruhe", 0.2)

func _sense_zeigen() -> void:
	var ap: AnimationPlayer = _animationen["lichtsense"]
	var klinge := _modelle["lichtsense"].find_child("Klinge", true, false) as Node3D
	klinge.scale = Vector3.ONE * maxf(0.02, spieler.sense.ladung if spieler.sense.laedt() else float(ap.current_animation == "schwung"))
	if spieler.sense.laedt():
		if ap.current_animation != "aufladen":
			ap.play("aufladen", 0.1)
		ap.seek(spieler.sense.ladung * ap.get_animation("aufladen").length * 0.99, true)
	elif ap.current_animation == "aufladen":
		_spiele("ruhe", 0.2)

func zuschlagen(schlag := "schlag") -> void:
	var ap: AnimationPlayer = _animationen.get(aktuell)
	if ap and ap.has_animation(schlag):
		ap.stop()
		ap.play(schlag)
		ap.queue("ruhe")

## Stielkamm: im Takt durchziehen. weiter: gleich wieder ausholen
func durchziehen(weiter: bool) -> void:
	var ap: AnimationPlayer = _animationen.get(aktuell)
	if ap and ap.has_animation("schlag"):
		ap.stop()
		ap.play("schlag")
		ap.seek(0.05, true) # der Treffer sitzt bei 0,10 und soll mit dem Klang zusammenfallen
		if weiter:
			ap.queue("ausholen")
		ap.queue("halten" if weiter else "ruhe")

## Stielkamm: zurück über die Schulter und dort halten, bis die Taste losgelassen wird
func ausholen() -> void:
	var ap: AnimationPlayer = _animationen.get(aktuell)
	if ap and ap.has_animation("ausholen"):
		ap.stop()
		ap.play("ausholen", 0.05)
		ap.queue("halten")

func jetzt_benutzt(ap: AnimationPlayer) -> bool:
	return ap.current_animation == "benutzen"

## Wer etwas trägt, hält auch sichtbar eine Fussel in den Händen.
func _hand_fuellen(ap: AnimationPlayer) -> void:
	if ap == null:
		return
	var voll := not spieler.tank.inhalt.is_empty()
	if voll and _getragen == null and not (ap.current_animation == "aufheben" and ap.current_animation_position < 0.24):
		_getragen = Look.fussel_in_hand(_modelle["hand"], randi() % 5, spieler.tank.inhalt[-1]["farbe"])
	elif not voll and _getragen:
		_getragen.queue_free()
		_getragen = null

## Ort der Düse in der Welt. Die Werkzeuge haben einen eigenen Blickwinkel, das wird hier ausgeglichen.
func muendung_welt() -> Vector3:
	var kam := spieler.kamera
	if not _muendung.has(aktuell):
		return kam.global_position - kam.global_basis.z * 0.9 + kam.global_basis.x * 0.22 - kam.global_basis.y * 0.22
	return _in_welt((_muendung[aktuell] as Node3D).global_position)

func _in_welt(o: Vector3) -> Vector3:
	var kam := spieler.kamera
	var p := kam.global_transform.affine_inverse() * o
	var f := weitung(kam.fov) # Werkzeuge haben ihren eigenen Blickwinkel
	p.x *= f
	p.y *= f
	return kam.global_transform * p
