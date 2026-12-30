class_name Spieler
extends Node3D
## Ein Mitglied des Putztrupps: laufen, springen, schauen. Rechnet in Ruhehöhe des Bauchs.

signal gelandet(wucht: float)
signal schritt_getan(ort: Vector3)
signal gesprungen

const AUGE := 1.7
const KLETTERN := 3.4             # m/s an Bergballen hinauf
static var FALL := 15.0               # Nachwirkung "Federleicht" senkt sie
const SPRUNG := 6.2

var welt: Welt
var id := 1
var lokal := true
var steuerung := Steuerung.new()
var ort := Vector3.ZERO           # Füße, Ruhehöhe
var tempo := Vector3.ZERO
var gier := 0.0                   # Blick links/rechts
var nick := 0.0                   # Blick hoch/runter
var am_boden := true
var geschleudert := false         # im Flug nach einem Schleudern: Rotzrakete, Springfeder, Haken
var sitzt := false                # in Boot oder Saugmobil: der Ort kommt vom Fahrzeug, die Hände bleiben frei
var gebunden := false             # zieht gerade am Wurzelhaar oder hängt am Seil
var kamera: Camera3D
var ansicht: Ansicht
var saugen: Saugen
var schneiden: Schneiden
var harke: Harke
var hammer: Hammer
var schaum: Schaum
var hobel: Rasierhobel
var feder: Kitzelfeder
var pfeife: Pfeife
var angel: Angel
var frost: Frost
var magnet: Magnet
var kleben: Kleben
var roentgen: Roentgen
var rakete: Deorakete
var lawine: Eislawine
var splitter: Splitterschlag
var ballon: Gasballon              # Schicht 8, dazu gehört der Zünder
var blubber: Blubberbombe
var laser: Laserpointer            # Schicht 9
var handspiegel: Taschenspiegel
var sense: Lichtsense
var peitsche: Peitsche
var segel: Kristallsegel
var mineure: Mineure
var glas: Wirbelglas
var krusten: Krustenwerk
var schlitten: Ringschlitten
var druck: Ueberdruck
var presse: Presse
var spuelung: Rueckspuelung
var kamm: Kamm
var fackel: Sprayfackel
var kugelwerfer: Kugelwerfer
var spieluhr: Spieluhr
var blitzgabel: Blitzgabel        # Schicht 19
var flug: Flug
var windhose: Windhose
var beutel: Lochbeutel
var mottenlampe: Mottenlampe
var gleitet := false              # auf Spiegelstiefeln übers Moor
var gabel: Stimmgabel
var ring: Ringlauf                # Magnetschuhe: oben ist, wo der Kopf hinzeigt
var tritt := Tritt.new()
var tank := Tank.new()
var werkzeug := "hand"
var figur: Mitspieler
var gefuehrt := Callable()        # wer gerade die Kamera hält: Aufruf(dt, Kamera). Leer = der Spieler selbst

var schieflage := Vector3.ZERO    # die Welt kippt: Neigung der Kamera im Bogenmaß (Finale)
var rutscht := false              # gleitet gerade auf Wollsocken
var _rutsch_tempo := 0.0
var _maus := Vector2.ZERO
var _luftzeit := 0.0
var _sprungwunsch := 0.0
var laufwunsch := Vector3.ZERO    # wohin man gerade laufen will, höchstens Länge 1
var _sprung_frei := true          # der zweite Sprung in der Luft
var _schrittweg := 0.0
var _hoehe_weich := 0.0
var _kopf := Feder.new(130.0, 15.0)
var _wackel := 0.0
var _wackel_uhr := 0.0
var _stoss_uhr := 0.0
var _fov_plus := 0.0
var _schub := 0.0
var _dickicht := 0.0              # 0 frei, 1 mitten im Haar
var _dickicht_uhr := 0.0
var _dickicht_soll := 0.0

