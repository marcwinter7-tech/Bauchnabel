class_name Kleinstadtereignisse
extends Node3D
## Drei Dinge, die in der Kleinstadt je einmal passieren: eine Baustelle ohne Grund, der große Umzug mit Blaskapelle
## und ein Fenster, in dem noch Licht brennt. Nie zwei zugleich, der Gastgeber entscheidet.

enum U {NEIN, DA, BELOHNT}
enum S {NEIN, STRICKT, ZIEHT_UM, OBEN}

const BAUSTELLE := Vector2(7.6, -6.4)
const ROT_S := 9.0
const GRUEN_S := 5.0
const STEHT_S := 2.5                   # so lange muss man bei Rot stehen bleiben
const UMZUG_S := 46.0
const UMZUG_N := 12
const MITLAUFEN_S := 6.0
const TRAGEN_S := 12.0
const FAKTEN := ["Die Milbe mit dem Klemmbrett schreibt es auf.", "Sie schreibt es wieder auf. Diesmal unterstrichen.", "Die Seite ist voll. Sie nimmt eine neue."]

var welt: Welt
var umleitung := U.NEIN
var umzug_vorbei := false
var strick := S.NEIN
var _umzug := -1.0
var _ampel := 0.0
var _gewartet := 0.0
var _drin := false
var _verstoesse := 0
var _baustelle: Node3D
var _ampellicht: Array[StandardMaterial3D] = []
var _zug: Array[Node3D] = []
var _mit := 0.0
var _ballon: Node3D
var _ballon_s := 0.0
var _strickt: Node3D
var _strickhaus := -1
var _tragen := 0.0
var _uhr := 0.0

func aufbauen(w: Welt, d: Dictionary) -> void:
	welt = w
	name = "Ereignisse"
	umleitung = int(d.get("umleitung", U.NEIN))
	umzug_vorbei = d.get("umzug", false)
	strick = S.OBEN if Spiel.stand.groesster.get("strickmilbe", false) else int(d.get("strick", S.NEIN))
	if strick == S.ZIEHT_UM:
		strick = S.OBEN
	if umleitung != U.NEIN:
		_baustelle_bauen()

func packen() -> Dictionary:
	return {"umleitung": umleitung, "umzug": umzug_vorbei or _umzug >= 0.0, "strick": strick}

func laeuft() -> bool:
	return _umzug >= 0.0 or strick == S.ZIEHT_UM

func hindernis_weg(p: Vector3, _r: float) -> Vector3:
	return p

func _process(dt: float) -> void:
	_uhr += dt
	if _uhr > 0.5:
		_uhr = 0.0
		if Spiel.bin_gastgeber() and Spiel.laeuft and not Spiel.stand.unten_offen() and not Spiel.ist_bereit():
			_auswaehlen()
	if _baustelle:
		_ampel_schritt(dt)
	if _umzug >= 0.0:
		_umzug_schritt(dt)
	if strick in [S.STRICKT, S.ZIEHT_UM]:
		_strick_schritt(dt)
	if _ballon:
		_ballon_schritt(dt)

func _auswaehlen() -> void:
	if not welt.schichtwelt.ruhig() or welt.kitzel.lacht() or welt.anfall.laeuft:
		return
	var z := Kleinstadt.zahlen(Spiel.bal)
	var da := Spiel.stand.anteil(Spiel.bal)
	if umleitung == U.NEIN and da >= float(z["baustelle_ab"]):
		_starten.rpc("umleitung")
	elif not umzug_vorbei and da >= float(z["parade_ab"]):
		_starten.rpc("umzug")
	elif strick == S.NEIN and da >= float(z["licht_ab"]):
		_starten.rpc("strick")

@rpc("authority", "call_local", "reliable")
func _starten(was: String) -> void:
	match was:
		"umleitung":
			umleitung = U.DA
			_baustelle_bauen()
			Klang.spiele("hammer_schlag", _bau_ort())
			welt.hinweis.emit("Vier Milben haben eine Baustelle eingerichtet. Niemand weiß, wozu. Es gibt eine Ampel.")
		"umzug":
			_umzug = 0.0
			_mit = 0.0
			_umzug_bauen()
			welt.einblendung.emit("Der Umzug", "Alle, die ihr je getroffen habt, ziehen mit Musik nach oben.")
		"strick":
			strick = S.STRICKT
			welt.hinweis.emit("Alle Fenster sind dunkel. Nur in einem brennt noch Licht.")

# ---------- Umleitung ----------

func _bau_ort() -> Vector3:
	return Vector3(BAUSTELLE.x, welt.gelaende.hoehe(BAUSTELLE.x, BAUSTELLE.y), BAUSTELLE.y)

