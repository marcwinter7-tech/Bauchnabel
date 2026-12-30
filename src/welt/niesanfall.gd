class_name Niesanfall
extends Node3D
## Der Große Nieser von der Pfefferwolke bis zum weißen Bild: Kitzeln, drei Atemzüge, Stille, TSCHIIII.
## Läuft bei jedem Mitspieler nach derselben Uhr. Was dabei mit dem Stand geschieht, entscheidet Spiel.

const KITZEL := [0.6, 1.45, 2.15]
const NORMAL := {"ha": [2.9, 5.0, 7.6], "dauer": [1.1, 1.8, 4.0], "stille": 11.6, "tschi": 13.2, "kino": 8.6, "halten": 5.0}
## Der siebte Nieser kommt im Takt (128 Schläge je Minute): "Ha." "Ha." "Haaa." auf eins, zwei, drei, "TSCHI!" auf die Vier.
const ZAEHL_S := 0.9375
const IM_TAKT := {"ha": [7.4, 7.4 + ZAEHL_S, 7.4 + 2.0 * ZAEHL_S], "dauer": [0.7, 0.7, 0.8], "stille": 7.4 + 2.9 * ZAEHL_S, "tschi": 7.4 + 3.0 * ZAEHL_S, "kino": 7.0, "halten": 2.4}
const HALTEN_NAH := 10.0
const KINO := Vector3(-4.7, 4.7, 32.8) # von hier sieht man Kanone, Haare und Nase am besten (y = über dem Boden)
const KINO_VOR_DEM_TURM := Vector3(-4.4, 5.2, 25.8) # steht der Glockenturm aus Schicht 13, verdeckte er sonst alles

var HA: Array = NORMAL["ha"]           # Beginn der drei Atemzüge
var STILLE: float = NORMAL["stille"]
var TSCHI: float = NORMAL["tschi"]
var WEISS_AB := TSCHI + 2.0
var ENDE := TSCHI + 3.2
var KINO_AB: float = NORMAL["kino"]    # mitten im dritten Atemzug steigt die Kamera auf
var HALTEN_AB: float = NORMAL["halten"]
var im_takt := false

var welt: Welt
var laeuft := false
var t := 0.0
var haelt := false                     # eigener Spieler klammert sich fest
var wetter := Nieserwetter.new()
var gesicht: Node3D                    # BrunosGesicht oder RockosGesicht

var _hub := Feder.new(9.0, 1.7)        # Brunos Bauch hebt sich und federt nach dem Knall
var _blick := 0.0
var _blick_von := Basis()
var _umhauen := Feder.new(60.0, 5.0)
var _zeitlupe := -1.0
var _halten_ab_uhr := 0.0

func aufbauen() -> void:
	name = "Niesanfall"
	if welt.kulisse.buehne:
		gesicht = welt.kulisse.buehne.gesicht
	else:
		gesicht = BrunosGesicht.new()
		add_child(gesicht)
		gesicht.visible = not Riese.bei_groesstem() # von ihm sieht man keines
	add_child(wetter)
	Spiel.nieser_beginnt.connect(_los)

func _los() -> void:
	im_takt = Riese.bei_rocko() and Spiel.stand.geschafft in [14, 15]
	var z := IM_TAKT if im_takt else NORMAL
	HA = z["ha"]
	STILLE = z["stille"]
	TSCHI = z["tschi"]
	WEISS_AB = TSCHI + 2.0
	ENDE = TSCHI + (4.4 if im_takt else 3.2) # danach niest noch das Publikum
	KINO_AB = z["kino"]
	HALTEN_AB = z["halten"]
	laeuft = true
	t = 0.0
	Nieserblende.holen(get_tree())
	gesicht.pose("kitzel", 40.0)

func ueberspringbar() -> bool:
	return laeuft and not im_takt and Spiel.stand.nieser > 0 and t < STILLE

@rpc("authority", "call_local", "reliable")
func ueberspringen() -> void:
	if laeuft and t < STILLE:
		t = STILLE + 0.6
		gesicht.pose("haaa", 300.0)
		welt.kanone.fertig()
		wetter.sog.emitting = false
		_hub.x.y = 2.2

## Kino: Anzeige ausblenden, Blick geht zur Nase
func kino() -> bool:
	return laeuft and t > KINO_AB