func _ready() -> void:
	saugen = Saugen.new(self)
	schneiden = Schneiden.new(self)
	harke = Harke.new(self)
	hammer = Hammer.new(self)
	schaum = Schaum.new(self)
	hobel = Rasierhobel.new(self)
	feder = Kitzelfeder.new(self)
	pfeife = Pfeife.new(self)
	angel = Angel.new(self)
	frost = Frost.new(self)
	magnet = Magnet.new(self)
	kleben = Kleben.new(self)
	roentgen = Roentgen.new(self)
	rakete = Deorakete.new(self)
	lawine = Eislawine.new(self)
	splitter = Splitterschlag.new(self)
	ballon = Gasballon.new(self)
	blubber = Blubberbombe.new(self)
	laser = Laserpointer.new(self)
	handspiegel = Taschenspiegel.new(self)
	sense = Lichtsense.new(self)
	peitsche = Peitsche.new(self)
	mineure = Mineure.new(self)
	glas = Wirbelglas.new(self)
	krusten = Krustenwerk.new(self)
	schlitten = Ringschlitten.new(self)
	druck = Ueberdruck.new(self)
	presse = Presse.new(self)
	spuelung = Rueckspuelung.new(self)
	kamm = Kamm.new(self)
	fackel = Sprayfackel.new(self)
	kugelwerfer = Kugelwerfer.new(self)
	spieluhr = Spieluhr.new(self)
	gabel = Stimmgabel.new(self)
	ring = Ringlauf.new(self)
	blitzgabel = Blitzgabel.new(self)
	flug = Flug.new(self)
	windhose = Windhose.new(self)
	beutel = Lochbeutel.new(self)
	mottenlampe = Mottenlampe.new(self)
	if lokal:
		kamera = Camera3D.new()
		kamera.near = 0.04
		kamera.far = 900.0
		kamera.fov = float(Einstellungen.hole("sichtfeld"))
		add_child(kamera)
		kamera.make_current()
		ansicht = Ansicht.new()
		ansicht.spieler = self
		kamera.add_child(ansicht)
		kamera.add_child(Stirnlampe.new(self))
		werkzeug_waehlen(1)
	else:
		figur = Mitspieler.new()
		figur.spieler = self
		add_child(figur)
	var bl := Rucksackblase.new()
	bl.sp = self
	add_child(bl)
	segel = Kristallsegel.new()
	segel.sp = self
	add_child(segel)
	_hoehe_weich = ort.y

func _unhandled_input(e: InputEvent) -> void:
	if lokal and e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_maus += (e as InputEventMouseMotion).relative

func blick() -> Vector3:
	return ring.lage * Vector3(-sin(gier) * cos(nick), sin(nick), -cos(gier) * cos(nick))

func auge() -> Vector3:
	return ort + ring.lage.y * AUGE

## So weit hebt der Atem des Bauchs diese Stelle gerade. Der Ring ist aus Metall und atmet nicht mit.
func hub() -> float:
	return welt.gelaende.luft if ring.an else welt.gelaende.versatz(ort.x, ort.z)

func blicke_zu(ziel: Vector3) -> void:
	var d := ring.lage.inverse() * (ziel - auge())
	gier = atan2(-d.x, -d.z)
	nick = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.5, 1.5)

