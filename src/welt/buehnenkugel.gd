class_name Buehnenkugel
extends Node3D
## Das Ende des Glitzermoors: vier Züge im Takt, jeder auf einer Eins, holen Rockos verlorene Bühnenkugel aus dem Schlamm.
## Jemand leuchtet sie an, das ganze Moor trocknet auf einmal, dreißig Sekunden lang wird getanzt. Dann reißt das Seil,
## der Boden splittert wie ein Schachbrett, und alle rutschen am rostigen Bogen hinunter.

enum P {WARTET, ZIEHEN, HAENGT, TROCKNET, TANZ, PLING, FAELLT, OFFEN, WEG}

const RADIUS := 4.0
const HOEHEN := [-46.4, -42.6, -39.2, -35.4, -29.0] # Mitte der Kugel nach so vielen Zügen
const STELLEN := [Vector2(-7.0, -11.0), Vector2(7.0, -11.0), Vector2(-9.4, -4.8), Vector2(9.4, -4.8)]
const HAKEN_Y := -19.0
const NAH_M := 2.6
const ZIEHT_NOCH_S := 0.7             # so lange gilt eine Meldung "ich ziehe"
const VON_SELBST_S := 10.0            # niemand leuchtet: die Tanzmilbe tut es
const TANZ_S := 30.0
const PLING_S := 2.4
const FALL_S := 1.5
const OFFEN_S := 4.2
const FLECKEN := 96
const TIEF := 30.0
const SCHERBEN_M := 2.0

var welt: Welt
var phase := P.WARTET
var zuege := 0
var uhr := 0.0
var _bild: Node3D
var _kruste: Node3D
var _seile: Array[Seil] = []
var _helfer: Array[Node3D] = []
var _zieher: Dictionary = {}          # Spieler -> Restzeit
var _wollen: Dictionary = {}          # Spieler -> Restzeit "weiter"
var _hoch := Feder.new(16.0, 5.0)
var _y := 0.0
var _spannt := 0.0
var _wartet := 0.0
var _letzter := -9
var _licht: OmniLight3D
var _winkel := 0.0
var _mm := MultiMesh.new()
var _scherben: Array = []             # [Bild, Ort, Tempo, Drehung, wartet noch]
var _gezielt := 0.0
var _sonne := 1.0

func aufbauen(w: Welt, d: Dictionary) -> void:
	welt = w
	name = "Buehnenkugel"
	zuege = clampi(int(d.get("zuege", 0)), 0, HOEHEN.size() - 1)
	_bild = RockoPlatzhalter.modell("buehnenkugel")
	add_child(_bild)
	_kruste = _bild.find_child("Kruste", true, false)
	_y = HOEHEN[zuege]
	_bild.position = Vector3(Moor.BUEHNE.x, _y, Moor.BUEHNE.y)
	_bild.visible = false
	if Spiel.stand.unten_offen():
		phase = P.WEG
	Klang.takt.geschlagen.connect(_schlag)

func packen() -> Dictionary:
	return {"zuege": zuege}

func laeuft() -> bool:
	return phase != P.WARTET and phase != P.WEG

## Hier dürfen keine Klumpen stehen, sonst kommt man nicht an die Seile.
static func frei_halten(x: float, z: float) -> bool:
	for s: Vector2 in STELLEN:
		if Vector2(x, z).distance_to(s) < 3.0:
			return true
	return false

func _ort() -> Vector3:
	return _bild.position

func _zahlen() -> Dictionary:
	return Glitzermoor.zahlen(Spiel.bal)["grosse_kugel"]

func _process(dt: float) -> void:
	uhr += dt
	for q: Dictionary in [_zieher, _wollen]:
		for wer: int in q.keys():
			q[wer] -= dt
			if q[wer] <= 0.0:
				q.erase(wer)
	match phase:
		P.WARTET:
			if Spiel.bin_gastgeber() and Spiel.laeuft and Spiel.ist_bereit() and not Spiel.stand.unten_offen() and not Nieser.ist_alt(Spiel.stand, 12) and not welt.kitzel.lacht() and not welt.schichtwelt.moor.ereignisse.laeuft() and not welt.takt.droppt():
				_beginnt.rpc()
		P.ZIEHEN: _ziehen(dt)
		P.HAENGT: _haengen(dt)
		P.TROCKNET: _trocknen(dt)
		P.TANZ: _tanzen(dt)
		P.PLING:
			if uhr > PLING_S:
				_weiter(P.FAELLT)
		P.FAELLT: _fallen(dt)
		P.OFFEN:
			if uhr > OFFEN_S:
				_durch()
	if laeuft():
		_zeigen(dt)
	if not _scherben.is_empty():
		_splittern(dt)

func _weiter(p: P) -> void:
	phase = p
	uhr = 0.0

