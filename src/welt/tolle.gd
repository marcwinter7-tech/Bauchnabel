class_name Tolle
extends Node3D
## Das Ende des Haarspraywalds: Licht aus, ein Scheinwerfer auf die Tolle, vier Schläge im Takt, jeder reißt sie weiter auf.
## Dann vier Schläge Stille, sie fällt, der Lackboden springt sternförmig, und alle fahren auf Lackscherben nach unten.

enum P {WARTET, SCHLAEGE, STILLE, FAELLT, FAHRT, UNTEN, WEG}

const NAH_M := 7.5                    # so nah darf man zuschlagen
const HOCH := 14.0
const BREIT := 2.6
const STUECKE := 24
const FAHRT_S := 12.0
const TIEF := 34.0                    # so weit geht die Fahrt hinunter
const RUNDEN := 3.5
const STILL_SCHLAEGE := 4

var welt: Welt
var phase := P.WARTET
var risse := 0
var uhr := 0.0
var _letzter := -99                   # auf jedem Schlag zählt nur ein Riss
var _bild: Node3D
var _spot: SpotLight3D
var _strahl: MeshInstance3D
var _sonne := 1.0
var _drueckte := false
var _hin := Vector3(0, 0, 1)
var _scherbe: Node3D
var _splitter: Array = []             # [Stück oder Platz in _scherben, Lage, Tempo, Drehung, Warten]
var _scherben: MultiMesh
var _boden := 0.0
var _geplatzt := 0
var _helfer := 0

func aufbauen(gesichert: int) -> void:
	risse = gesichert
	_boden = -welt.schichtwelt.thema.tiefe
	_bild = Modelle.laden("tolle")
	for m: MeshInstance3D in _bild.find_children("*", "MeshInstance3D", true, false):
		m.material_override = Look.material("tolle")
	_bild.position.y = _boden
	add_child(_bild)
	_risse_zeigen()
	(Look.material("lack_boden") as ShaderMaterial).set_shader_parameter("riss", 0.0)
	if Spiel.stand.unten_offen():
		phase = P.WEG
		_bild.visible = false

func laeuft() -> bool:
	return phase != P.WARTET and phase != P.WEG

func steht() -> bool:
	return phase <= P.STILLE

## Sie steht mitten im Weg, bis sie fällt.
func hindernis_weg(p: Vector3, r: float) -> Vector3:
	return welt._raus(p, 0.0, 0.0, BREIT * 0.8 + r) if steht() and p.y < _boden + HOCH else p

func beginnen() -> void:
	if phase != P.WARTET:
		return
	phase = P.SCHLAEGE
	uhr = 0.0
	_sonne = welt.kulisse.sonne().light_energy
	_spot = SpotLight3D.new()
	_spot.light_color = Color("fff0d8")
	_spot.light_energy = 0.0
	_spot.spot_range = 40.0
	_spot.spot_angle = 15.0
	_spot.position = Vector3(0, 6.0, 7.0)
	add_child(_spot)
	_spot.look_at_from_position(_spot.position, Vector3(0, _boden + 5.0, 0))
	Klang.spiele_flach("bereit")
	Klang.spiele_flach("box_an", 0.7)
	welt.hinweis.emit("Die Tolle! Stellt euch davor und schlagt im Takt zu: eins, zwei, drei, vier.")

func aufforderung() -> String:
	return "Im Takt zuschlagen! %d von %d" % [risse, _noetig()] if phase == P.SCHLAEGE and nah(welt.ich.ort) else ""

func nah(p: Vector3) -> bool:
	return Vector2(p.x, p.z).length() < NAH_M

func _noetig() -> int:
	return int(Haarspray.zahlen(Spiel.bal)["tolle"]["schlaege"])

## Jedes Werkzeug zählt: der Kamm beim Loslassen, alles andere beim Drücken.
func _selbst_schlagen() -> void:
	var drueckt := welt.ich.steuerung.saugen
	var jetzt := _drueckte and not drueckt if welt.ich.werkzeug == "kamm" else drueckt and not _drueckte
	_drueckte = drueckt
	if not jetzt or not nah(welt.ich.ort):
		return
	var wie := welt.takt.schlagen()
	Klang.spiele("kamm_schlag", Vector3(0, _boden + 2.0, 0))
	welt.ich.wackeln(0.3)
	if wie > 0:
		_schlag.rpc_id(1, roundi(Klang.takt.schlag()))

@rpc("any_peer", "call_local", "reliable")
func _schlag(nr: int) -> void:
	if Spiel.bin_gastgeber() and phase == P.SCHLAEGE and nr != _letzter and absi(nr - roundi(Klang.takt.schlag())) < 6:
		_letzter = nr
		_riss.rpc(risse + 1)