func werkzeug_waehlen(platz: int) -> void:
	if beutel.rad(platz):
		return
	if platz in [3, 4]: # Mausrad: reihum durch alles, was man hat
		var reihe := [1, 2]
		if Spiel.frei("kitzelrausch"): reihe.append(5)
		if Spiel.frei("angel"): reihe.append(6)
		if not Spiel.stand.umbauten.is_empty(): reihe.append(7)
		if Spiel.frei("milben"): reihe.append(8)
		var oben := Spiel.frei("glattrasur") and not im_nabel() and not Riese.glatt()
		if oben: reihe.append_array([9, 10])
		var salz := im_nabel() and welt.schichtwelt.thema.salz
		if salz and Spiel.frei("spiegel"): reihe.append(11)
		if im_nabel() and Spiel.frei("nasenhaarpeitsche"): reihe.append(12)
		var jetzt := 0 if werkzeug in ["hand", "sauger"] else reihe.find({"feder": 5, "angel": 6, "pfeife": 8, "schaum": 9 if oben else 2, "hobel": 10, "taschenspiegel": 11, "peitsche": 12}.get(werkzeug, 7 if werkzeug in Umbau.GEBAUT else 2))
		platz = reihe[posmod(jetzt + (1 if platz == 3 else -1), reihe.size())]
	var neu := werkzeug
	if platz == 1:
		neu = "sauger" if Spiel.frei("handsauger") else "hand"
	elif platz == 5 and Spiel.frei("kitzelrausch"):
		neu = "feder"
	elif platz == 6 and Spiel.frei("angel"):
		neu = "angel"
	elif platz == 8 and Spiel.frei("milben"):
		neu = "pfeife"
	elif platz == 7 and Umbau.getragen(Spiel.stand, Spiel.profil) != "":
		neu = Umbau.getragen(Spiel.stand, Spiel.profil)
	elif platz == 9:
		neu = "schaum"
	elif platz == 10:
		neu = "hobel"
	elif platz == 11:
		neu = "taschenspiegel"
	elif platz == 12:
		neu = "peitsche"
	elif platz == 2:
		neu = "rasierer" if Spiel.frei("rasierer") else "schere"
		if Spiel.frei("harke") and im_nabel(): # im Nabel wachsen keine Haare, da hilft nur die Harke
			neu = "harke"
			if welt.schichtwelt.thema.nr >= 10:
				neu = _fuer_schicht_10()
			if welt.schichtwelt.thema.himmel and Spiel.frei("blitz"):
				neu = "blitzgabel"
			elif Spiel.frei("hammer") and welt.schichtwelt.thema.stein: # Fels braucht den Hammer
				neu = "hammer"
				if welt.schichtwelt.thema.schlamm and Spiel.frei("schaum"):
					neu = "schaum"
				elif welt.schichtwelt.thema.kaugummi and Spiel.frei("frost"):
					neu = "frost"
				elif welt.schichtwelt.thema.schlote and Spiel.frei("gasballon"): # noch einmal 2: nur der Zünder
					neu = "zuender" if werkzeug == "gasballon" and Spiel.frei("zuender") else "gasballon"
				elif welt.schichtwelt.thema.salz and Spiel.frei("laser"): # noch einmal 2: der Spiegel
					neu = "taschenspiegel" if werkzeug == "laserpointer" and Spiel.frei("spiegel") else "laserpointer"
				elif welt.schichtwelt.thema.fundgrube and Spiel.frei("magnet"):
					neu = "magnet"
				elif welt.schichtwelt.thema.lack and Spiel.frei("scheitelschlag"):
					neu = "sprayfackel" if werkzeug == "kamm" and Spiel.frei("sprayfackel") else "kamm"
				elif welt.schichtwelt.thema.rost and Spiel.frei("stimmgabel") and werkzeug != "stimmgabel":
					neu = "stimmgabel"
				elif welt.schichtwelt.thema.moor and Spiel.frei("discokugel") and werkzeug != "discokugel": # noch einmal 2: der alte Hammer
					neu = "discokugel"
				elif welt.schichtwelt.thema.wurm and Spiel.frei("gegenmelodie") and werkzeug != "spieluhr":
					neu = "spieluhr"
				elif welt.schichtwelt.thema.nr >= 17 and Spiel.frei("schwarzes_loch") and werkzeug != "beutel": # noch einmal 2: der alte Hammer
					neu = "beutel"
				elif welt.schichtwelt.thema.festival and Spiel.frei("mottenlampe") and werkzeug != "mottenlampe": # noch einmal 2: der alte Hammer
					neu = "mottenlampe"
				elif welt.schichtwelt.thema.milben and werkzeug == "hammer": # noch einmal 2: Mancher wünscht sich die sanfte Harke
					neu = "harke"
		if Spiel.frei("nasenhaarpeitsche") and im_nabel() and (neu == werkzeug or werkzeug in ["taschenspiegel", "zuender"]): # als Letztes in der Reihe
			neu = "peitsche"
	if neu != werkzeug or (ansicht and ansicht.aktuell == ""):
		werkzeug = neu
		if ansicht:
			ansicht.wechseln(neu)
		if lokal and welt:
			welt.werkzeug_melden(neu)

## Der Wirbelsturm für alles, vor einer Kruste das Werkzeug, das zu ihr passt. Noch einmal 2 holt den Wirbel zurück.
func _fuer_schicht_10() -> String:
	var sturm := "wirbelglas" if Spiel.frei("wirbelsturm") else "harke"
	var br := welt.schichtwelt.brocken
	var k := br.im_blick(auge(), blick(), 14.0)
	var nr := Urnest.kruste(k) if welt.schichtwelt.thema.urnest else -1
	var passt := Urnest.griff(nr) if nr >= 0 else ""
	return passt if passt != "" and passt != werkzeug else sturm

func _exit_tree() -> void:
	schlitten.weg()

func im_nabel() -> bool:
	return welt.schichtwelt != null and (Vector2(ort.x, ort.z).length() < Gelaende.INNEN + 0.5 or welt.schichtwelt.wolken != null and ort.y < Gelaende.LIPPE)