func kann_halten(ort: Vector3) -> bool:
	return ort.y > -4.0 and (Vector2(ort.x, ort.z).distance_to(Pfefferkanone.ORT) < 4.0 or Vector2(ort.x, ort.z).distance_to(Gelaende.LAGER) < HALTEN_NAH or Vector2(ort.x, ort.z).distance_to(Gelaende.START) < 6.0)

func aufforderung() -> String:
	if not laeuft or t < HALTEN_AB or t > STILLE:
		return "Leertaste: Überspringen" if ueberspringbar() and Spiel.bin_gastgeber() else ""
	if haelt:
		return "Gut festhalten …"
	return "E halten: FESTHALTEN!" if kann_halten(welt.ich.ort) else "Schnell ins Lager und festhalten!"

## Wind für die Kulisse: -1 = zur Nase gezogen, +4 = Orkan von der Nase her
func wind() -> float:
	if not laeuft:
		return 0.0
	if t >= TSCHI:
		return 4.2 * minf(1.0, (t - TSCHI) / 0.08) * exp(-maxf(0.0, t - TSCHI - 1.6) * 0.5)
	var zug := 0.0
	if Riese.bei_groesstem(): # ein einziger langer Zug
		return -2.1 * smoothstep(0.0, 8.5, t - HA[0])
	for k in 3:
		var dauer: float = (IM_TAKT if im_takt else NORMAL)["dauer"][k]
		var u: float = (t - HA[k]) / dauer
		if u > 0.0 and k == 2:
			zug = maxf(zug, 2.1 * smoothstep(0.0, 0.9, u))
		elif u > 0.0 and u < 1.5:
			zug = maxf(zug, [0.7, 1.25][k] * smoothstep(0.0, 0.8, u) * (1.0 - smoothstep(1.0, 1.5, u)))
	return -zug

## In der Stille steht sogar der Wind still.
func windtempo() -> float:
	return 0.0 if laeuft and t > STILLE and t < TSCHI else 1.0

func _process(dt: float) -> void:
	if not laeuft:
		return
	if ueberspringbar() and Spiel.bin_gastgeber() and welt.ich.steuerung.springen:
		ueberspringen.rpc()
	var vor := t
	t += dt
	for k in 3:
		if _jetzt(vor, KITZEL[k]):
			gesicht.zucken(0.6 + 0.5 * k)
			Klang.spiele_flach("nase_schnieft", 1.0 + 0.06 * k, 0.8 + 0.2 * k)
	if _jetzt(vor, 2.5):
		welt.kanone.fertig()
	for k in 3:
		if _jetzt(vor, HA[k]):
			if Riese.bei_groesstem():
				if k == 0: # dumpf wie im Eimer, ein Zug von zehn Sekunden
					Klang.spiele_flach("riese3_niest_0")
			elif im_takt: # ein Klang für alle vier Schläge
				if k == 0:
					Klang.spiele_flach("rocko_niest_takt")
				welt.einblendung.emit(["Ha.", "Ha.", "Haaa."][k], "")
			elif Riese.bei_rocko(): # Gitarrenakkorde statt Orgelpfeife, beim dritten Mal pfeifen die Verstärker mit
				Klang.spiele_flach(["rocko_niest_0", "rocko_niest_1", "rocko_niest_1"][k], [1.0, 1.0, 1.12][k])
			else:
				Klang.spiele_flach("bruno_ha%d" % (k + 1))
			gesicht.pose(["ha", "haa", "haaa"][k], [38.0, 30.0, 24.0 if im_takt else 9.0][k], [0.0, 0.3, 1.0][k])
	if not im_takt and (_jetzt(vor, HA[0] + 1.35) or _jetzt(vor, HA[1] + 1.95)):
		gesicht.pose("kitzel", 22.0, 0.25)
	if _jetzt(vor, HALTEN_AB):
		welt.einblendung.emit("Festhalten!", "Alle ins Lager. Das wird ein ganz Großer.")
	if _jetzt(vor, HA[2] + 0.4):
		wetter.sog.emitting = true
	if _jetzt(vor, STILLE):
		wetter.sog.speed_scale = 0.03       # der Staub bleibt in der Luft stehen
		wetter.sog.emitting = false
		gesicht.pose("haaa", 60.0, 0.0)
	if _jetzt(vor, TSCHI):
		_knall()
	if _jetzt(vor, TSCHI + 0.13): # erst blitzt es, dann sieht man das Gesicht
		_zeitlupe = Time.get_ticks_msec() * 0.001
	if welt.kulisse.stoff:
		gesicht.visible = false # von ihm sieht man keines, nur die Hand
		welt.kulisse.stoff.niesen(t)
		if _jetzt(vor, TSCHI + 0.7):
			Klang.spiele_flach("visier_beschlaegt")
		if _jetzt(vor, TSCHI + 1.5):
			Klang.spiele_flach("riese3_niest_2")
	if _jetzt(vor, TSCHI + 0.5):
		welt.fusselfeld.stossen(welt.ich.ort, 45.0, Vector3(0, 40, 90))
	if t >= TSCHI and _zeitlupe >= 0.0:
		_zeitlupe_fuehren()
	Einstellungen.verstummen(smoothstep(0.8, 6.5 if im_takt else 9.0, t))
	_bauch(dt)
	_festhalten(dt)
	_blenden()
	if _jetzt(vor, ENDE):
		Nieserblende.holen(get_tree()).halten()
		Klang.schleife("sturm", 0.0)
		Engine.time_scale = 1.0
		Spiel.nieser_vollenden()

