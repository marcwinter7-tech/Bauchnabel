class_name Laeuten
extends Node3D
## Das Ende des Piercingrings: Die Bühnenkugel aus dem Glitzermoor hängt als Klöppel am Scheitel. Fünf Stöße im richtigen Moment,
## dann läutet er, der letzte Rost springt ab, Rocko sagt ein Wort, und von unten ruft jemand Zugabe. Der Boden fährt hinab.
##
## Wer stößt, misst selbst, ob es gepasst hat (sonst zählte die Leitung mit). Der Gastgeber zählt nur.

enum P {WARTET, STILL, PENDELT, FLUG, KLINGT, SINKT, WEG}

const SEIL_M := 9.0                   # von der Innenseite des Scheitels bis zur Mitte der Kugel
const KUGEL_R := 4.0
const NAH_M := 8.5
const STILL_S := 3.0
const FLUG_S := 4.6
const WEIT := 1.2                     # so weit fliegt sie beim letzten Mal hinaus, Bogenmaß
const WELLE_S := 1.6                  # so lange läuft die Welle um den Ring
const GERADE_S := 6.0                  # so lange braucht der Ring, bis die Gravur wieder waagerecht steht
const GEIL_S := 5.0
const KLATSCHEN_S := 9.0
const KLINGT_S := 15.0
const SINKT_S := 5.0
const TIEF := 16.0
const VORHER_LEISE_S := 1.5

var welt: Welt
var _dreh0 := 0.0
var piercing: Piercingring
var phase := P.WARTET
var uhr := 0.0
var stoesse := 0
var _bild: Node3D
var _seil := MeshInstance3D.new()
var _pendel := 0.0                    # Sekunden seit dem letzten Umkehrpunkt links
var _weit: float = Piercing.SCHWUNG[0]
var _wartet := 0.0
var _gestossen := -9.0                # Pendelzeit seit dem letzten gezählten Stoß
var _hielt := false
var _welle := 0.0
var _gemurmelt := false
var _boden0 := PackedFloat32Array()
var _sink_uhr := 0.0

func aufbauen(w: Welt, p: Piercingring, d: Dictionary) -> void:
	welt = w
	piercing = p
	name = "Laeuten"
	stoesse = clampi(int(d.get("stoesse", 0)), 0, _ziel() - 1)
	_bild = RockoPlatzhalter.modell("buehnenkugel")
	add_child(_bild)
	var kruste: Node3D = _bild.find_child("Kruste", true, false)
	if kruste:
		kruste.visible = false
	_seil.mesh = Seil.gedreht(SEIL_M - KUGEL_R * 1.2, 0.1)
	_seil.material_override = Look.stoff("StoffPetrol")
	add_child(_seil)
	if Spiel.stand.unten_offen():
		phase = P.WEG
	_zeigen(0.0)

func packen() -> Dictionary:
	return {"stoesse": stoesse}

## Hier schieben alle an, da liegt kein Fels.
static func frei_halten(x: float, z: float) -> bool:
	return Vector2(x, z).length() < 5.5

func laeuft() -> bool:
	return phase != P.WARTET and phase != P.WEG

func sinkt() -> bool:
	return phase == P.SINKT or phase == P.WEG

static func _zahlen() -> Dictionary:
	return Piercing.zahlen(Spiel.bal)["laeuten"]

static func _ziel() -> int:
	return int(_zahlen()["stoesse"])

func _weiter(p: P) -> void:
	phase = p
	uhr = 0.0

## Wo die Kugel hängt: Ausschlag a in der Ebene des Rings (positiv = zu den Leuten, links), dreh = Richtung rund um die Senkrechte
static func kugel_ort(a: float, dreh := 0.0) -> Vector3:
	var auf := Piercing.punkt(Spiel.bal, 0.0, PI)
	return auf + Vector3(-sin(a) * cos(dreh), 0, sin(a) * sin(dreh)) * SEIL_M + Vector3.DOWN * cos(a) * SEIL_M

## Bei diesem Ausschlag berührt sie das Metall.
static func beruehrt() -> float:
	var innen := Piercing.gross(Spiel.bal) - Piercing.rohr(Spiel.bal)
	return acos((SEIL_M * SEIL_M + innen * innen - pow(innen - KUGEL_R, 2.0)) / (2.0 * SEIL_M * innen))