func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	if lokal:
		if welt.autospieler == null:
			steuerung.von_eingabe(_maus)
		_maus = Vector2.ZERO
		_schauen(dt)
		_laufen(dt)
		if steuerung.werkzeug > 0 and not (welt.schichtwelt and not welt.schichtwelt.glueck.wahl.is_empty()) and welt.schnuppen.wahl.is_empty():
			werkzeug_waehlen(steuerung.werkzeug)
		if not gebunden:
			beutel.schritt(dt)
			saugen.schritt(dt)
			schneiden.schritt(dt)
			harke.schritt(dt)
			hammer.schritt(dt)
			schaum.schritt(dt)
			hobel.schritt(dt)
			frost.schritt(dt)
			magnet.schritt(dt)
			kamm.schritt(dt)
			fackel.schritt(dt)
			kugelwerfer.schritt(dt)
			spieluhr.schritt(dt)
			gabel.schritt(dt)
			blitzgabel.schritt(dt)
			windhose.schritt(dt)
			mottenlampe.schritt(dt)
			lawine.schritt(dt)
			splitter.schritt(dt)
			glas.schritt(dt)
			krusten.schritt(dt)
			ballon.schritt(dt)
			blubber.schritt(dt)
			laser.schritt(dt)
			handspiegel.schritt(dt)
			sense.schritt(dt)
			peitsche.schritt(dt)
			mineure.schritt(dt)
			feder.schritt(dt)
			pfeife.schritt(dt)
			druck.schritt(dt)
			angel.schritt(dt)
			if steuerung.werfen_neu and welt.schichtwelt and not (welt.schichtwelt.moor and welt.schichtwelt.moor.bombe_werfen(self)):
				welt.schichtwelt.brause.eigene_werfen()
			presse.schritt(dt)
		spuelung.schritt(dt)
		roentgen.schritt(dt)
		if gefuehrt.is_valid():
			gefuehrt.call(dt, kamera)
		else:
			_kamera_stellen(dt)
		RenderingServer.global_shader_parameter_set("spieler_ort", Vector4(ort.x, ort.y, ort.z, 1.0))
	else:
		basis = ring.lage
		position = ort + Vector3.UP * hub()
		spuelung.schritt(dt)

func _schauen(dt: float) -> void:
	var dreh := clampf(steuerung.dreh.x, -Rasierhobel.DREH_S * dt, Rasierhobel.DREH_S * dt) if hobel.an else steuerung.dreh.x # die Klinge schwenkt nicht wie ein Besen
	if ring.lage.y.y < 0.0 and Einstellungen.hole("ruhiger_horizont"): # das Bild steht aufrecht, der Körper nicht
		dreh = -dreh
	gier = wrapf(gier + dreh, -PI, PI)
	nick = clampf(nick + steuerung.dreh.y, -1.5, 1.5)

