class_name Tourkoffer
extends Node3D
## Tourkoffer: zwei Rollkoffer, ein Paar für alle. Kurz E: in den einen hinein, 0,6 s später aus dem anderen heraus, auch zwischen Lager
## und Nabel. Lange E: aufnehmen, noch einmal E: hinstellen. Nach jedem Nieser stehen beide wieder im Lager.

const HEIM: Array[Vector2] = [Vector2(0.4, 31.4), Vector2(2.6, 32.2)]
const NAH := 2.1
const HALTEN_S := 0.5
const VOR_M := 1.7
const MILBEN := 3
const MILBEN_S := 4.2

class Koffer:
	var ort := Vector2.ZERO
	var traegt := 0                   # Spieler, der ihn gerade trägt
	var bild: Node3D
	var deckel: Node3D
	var auf := 0.0                    # so lange ist der Deckel noch offen
	var hoch := 0.0
	var wippt := Feder.new(140.0, 9.0)

var welt: Welt
var gereist := 0                      # nur zum Messen
var koffer: Array[Koffer] = []
var _haelt := -1.0
var _wo := -1
var _reise := -1.0
var _nach := 0
var _tuch: ColorRect
var _milben: Array = []               # [Figur, Koffer, Uhr, Richtung]

func _ready() -> void:
	name = "Tourkoffer"
	Spiel.werte_geaendert.connect(_da_sein)
	_da_sein.call_deferred()

static func _dauer() -> float:
	return float(Boxengraben.zahlen(Spiel.bal)["tourkoffer"]["dauer_s"])

func _da_sein() -> void:
	if not Spiel.frei("tourkoffer"):
		return
	if koffer.is_empty():
		for k in 2:
			var q := Koffer.new()
			q.bild = GrabenPlatzhalter.koffer(k)
			q.deckel = q.bild.find_child("Deckel", true, false)
			add_child(q.bild)
			koffer.append(q)
		_lesen()

## Ein alter Eintrag aus der Zeit vor dem letzten Nieser gilt nicht mehr.
func _lesen() -> void:
	var d: Array = Spiel.stand.rocko.get("koffer", [])
	for k in 2:
		var q := koffer[k]
		q.ort = HEIM[k]
		if d.size() == 5 and int(d[4]) == Spiel.stand.nieser:
			q.ort = Vector2(float(d[k * 2]), float(d[k * 2 + 1]))
		q.traegt = 0
		q.hoch = _boden(q.ort)
		if q.ort == HEIM[k]:
			welt.haarfeld.raeumen(Vector3(q.ort.x, 0, q.ort.y), 1.4)
			welt.flaum.maehen(Vector3(q.ort.x, welt.gelaende.hoehe(q.ort.x, q.ort.y), q.ort.y), 1.4)

func _boden(p: Vector2) -> float:
	return welt.standhoehe(p.x, p.y)

func traegt(wer: int) -> int:
	for k in koffer.size():
		if koffer[k].traegt == wer:
			return k
	return -1

func nah(p: Vector3) -> int:
	for k in koffer.size():
		var q := koffer[k]
		if q.traegt == 0 and Vector2(p.x, p.z).distance_to(q.ort) < NAH and absf(p.y - q.hoch) < 2.6:
			return k
	return -1

func reist() -> bool:
	return _reise >= 0.0

func aufforderung(p: Vector3) -> String:
	if koffer.is_empty() or reist():
		return ""
	if traegt(welt.ich.id) >= 0:
		return "E: Koffer hier hinstellen"
	var k := nah(p)
	if k < 0:
		return ""
	if _haelt > 0.2:
		return "Koffer aufnehmen …  %d %%" % int(minf(1.0, _haelt / HALTEN_S) * 100.0)
	return "E: In den Koffer steigen.  Halten: mitnehmen" if koffer[1 - k].traegt == 0 else "E halten: Koffer mitnehmen"

## Gerade gedrückt, und niemand anderes will die Taste.
func benutzen() -> bool:
	var ich := welt.ich
	if koffer.is_empty() or reist() or ich.sitzt or ich.gebunden:
		return false
	var k := traegt(ich.id)
	if k >= 0:
		_hinstellen_wollen(k)
		return true
	k = nah(ich.ort)
	if k < 0:
		return false
	_haelt = 0.0
	_wo = k
	return true

func _hinstellen_wollen(k: int) -> void:
	var ich := welt.ich
	var b := Vector2(-sin(ich.gier), -cos(ich.gier))
	for weit: float in [VOR_M, 1.0, -1.4]:
		var p := Vector2(ich.ort.x, ich.ort.z) + b * weit
		if _passt(p, ich.ort.y):
			_abstellen.rpc(k, p)
			return
	welt.hinweis.emit("Hier passt der Koffer nicht hin.")