# ---------- Ziehen ----------

@rpc("authority", "call_local", "reliable")
func _beginnt() -> void:
	if phase != P.WARTET:
		return
	_weiter(P.ZIEHEN)
	_wartet = 0.0
	_bild.visible = true
	_sonne = welt.kulisse.sonne().light_energy
	_licht = OmniLight3D.new()
	_licht.light_color = Color("ffe0f6")
	_licht.omni_range = 26.0
	_licht.light_energy = 0.6
	_bild.add_child(_licht)
	for k in STELLEN.size():
		for q in 2:
			var s := Seil.new()
			s.dicke = 0.11
			_seile.append(s)
			add_child(s)
		var m := Moorereignisse.tanzmilbe(false)
		m.scale = Vector3.ONE * 1.4
		_helfer.append(m)
		add_child(m)
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 3.0
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = q
	_mm.instance_count = FLECKEN
	_mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	mi.material_override = Discokugeln.fleckstoff()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-22, -60, -22), Vector3(44, 60, 44))
	add_child(mi)
	Klang.spiele_flach("bereit")
	welt.hinweis.emit("Unter dem Moor antwortet ein Licht. Da liegt etwas Großes! Vier Seile hängen bereit.")

func stelle_nah(p: Vector3) -> int:
	if phase != P.ZIEHEN:
		return -1
	for k in STELLEN.size():
		if Vector2(p.x, p.z).distance_to(STELLEN[k]) < NAH_M and p.y < -welt.schichtwelt.thema.tiefe + 12.0:
			return k
	return -1

func aufforderung() -> String:
	if phase == P.ZIEHEN and stelle_nah(welt.ich.ort) >= 0:
		return "E halten: Auf jede Eins wird gezogen!  %d von %d" % [zuege, HOEHEN.size() - 1]
	if phase == P.HAENGT and uhr > 2.0:
		return "Schau die Kugel an. Jemand muss sie anleuchten."
	if phase == P.TANZ and uhr > 3.0:
		return "Tanzt! (E halten: weiter)"
	return ""

## Der eigene Spieler hält E.
func benutzen() -> bool:
	if stelle_nah(welt.ich.ort) >= 0:
		zieht.rpc_id(1)
		return true
	if phase == P.TANZ and uhr > 3.0:
		will_weiter.rpc_id(1)
	return false

@rpc("any_peer", "call_local", "unreliable_ordered")
func zieht() -> void:
	_zieher[welt._absender()] = ZIEHT_NOCH_S

@rpc("any_peer", "call_local", "unreliable_ordered")
func will_weiter() -> void:
	_wollen[welt._absender()] = ZIEHT_NOCH_S

func _ziehen(dt: float) -> void:
	_wartet += dt
	_spannt = move_toward(_spannt, 0.75 if not _zieher.is_empty() else 0.35, dt * 1.5)

func _schlag(nr: int) -> void:
	if phase != P.ZIEHEN or not Spiel.bin_gastgeber() or nr - _letzter < 3:
		return
	if Glitzermoor.zug_gelingt(Spiel.bal, nr, _zieher.size(), _wartet):
		_letzter = nr
		_zug.rpc(zuege + 1)

@rpc("authority", "call_local", "reliable")
func _zug(n: int) -> void:
	zuege = mini(n, HOEHEN.size() - 1)
	_spannt = 1.0
	var o := Vector3(Moor.BUEHNE.x, welt.gelaende.hoehe(Moor.BUEHNE.x, Moor.BUEHNE.y), Moor.BUEHNE.y)
	Klang.spiele("kugel_schlorp_%d" % (zuege - 1), o)
	Klang.spiele("milben_hey", o)
	for k in 5:
		var a := k * TAU / 5.0
		welt.effekte.zeigen("schlammspritzer", o + Vector3(sin(a), 0.1, cos(a)) * 3.0, Color("5b3590"))
	welt.effekte.zeigen("glitzer", o + Vector3.UP)
	welt.ich.wackeln(0.7)
	if zuege >= HOEHEN.size() - 1:
		_weiter(P.HAENGT)
		welt.takt.leer = 1.0

# ---------- Hängen, leuchten, trocknen, tanzen ----------

func _haengen(dt: float) -> void:
	_spannt = move_toward(_spannt, 0.9, dt)
	if fmod(uhr, 0.5) < dt and uhr < 6.0:
		welt.effekte.zeigen("schlammspritzer", _ort() + Vector3(randf_range(-2, 2), -RADIUS, randf_range(-2, 2)), Color("5b3590"))
		Klang.spiele("moor_schritt", _ort(), 1.5, 0.4)
	if uhr < 2.0:
		return
	var ich := welt.ich
	if ich.im_nabel() and ich.blick().angle_to(_ort() - ich.auge()) < 0.3:
		_gezielt += dt
		if _gezielt > 0.5:
			_gezielt = -INF
			_leuchtet.rpc_id(1)
	if uhr > VON_SELBST_S and Spiel.bin_gastgeber():
		_leuchtet()