func _laufen(dt: float) -> void:
	if gebunden or sitzt:
		tempo = Vector3.ZERO
		return
	if Admin.fliegt:
		Freiflug.schritt(self)
		return
	if ring.schritt(dt) or flug.schritt(dt):
		return
	if welt.strahler.schritt(self, dt) or welt.dive.schritt(self, dt):
		return
	if welt.surfen.schritt(self, dt):
		return
	if welt.schichtwelt and welt.schichtwelt.rutschen.schritt(self, dt):
		return
	if kleben.schritt(dt) or welt.haken.schritt(self, dt):
		return
	if schlitten.schritt(dt):
		return
	var schlote := welt.schichtwelt.schlote if welt.schichtwelt else null
	if schlote and schlote.surfen(self, dt):
		return
	var g := welt.gelaende
	var vorn := Vector3(-sin(gier), 0, -cos(gier))
	var rechts := Vector3(-vorn.z, 0, vorn.x)
	var wunsch := rechts * steuerung.laufen.x + vorn * steuerung.laufen.y
	if wunsch.length_squared() > 1.0:
		wunsch = wunsch.normalized()
	laufwunsch = wunsch
	_dickicht_uhr -= dt
	if _dickicht_uhr <= 0.0:
		_dickicht_uhr = 0.12
		_dickicht_soll = 1.0 if welt.haarfeld.dichte(ort) >= 3 and not im_nabel() else 0.0
	_dickicht = move_toward(_dickicht, _dickicht_soll, dt * 4.0)
	wunsch *= Spiel.wert("lauftempo") * (1.0 - 0.5 * _dickicht) * _matsch(dt) * kleben.tempo_mal() * roentgen.tempo_mal() * welt.takt.lauf_mal()
	if hobel.an:
		wunsch = wunsch.limit_length(hobel.tempo())
	gleitet = welt.schichtwelt != null and welt.schichtwelt.moor != null and welt.schichtwelt.moor.gleitet(self)
	if gleitet:
		wunsch = laufwunsch * welt.schichtwelt.moor.gleittempo()
	var flach := Vector3(tempo.x, 0, tempo.z)
	if rutscht:
		pass # die Wollsocken bestimmen das Tempo
	elif am_boden:
		flach = flach.lerp(wunsch, 1.0 - exp(-dt * (4.5 if gleitet else 13.0 if wunsch.length_squared() > 0.1 else 11.0)))
	elif geschleudert:
		flach += wunsch * 0.7 * dt
	else:
		flach = flach.lerp(wunsch, 1.0 - exp(-dt * 3.2))
	if am_boden:
		_sprung_frei = true
	elif steuerung.springen and _luftzeit >= 0.12 and _sprung_frei and Spiel.frei("doppelsprung") and not Spiel.frei("fliegen"):
		_sprung_frei = false
		tempo = Vector3(wunsch.x, SPRUNG * 1.05, wunsch.z)
		geschleudert = false
		_kopf.stoss(Vector3(0, -0.5, 0))
		Klang.spiele_flach("federsprung")
		welt.effekte.zeigen("staub", ort)
	if am_boden and Ueberraschung.hat("flummi") and wunsch.length_squared() > 1.0 and not rutscht and im_nabel():
		tempo.y = sqrt(2.0 * FALL * float(Kaugummi.zahlen(Spiel.bal)["ueberraschung"]["flummi_hoehe_m"]))
		am_boden = false
		_luftzeit = 0.2
		Klang.spiele("faden_boing", ort, randf_range(1.2, 1.5), 0.5)
		gesprungen.emit()
	# Springen verzeiht: kurz nach der Kante und kurz vor dem Aufkommen zählt es auch
	_sprungwunsch = 0.13 if steuerung.springen else maxf(0.0, _sprungwunsch - dt)
	if _sprungwunsch > 0.0 and _luftzeit < 0.12:
		tempo.y = SPRUNG * welt.takt.sprung_mal()
		_sprungwunsch = 0.0
		_luftzeit = 1.0
		am_boden = false
		_kopf.stoss(Vector3(0, -0.7, 0))
		gesprungen.emit()
	tempo = Vector3(flach.x, tempo.y, flach.z)
	if not rakete.schritt(dt) and not segel.schritt(dt):
		tempo.y -= FALL * ballon.leichter() * dt
	var neu := ort + tempo * dt
	neu = _sanft(neu, g.begrenzen(_in_den_schlund(neu), 0.7), dt)
	if kleben.hoehle():
		var oben := neu.y
		neu = kleben.hoehle().schranke(neu, ort)
		if neu.y < oben:
			tempo.y = minf(tempo.y, 0.0)
	elif schlote and im_nabel():
		var oben := neu.y
		neu = schlote.schranke(neu, ort)
		if neu.y < oben:
			tempo.y = minf(tempo.y, 0.0)
	var frei := welt.hindernisse_weg(neu, 0.4, false, ort, (SCHUB_GEHT if wunsch.length_squared() > 0.1 else SCHUB) * dt)
	frei = _sanft(neu, frei, dt)
	# Wer gegen einen hängenden Klumpen läuft, klettert daran hoch. Auf liegende Haufen steigt man einfach (Tritt).
	if (kleben.hoehle() or schlote) and wunsch.length_squared() > 4.0 and welt.schichtwelt.brocken.im_weg(neu, 0.4):
		tempo.y = maxf(tempo.y, KLETTERN)
		frei.y = maxf(neu.y, ort.y + KLETTERN * dt)
		am_boden = false
	neu = frei
	var war_am_boden := am_boden
	var t := tritt.schritt(ort, neu, tempo.y, war_am_boden, func(p: Vector3) -> float: return kleben.boden(p, welt.standhoehe(p.x, p.z)), dt)
	neu = t[0]
	var boden := kleben.boden(neu, welt.standhoehe(neu.x, neu.z))
	var tuch := welt.lager.zuwachs.tuch(neu) if not im_nabel() else -INF
	if tuch > boden and neu.y < tuch - 0.3: # unter dem Tuch: am Rand hochklettern
		tempo.y = maxf(tempo.y, KLETTERN)
		neu.y += KLETTERN * dt
		am_boden = false
	elif tuch > boden:
		boden = tuch
		t[1] = t[1] or neu.y <= tuch or (war_am_boden and tempo.y <= 0.0 and neu.y - tuch < 0.45)
		neu.y = maxf(neu.y, tuch) if t[1] else neu.y
	if t[1]:
		if not war_am_boden:
			var wucht := -tempo.y
			if Ueberraschung.hat("flummi"):
				kleben.trampeln(3.2)
			if tuch == boden and (wucht > 2.5 or steuerung.springen_halten):
				ort = Vector3(neu.x, tuch, neu.z)
				tempo.y = welt.lager.zuwachs.abwerfen(wucht, steuerung.springen_halten)
				_kopf.stoss(Vector3(0, -clampf(wucht * 0.2, 0.4, 2.4), 0))
				return
			if kleben.aufgekommen(wucht):
				ort = neu
				return
			if wucht > 3.0: # kleine Stufen spürt man nicht, einen Sprung schon
				_kopf.stoss(Vector3(0, -clampf((wucht - 2.6) * 0.26, 0.1, 2.8), 0))
				gelandet.emit(wucht)
		tempo.y = 0.0
		am_boden = true
		geschleudert = false
		_luftzeit = 0.0
		var n := g.normale(neu.x, neu.z)
		var eis := welt.schichtwelt.bahnen.unter(neu) if welt.schichtwelt else Vector3.ZERO
		if eis != Vector3.ZERO and (steuerung.laufen.y > 0.0 or rutscht):
			_rutschen((n + eis * 0.5).normalized(), dt) # auf der Eisbahn rutscht jeder, auch ohne Wollsocken
		elif steuerung.rutschen and Spiel.frei("rutschen") and im_nabel() and not gleitet:
			_rutschen(n, dt)
		else:
			rutscht = false
		if n.y < 0.58: # zu steil: abrutschen, je steiler, desto mehr
			tempo += Vector3(n.x, 0, n.z).normalized() * 26.0 * smoothstep(0.58, 0.38, n.y) * dt
	else:
		if war_am_boden and tempo.y <= 0.0: # über die Kante, das Tempo nach unten bleibt
			tempo.y = tritt.fall_tempo()
		am_boden = false
		rutscht = false
		_luftzeit += dt
	var weg := Vector2(neu.x - ort.x, neu.z - ort.z).length()
	ort = neu
	if am_boden and kleben.steht_auf_faden():
		_stoss_uhr = 0.2
	if am_boden and weg > 0.001:
		_schrittweg += weg
		if _schrittweg > 2.1:
			_schrittweg = 0.0
			schritt_getan.emit(ort)
	_stoss_uhr -= dt
	if _stoss_uhr <= 0.0 and weg / maxf(dt, 0.001) > 1.0:
		_stoss_uhr = 0.09
		welt.fusselfeld.stossen(ort + Vector3.UP * 0.25, 0.75, tempo)