func _baustelle_bauen() -> void:
	if _baustelle:
		return
	if RockoPlatzhalter.gibt_es("baustelle"):
		_baustelle = Modelle.laden("baustelle")
		add_child(_baustelle)
		return
	var P := RockoPlatzhalter
	_baustelle = Node3D.new()
	add_child(_baustelle)
	for s: float in [-1.0, 1.0]: # Absperrungen, rot und weiß
		for q in 5:
			P.teil(_baustelle, P.kasten(0.42, 0.22, 0.07), "Koralle" if q % 2 else "Creme", Vector3(-0.84 + 0.42 * q, 0.95, s * 1.25))
		for q: float in [-0.9, 0.9]:
			P.teil(_baustelle, P.kasten(0.09, 1.0, 0.3), "Petrol", Vector3(q, 0.5, s * 1.25))
	P.teil(_baustelle, P.rolle(0.09, 0.09, 2.6), "Petrol", Vector3(1.7, 1.3, 0))
	P.teil(_baustelle, P.kasten(0.42, 1.0, 0.34), "Kohle", Vector3(1.7, 2.6, 0))
	for k in 2:
		var m := StandardMaterial3D.new()
		m.albedo_color = [Color("d02818"), Color("30b048")][k]
		m.emission_enabled = true
		m.emission = m.albedo_color
		_ampellicht.append(m)
		P.eigen(_baustelle, P.kugel(0.15), m, Vector3(1.7, 2.82 - 0.44 * k, 0.17))
	for k in 4:
		var m := Moorereignisse.tanzmilbe(false)
		var ap: AnimationPlayer = m.find_child("AnimationPlayer", true, false)
		ap.speed_scale = 0.3 + 0.1 * k
		m.scale = Vector3.ONE * 1.1
		m.position = Vector3(-0.8 + 0.55 * k, 0, 0.5 - 0.4 * (k % 2))
		m.rotation.y = k * 1.7
		P.teil(m, P.rolle(0.34, 0.30, 0.34), "Senf", Vector3(0, 0.42, 0))
		_baustelle.add_child(m)

func _ampel_schritt(dt: float) -> void:
	_baustelle.position = _bau_ort()
	_baustelle.visible = welt.schichtwelt.kleinstadt.flug.phase < Rathausflug.P.OFFEN
	_ampel = fmod(_ampel + dt, ROT_S + GRUEN_S)
	var rot := _ampel < ROT_S
	if _ampellicht.size() == 2:
		_ampellicht[0].emission_energy_multiplier = 3.0 if rot else 0.05
		_ampellicht[1].emission_energy_multiplier = 0.05 if rot else 3.0
		_ampellicht[0].albedo_color = Color(0.9, 0.1, 0.06) if rot else Color(0.09, 0.02, 0.02) # aus heißt dunkel
		_ampellicht[1].albedo_color = Color(0.015, 0.07, 0.03) if rot else Color(0.1, 0.8, 0.25)
	var ich := welt.ich
	var d := Vector2(ich.ort.x, ich.ort.z).distance_to(BAUSTELLE)
	var steht := ich.im_nabel() and d < 4.5 and ich.tempo.length() < 0.4 and not ich.saugen.an
	if umleitung == U.DA and rot and steht:
		_gewartet += dt
		if _gewartet > STEHT_S:
			_gewartet = -99.0
			_brav.rpc()
	elif not steht:
		_gewartet = 0.0
	var drin := ich.im_nabel() and d < 1.8
	if drin and not _drin and rot and _verstoesse < FAKTEN.size():
		welt.hinweis.emit("Bei Rot gegangen! " + FAKTEN[_verstoesse])
		_verstoesse += 1
	_drin = drin

@rpc("any_peer", "call_local", "reliable")
func _brav() -> void:
	if umleitung != U.DA:
		return
	umleitung = U.BELOHNT
	Klang.spiele("milben_hey", _bau_ort())
	welt.effekte.zeigen("konfetti", _bau_ort() + Vector3.UP * 2.0)
	welt.hinweis.emit("Jemand ist bei Rot stehen geblieben! Die Milben sind so gerührt, dass sie etwas hergeben.")
	if Spiel.bin_gastgeber():
		welt.schichtwelt.funde.vorziehen(BAUSTELLE.x - 2.6, BAUSTELLE.y + 1.0)

# ---------- Der Umzug ----------