@rpc("authority", "call_local", "reliable")
func _riss(n: int) -> void:
	risse = n
	_risse_zeigen()
	var o := Vector3(0, _boden + 3.0 + n * 2.2, BREIT)
	Klang.spiele("milben_hey", o)
	Klang.spiele("stachel_riss", o)
	welt.effekte.zeigen("funken", o)
	welt.effekte.zeigen("eisstaub", o, Color("ffd0ec"))
	welt.ich.wackeln(0.5)
	if risse >= _noetig():
		phase = P.STILLE
		uhr = 0.0
		welt.takt.stumm = true

## Der Riss leuchtet im Lack, und die Stücke rücken ein wenig auseinander.
func _risse_zeigen() -> void:
	var weit := clampf(float(risse) / _noetig(), 0.0, 1.0)
	(Look.material("tolle") as ShaderMaterial).set_shader_parameter("risse", weit)
	for s: Node3D in _stuecke():
		if not s.has_meta("ruhe"):
			s.set_meta("ruhe", s.position)
		var ruhe: Vector3 = s.get_meta("ruhe")
		s.position = ruhe + (Vector3(ruhe.x, 0, ruhe.z).normalized() + Vector3.UP * 0.4) * 0.10 * weit

func _stuecke() -> Array[Node]:
	return _bild.find_children("Stueck_*", "Node3D", true, false)

func _process(dt: float) -> void:
	uhr += dt
	match phase:
		P.WARTET:
			if welt.ich:
				_drueckte = welt.ich.steuerung.saugen
			position.y = welt.gelaende.versatz(0, 0)
		P.SCHLAEGE: _schlaege(dt)
		P.STILLE: _stille()
		P.FAELLT: _fallen()
		P.FAHRT: _fahren(dt)
	if not _splitter.is_empty():
		_splittern(dt)

func _dunkel(dt: float, wie: float) -> void:
	var s := welt.kulisse.sonne()
	s.light_energy = move_toward(s.light_energy, _sonne * wie, dt * _sonne * 0.8)
	if _spot:
		_spot.light_energy = move_toward(_spot.light_energy, 14.0 if phase < P.FAHRT else 0.0, dt * 16.0)

func _schlaege(dt: float) -> void:
	_dunkel(dt, 0.12)
	welt.takt.leer = move_toward(welt.takt.leer, 1.0, dt)
	_selbst_schlagen()
	var z: Dictionary = Haarspray.zahlen(Spiel.bal)["tolle"]
	if Spiel.bin_gastgeber() and uhr > float(z["hilfe_nach_s"]) and roundi(Klang.takt.schlag()) >= _helfer: # Schrubbi schlägt mit
		_helfer = roundi(Klang.takt.schlag()) + 4
		if uhr - dt <= float(z["hilfe_nach_s"]) or risse == 0:
			welt.hinweis.emit("Schrubbi schlägt mit!")
		_letzter = roundi(Klang.takt.schlag())
		_riss.rpc(risse + 1)

## Der Milbenchor zählt vor, solange die Tolle steht.
func zaehlt(nr: int) -> void:
	if phase == P.SCHLAEGE:
		Klang.spiele_flach("milben_zaehlen_%d" % (nr % 4), 1.0, 0.8)

func _stille() -> void:
	var s := Klang.takt.schlag_s()
	if uhr > s * (STILL_SCHLAEGE - 1.6) and uhr - get_process_delta_time() <= s * (STILL_SCHLAEGE - 1.6):
		welt.hinweis.emit("\"Baaaaum fällt.\"")
	_bild.rotation.x = 0.03 * smoothstep(0.0, s * STILL_SCHLAEGE, uhr)
	if uhr >= s * STILL_SCHLAEGE:
		phase = P.FAELLT
		uhr = 0.0
		# Alle sehen sie in dieselbe Richtung fallen: weg vom Lager
		Klang.spiele("tolle_faellt", Vector3(0, _boden + 4.0, 0))

func _fallen() -> void:
	var lang := float(Haarspray.zahlen(Spiel.bal)["tolle"]["fall_s"])
	var t := clampf(uhr / lang, 0.0, 1.0)
	_bild.rotation.x = -lerpf(0.03, PI * 0.47, pow(t, 3.2))
	if uhr >= lang and _geplatzt == 0:
		Klang.spiele("tolle_bricht", Vector3(0, _boden, -6))
		welt.ich.wackeln(1.6)
		_zerspringen()
	# von vorn nach hinten läuft eine Welle durch
	if uhr >= lang:
		var n := int((uhr - lang) / 2.4 * STUECKE)
		while _geplatzt <= n and _geplatzt <= STUECKE:
			var o := Vector3(0, _boden + 0.8, -HOCH * _geplatzt / STUECKE)
			welt.effekte.zeigen("eisstaub", o, [Color("ff5fae"), Color("43d6d8"), Color("ffc23d")][_geplatzt % 3])
			_geplatzt += 1
		(Look.material("lack_boden") as ShaderMaterial).set_shader_parameter("riss", smoothstep(lang + 1.0, lang + 3.0, uhr))
	if uhr >= lang + 3.0:
		_boden_auf()

