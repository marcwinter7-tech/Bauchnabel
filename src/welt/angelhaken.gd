class_name Angelhaken
extends Node3D
## Angelhaken (Y): fliegt an einer Garnrolle los und zieht einen hin. Trifft er einen Fund, kommt der Fund. Trifft er einen
## Mitspieler, rasen beide aufeinander zu und klatschen ab. Loslassen mitten im Zug wirft einen im Bogen weiter.

enum Z { FREI, FLIEGT, ZIEHT, HOLT, ZURUECK }

const LOS_S := 0.1                    # so lange dauert der Abschuss in der Hand
const ZURUECK_S := 0.22

var welt: Welt
var zustand := Z.FREI
var _pause := 0.0
var _uhr := 0.0                       # im jetzigen Zustand
var _gehalten := 0.0                  # so lange war die Taste gedrückt
var _losgelassen := false
var _ziel := Vector3.ZERO             # Ruhehöhe
var _trifft := false
var _partner := 0                     # Spieler, auf den man zurast
var _taste := false
var _faeden: Dictionary = {}          # Spieler -> {schnur, haken, ziel, uhr, an}

func _ready() -> void:
	name = "Angelhaken"

func aktiv() -> bool:
	return zustand != Z.FREI

func _process(dt: float) -> void:
	_pause = maxf(0.0, _pause - dt)
	var ich := welt.ich
	var st := ich.steuerung
	var neu := st.haken and not _taste
	_taste = st.haken
	if neu and zustand == Z.FREI and _pause <= 0.0 and Spiel.frei("haken") and not ich.sitzt and not ich.gebunden and not welt.anfall.laeuft:
		_schiessen()
	if zustand in [Z.FLIEGT, Z.HOLT, Z.ZURUECK]:
		_unterwegs(dt)
	_zeichnen(dt)

func _schiessen() -> void:
	var s := welt.ich
	var weite := float(Haken.zahlen(Spiel.bal)["reichweite_m"])
	var p := s.auge()
	var b := s.blick()
	_partner = 0
	_trifft = false
	var fund := false
	for k in int(weite / 0.4):
		p += b * 0.4
		for id: int in welt.spieler:
			var m: Spieler = welt.spieler[id]
			if m != s and (m.ort + Vector3.UP * 1.0).distance_to(p) < 1.3:
				_partner = id
		if _partner != 0:
			_trifft = true
			break
		var sw := welt.schichtwelt
		if sw and sw.funde.liegt != "" and sw.funde.ort.distance_to(p) < 1.4:
			fund = true
			_trifft = true
			break
		if _fest(p):
			_trifft = true
			break
	_ziel = p
	zustand = Z.FLIEGT
	_uhr = 0.0
	_gehalten = 0.0
	_losgelassen = false
	if fund:
		_partner = -1
	Klang.spiele_flach("haken_schuss")
	s.ansicht.haken("schuss")
	s.ansicht.rueckstoss(Vector3(0, 0.1, 0.7))
	_zeigen.rpc(_ziel, true)

## Boden, Wand, Haufen oder Höhlendecke
## Ist die Hakenspitze gerade hier angekommen? (Aufziehmaus)
func trifft(o: Vector3, r: float) -> bool:
	return zustand != Z.FREI and _faeden.has(welt.ich.id) and (_faeden[welt.ich.id]["haken"] as Node3D).visible and (_faeden[welt.ich.id]["haken"] as Node3D).global_position.distance_to(o) < r

func _fest(p: Vector3) -> bool:
	if p.y <= welt.standhoehe(p.x, p.z) + 0.05:
		return true
	var sw := welt.schichtwelt
	if sw == null or Vector2(p.x, p.z).length() > 30.0:
		return false
	if p.y < Gelaende.LIPPE and welt.gelaende.wand_weg(p, 0.2).distance_to(p) > 0.01:
		return true
	if sw.hoehle and p.y > Hoehle.DECKE - 0.3 and p.y < Hoehle.DECKE + 1.0:
		return true
	for k in sw.brocken.liste.size():
		var br := sw.brocken.liste[k]
		if br.rest > 0.0 and sw.brocken.ort(k).distance_to(p) < sw.brocken.groesse(br) * 0.85:
			return true
	return false