func _process(dt: float) -> void:
	uhr += dt
	_pendel += dt
	match phase:
		P.WARTET:
			if Spiel.bin_gastgeber() and Spiel.laeuft and Spiel.ist_bereit() and piercing.ereignisse.rad_war and not Spiel.stand.unten_offen() and not Nieser.ist_alt(Spiel.stand, 13) and not welt.kitzel.lacht() and not welt.anfall.laeuft and welt.schichtwelt.ruhig():
				_beginnt.rpc()
		P.STILL:
			if uhr > STILL_S:
				_weiter(P.PENDELT)
				welt.einblendung.emit("Die Glocke", "Schubst die Kugel an wie eine Schaukel.")
		P.PENDELT: _pendeln(dt)
		P.FLUG:
			if uhr > FLUG_S - VORHER_LEISE_S:
				welt.takt.stumm = true
			if uhr > FLUG_S:
				_schlag()
		P.KLINGT: _klingen(dt)
		P.SINKT: _sinken(dt)
	_zeigen(dt)

# ---------- Anschubsen ----------

@rpc("authority", "call_local", "reliable")
func _beginnt() -> void:
	if phase != P.WARTET:
		return
	_weiter(P.STILL)
	welt.schichtwelt.raum.tiefer(_wand_bis()) # die Wand unter dem Boden schon jetzt, beim Absenken gäbe es einen Hänger
	_wartet = 0.0
	welt.takt.stumm = true
	Klang.spiele("rost_springt", Piercing.punkt(Spiel.bal, 0.0, 0.0), 0.7)
	Klang.takt.ring(0.0)
	welt.hinweis.emit("Der Ring ist still geworden.")

func nah() -> bool:
	if phase != P.PENDELT or not welt.ich.im_nabel():
		return false
	var o := welt.ich.ort
	return Vector2(o.x, o.z).length() < NAH_M and not welt.ich.ring.an

## Seit dem nächstliegenden Umkehrpunkt bei den Leuten: negativ = er kommt erst noch
func _bis_umkehr() -> float:
	return wrapf(_pendel, -Piercing.PENDEL_S * 0.5, Piercing.PENDEL_S * 0.5)

func benutzen(st: Steuerung) -> bool:
	return st.benutzen and nah()

func aufforderung() -> String:
	if not nah():
		return ""
	if _hielt:
		return "Loslassen, wenn die Kugel ganz bei dir ist!  %d von %d" % [stoesse, _ziel()]
	return "E halten: Die Kugel anschubsen  %d von %d" % [stoesse, _ziel()]

func _pendeln(dt: float) -> void:
	_wartet += dt
	_gestossen += dt
	var ab := beruehrt()
	var soll := minf(Piercing.SCHWUNG[mini(stoesse, Piercing.SCHWUNG.size() - 1)], ab)
	_weit = lerpf(_weit, soll, 1.0 - exp(-dt * 1.6))
	Klang.schleife("kugel_pendelt", 0.35 + 0.5 * absf(sin(_pendel * TAU / Piercing.PENDEL_S)) * _weit / ab)
	var haelt := welt.ich.steuerung.benutzen and nah()
	if _hielt and not haelt and nah():
		if Piercing.stoss_sitzt(Spiel.bal, _pendel):
			_stoss.rpc_id(1)
		else:
			welt.hinweis.emit("Etwas später loslassen." if _bis_umkehr() < 0.0 else "Etwas früher loslassen.")
	_hielt = haelt
	if stoesse >= _ziel() - 1 and _weit > ab * 0.93: # beim vierten Mal berührt sie den Ring, ganz leicht
		var vor := fposmod(_pendel - dt, Piercing.PENDEL_S)
		var jetzt := fposmod(_pendel, Piercing.PENDEL_S)
		if vor < Piercing.PENDEL_S * 0.5 and jetzt >= Piercing.PENDEL_S * 0.5:
			Klang.spiele("kugel_ding", kugel_ort(-ab))
			welt.effekte.zeigen("glitzer", kugel_ort(-ab) + Vector3.RIGHT * KUGEL_R)
	if not Spiel.bin_gastgeber():
		return
	var hilft := Piercing.hilfe(Spiel.bal, _wartet) and absf(_bis_umkehr()) < 0.1
	if hilft or _wartet > float(_zahlen()["hoechstens_s"]):
		_stoss()

@rpc("any_peer", "call_local", "reliable")
func _stoss() -> void:
	if Spiel.bin_gastgeber() and phase == P.PENDELT and _gestossen > Piercing.PENDEL_S * 0.6:
		_gestossen = 0.0
		_geschubst.rpc(stoesse + 1, multiplayer.get_remote_sender_id())