## Die 24 Stücke fliegen auseinander, dazwischen ein Regen aus kleinen Splittern.
func _zerspringen() -> void:
	var z := RandomNumberGenerator.new()
	z.seed = 1114
	for s: Node3D in _stuecke():
		var lage := transform.affine_inverse() * s.global_transform
		var weg := Vector3(z.randf_range(-5, 5), z.randf_range(3, 8), z.randf_range(-4, 4))
		_splitter.append([s, lage, weg, Vector3(z.randf_range(-1, 1), z.randf_range(-0.5, 0.5), z.randf_range(-1, 1)).normalized() * z.randf_range(1.0, 3.5), 0.08 * -lage.origin.z / HOCH])
	_scherben = MultiMesh.new()
	_scherben.transform_format = MultiMesh.TRANSFORM_3D
	_scherben.use_colors = true
	_scherben.use_custom_data = true
	_scherben.mesh = Look.netz("gestein_lacksplitter", "LacksplitterMittel0")
	_scherben.instance_count = STUECKE * 6
	for k in _scherben.instance_count:
		var o := Vector3(z.randf_range(-2.4, 2.4), _boden + z.randf_range(0.5, 4.0), -HOCH * k / _scherben.instance_count)
		var lage := Transform3D(Basis.from_euler(Vector3(z.randf(), z.randf(), z.randf()) * TAU).scaled(Vector3.ONE * z.randf_range(0.5, 1.6)), o)
		_scherben.set_instance_color(k, Color.WHITE)
		_scherben.set_instance_custom_data(k, Color(0, 0, (k % 3) * 0.33, z.randf()))
		_scherben.set_instance_transform(k, lage)
		_splitter.append([k, lage, Vector3(z.randf_range(-5, 5), z.randf_range(3, 10), z.randf_range(-3, 3)), Vector3(z.randf_range(-1, 1), z.randf_range(-1, 1), 0.3).normalized() * z.randf_range(3, 9), k * 0.01])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _scherben
	mi.material_override = Look.material("lacksplitter")
	mi.custom_aabb = AABB(Vector3(-40, -90, -40), Vector3(80, 120, 80))
	add_child(mi)

func _splittern(dt: float) -> void:
	var tiefer := phase >= P.FAHRT
	for s: Array in _splitter:
		s[4] -= dt
		if s[4] > 0.0:
			continue
		var lage: Transform3D = s[1]
		s[2].y -= 13.0 * dt
		lage.origin += s[2] * dt
		var gross := s[0] is Node3D
		var liegt := _boden + (0.9 if gross else 0.2)
		if (s[3] as Vector3).length() > 0.01:
			lage.basis = Basis((s[3] as Vector3).normalized(), (s[3] as Vector3).length() * dt) * lage.basis
		if not tiefer and lage.origin.y < liegt:
			lage.origin.y = liegt
			s[2] = Vector3.ZERO
			s[3] = Vector3.ZERO
		s[1] = lage
		if gross:
			(s[0] as Node3D).global_transform = transform * lage
		else:
			_scherben.set_instance_transform(s[0], lage)

## Der Lack springt wie eine Eisdecke, darunter funkelt es violett.
func _boden_auf() -> void:
	phase = P.FAHRT
	uhr = 0.0
	var sw := welt.schichtwelt
	Klang.spiele_flach("stachel_riss", 0.5)
	Klang.spiele_flach("lacksplitter", 0.6)
	welt.ich.wackeln(1.4)
	sw.decke.leeren()
	sw.masse.mulde(40.0, _boden - TIEF - 6.0)
	sw.raum.tiefer(_boden - TIEF - 12.0)
	sw.bild.alles_neu()
	var glitzer := OmniLight3D.new()
	glitzer.light_color = Color("9a5cff")
	glitzer.light_energy = 7.0
	glitzer.omni_range = 34.0
	glitzer.position.y = _boden - TIEF
	add_child(glitzer)
	welt.takt.stumm = false
	welt.takt.leer = 0.0
	var ich := welt.ich
	if ich.im_nabel() and ich.ort.y < _boden + 26.0:
		_scherbe = Modelle.laden("lackscherbe")
		for k in 4: # jeder hat seine eigene Farbe
			(_scherbe.find_child("Scherbe_%d" % k, true, false) as Node3D).visible = k == maxi(0, Netz.mitspieler.find(ich.id)) % 4
		add_child(_scherbe)
		ich.gebunden = true
		ich.sitzt = false