func _unterwegs(dt: float) -> void:
	var s := welt.ich
	_uhr += dt
	if s.steuerung.haken and not _losgelassen:
		_gehalten += dt
	else:
		_losgelassen = true
	if zustand == Z.FLIEGT and _uhr >= LOS_S + s.auge().distance_to(_ziel) / Haken.FLUG:
		_uhr = 0.0
		if not _trifft:
			_einholen()
			return
		Klang.spiele("haken_trifft", _ziel)
		if _partner == -1:
			zustand = Z.HOLT
		elif s.sitzt or s.gebunden:
			_einholen()
		else:
			zustand = Z.ZIEHT
			s.geschleudert = false
			if _partner > 0:
				var p: Spieler = welt.spieler.get(_partner)
				if p:
					_ziel = (s.ort + p.ort) * 0.5 + Vector3.UP
					_kommt.rpc_id(_partner, _ziel)
		s.ansicht.haken("einholen")
	elif zustand == Z.HOLT:
		var f := welt.schichtwelt.funde if welt.schichtwelt else null
		if f == null or f.liegt == "" or _uhr > 2.5:
			_einholen()
			return
		var tempo := float(Haken.zahlen(Spiel.bal)["zieht_m_s"])
		f.ort = f.ort.move_toward(s.ort + Vector3.UP, dt * tempo) # wer nah genug steht, nimmt ihn von selbst
		_ziel = f.ort
	elif zustand == Z.ZURUECK and _uhr >= ZURUECK_S:
		zustand = Z.FREI
		_pause = float(Haken.zahlen(Spiel.bal)["pause_s"])

## Bewegt den eigenen Spieler, solange er am Faden hängt. true = Laufen fällt aus
func schritt(s: Spieler, dt: float) -> bool:
	if zustand != Z.ZIEHT:
		return false
	_uhr += dt
	if s.steuerung.haken and not _losgelassen:
		_gehalten += dt
	elif not _losgelassen:
		_losgelassen = true
		if _gehalten > Haken.ANTIPPEN_S:
			_ab(true)
			return false
	var zug := float(Haken.zahlen(Spiel.bal)["zieht_m_s"])
	var hin := _ziel - s.ort - Vector3.UP * 1.0
	if s.steuerung.springen and _uhr > 0.15:
		_ab(true)
		return false
	if hin.length() < Haken.DA or _uhr > 2.2:
		if _partner != 0:
			_abklatschen.rpc(_ziel)
			s.tempo = -hin.normalized() * 3.0 + Vector3.UP * 5.0
			s.am_boden = false
			s._luftzeit = 1.0
			_einholen()
		else:
			_ab(false)
		return false
	var schnell := zug * smoothstep(0.0, 0.18, _uhr)
	s.tempo = hin.normalized() * schnell
	var neu := s.ort + s.tempo * dt
	neu = welt.gelaende.begrenzen(neu, 0.7)
	neu.y = maxf(neu.y, welt.standhoehe(neu.x, neu.z) + 0.05)
	s.ort = neu
	s.am_boden = false
	s.rutscht = false
	s._luftzeit = 1.0
	s._sprung_frei = true
	s.wackeln(0.06)
	Klang.schleife("haken_zieht", 0.8, 0.8 + 0.4 * schnell / zug)
	return true

## mitten = im Bogen weiterfliegen, sonst ein Hüpfer am Ziel, damit man oben ankommt
func _ab(mitten: bool) -> void:
	var s := welt.ich
	var hin := (_ziel - s.ort - Vector3.UP).normalized()
	if mitten:
		s.schleudern(Haken.bogen(hin, float(Haken.zahlen(Spiel.bal)["zieht_m_s"])))
	else:
		s.schleudern(Vector3(hin.x * 2.5, 6.8, hin.z * 2.5))
		s.geschleudert = false
	s.kopfstoss(Vector3(0, -1.0, 0))
	_einholen()