func _passt(p: Vector2, y: float) -> bool:
	if absf(_boden(p) - y) > 1.6:
		return false
	for q in range(1, welt.fusselfeld.trichter.size()):
		var t := welt.fusselfeld.trichter[q]
		if y < -4.0 and Vector2(t.x, t.z).distance_to(p) < welt.fusselfeld.trichter_radius + 1.4:
			return false
	var o := Vector3(p.x, y, p.y)
	return (welt.hindernisse_weg(o, 0.7) - o).length() < 0.15 and (welt.gelaende.begrenzen(o, 0.8) - o).length() < 0.15

# ---------- Über das Netz ----------

@rpc("any_peer", "call_local", "reliable")
func _aufnehmen(k: int) -> void:
	if k < 0 or k >= koffer.size() or koffer[k].traegt != 0:
		return
	koffer[k].traegt = welt._absender()
	Klang.spiele("koffer_auf", Vector3(koffer[k].ort.x, koffer[k].hoch, koffer[k].ort.y), 1.25, 0.6)

@rpc("any_peer", "call_local", "reliable")
func _abstellen(k: int, p: Vector2) -> void:
	if k < 0 or k >= koffer.size() or not p.is_finite():
		return
	var q := koffer[k]
	q.traegt = 0
	q.ort = p.limit_length(Gelaende.AUSSEN)
	q.hoch = _boden(q.ort)
	q.wippt.stoss(Vector3(0, -2.2, 0))
	Klang.spiele("koffer_auf", Vector3(p.x, q.hoch, p.y), 0.8, 0.7)
	welt.effekte.zeigen("staub", Vector3(p.x, q.hoch, p.y))
	_merken()

func _merken() -> void: # jeder Rechner weiß es, der Gastgeber speichert es
	Spiel.stand.rocko["koffer"] = [snappedf(koffer[0].ort.x, 0.01), snappedf(koffer[0].ort.y, 0.01), snappedf(koffer[1].ort.x, 0.01), snappedf(koffer[1].ort.y, 0.01), Spiel.stand.nieser]

func spieler_weg(id: int) -> void:
	var k := traegt(id)
	if k >= 0:
		koffer[k].traegt = 0

@rpc("any_peer", "call_local", "reliable")
func _steigt_ein(von: int) -> void:
	if von < 0 or von >= koffer.size():
		return
	gereist += 1
	koffer[von].auf = 0.45
	koffer[von].wippt.stoss(Vector3(0, 2.4, 0))
	Klang.spiele("koffer_auf", koffer[von].bild.position)
	var ziel := koffer[1 - von]
	get_tree().create_timer(_dauer() * 0.75, false).timeout.connect(func() -> void:
		ziel.auf = 0.6
		ziel.wippt.stoss(Vector3(0, 3.0, 0))
		Klang.spiele("koffer_auf", ziel.bild.position, 1.1)
		welt.effekte.zeigen("staub", ziel.bild.position + Vector3.UP))
	if _milben.is_empty(): # drei Milben nehmen dieselbe Verbindung, mit Verspätung und Gepäck
		for m in MILBEN:
			_milben.append([_reisende(), 1 - von, -1.6 - 0.55 * m, randf() * TAU])

static func _reisende() -> Node3D:
	var m := Modelle.laden("milbe")
	for n: String in ["Hut_*", "Klammer", "Zunge"]:
		for h: Node3D in m.find_children(n, "Node3D", true, false):
			h.visible = false
	var ap: AnimationPlayer = m.find_child("AnimationPlayer", true, false)
	ap.get_animation("laufen").loop_mode = Animation.LOOP_LINEAR
	ap.play("laufen")
	m.visible = false
	return m

# ---------- Jedes Bild ----------

func _process(dt: float) -> void:
	if koffer.is_empty():
		return
	if not Spiel.frei("tourkoffer"):
		for q in koffer:
			q.bild.queue_free()
		koffer.clear()
		return
	_taste(dt)
	_reisen(dt)
	for q in koffer:
		_zeigen(q, dt)
	_milben_laufen(dt)

func _taste(dt: float) -> void:
	if _haelt < 0.0:
		return
	if nah(welt.ich.ort) != _wo:
		_haelt = -1.0
	elif welt.ich.steuerung.benutzen:
		_haelt += dt
		if _haelt >= HALTEN_S:
			_haelt = -1.0
			_aufnehmen.rpc(_wo)
	else:
		_haelt = -1.0
		if koffer[1 - _wo].traegt != 0:
			welt.hinweis.emit("Der andere Koffer ist gerade unterwegs.")
			return
		_nach = 1 - _wo
		_reise = 0.0
		_steigt_ein.rpc(_wo)
		Klang.spiele_flach("koffer_reise")