func faehrt() -> bool:
	return phase == P.FAHRT and _scherbe != null

## Eine Spirale abwärts, immer schneller. Jeder hat seine eigene Bahn.
static func bahn(t: float, versatz: float) -> Vector3:
	var s := t * t * 0.6 + t * 0.4
	var a := s * RUNDEN * TAU + versatz
	var r := lerpf(9.0, 13.5, smoothstep(0.0, 0.35, t)) - 9.0 * smoothstep(0.86, 1.0, t)
	return Vector3(sin(a) * r, -TIEF * s, cos(a) * r)

func _fahren(dt: float) -> void:
	# Was noch steht, bricht mit dem Boden weg und stürzt voraus
	welt.schichtwelt.brocken.position.y = -(TIEF + 14.0) * minf(1.0, uhr * uhr / 5.0)
	_dunkel(dt, 0.35)
	var t := clampf(uhr / FAHRT_S, 0.0, 1.0)
	if _scherbe:
		var ich := welt.ich
		var v := float(maxi(0, Netz.mitspieler.find(ich.id))) * TAU / 5.0 + 0.4
		var p := bahn(t, v)
		var q := bahn(minf(1.0, t + 0.01), v)
		p.y += _boden + 0.5 * absf(sin(t * 40.0)) * t
		q.y += _boden
		var hin := (q - p).normalized() if q.distance_to(p) > 0.001 else _hin
		_hin = hin
		ich.gebunden = true
		ich.ort = p
		ich.tempo = Vector3.ZERO
		var schraeg := Vector3(-p.x, 0, -p.z).normalized() * 0.35 * t
		_scherbe.transform = Transform3D(Basis.looking_at(hin, (Vector3.UP + schraeg).normalized()), p)
		if uhr < 0.8:
			ich.gier = lerp_angle(ich.gier, atan2(-hin.x, -hin.z), dt * 5.0)
			ich.nick = lerpf(ich.nick, -0.38, dt * 5.0) # man sieht seine Scherbe
		else: # der Blick fährt mit, umschauen geht trotzdem
			ich.gier += wrapf(atan2(-hin.x, -hin.z) - _gier_alt, -PI, PI)
		_gier_alt = atan2(-hin.x, -hin.z)
		ich.wackeln(0.08 + 0.2 * t)
		Klang.schleife("scherbe_faehrt", 0.6 + 0.4 * t, 0.8 + 0.6 * t)
		if Engine.get_process_frames() % 4 == 0:
			welt.effekte.zeigen("eisstaub", p + Vector3(p.x, 0, p.z).normalized() * 0.8, Color("c9a0ff"))
	if uhr >= FAHRT_S:
		_platsch()

var _gier_alt := 0.0

func _platsch() -> void:
	phase = P.UNTEN
	welt.schichtwelt.brocken.position.y = 0.0
	Klang.schleife("scherbe_faehrt", 0.0)
	Klang.spiele_flach("platsch")
	welt.effekte.zeigen("fontaene", Vector3(welt.ich.ort.x, welt.ich.ort.y, welt.ich.ort.z), Color("b07cff"))
	if _scherbe:
		_scherbe.queue_free()
		_scherbe = null
		welt.ich.gebunden = false
	welt.takt.leer = 0.0
	welt.kulisse.sonne().light_energy = _sonne
	if Spiel.bin_gastgeber():
		welt.durchbruch()
	if not Riese.geht_tiefer(Spiel.bal, 11): # Schicht 12 gibt es noch nicht: Rocko hustet einen wieder hinaus
		welt.einblendung.emit("Oh, wie schön.", "Hier unten beginnt bald das Glitzermoor.")
		get_tree().create_timer(4.0, false).timeout.connect(_hinaus)

func _hinaus() -> void:
	phase = P.WEG
	if welt.ich.im_nabel() and welt.ich.ort.y < _boden - 8.0:
		Klang.spiele_flach("milben_husten", 0.5)
		welt.hinweis.emit("Rocko hustet. Alle fliegen wieder nach oben.")
		welt.ich.ort = Vector3(Gelaende.START.x, 0, Gelaende.START.y)
		welt.ich.ort.y = welt.gelaende.hoehe(welt.ich.ort.x, welt.ich.ort.z) + 7.0
		welt.ich.schleudern(Vector3(0, 2, 0))

func _exit_tree() -> void:
	Klang.schleife("scherbe_faehrt", 0.0)