@rpc("authority", "call_local", "reliable")
func _geschubst(n: int, wer: int) -> void:
	if phase != P.PENDELT:
		return
	var s: Spieler = welt.spieler.get(wer)
	if s and s.figur:
		s.figur.schubst = 0.8
	stoesse = n
	_gestossen = 0.0
	_pendel = 0.0 # alle Rechner haben jetzt dieselbe Uhr
	var o := kugel_ort(_weit)
	Klang.spiele("stampfer", o, 0.8 + 0.08 * n)
	Klang.spiele("milben_hey", o, 1.0, 0.5 + 0.1 * n)
	welt.effekte.zeigen("staub", o + Vector3.DOWN * KUGEL_R)
	welt.ich.kopfstoss(Vector3(-1.2, 0, 0) if nah() else Vector3.ZERO)
	if n >= _ziel():
		_weiter(P.FLUG)
		Klang.schleife("kugel_pendelt", 0.0)
		welt.hinweis.emit("Ohren zuhalten!")
	elif n == _ziel() - 1:
		welt.hinweis.emit("Noch einmal!")

# ---------- Der große Schlag ----------

func _schlag() -> void:
	_weiter(P.KLINGT)
	_welle = 0.0
	_gemurmelt = false
	Klang.spiele_flach("der_grosse_schlag")
	welt.ich.wackeln(1.5)
	var o := Piercing.punkt(Spiel.bal, _treffer_w(), PI)
	piercing.anschlagen(o, 1.0)
	for k in 4:
		welt.effekte.zeigen("funken", o + Vector3(randf_range(-1, 0), randf_range(-1, 1), randf_range(-1, 1)))
	if Spiel.bin_gastgeber():
		Spiel.rocko_merken("ring_gelaeutet", true)

## Winkel am Ring, an dem die Kugel aufschlägt
static func _treffer_w() -> float:
	var d := kugel_ort(-beruehrt()) - Piercing.mitte(Spiel.bal)
	return atan2(d.x, d.y)

## Nach dem Riesenrad steht die Gravur schräg. Ohne den Rost schwingt der Ring von selbst zurück, dann liest man sie von unten.
func _gerade_drehen(t: float) -> void:
	if t <= 0.0:
		_dreh0 = piercing.rost.dreh
	if is_zero_approx(piercing.rost.dreh) or t <= 0.0:
		return
	var alt := piercing.rost.dreh
	piercing.rost.dreh = _dreh0 * (1.0 - smoothstep(0.0, 1.0, t))
	piercing.rost.stellen()
	if welt.ich.ring.an:
		welt.ich.ring.mitfahren(piercing.rost.dreh - alt)

func _klingen(dt: float) -> void:
	_gerade_drehen((uhr - WELLE_S - 0.5) / GERADE_S)
	var vor := _welle
	_welle += dt / WELLE_S
	piercing.rost.alles_faellt = true
	if vor < 1.0 and Spiel.bin_gastgeber(): # der ganze restliche Rost springt ab, sobald die Welle da ist
		for k in piercing.rost.ring.size():
			if piercing.rost.sitzt(k) and absf(angle_difference(_treffer_w(), piercing.rost.ring[k].x + piercing.rost.dreh)) < _welle * PI:
				piercing.rost.arbeiten(k, piercing.rost.noetig(k) * 1.01, 0.0, Vector3.ZERO)
	if uhr > GEIL_S and not _gemurmelt:
		_gemurmelt = true
		Klang.spiele_flach("rocko_geil")
		welt.hinweis.emit("Rocko lächelt im Schlaf: „Geil.“")
	if uhr > KLATSCHEN_S:
		var laut := smoothstep(KLATSCHEN_S, KLINGT_S, uhr)
		Klang.schleife("zugabe", laut)
		_stern_zeigen(0.6 * laut)
	if uhr > KLINGT_S:
		_absenken()

## Der Staub legt sich zu einem einzigen großen Stern. Ab 0,62 reißt sein Rand auf und leuchtet.
func _stern_zeigen(a: float) -> void:
	(Look.material("rost_boden") as ShaderMaterial).set_shader_parameter("stern", a)

# ---------- Hebebühne ----------