## Hinein, dunkel zwischen Hemden, wieder heraus
func _reisen(dt: float) -> void:
	if _reise < 0.0:
		return
	var ich := welt.ich
	var lang := _dauer()
	var vor := _reise
	_reise += dt
	ich.gebunden = true
	ich.tempo = Vector3.ZERO
	if _tuch == null:
		var ebene := CanvasLayer.new()
		ebene.layer = 1
		add_child(ebene)
		_tuch = ColorRect.new()
		_tuch.set_anchors_preset(Control.PRESET_FULL_RECT)
		_tuch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = load("res://src/welt/kofferfutter.gdshader")
		_tuch.material = m
		ebene.add_child(_tuch)
	var dicht := smoothstep(0.0, 0.16, _reise) * (1.0 - smoothstep(lang - 0.12, lang + 0.06, _reise))
	_tuch.visible = dicht > 0.0
	(_tuch.material as ShaderMaterial).set_shader_parameter("dicht", dicht)
	(_tuch.material as ShaderMaterial).set_shader_parameter("weg", _reise)
	if vor < lang * 0.6 and _reise >= lang * 0.6:
		var z := koffer[_nach]
		z.hoch = _boden(z.ort)
		ich.ort = Vector3(z.ort.x, z.hoch + 0.9, z.ort.y)
		welt.dive._hoch = ich.ort.y
	if _reise >= lang:
		_reise = -1.0
		_tuch.visible = false
		ich.gebunden = false
		var b := Vector3(-sin(ich.gier), 0, -cos(ich.gier))
		ich.tempo = b * 2.6 + Vector3.UP * 4.6
		ich.am_boden = false

func _zeigen(q: Koffer, dt: float) -> void:
	q.auf = maxf(0.0, q.auf - dt)
	q.deckel.rotation.x = lerpf(q.deckel.rotation.x, -1.75 if q.auf > 0.0 else 0.0, 1.0 - exp(-dt * 18.0))
	var w := q.wippt.schritt(dt).y
	q.bild.scale = Vector3(1.0 - w * 0.25, 1.0 + w * 0.5, 1.0 - w * 0.25)
	var sp: Spieler = welt.spieler.get(q.traegt)
	if sp:
		var b := Vector3(-sin(sp.gier), 0, -cos(sp.gier))
		var p := sp.ort + b * 1.25 + Vector3.UP * (sp.hub() + 0.25 + 0.05 * sin(sp.schrittphase() * TAU))
		q.ort = Vector2(p.x, p.z)
		q.hoch = sp.ort.y
		q.bild.position = q.bild.position.lerp(p, 1.0 - exp(-dt * 16.0))
		q.bild.rotation.y = sp.gier
		return
	q.traegt = 0
	q.hoch = move_toward(q.hoch, _boden(q.ort), dt * 14.0) # wird der Boden tiefer, rollt er mit hinunter
	q.bild.position = Vector3(q.ort.x, q.hoch + welt.gelaende.versatz(q.ort.x, q.ort.y), q.ort.y)

func _milben_laufen(dt: float) -> void:
	for a: Array in _milben.duplicate():
		var m: Node3D = a[0]
		if m.get_parent() == null:
			add_child(m)
		var vor: float = a[2]
		a[2] += dt
		var q := koffer[a[1]]
		if vor < 0.0 and a[2] >= 0.0:
			m.visible = true
			q.auf = 0.5
			Klang.spiele("milben_hey", q.bild.position, 1.5, 0.3)
		if a[2] < 0.0:
			continue
		var t: float = a[2]
		var hin := Vector3(sin(a[3]), 0, cos(a[3]))
		var p := Vector3(q.ort.x, 0, q.ort.y) + hin * (minf(t, 0.6) * 2.4 + maxf(0.0, t - 0.6) * 2.0)
		p.y = _boden(Vector2(p.x, p.z)) + welt.gelaende.versatz(p.x, p.z) + maxf(0.0, 0.8 + 3.6 * t - 9.0 * t * t)
		m.position = p
		m.rotation.y = a[3]
		m.scale = Vector3.ONE * (1.1 * (1.0 - smoothstep(MILBEN_S - 0.6, MILBEN_S, t)) + 0.001)
		if t >= MILBEN_S:
			m.queue_free()
			_milben.erase(a)