func _jetzt(vor: float, wann: float) -> bool:
	return vor < wann and t >= wann

func _knall() -> void:
	if im_takt:
		welt.einblendung.emit("TSCHI!", "")
		get_tree().create_timer(1.7, true, false, true).timeout.connect(func() -> void:
			Klang.spiele_flach("publikum_tschi")
			welt.einblendung.emit("tschi! tschi! tschi!", "Gesundheit, alle zusammen."))
	else:
		Klang.spiele_flach("rocko_niest_2" if Riese.bei_rocko() else "riese3_niest_1" if Riese.bei_groesstem() else "tschi")
	if Riese.bei_rocko() and not im_takt:
		Klang.spiele_flach("rocko_rueckkopplung")
	gesicht.pose("tschi", 1600.0)
	wetter.sog.visible = false
	for p: GPUParticles3D in [wetter.fetzen, wetter.tropfen, wetter.dunst, wetter.ballen]:
		p.emitting = true
	_hub.v.y = -16.0
	welt.ich.wackeln(3.2)
	for k in 6:
		welt.effekte.zeigen("staub", welt.ich.ort + Vector3(randf_range(-6, 6), 0.4, randf_range(-8, -2)))
	if haelt:
		_umhauen.stoss(Vector3(1.6, 0, 1.2))
	else:
		welt.ich.gebunden = false
		welt.ich.schleudern(Vector3(randf_range(-3, 3), 10.5, 15.0))
		_umhauen.stoss(Vector3(6.0, 0, 3.0))

## Ein halber Herzschlag Zeitlupe genau im Knall. Nur allein, im Netz läuft für alle dieselbe Zeit.
func _zeitlupe_fuehren() -> void:
	var her := Time.get_ticks_msec() * 0.001 - _zeitlupe
	if Netz.verbunden or welt.autospieler != null or her > 0.75:
		Engine.time_scale = 1.0
		_zeitlupe = -1.0
	else:
		Engine.time_scale = lerpf(0.16, 1.0, smoothstep(0.35, 0.75, her))

func _bauch(dt: float) -> void:
	var luft := 2.6 * smoothstep(0.0, 8.7, t - HA[0]) if Riese.bei_groesstem() else 0.0
	for k in (0 if Riese.bei_groesstem() else 3):
		luft = maxf(luft, [0.5, 1.1, 2.6][k] * smoothstep(0.0, [1.1, 1.8, 3.8][k] * (0.35 if im_takt else 1.0), t - HA[k]) * (1.0 if k == 2 else 1.0 - smoothstep(1.3, 2.0, t - HA[k])))
	if t < TSCHI:
		_hub.x.y = lerpf(_hub.x.y, luft, 1.0 - exp(-dt * 3.0))
		_hub.v = Vector3.ZERO
	else:
		_hub.ziel = Vector3.ZERO
		_hub.schritt(dt)
	welt.gelaende.luft = _hub.x.y
	Klang.schleife("sturm", 0.9 * smoothstep(0.1, 0.5, t - TSCHI) * (1.0 - smoothstep(ENDE - 0.4, ENDE, t)) if t > TSCHI else 0.0)