@rpc("any_peer", "call_local", "reliable")
func _leuchtet() -> void:
	if Spiel.bin_gastgeber() and phase == P.HAENGT:
		_trocknet.rpc()

@rpc("authority", "call_local", "reliable")
func _trocknet() -> void:
	_weiter(P.TROCKNET)
	Klang.spiele_flach("alles_trocknet")
	if _kruste:
		_kruste.visible = false
	welt.effekte.zeigen("konfetti", _ort() + Vector3.DOWN * RADIUS)

func _trocknen(dt: float) -> void:
	var lang := float(_zahlen()["trocknen_s"])
	var t := clampf(uhr / lang, 0.0, 1.0)
	_leuchten(dt, lerpf(2.0, 34.0, t))
	var karte := welt.schichtwelt.moor.karte
	if Engine.get_process_frames() % 4 == 0:
		var r := lerpf(1.0, 30.0, t)
		for k in 6:
			var a := randf() * TAU
			var w := r * sqrt(randf())
			karte.trocknen(Moor.BUEHNE.x + sin(a) * w, Moor.BUEHNE.y + cos(a) * w, 3.0, 0.5)
	welt.takt.leer = 1.0 - t
	if uhr >= lang:
		karte.alles()
		_weiter(P.TANZ)
		welt.takt.leer = 0.0
		Klang.spiele_flach("applaus_klein")
		welt.einblendung.emit("Der letzte Tanz", "Alles ist trocken. Jetzt wird getanzt.")

func _tanzen(dt: float) -> void:
	_leuchten(dt, 40.0)
	var fl := welt.schichtwelt.moor.flaeche
	if Klang.takt.phase() < 0.15: # auf jedem Schlag leuchtet ein Drittel der Platten
		for k in fl.plaetze.size():
			if (k + floori(Klang.takt.schlag())) % 3 == 0:
				fl.leuchten(k, 0.12)
	if Spiel.bin_gastgeber() and (uhr > TANZ_S or uhr > 3.0 and _wollen.size() >= welt.spieler.size()):
		_pling.rpc()

@rpc("authority", "call_local", "reliable")
func _pling() -> void:
	if phase != P.TANZ:
		return
	_weiter(P.PLING)
	welt.takt.stumm = true
	Klang.spiele("seil_pling", _ort() + Vector3.UP * 6.0)
	welt.hinweis.emit("Eine Roadie-Milbe schaut nach oben. Dann auf das Seil in ihrer Hand.")
	_seile[0].visible = false
	_seile[1].visible = false

func _leuchten(dt: float, weit: float) -> void:
	_winkel += dt * 0.7
	_licht.light_energy = move_toward(_licht.light_energy, 9.0, dt * 3.0)
	var n := 0
	var kug := welt.schichtwelt.moor.kugeln
	for i in FLECKEN:
		var d := Glitzermoor.strahl(i, FLECKEN, _winkel)
		var t := kug._treffer(_ort(), d, weit, PackedInt32Array())
		if t.is_empty():
			continue
		var norm: Vector3 = t[1]
		var o: Vector3 = t[0]
		var seite := norm.cross(d).normalized() if absf(norm.dot(d)) < 0.99 else Vector3.RIGHT
		_mm.set_instance_transform(n, Transform3D(Basis(seite, norm.cross(seite), norm), o + norm * 0.08))
		var c: Color = Discokugeln.BUNT[i % Discokugeln.BUNT.size()]
		_mm.set_instance_color(n, Color(c.r, c.g, c.b, 0.7))
		n += 1
	_mm.visible_instance_count = n

# ---------- Fallen ----------

func _fallen(_dt: float) -> void:
	_mm.visible_instance_count = 0
	var t := uhr / FALL_S
	_bild.position.y = HOEHEN[-1] - 16.0 * t * t
	if uhr >= FALL_S:
		_oeffnen()