const SCHUB := 2.4                    # Meter je Sekunde, so schnell rückt einen ein Hindernis hinaus, wenn man steht
const SCHUB_GEHT := 0.3               # wer geht, muss auch gegen den Schub loslaufen können

## Hindernisse schieben sanft zur Seite, nie schneller, als man selbst laufen könnte, und nehmen das Tempo dagegen weg.
func _sanft(neu: Vector3, frei: Vector3, dt: float) -> Vector3:
	var schub := Vector3(frei.x - neu.x, 0, frei.z - neu.z)
	if schub.length_squared() < 0.0000001:
		return frei
	var n := schub.normalized()
	var gegen := tempo.dot(n)
	if gegen < 0.0:
		tempo -= n * gegen
	var weit := maxf(Vector2(neu.x - ort.x, neu.z - ort.z).length(), 6.0 * dt)
	var seite := (Vector2(frei.x - ort.x, frei.z - ort.z)).limit_length(weit)
	return Vector3(ort.x + seite.x, frei.y, ort.z + seite.y)

## Am Rand des Nabels wird es nach unten enger: Wer hineinfällt, gleitet zur Mitte, bevor die Wand kommt.
func _in_den_schlund(p: Vector3) -> Vector3:
	if not welt.gelaende.tief or p.y > Gelaende.LIPPE + 6.0 or p.y < Gelaende.LIPPE:
		return p
	var r := Vector2(p.x, p.z).length()
	var enge := lerpf(Gelaende.WAND - 0.7, 20.5, smoothstep(Gelaende.LIPPE, Gelaende.LIPPE + 6.0, p.y))
	return p if r <= enge else Vector3(p.x / r * enge, p.y, p.z / r * enge)

