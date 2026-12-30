class_name Foenwind
extends Node3D
## Fönwind: Im Kitzelrausch springt im Traum Rockos Fön an. Zwanzig Sekunden Sturm in die Richtung, in die alle zusammen zeigen
## (rechte Taste). Was dabei in einen Trichter rollt, zählt normal, aber nie mehr als die Hälfte der eigenen Einnahmen.

const DAUER_S := 20.0
const TAKT_S := 0.25
const MITREISSEN := 260               # so viele Teile auf einmal
const SCHLUND := 2.3                  # so nah am Trichter fällt es hinein

var welt: Welt
var t := -1.0
var richtung := Vector3.ZERO          # die Mitte aus allen, die zeigen. Null = zum nächsten Trichter
var _zeigt: Dictionary = {}           # Spieler -> [Richtung, wann gemeldet]
var _uhr := 0.0
var _sende := 0.0
var _budget := 0.0                    # so viel Geld darf der Wind noch bringen, nur beim Gastgeber
var _menge := 0.0                     # und so viele Fusseln: Ungepresstes ist wenig wert, sonst räumte ein Rausch mehrere Minuten auf einmal weg
var _streifen: GPUParticles3D

func aufbauen() -> void:
	name = "Foenwind"
	welt.gelacht.connect(_an)

func laeuft() -> bool:
	return t >= 0.0

func _an() -> void:
	if not Spiel.frei("foenwind") or welt.schichtwelt == null:
		return
	t = 0.0
	_zeigt.clear()
	_budget = Spiel.fund_einnahmen() * DAUER_S * float(Haarspray.zahlen(Spiel.bal)["foen"]["menge_je_s_mal"])
	_menge = Spiel.eigene_leistung()[0] * DAUER_S * float(Haarspray.zahlen(Spiel.bal)["foen"]["menge_je_s_mal"])
	Klang.spiele_flach("box_an", 0.7)
	get_tree().create_timer(3.0, false).timeout.connect(func() -> void:
		welt.hinweis.emit("Rockos Fön springt an! Rechte Taste halten: Dorthin bläst der Sturm."))

func _process(dt: float) -> void:
	if t < 0.0:
		return
	t += dt
	Klang.schleife("foen", smoothstep(0.0, 1.2, t) * smoothstep(DAUER_S, DAUER_S - 1.5, t))
	if t >= DAUER_S or welt.schichtwelt == null:
		t = -1.0
		Klang.schleife("foen", 0.0)
		if _streifen:
			_streifen.emitting = false
		return
	_melden(dt)
	_mitteln()
	_zeigen()
	_uhr -= dt
	if _uhr <= 0.0:
		_uhr = TAKT_S
		_blasen()
		if Spiel.bin_gastgeber():
			_einsammeln()

func _melden(dt: float) -> void:
	_sende -= dt
	if _sende <= 0.0 and welt.ich.steuerung.schiessen:
		_sende = 0.2
		var b := welt.ich.blick()
		_dorthin.rpc(Vector2(b.x, b.z).normalized())

@rpc("any_peer", "call_local", "unreliable")
func _dorthin(hin: Vector2) -> void:
	if hin.is_finite():
		_zeigt[welt._absender()] = [Vector3(hin.x, 0, hin.y).limit_length(1.0), t]

func _mitteln() -> void:
	var summe := Vector3.ZERO
	for id: int in _zeigt:
		if t - float(_zeigt[id][1]) < 1.0:
			summe += _zeigt[id][0]
	richtung = summe.normalized() if summe.length() > 0.05 else Vector3.ZERO

## Trichter unten in der Schicht. Der erste in der Liste ist die Mühle oben.
func _trichter() -> Array:
	return welt.fusselfeld.trichter.slice(1)

func _hin(o: Vector3) -> Vector3:
	if richtung != Vector3.ZERO:
		return richtung
	var bester := Vector3.INF
	for tr: Vector3 in _trichter():
		if bester == Vector3.INF or tr.distance_squared_to(o) < bester.distance_squared_to(o):
			bester = tr
	return ((bester - o) * Vector3(1, 0, 1)).normalized() if bester != Vector3.INF else Vector3.ZERO

func _blasen() -> void:
	var feld := welt.fusselfeld
	var tempo := float(Haarspray.zahlen(Spiel.bal)["foen"]["tempo_m_s"])
	var boden := welt.gelaende.hoehe(0, 0)
	for i in feld.im_kegel(Vector3(0, boden, 0), Vector3.UP, 19.0, -1.0).slice(0, MITREISSEN):
		var hin := _hin(feld.ort_von(i))
		var fehlt := tempo - feld.tempo_von(i).dot(hin)
		if fehlt > 0.0:
			feld.zupfen(i, hin * fehlt * randf_range(0.5, 0.9) + Vector3.UP * randf_range(0.2, 1.4))
	if welt.ich.im_nabel() and welt.ich.am_boden:
		welt.ich.kopfstoss(_hin(welt.ich.ort) * 0.15)

func _einsammeln() -> void:
	var feld := welt.fusselfeld
	var weg := PackedInt64Array()
	var menge := 0.0
	var wert := 0.0
	for tr: Vector3 in _trichter():
		for i in feld.im_kegel(Vector3(tr.x, welt.gelaende.hoehe(tr.x, tr.z) + 0.3, tr.z), Vector3.UP, SCHLUND, -1.0):
			var teil := feld.teil(i)
			var geld := float(teil["wert"]) * Spiel.wert("preis")
			if geld > _budget or float(teil["menge"]) > _menge or weg.size() >= 24:
				break
			_budget -= geld
			_menge -= teil["menge"]
			menge += teil["menge"]
			wert += teil["wert"]
			weg.append(feld.kennung(i))
	if not weg.is_empty():
		_verweht.rpc(weg)
		Spiel.helfer_buchen(menge, wert, Spiel.stand.schicht_nr)

@rpc("authority", "call_local", "reliable")
func _verweht(kennungen: PackedInt64Array) -> void:
	for k in mini(kennungen.size(), 3):
		var o := welt.fusselfeld.ort_zu(kennungen[k])
		if o != Vector3.INF:
			Klang.spiele("lacksplitter", o, 1.2, 0.5)
			welt.effekte.zeigen("flusen", o + Vector3.UP)
	for k in kennungen:
		welt.fusselfeld.wegnehmen(k)

## Helle Streifen, die mit dem Wind vorbeiziehen
func _zeigen() -> void:
	var ich := welt.ich
	if _streifen == null:
		_streifen = _streifen_bauen()
		add_child(_streifen)
	var hin := _hin(ich.ort)
	_streifen.emitting = ich.im_nabel() and hin != Vector3.ZERO
	if _streifen.emitting:
		_streifen.global_transform = Transform3D(Basis.looking_at(hin), ich.ort + Vector3.UP * 2.0 - hin * 7.0)

func _streifen_bauen() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 70
	p.lifetime = 0.9
	p.visibility_aabb = AABB(Vector3(-12, -6, -26), Vector3(24, 12, 34))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(9, 3.2, 3)
	m.direction = Vector3(0, 0.03, -1)
	m.spread = 3.0
	m.initial_velocity_min = 15.0
	m.initial_velocity_max = 23.0
	m.gravity = Vector3.ZERO
	m.particle_flag_align_y = true
	p.process_material = m
	var b := BoxMesh.new()
	b.size = Vector3(0.018, 1.5, 0.018)
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.albedo_color = Color(1.0, 0.86, 0.78, 0.22)
	b.material = s
	p.draw_pass_1 = b
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p