func _umzug_bauen() -> void:
	for k in UMZUG_N:
		var m := Moorereignisse.tanzmilbe(k % 4 == 2)
		m.scale = Vector3.ONE * (1.5 if k == 0 else 1.1 + 0.1 * (k % 3))
		if k == 0: # die Königin geht voran
			RockoPlatzhalter.teil(m, RockoPlatzhalter.reif(0.24, 0.06), "Messing", Vector3(0, 0.95, 0))
		elif k % 3 == 1: # ein Instrument
			RockoPlatzhalter.teil(m, RockoPlatzhalter.rolle(0.05, 0.2, 0.5), "Messing", Vector3(0.1, 0.6, 0.35), Vector3(1.2, 0, 0))
		add_child(m)
		_zug.append(m)

## Quer durch die Stadt, einmal ums Rathaus und dann in der Spirale die Wand hinauf
func _zugweg(s: float) -> Vector3:
	var t := clampf(s, 0.0, 1.0)
	var a := t * 9.0
	var r := lerpf(6.2, 15.4, smoothstep(0.0, 0.6, t))
	var p := Vector3(sin(a) * r, 0, cos(a) * r)
	p.y = maxf(welt.gelaende.hoehe(p.x, p.z), lerpf(-46.0, -22.0, smoothstep(0.6, 1.0, t)))
	return p

func _umzug_schritt(dt: float) -> void:
	_umzug += dt
	var nah := 0.0
	var ich := welt.ich
	for k in _zug.size():
		var s := (_umzug - k * 0.85) / (UMZUG_S - 8.0)
		var m := _zug[k]
		m.visible = s > 0.0 and s < 1.0
		if not m.visible:
			continue
		var p := _zugweg(s)
		var weiter := _zugweg(s + 0.004)
		m.position = p + Vector3.UP * 0.25 * absf(sin(_umzug * 6.0 + k))
		m.rotation.y = atan2(weiter.x - p.x, weiter.z - p.z)
		nah = maxf(nah, 1.0 - ich.ort.distance_to(p) / 26.0)
	Klang.schleife("kapelle", 0.85 * clampf(nah, 0.0, 1.0))
	if _mit < MITLAUFEN_S and nah > 0.82 and ich.tempo.length() > 1.0:
		_mit += dt
		if _mit >= MITLAUFEN_S:
			_ballon_geben.rpc()
	if _umzug > UMZUG_S:
		_umzug = -1.0
		umzug_vorbei = true
		Klang.schleife("kapelle", 0.0)
		for m in _zug:
			m.queue_free()
		_zug.clear()

@rpc("any_peer", "call_local", "reliable")
func _ballon_geben() -> void:
	if welt._absender() != welt.ich.id:
		return
	welt.hinweis.emit("Du läufst mit! Ein Milbenkind schenkt dir seinen Luftballon.")
	Klang.spiele_flach("milben_hey", 1.2, 0.6)
	_ballon = Node3D.new()
	add_child(_ballon)
	RockoPlatzhalter.teil(_ballon, RockoPlatzhalter.kugel(0.3), "Koralle", Vector3(0, 1.1, 0), Vector3.ZERO, Vector3(1, 1.2, 1))
	RockoPlatzhalter.teil(_ballon, RockoPlatzhalter.rolle(0.01, 0.01, 1.0, 6), "Creme", Vector3(0, 0.3, 0))
	_ballon_s = 90.0

func _ballon_schritt(dt: float) -> void:
	_ballon_s -= dt
	var ich := welt.ich
	var ziel := ich.ort + Vector3(0, 1.6, 0) + Vector3(-cos(ich.gier), 0, sin(ich.gier)) * 0.9 + Vector3(-sin(ich.gier), 0, -cos(ich.gier)) * 1.1
	_ballon.position = _ballon.position.lerp(ziel, 1.0 - exp(-dt * 5.0)) if _ballon.position.distance_to(ziel) < 6.0 else ziel
	if _ballon_s <= 0.0:
		_ballon.queue_free()
		_ballon = null

# ---------- Ein Licht brennt noch ----------

func _strick_ort() -> Vector3:
	return _strickt.position if _strickt else Vector3.INF