## Schlamm bremst: waten, und wo er tief ist, schwimmen. Beim Eintauchen macht es "Blubb".
var _im_schlamm := 0.0

func _matsch(dt: float) -> float:
	if welt.schichtwelt and welt.schichtwelt.moor:
		return welt.schichtwelt.moor.tempo_mal(self)
	var see := welt.schichtwelt.see if welt.schichtwelt else null
	var tief := see.masse.spiegel - maxf(see.masse.grund(ort.x, ort.z), ort.y) if see and im_nabel() else 0.0
	if tief > 0.25 and _im_schlamm <= 0.25 and tempo.y < -2.0:
		Klang.spiele("schlamm_eintauchen", ort, 1.0)
		welt.effekte.zeigen("schlammspritzer", Vector3(ort.x, see.masse.spiegel, ort.z))
		_kopf.stoss(Vector3(0, -2.6, 0))
	_im_schlamm = move_toward(_im_schlamm, maxf(tief, 0.0), dt * 4.0) if tief < _im_schlamm else tief
	if tief < 0.12:
		return 1.0
	var m: Dictionary = Schlamm.zahlen(Spiel.bal)["matsch"]
	return float(m["schwimmen_mal"]) if see.masse.spiegel - see.masse.grund(ort.x, ort.z) > SeeMasse.WATEN + 0.1 else float(m["tempo_mal"])

func im_schlamm() -> bool:
	return _im_schlamm > 0.2

## Wollsocken: auf dem Hang gleiten wie auf Skiern, der Blick lenkt. Auf flachem Boden schlittert man aus.
func _rutschen(n: Vector3, dt: float) -> void:
	if not rutscht:
		rutscht = true
		_rutsch_tempo = maxf(Vector2(tempo.x, tempo.z).length(), 3.0)
	var vorn := Vector3(-sin(gier), 0, -cos(gier))
	var hang := Vector3(n.x, 0, n.z)
	_rutsch_tempo = clampf(_rutsch_tempo + (hang.dot(vorn) * 24.0 - 2.4) * dt, 0.0, 14.0)
	var hin := (vorn + hang * 0.6).normalized() * _rutsch_tempo
	tempo.x = hin.x
	tempo.z = hin.z
	if _rutsch_tempo > 4.0 and randf() < dt * 12.0:
		welt.effekte.zeigen("flusen", ort)

func schleudern(v: Vector3) -> void:
	tempo = v
	am_boden = false
	geschleudert = true
	_luftzeit = 1.0

func wackeln(staerke: float) -> void:
	if Einstellungen.hole("wackeln"):
		_wackel = maxf(_wackel, staerke)

## Der Sauger dreht hoch und zieht einen fast mit: man spürt, dass man wieder stark ist.
func kraftschub() -> void:
	_schub = 1.0
	wackeln(0.9)
	ansicht.rueckstoss(Vector3(0, 0.5, 1.9), Vector3(1.4, 0, 0))

var kippen := 0.0                      # dasselbe nach vorne, wenn sich der dritte Riese umdreht
var schunkeln := 0.0                   # Neigung des Bildes im Kitzelrausch, Bogenmaß

func kopfstoss(v: Vector3) -> void:
	_kopf.stoss(v)

## Jemand anders führt die Kamera (Fernrohr, Nieser). Die Hände verschwinden solange.
func fuehren(wer: Callable) -> void:
	gefuehrt = wer
	ansicht.visible = false

func loslassen() -> void:
	gefuehrt = Callable()
	kamera.near = 0.04
	ansicht.visible = true
	_kopf.stoss(Vector3(0, -0.5, 0))

func kamera_normal(dt: float) -> void:
	_kamera_stellen(dt)

