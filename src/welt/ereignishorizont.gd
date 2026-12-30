class_name Ereignishorizont
extends Node3D
## Das Loch aus dem Beutel ist erwachsen: Es sitzt vorn am Rüssel, hat einen leuchtenden Ring, zwei Kulleraugen und noch immer sein
## Lätzchen. Beim Saugen brummt es, und alles Lose biegt sich in einer Spirale hinein.

const GROSS := 0.60
var welt: Welt
var raum: Sternenraum
var _bild: Node3D
var _loch: ShaderMaterial
var _augen: Array[Node3D] = []
var _auf := 0.0
var _saugt := 0.0
var _satt := 0.0
var _uhr := 0.0

func aufbauen(w: Welt, r: Sternenraum) -> void:
	welt = w
	raum = r
	name = "Ereignishorizont"
	_bild = Node3D.new()
	add_child(_bild)
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 3.4
	m.mesh = q
	_loch = ShaderMaterial.new()
	_loch.shader = load("res://src/welt/horizont.gdshader")
	_loch.set_shader_parameter("rausch", load("res://assets/texturen/rausch3d.res"))
	m.material_override = _loch
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bild.add_child(m)
	for s: float in [-1.0, 1.0]:
		var a := SternPlatzhalter.teil(_bild, SternPlatzhalter.kugel(0.20), "Creme", Vector3(0.36 * s, 1.04, 0.05))
		SternPlatzhalter.teil(a, SternPlatzhalter.kugel(0.10), "Kohle", Vector3(0, 0, 0.13))
		_augen.append(a)
	var latz := SternPlatzhalter.teil(_bild, SternPlatzhalter.rolle(0.52, 0.52, 0.03, 24), "Creme", Vector3(0, -1.18, 0.06), Vector3(PI * 0.5, 0, 0), Vector3(1.0, 1.0, 0.8))
	SternPlatzhalter.teil(latz, SternPlatzhalter.reif(0.50, 0.03), "Rosa")
	_bild.visible = false
	welt.ich_da.connect(_verbinden)
	if welt.ich:
		_verbinden(welt.ich)

func _verbinden(s: Spieler) -> void:
	s.saugen.geschluckt.connect(func(_t: Dictionary) -> void: _satt = minf(1.0, _satt + 0.06))
	s.saugen.tank_voll.connect(func() -> void:
		if da():
			Klang.spiele_flach("horizont_ruelpst"))

const ATEM_ALLE := 60.0
const ATEM_S := 4.0
var _atem := 50.0

## Letzter Atemzug: Einmal je Minute atmet der Riese ein, und alles im Umkreis hebt ab, auch man selbst.
func _atmen(dt: float) -> void:
	if not Spiel.frei("atemzug") or not raum.drin or raum.parade.laeuft():
		return
	var vor := _atem
	_atem = fposmod(_atem + dt, ATEM_ALLE)
	if vor < ATEM_ALLE - 2.0 and _atem >= ATEM_ALLE - 2.0:
		welt.hinweis.emit("Er holt Luft. Haltet euch gut fest!")
	if _atem < ATEM_S:
		var s := welt.ich
		var staerke := sin(_atem / ATEM_S * PI)
		s.saugen.einholen(s.auge(), 24.0, 2.0 * staerke, dt)
		if not s.mond.aktiv() and not s.sitzt and not s.gebunden:
			s.tempo += Vector3.UP * 5.0 * staerke * dt
		s.wackeln(0.25 * staerke)
	Klang.schleife("riese3_atmet", 1.0 if _atem < ATEM_S else 0.0, 1.25)

func da() -> bool:
	return Spiel.stand.stufen.has("ereignishorizont")

func _process(dt: float) -> void:
	_uhr += dt
	var s := welt.ich
	if s == null:
		return
	welt.fusselfeld.spirale = 1.0 if da() and raum.drin else 0.0
	_atmen(dt)
	var an := da() and raum.drin and s.werkzeug == "sauger" and not s.gefuehrt.is_valid()
	_auf = move_toward(_auf, 1.0 if an else 0.0, dt * 3.0)
	_saugt = move_toward(_saugt, 1.0 if an and s.saugen.an else 0.0, dt * 4.0)
	_satt = move_toward(_satt, 0.0, dt * 0.8)
	Klang.schleife("horizont_brummt", _saugt * 0.8, 0.9 + 0.2 * _satt)
	_bild.visible = _auf > 0.01
	if not _bild.visible:
		return
	var k := s.kamera.global_transform
	var o: Vector3 = s.muendung()["ort"]
	_bild.global_position = o - k.basis.z * 0.75
	_bild.global_basis = k.basis.orthonormalized().scaled(Vector3.ONE * GROSS * smoothstep(0.0, 1.0, _auf) * (0.42 + 0.10 * _saugt + 0.02 * sin(_uhr * 3.0)))
	_loch.set_shader_parameter("saugt", _saugt)
	for a in _augen:
		a.rotation = Vector3(0.3 * sin(_uhr * 0.9), 0.4 * sin(_uhr * 0.6), 0)
