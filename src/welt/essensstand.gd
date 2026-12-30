class_name Essensstand
extends Node3D
## Zuckerwatte vor der Mühle: Milben kaufen, was in den Trichter fliegt. Für das erste Drittel jeder Ladung zahlen sie das Doppelte.
## Steht in jeder Schicht neben dem ersten Trichter. Jeder Rechner führt die Ladung seines eigenen Spielers.

const WEIT_M := 3.7
const BREIT_M := 1.15
const KUNDEN := 5

var welt: Welt
var doppelt := 0.0                    # nur zum Messen: so viel Geld kam dazu
var _ladung := Festival.Ladung.new()
var _bild: Node3D
var _kunden: Array[Node3D] = []
var _zufrieden := 0.0
var _schoss := 0.0

func da() -> bool:
	return Spiel.frei("essensstaende") and not welt.schichtwelt.trichter.liste.is_empty()

func ort() -> Vector3:
	var t := welt.schichtwelt.trichter.liste[0]
	var o := Feuerwerk.stelle(Vector2(t.x, t.z), -1.75, WEIT_M)
	return Vector3(o.x, welt.gelaende.hoehe(o.x, o.y), o.y)

## Ein eigenes Stück ist im Trichter: Um wie viel mehr ist es wert?
func verkauft(menge: float, wert: float) -> float:
	if not da():
		return 1.0
	_schoss = 0.3
	var m := _ladung.mal(Spiel.bal, menge, welt.ich.saugen.tankgroesse())
	if m > 1.01:
		doppelt += wert * (m - 1.0)
		if _zufrieden <= 0.0:
			Klang.spiele("stand_bestellt", ort() + Vector3.UP, 1.0, 0.7)
		_zufrieden = 1.4
	return m

func hindernis_weg(p: Vector3, r: float) -> Vector3:
	if _bild == null or not da():
		return p
	var o := ort()
	return welt._raus(p, o.x, o.z, BREIT_M + r) if absf(p.y - o.y) < 3.0 else p

func _process(dt: float) -> void:
	if not da():
		return
	if _bild == null:
		_bauen()
	_schoss -= dt
	_zufrieden = maxf(0.0, _zufrieden - dt)
	_ladung.schritt(dt, welt.ich.saugen.fuellung(), _schoss > 0.0)
	var o := ort()
	var t := welt.schichtwelt.trichter.liste[0]
	_bild.position = o + Vector3.UP * welt.gelaende.versatz(o.x, o.z)
	_bild.rotation.y = atan2(t.x - o.x, t.z - o.z) + 0.5
	# Solange doppelt bezahlt wird, steht eine Schlange da. Danach sind alle satt und kauen.
	var satt := _ladung.verkauft >= welt.ich.saugen.tankgroesse() * float(Festival.zahlen(Spiel.bal)["staende"]["anteil_doppelt"])
	for k in _kunden.size():
		var m := _kunden[k]
		var soll := Vector3(-0.5 + 0.12 * k, 0, 1.2 + 0.72 * k) if not satt else Vector3(1.6 + 0.5 * sin(k * 2.0), 0, 0.9 + 0.55 * k)
		m.position = m.position.lerp(soll, 1.0 - exp(-dt * 2.0))
		m.position.y = 0.22 * absf(sin(Time.get_ticks_msec() * 0.009 + k)) * minf(1.0, _zufrieden)
		m.rotation.y = lerp_angle(m.rotation.y, PI if not satt else 0.6 * k, minf(1.0, dt * 3.0))

func _bauen() -> void:
	_bild = FestivalPlatzhalter.bau("zuckerwattestand")
	add_child(_bild)
	for k in KUNDEN:
		var m := Moorereignisse.tanzmilbe(false)
		for h: Node3D in m.find_children("Hut_*", "Node3D", true, false):
			h.visible = h.name.begins_with("Hut_" + ["party", "nuss", "zylinder", "erbse", "nuss"][k])
		(m.find_child("AnimationPlayer", true, false) as AnimationPlayer).play("ruhe")
		_bild.add_child(m)
		m.position = Vector3(-0.5, 0, 1.2 + 0.72 * k)
		_kunden.append(m)
	var wirt := Moorereignisse.tanzmilbe(false)
	_bild.add_child(wirt)
	wirt.position = Vector3(0.3, 0.35, -0.75)
