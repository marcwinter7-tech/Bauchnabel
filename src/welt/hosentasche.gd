class_name Hosentasche
extends Node3D
## Einmal in Schicht 6, nach 25 Minuten: Bruno wühlt im Schlaf in der Hosentasche. Ein Schatten, dann fallen drei
## hausgroße Münzen herunter, bleiben hochkant stecken, kippen langsam um und versinken im Geröll.

const NACH_S := 1500.0
const SCHATTEN_S := 2.6
const ABSTAND_S := 1.1
const FALL_S := 1.15
const STEHT_S := 3.2
const KIPPT_S := 1.5
const LIEGT_S := 14.0
const MASS := 23.0                    # die Münze im Modell ist gut 0,3 m groß, hier überragt sie jeden
const HOCH := 55.0

var welt: Welt
var vorbei := false
var _t := -1.0
var _bilder: Array[MeshInstance3D] = []
var _orte: Array[Vector3] = []
var _dreh: Array[float] = []
var _licht_alt := 1.0
var _radius := 3.0
var _dicke := 0.3
var _basis := 0

func laeuft() -> bool:
	return _t >= 0.0

func _process(dt: float) -> void:
	if not laeuft():
		if Spiel.bin_gastgeber() and not vorbei and float(Spiel.stand.lage().get("zeit", 0.0)) > NACH_S and not Spiel.stand.unten_offen() and Spiel.stand.anteil(Spiel.bal) < 0.96 and welt.schichtwelt.ruhig():
			_starten.rpc(randi(), welt.fusselfeld.kennungen_holen(54))
		return
	var war := _t
	_t += dt
	var dunkel := smoothstep(0.0, 1.6, _t) * (1.0 - smoothstep(SCHATTEN_S + 2.0, SCHATTEN_S + 4.0, _t))
	welt.kulisse.sonne().light_energy = _licht_alt * (1.0 - 0.55 * dunkel)
	var fertig := true
	for k in _bilder.size():
		fertig = _muenze(k, _t - SCHATTEN_S - k * ABSTAND_S, war - SCHATTEN_S - k * ABSTAND_S) and fertig
	if fertig:
		for b in _bilder:
			b.queue_free()
		_bilder.clear()
		_t = -1.0
		welt.kulisse.sonne().light_energy = _licht_alt

@rpc("authority", "call_local", "reliable")
func _starten(saat: int, basis: int) -> void:
	vorbei = true
	_t = 0.0
	_basis = basis
	_licht_alt = welt.kulisse.sonne().light_energy
	Klang.spiele_flach("finger_kommt", 1.2)
	welt.hinweis.emit("Bruno wühlt im Schlaf in der Hosentasche … Achtung, von oben!")
	var z := RandomNumberGenerator.new()
	z.seed = saat
	var netz := Look.netz("muenze", "Muenze")
	var kasten := netz.get_aabb().size
	_radius = maxf(kasten.x, kasten.z) * 0.5 * MASS
	_dicke = kasten.y * MASS
	_orte.clear()
	_dreh.clear()
	var a := z.randf() * TAU
	for k in 3:
		var w := a + k * TAU / 3.0 + z.randf_range(-0.3, 0.3)
		var r := z.randf_range(6.0, 9.5)
		_orte.append(Vector3(sin(w) * r, 0, cos(w) * r))
		_dreh.append(z.randf() * TAU)
		var b := MeshInstance3D.new()
		b.mesh = netz
		b.material_override = Look.stoff(["Gold", "Messing", "Gold"][k])
		b.visible = false
		add_child(b)
		_bilder.append(b)

## Eine Münze zu ihrer eigenen Zeit t. true = verschwunden
func _muenze(k: int, t: float, war: float) -> bool:
	var b := _bilder[k]
	if t < 0.0:
		return false
	b.visible = true
	var o := _orte[k]
	var h := welt.gelaende.hoehe(o.x, o.z)
	var hoch := HOCH * (1.0 - pow(minf(t / FALL_S, 1.0), 2.0))
	var kipp := 0.0 # 0 = hochkant, 1 = liegt
	var tief := _radius * 0.62
	var tt := t - FALL_S - STEHT_S
	if tt > 0.0:
		kipp = pow(clampf(tt / KIPPT_S, 0.0, 1.0), 2.6)
	var zittern := sin(t * 21.0) * 0.12 * exp(-(t - FALL_S) * 2.2) if t > FALL_S else 0.0
	if tt > KIPPT_S: # sie scheppert noch ein wenig nach
		zittern = sin(tt * 17.0) * 0.06 * exp(-(tt - KIPPT_S) * 2.5)
	var sinkt := maxf(0.0, tt - KIPPT_S - LIEGT_S) * 0.35
	var y := h + hoch + lerpf(tief, _dicke * 0.5 - 0.1, kipp) - sinkt + welt.gelaende.versatz(o.x, o.z)
	var neig := PI * 0.5 * (1.0 - kipp) + zittern
	var dreh := Basis(Vector3.UP, _dreh[k] + (HOCH - hoch if hoch > 0.0 else HOCH) * 0.06)
	b.global_transform = Transform3D((dreh * Basis(Vector3.RIGHT, neig)).scaled(Vector3.ONE * MASS), Vector3(o.x, y, o.z) + dreh * Vector3(0, 0, _radius * 0.55 * kipp))
	if war < FALL_S and t >= FALL_S:
		_aufschlag(k, o, h, 1.0)
	if war < FALL_S + STEHT_S + KIPPT_S and tt >= KIPPT_S:
		_aufschlag(k, b.global_position, h, 0.7)
		if welt.ich.ort.distance_to(b.global_position) < _radius + 0.8 and not welt.ich.gebunden and not welt.ich.sitzt: # weggeblasen, nie erschlagen
			var weg := ((welt.ich.ort - b.global_position) * Vector3(1, 0, 1)).normalized()
			welt.ich.schleudern(weg * 8.0 + Vector3.UP * 6.0)
	return sinkt > _dicke + 0.6

func _aufschlag(k: int, o: Vector3, h: float, wucht: float) -> void:
	var p := Vector3(o.x, h, o.z)
	Klang.spiele("muenzlawine", p, 0.62 / wucht * 0.9, 1.0)
	Klang.spiele("trommel_schlag", p, 0.6, wucht)
	welt.effekte.zeigen("staub", p + Vector3.UP)
	welt.effekte.zeigen("muenzen", p + Vector3.UP)
	welt.ich.wackeln(wucht * clampf(1.4 - p.distance_to(welt.ich.ort) / 20.0, 0.25, 1.0))
	welt.fusselfeld.stossen(p, 7.0 * wucht, Vector3.UP * 20.0)
	Look.huepfen_setzen(wucht)
	if wucht >= 1.0:
		welt.schichtwelt.masse.lockern(o.x, o.z, 5.0, 2.0)
		welt.schichtwelt.spritzen(p, 18, _basis + k * 18, k * 7919 + _basis)

func hindernis_weg(p: Vector3, r: float) -> Vector3:
	if not laeuft():
		return p
	for k in _bilder.size():
		var t := _t - SCHATTEN_S - k * ABSTAND_S
		if t > FALL_S and t < FALL_S + STEHT_S + KIPPT_S * 0.7: # steht hochkant: um die Kante herum
			var quer := Vector3(cos(_bilder[k].rotation.y), 0, -sin(_bilder[k].rotation.y))
			for s: float in [-0.6, -0.2, 0.2, 0.6]:
				var m := _orte[k] + quer * _radius * s
				p = welt._raus(p, m.x, m.z, 0.5 + r)
	return p