func _absenken() -> void:
	_gerade_drehen(0.0)
	_weiter(P.SINKT)
	var sw := welt.schichtwelt
	Klang.spiele_flach("hebebuehne")
	welt.ich.wackeln(0.8)
	_boden0 = sw.masse.boden.duplicate()
	_sink_uhr = 0.0
	sw.decke.leeren()
	sw.brocken.abstuerzen()
	sw.raum.tiefer(_wand_bis())
	for k in 6:
		var a := k * TAU / 6.0
		welt.effekte.zeigen("staub", Vector3(sin(a) * 9.0, sw.masse.hoehe(sin(a) * 9.0, cos(a) * 9.0), cos(a) * 9.0))

func _wand_bis() -> float:
	return -welt.schichtwelt.thema.tiefe - TIEF - 8.0

## Der ganze Boden fährt in kleinen Stufen hinab, auch hinter den Wandfalten, sonst bliebe dort ein Rand stehen.
func _sinken(dt: float) -> void:
	_gerade_drehen(uhr / SINKT_S)
	_sink_uhr -= dt
	if _sink_uhr <= 0.0 or uhr >= SINKT_S:
		_sink_uhr = 0.08
		var t := smoothstep(0.0, 1.0, uhr / SINKT_S)
		welt.schichtwelt.masse.mulde(40.0, -welt.schichtwelt.thema.tiefe - 0.1 - TIEF * t)
		welt.schichtwelt.bild.alles_neu()
		_stern_zeigen(minf(1.0, 0.6 + 2.0 * t))
	if uhr >= SINKT_S:
		_durch()

func _durch() -> void:
	_weiter(P.WEG)
	welt.takt.stumm = false
	Klang.schleife("zugabe", 0.0)
	if Spiel.bin_gastgeber():
		welt.durchbruch()
	if not Riese.geht_tiefer(Spiel.bal, 13): # Schicht 14 gibt es noch nicht: Rocko hustet alle wieder hinaus
		welt.einblendung.emit("Zugabe!", "Hier unten beginnt bald der Boxengraben.")
		get_tree().create_timer(4.0, false).timeout.connect(_hinaus)

func _hinaus() -> void:
	if welt.ich.im_nabel() and welt.ich.ort.y < -welt.schichtwelt.thema.tiefe:
		Klang.spiele_flach("milben_husten", 0.5)
		welt.hinweis.emit("Rocko hustet. Alle fliegen wieder nach oben.")
		welt.ich.ort = Vector3(Gelaende.START.x, 0, Gelaende.START.y)
		welt.ich.ort.y = welt.gelaende.hoehe(welt.ich.ort.x, welt.ich.ort.z) + 7.0
		welt.ich.schleudern(Vector3(0, 2, 0))

## In einer späteren Runde ist der Ring schon blank: Der Boden fährt gleich hinab.
func von_selbst() -> void:
	if phase == P.WARTET:
		_absenken()

# ---------- Zu sehen ----------

func _zeigen(dt: float) -> void:
	var o: Vector3
	match phase:
		P.FLUG: o = _flug(uhr / FLUG_S)
		P.KLINGT, P.SINKT, P.WEG:
			o = kugel_ort(-beruehrt() * cos(minf(uhr, 60.0) * TAU / Piercing.PENDEL_S) * exp(-uhr * 0.12) if phase != P.WEG else 0.0)
		P.PENDELT: o = kugel_ort(Piercing.pendel(_pendel, 0) / Piercing.SCHWUNG[0] * _weit)
		_: o = kugel_ort(Piercing.pendel(_pendel, 0))
	var luft := Vector3.UP * welt.gelaende.luft
	_bild.position = o + luft
	_bild.rotation.y += dt * 0.08
	var auf := Piercing.punkt(Spiel.bal, 0.0, PI) + luft
	var hin := (auf - _bild.position).normalized()
	_seil.transform = Transform3D(Basis(Quaternion(Vector3.UP, hin)), auf)

## Der letzte Schwung: von links weit hinaus um den Ring herum, oben fast still wie in Zeitlupe, dann mit aller Wucht nach rechts.
static func _flug(t: float) -> Vector3:
	t = clampf(t, 0.0, 1.0)
	var weg := lerpf(0.5 * smoothstep(0.0, 0.45, t), 1.0, pow(smoothstep(0.45, 1.0, t), 2.2)) # hängt in der Mitte einen Moment
	var ab := beruehrt()
	return kugel_ort(ab + (WEIT - ab) * sin(weg * PI), weg * PI)

func _exit_tree() -> void:
	for n: String in ["kugel_pendelt", "zugabe"]:
		Klang.schleife(n, 0.0)