func laufanteil() -> float:
	return clampf((tempo if ring.an else Vector3(tempo.x, 0, tempo.z)).length() / 6.0, 0.0, 1.6) if am_boden else 0.0

func schrittphase() -> float:
	return _schrittweg / 2.1

func _kamera_stellen(dt: float) -> void:
	_hoehe_weich = tritt.kamera(ort.y, dt)
	basis = ring.lage
	position = Vector3(ort.x, (ort.y if ring.an else _hoehe_weich) + hub(), ort.z)
	_kopf.schritt(dt)
	var ph := schrittphase() * TAU
	var l := laufanteil()
	var bob := Vector3(0, -absf(sin(ph * 0.5)) * 0.045 * l + 0.02 * l, 0)
	_wackel = maxf(0.0, _wackel - dt * 1.6)
	_wackel_uhr += dt
	var w := _wackel * _wackel
	var zitter := Vector3(sin(_wackel_uhr * 41.0), sin(_wackel_uhr * 53.0 + 1.3), sin(_wackel_uhr * 47.0 + 2.1)) * w
	kamera.position = Vector3.UP * AUGE + _kopf.x * 0.32 + bob + zitter * 0.06
	kamera.rotation = Vector3(nick - kippen + _kopf.x.y * 0.045 + zitter.x * 0.012, gier, -steuerung.laufen.x * 0.008 * l + zitter.z * 0.012 + (schlitten.neigung if Einstellungen.hole("wackeln") else 0.0) + schunkeln + flug.schraeg)
	ring.kamera(kamera)
	if schieflage != Vector3.ZERO:
		kamera.basis = Basis.from_euler(schieflage) * kamera.basis
	_verfolgen(dt)
	_fov_plus = lerpf(_fov_plus, (9.0 if geschleudert else clampf(tempo.length() - 6.2, 0.0, 6.0) * 0.8), 1.0 - exp(-dt * 6.0))
	_schub = maxf(0.0, _schub - dt / 1.6)
	kamera.fov = float(Einstellungen.hole("sichtfeld")) + _fov_plus + 11.0 * sin(_schub * PI) * _schub

const HINTER := Vector3(0, 2.4, 6.6)     # Verfolgerblick: so weit über und hinter dem Kopf
var verfolger := false                 # am Lenkrad schaut man von hinten auf den Wagen
var _verfolgt := 0.0
var _hinter_weit := 1.0                # kürzer, wenn hinter einem gleich die Wand kommt

func _verfolgen(dt: float) -> void:
	_verfolgt = move_toward(_verfolgt, 1.0 if verfolger and sitzt else 0.0, dt / 0.55)
	if _verfolgt <= 0.0:
		return
	var weg := Basis.from_euler(Vector3(nick * 0.6, gier, 0)) * HINTER
	var frei := 1.0
	for k in range(1, 9): # nicht durch Wand oder Hang schauen
		var p := auge() + weg * (k / 8.0)
		if Vector2(p.x, p.z).length() > Gelaende.WAND - 0.7 or p.y < welt.gelaende.hoehe(p.x, p.z) + 0.6:
			frei = (k - 1) / 8.0
			break
	_hinter_weit = lerpf(_hinter_weit, frei, 1.0 - exp(-dt * (10.0 if frei < _hinter_weit else 2.5)))
	var t := smoothstep(0.0, 1.0, _verfolgt)
	kamera.position += weg * _hinter_weit * t + Vector3.UP * (1.0 - _hinter_weit) * 1.6 * t

## Düse in Ruhehöhe: Ort und Richtung. Davon hängen Sog, Schuss und Flugbahnen ab.
func muendung() -> Dictionary:
	var mobil := welt.schichtwelt.mobil if welt.schichtwelt else null
	if mobil and mobil.da and mobil.sitze[0] == id and werkzeug == "sauger": # geschossen wird aus dem Auswurf des Wagens
		return {"ort": mobil.auswurf(), "richtung": blick()}
	var laeufer := welt.schichtwelt.laeufer if welt.schichtwelt else null
	if laeufer and laeufer.da and laeufer.sitze.has(id) and werkzeug == "sauger":
		return {"ort": laeufer.auswurf(), "richtung": blick()}
	var m := auge() + blick() * 1.1
	if lokal and ansicht and kamera:
		m = ansicht.muendung_welt() - Vector3.UP * hub()
	elif not lokal and figur:
		m = figur.muendung_ruhe()
	return {"ort": m, "richtung": blick()}