func _einholen() -> void:
	zustand = Z.ZURUECK
	_uhr = 0.0
	Klang.schleife("haken_zieht", 0.0)
	welt.ich.ansicht.haken("gefangen")
	_zeigen.rpc(_ziel, false)

## Ein Mitspieler hat uns erwischt: Wir fliegen ihm entgegen. Wer sitzt oder ein Seil hält, bleibt, wo er ist.
@rpc("any_peer", "call_remote", "reliable")
func _kommt(mitte: Vector3) -> void:
	var s := welt.ich
	if not mitte.is_finite() or s.sitzt or s.gebunden or zustand == Z.ZIEHT or mitte.distance_to(s.ort) > 30.0:
		return
	_ziel = mitte
	_partner = -2 # klatscht nicht noch einmal
	_losgelassen = true
	_gehalten = 0.0
	_uhr = 0.0
	zustand = Z.ZIEHT

@rpc("any_peer", "call_local", "reliable")
func _abklatschen(o: Vector3) -> void:
	Klang.spiele("klatsch_ab", o)
	welt.effekte.zeigen("funken", o)
	if welt.ich.ort.distance_to(o) < 6.0:
		welt.ich.wackeln(0.5)

# ---------- Faden und Haken, für alle sichtbar ----------

@rpc("any_peer", "call_local", "reliable")
func _zeigen(ziel: Vector3, an: bool) -> void:
	var wer := welt._absender()
	if not _faeden.has(wer):
		var m := MeshInstance3D.new()
		var stoff := StandardMaterial3D.new()
		stoff.albedo_color = Color("e9d9b8")
		stoff.roughness = 0.9
		m.material_override = stoff
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		var modell := Modelle.laden("angelhaken")
		var h := modell.find_child("Haken", true, false) as Node3D
		h.owner = null
		h.get_parent().remove_child(h)
		modell.free()
		add_child(h)
		_faeden[wer] = {"schnur": m, "haken": h, "ziel": ziel, "uhr": 0.0, "an": an}
	var f: Dictionary = _faeden[wer]
	f["ziel"] = ziel
	f["uhr"] = 0.0
	f["an"] = an

func _zeichnen(dt: float) -> void:
	for wer: int in _faeden:
		var f: Dictionary = _faeden[wer]
		f["uhr"] += dt
		var sp: Spieler = welt.spieler.get(wer)
		var m: MeshInstance3D = f["schnur"]
		var h: Node3D = f["haken"]
		var da: bool = sp != null and (f["an"] and f["uhr"] >= LOS_S or not f["an"] and f["uhr"] < ZURUECK_S)
		m.visible = da
		h.visible = da
		if not da:
			continue
		if sp.lokal and zustand == Z.HOLT:
			f["ziel"] = _ziel
		var hier := sp.ansicht.haken_welt() if sp.lokal else sp.auge() - Vector3.UP * 0.5 + sp.blick() * 0.4 + Vector3.UP * welt.gelaende.versatz(sp.ort.x, sp.ort.z)
		var z: Vector3 = f["ziel"]
		var dort := z + Vector3.UP * welt.gelaende.versatz(z.x, z.z)
		var lang := hier.distance_to(dort)
		var t: float = clampf((f["uhr"] - LOS_S) * Haken.FLUG / maxf(lang, 0.1), 0.0, 1.0) if f["an"] else 1.0 - clampf(f["uhr"] / ZURUECK_S, 0.0, 1.0)
		var spitze := hier.lerp(dort, t)
		var p := PackedVector3Array()
		for i in 12:
			var u := i / 11.0
			var q := hier.lerp(spitze, u)
			q += Vector3(sin(u * 17.0 + f["uhr"] * 40.0), cos(u * 13.0 + f["uhr"] * 33.0), 0) * 0.12 * sin(u * PI) * (1.0 - t if f["an"] else t)
			p.append(q)
		if hier.distance_to(spitze) > 0.3:
			m.mesh = Knoten.schlauch(p, 0.022, 6)
		h.global_position = spitze
		if spitze.distance_to(hier) > 0.1:
			h.look_at(spitze + (spitze - hier), Vector3.UP if absf((spitze - hier).normalized().y) < 0.98 else Vector3.RIGHT)