## Der Boden springt im Schachbrettmuster, von innen nach außen, Platte für Platte.
func _oeffnen() -> void:
	_weiter(P.OFFEN)
	var sw := welt.schichtwelt
	Klang.spiele_flach("boden_schach")
	welt.ich.wackeln(1.6)
	var z := RandomNumberGenerator.new()
	z.seed = 1214
	var netz := RockoPlatzhalter.kasten(SCHERBEN_M * 0.98, 0.35, SCHERBEN_M * 0.98)
	for i in range(-8, 9):
		for j in range(-8, 9):
			var p := Vector2(i, j) * SCHERBEN_M
			if p.length() > sw.thema.rand - 0.5:
				continue
			var m := RockoPlatzhalter.teil(self, netz, "Kohle" if (i + j) % 2 else "LampionRosa")
			m.position = Vector3(p.x, sw.masse.hoehe(p.x, p.y) + 0.1, p.y)
			_scherben.append([m, m.position, Vector3(z.randf_range(-0.6, 0.6), z.randf_range(0.5, 2.0), z.randf_range(-0.6, 0.6)), Vector3(z.randf_range(-2, 2), z.randf_range(-1, 1), z.randf_range(-2, 2)), 0.25 + p.distance_to(Moor.BUEHNE) * 0.13])
	sw.decke.leeren()
	sw.moor.flaeche.visible = false
	sw.brocken.abstuerzen()
	sw.masse.mulde(17.5, -sw.thema.tiefe - TIEF)
	sw.raum.tiefer(-sw.thema.tiefe - TIEF - 6.0)
	sw.bild.alles_neu()
	Spiel.stand.rocko["buehnenkugel"] = true
	get_tree().create_timer(1.3, false).timeout.connect(func() -> void: Klang.spiele_flach("ring_tiefer_ton"))

func _splittern(dt: float) -> void:
	for s: Array in _scherben:
		s[4] -= dt
		if s[4] > 0.0:
			continue
		s[2].y -= 11.0 * dt
		s[1] += s[2] * dt
		s[0].position = s[1]
		s[0].rotation += s[3] * dt
		if s[1].y < -welt.schichtwelt.thema.tiefe - TIEF:
			s[0].visible = false

func _durch() -> void:
	_weiter(P.WEG)
	_bild.visible = false
	welt.takt.stumm = false
	for s in _seile:
		s.queue_free()
	for m in _helfer:
		m.queue_free()
	_seile.clear()
	_helfer.clear()
	if Spiel.bin_gastgeber():
		welt.durchbruch()
	if not Riese.geht_tiefer(Spiel.bal, 12): # Schicht 13 gibt es noch nicht: Rocko hustet alle wieder hinaus
		welt.einblendung.emit("Das ist gar kein Bogen.", "Hier unten beginnt bald der Piercingring.")
		get_tree().create_timer(4.0, false).timeout.connect(_hinaus)

func _hinaus() -> void:
	for s: Array in _scherben:
		s[0].queue_free()
	_scherben.clear()
	if welt.ich.im_nabel() and welt.ich.ort.y < -welt.schichtwelt.thema.tiefe:
		Klang.spiele_flach("milben_husten", 0.5)
		welt.hinweis.emit("Rocko hustet. Alle fliegen wieder nach oben.")
		welt.ich.ort = Vector3(Gelaende.START.x, 0, Gelaende.START.y)
		welt.ich.ort.y = welt.gelaende.hoehe(welt.ich.ort.x, welt.ich.ort.z) + 7.0
		welt.ich.schleudern(Vector3(0, 2, 0))

## In einer späteren Runde liegt keine Kugel mehr da: Der Boden gibt gleich nach.
func von_selbst() -> void:
	if phase == P.WARTET:
		_oeffnen()

# ---------- Zu sehen ----------

func _zeigen(dt: float) -> void:
	var o := _ort()
	if phase <= P.PLING:
		_hoch.ziel = Vector3(0, HOEHEN[zuege], 0)
		if _hoch.x == Vector3.ZERO:
			_hoch.x = Vector3(0, _y, 0)
		_hoch.schritt(dt)
		_bild.position = Vector3(Moor.BUEHNE.x, _hoch.x.y, Moor.BUEHNE.y)
		_bild.rotation.y += dt * (0.35 if phase >= P.TROCKNET else 0.05)
	for k in _helfer.size():
		var st: Vector2 = STELLEN[k]
		var fuss := Vector3(st.x, welt.schichtwelt.moor.standhoehe(st.x, st.y), st.y)
		var m := _helfer[k]
		var weg := Vector3(st.x - Moor.BUEHNE.x, 0, st.y - Moor.BUEHNE.y).normalized()
		m.position = fuss + weg * (0.8 + 0.5 * _spannt)
		m.rotation = Vector3(0, atan2(-weg.x, -weg.z), 0)
		var haken := Vector3(st.x, 0, st.y).normalized() * 16.5 + Vector3.UP * HAKEN_Y
		_seile[k * 2].spannen(fuss + Vector3.UP * 1.1, haken, _spannt, dt)
		var oese := o + Vector3(weg.x * RADIUS * 0.6, RADIUS * 0.8, weg.z * RADIUS * 0.6)
		_seile[k * 2 + 1].spannen(haken, oese, _spannt, dt)
		if phase >= P.FAELLT:
			_seile[k * 2 + 1].visible = false