func _strick_schritt(dt: float) -> void:
	var br := welt.schichtwelt.brocken as Haeuser
	if _strickt == null:
		_strickt = _strick_bauen()
		add_child(_strickt)
	if strick == S.STRICKT:
		if _strickhaus < 0 or not br.liste[_strickhaus].frei or br.stufen_weg(br.liste[_strickhaus]) >= 2: # ihr Haus geht zuletzt
			_strickhaus = br.naechstes(Vector3(0, 0, 9.0))
			if _strickhaus < 0:
				_strickt.visible = false
				return
		var b := br.liste[_strickhaus]
		var g := br.gier[_strickhaus]
		var p := Vector3(b.x + sin(g) * (b.radius + 0.8), 0, b.z + cos(g) * (b.radius + 0.8))
		p.y = welt.gelaende.hoehe(p.x, p.z)
		_strickt.visible = true
		_strickt.position = p
		_strickt.rotation.y = g
		Klang.schleife("stricknadeln", 0.6 * clampf(1.0 - welt.ich.ort.distance_to(p) / 10.0, 0.0, 1.0))
		return
	Klang.schleife("stricknadeln", 0.0)
	_tragen += dt
	var t := _tragen / TRAGEN_S
	_strickt.position += (Vector3(-_strickt.position.x, 0, -_strickt.position.z).normalized() * 0.6 + Vector3.UP * 2.4 * smoothstep(0.1, 0.5, t)) * dt
	_strickt.position.y += 0.15 * sin(_tragen * 9.0) * dt * 9.0
	if t >= 1.0:
		strick = S.OBEN
		_strickt.queue_free()
		_strickt = null

func _strick_bauen() -> Node3D:
	if RockoPlatzhalter.gibt_es("strickmilbe"):
		return Modelle.laden("strickmilbe")
	var P := RockoPlatzhalter
	var n := Node3D.new()
	P.teil(n, P.kugel(0.7), "Koralle", Vector3(0, 0.35, 0), Vector3.ZERO, Vector3(1.0, 0.5, 0.9))
	P.teil(n, P.kugel(0.7), "Koralle", Vector3(0, 0.9, -0.42), Vector3.ZERO, Vector3(1.0, 1.0, 0.4))
	P.teil(n, P.rolle(0.3, 0.38, 0.4), "Senf", Vector3(1.0, 0.2, 0.2))
	P.teil(n, P.kugel(0.24), "Petrol", Vector3(1.0, 0.45, 0.2))
	P.teil(n, P.rolle(0.05, 0.05, 1.9), "Messing", Vector3(-1.0, 0.95, -0.2))
	var schirm := StandardMaterial3D.new()
	schirm.albedo_color = Color("ffdf9c")
	schirm.emission_enabled = true
	schirm.emission = Color("ffbe60")
	schirm.emission_energy_multiplier = 1.6
	P.eigen(n, P.rolle(0.45, 0.25, 0.5), schirm, Vector3(-1.0, 2.0, -0.2))
	var l := OmniLight3D.new()
	l.light_color = Color("ffc070")
	l.omni_range = 7.0
	l.light_energy = 2.0
	l.position = Vector3(-0.8, 1.9, 0.2)
	n.add_child(l)
	var m := Moorereignisse.tanzmilbe(false)
	var ap: AnimationPlayer = m.find_child("AnimationPlayer", true, false)
	ap.speed_scale = 0.35
	m.position = Vector3(0, 0.5, 0.05)
	n.add_child(m)
	for s: float in [-1.0, 1.0]:
		P.teil(m, P.reif(0.09, 0.015), "Messing", Vector3(0.11 * s, 0.62, 0.3), Vector3(PI * 0.5, 0, 0))
		P.teil(m, P.rolle(0.012, 0.012, 0.5, 6), "Creme", Vector3(0.12 * s, 0.35, 0.4), Vector3(0.6, 0, 0.7 * s))
	return n

func _strick_nah() -> bool:
	return strick == S.STRICKT and _strickt != null and _strickt.visible and welt.ich.ort.distance_to(_strickt.position) < 3.2

@rpc("any_peer", "call_local", "reliable")
func _fragen() -> void:
	if strick != S.STRICKT:
		return
	strick = S.ZIEHT_UM
	_tragen = 0.0
	Klang.spiele("strickmilbe", _strick_ort())
	welt.hinweis.emit("„Ach. Ist es schon heute?“ Einer trägt den Sessel, einer den Korb, einer die Lampe. Sie sagt dem Haus gute Nacht.")
	if Spiel.bin_gastgeber():
		Spiel.groesster_merken("strickmilbe", true)

func aufforderung() -> String:
	return "E: Fragen, ob sie mitkommt" if _strick_nah() else ""

func benutzen(neu: bool) -> bool:
	if neu and _strick_nah():
		_fragen.rpc()
		return true
	return false

## Wurde sie nicht gefragt, sitzt sie beim Durchbruch schon im Rathaus und strickt weiter.
func mitnehmen() -> void:
	if strick in [S.NEIN, S.STRICKT]:
		strick = S.OBEN
		if _strickt:
			_strickt.queue_free()
			_strickt = null
		if Spiel.bin_gastgeber():
			Spiel.groesster_merken("strickmilbe", true)

func _exit_tree() -> void:
	for n: String in ["kapelle", "stricknadeln"]:
		Klang.schleife(n, 0.0)