func _festhalten(dt: float) -> void:
	var s := welt.ich
	var soll := t > HALTEN_AB and t < TSCHI + 3.0 and s.steuerung.benutzen and kann_halten(s.ort)
	if t >= TSCHI and not haelt:
		soll = false # im Flug greift niemand mehr nach dem Zaun
	if t > STILLE - 0.3 and haelt:
		soll = true  # wer in der Stille hält, dem rutscht der Finger nicht mehr ab
	if soll != haelt:
		haelt = soll
		s.gebunden = soll
		if soll:
			Klang.spiele_flach("harke_haken", 1.2, 0.8)
			s.kopfstoss(Vector3(0, -0.8, 0))
	_umhauen.schritt(dt)
	if t > KINO_AB and s.gefuehrt != _kamera:
		_blick = 0.0
		s.fuehren(_kamera)

## Der Blick geht von selbst zur Nase, in der Stille ganz langsam näher heran.
func _kamera(dt: float, k: Camera3D) -> void:
	_blick = minf(1.0, _blick + dt / 2.6)
	var s := welt.ich
	s.kamera_normal(dt)
	var ziel := Basis.looking_at(BrunosGesicht.richtung() + Vector3(0, -0.075, 0))
	var auf := smoothstep(0.0, 1.0, _blick)
	var turm := welt.lager.zuwachs.turm != null
	var kino := KINO_VOR_DEM_TURM if turm else KINO
	var wo := Vector3(kino.x, welt.gelaende.hoehe(kino.x, kino.z) + welt.gelaende.versatz(kino.x, kino.z) + kino.y, kino.z)
	var zittern := k.position - Vector3.UP * Spieler.AUGE
	wo += zittern * 2.0 + Vector3(0, 0, -1.2) * smoothstep(STILLE, TSCHI, t)
	var her := maxf(0.0, t - TSCHI)
	if her > 0.0: # der Knall wirft einen zurück, wer nicht hält, fliegt richtig
		wo += Vector3(0, 0.5, 1.3 if turm else 2.6) * (1.0 - exp(-her * 7.0)) if haelt else Vector3(-1.5 * her, 5.0 * her - 1.1 * her * her, 9.0 * (1.0 - exp(-her * 2.0)))
		if turm and not haelt: # am Turm vorbei, nicht hindurch
			wo.x -= 4.0 * (1.0 - exp(-her * 3.0))
	k.global_position = k.global_position.lerp(wo, auf)
	var kipp := _umhauen.x
	if t < TSCHI or haelt:
		k.global_basis = k.global_basis.orthonormalized().slerp(ziel, auf) * Basis.from_euler(Vector3(kipp.x * 0.16, 0, kipp.z * 0.13))
	else: # Purzelbaum, das Gesicht wirbelt durchs Bild
		k.global_basis = ziel * Basis.from_euler(Vector3(her * 1.5, sin(her * 2.0) * 0.4, her * 1.6))
	var nah := smoothstep(STILLE - 0.6, TSCHI, t)
	var weit := float(Einstellungen.hole("sichtfeld"))
	k.fov = lerpf(weit, 42.0, nah) if t < TSCHI else lerpf(weit + 26.0, weit, smoothstep(0.0, 2.4, t - TSCHI))

func _blenden() -> void:
	var a := 0.0
	if t >= TSCHI:
		var her := t - TSCHI
		a = 0.92 * exp(-maxf(0.0, her - 0.05) * 14.0) * minf(1.0, her / 0.03) + 0.10
		a = maxf(a, smoothstep(WEISS_AB - TSCHI, ENDE - TSCHI - 0.1, her))
	var k := welt.ich.kamera
	var punkt := Vector2(0.5, 0.4)
	var vorn := k.global_position + BrunosGesicht.richtung() * 100.0
	if not k.is_position_behind(vorn):
		punkt = k.unproject_position(vorn) / get_viewport().get_visible_rect().size
	Nieserblende.holen(get_tree()).weiss(a)
	Nieserblende.holen(get_tree()).welle(punkt, t - TSCHI)

func _exit_tree() -> void:
	if laeuft:
		Einstellungen.verstummen(0.0)
