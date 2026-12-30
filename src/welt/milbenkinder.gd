class_name Milbenkinder
extends Node3D
## Milbenkinder: handtellergroße Kugeln, die in der Stadt und im Lager im Weg herumkullern.
## Rollt man in sie hinein, juchzen sie, sausen davon und kommen zurück, weil sie noch einmal wollen.
## Jeder Rechner lässt seine eigenen kullern, sie verdienen nichts.

const ZAHL := 14
const R := 0.125
const GROESSE := 1.9                   # etwas größer als im Modell, sonst übersieht man sie
const WILL_M := 7.0                   # so nah kommen sie und schauen
const SCHUBS := 6.5
const JUCHZ_S := 0.16                 # höchstens so oft hört man eines

class Kind:
	var n: Node3D
	var ap: AnimationPlayer
	var ort := Vector3.ZERO
	var v := Vector3.ZERO
	var dreh := Basis()
	var will := 0.0                   # so lange noch, bis es wieder angekullert kommt
	var luft := false

var welt: Welt
var _kinder: Array[Kind] = []
var _juchz := 0.0
var _wo: Node

func _ready() -> void:
	name = "Milbenkinder"

func _wach() -> bool:
	if Kaeufe.stufe(Spiel.stand, "milbenkinder") == 0 or Spiel.stand.milben <= 0.0:
		return false
	return welt.schichtwelt != null and welt.schichtwelt.thema.milben or not welt.ich.im_nabel()

func _bauen() -> void:
	for k in ZAHL:
		var i := Kind.new()
		i.n = Modelle.laden("milbenkind")
		for t: MeshInstance3D in i.n.find_children("*", "MeshInstance3D", true, false):
			t.set_instance_shader_parameter("fell", Milbenvolk.FELLE[k % 8])
		i.ap = i.n.find_child("AnimationPlayer", true, false)
		add_child(i.n)
		_kinder.append(i)

func _verteilen() -> void:
	_wo = welt.schichtwelt if welt.ich.im_nabel() else welt
	for i in _kinder:
		var a := randf() * TAU
		var o := Vector3(sin(a), 0, cos(a)) * randf_range(3.5, 8.0)
		if _wo == welt:
			o = Vector3(Gelaende.LAGER.x, 0, Gelaende.LAGER.y) + o * 0.6
		o = welt.hindernisse_weg(o, 0.4)
		i.ort = Vector3(o.x, welt.gelaende.hoehe(o.x, o.z) + R * GROESSE, o.z)
		i.v = Vector3.ZERO
		i.will = randf_range(0.0, 6.0)

func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	visible = _wach()
	if not visible:
		return
	if _kinder.is_empty():
		_bauen()
	if _wo != (welt.schichtwelt if welt.ich.im_nabel() else welt):
		_verteilen()
	_juchz -= dt
	for i in _kinder:
		_rollen(i, dt)

func _rollen(i: Kind, dt: float) -> void:
	for s: Spieler in welt.spieler.values():
		var ab := (i.ort - s.ort) * Vector3(1, 0, 1)
		if ab.length() < 0.62 and absf(i.ort.y - s.ort.y) < 1.2:
			var weg := (ab.normalized() + s.blick() * Vector3(1, 0, 1) * 0.6).normalized().rotated(Vector3.UP, randf_range(-0.45, 0.45))
			var wucht := SCHUBS + (s.tempo * Vector3(1, 0, 1)).length() * 0.5
			i.v = weg * wucht + Vector3.UP * randf_range(2.6, 4.2)
			i.luft = true
			i.will = randf_range(2.0, 3.5)
			i.ap.stop()
			i.ap.play("juchzen")
			if _juchz <= 0.0:
				_juchz = JUCHZ_S
				Klang.spiele("milbe_kichert", i.ort, randf_range(1.15, 1.4), 0.9)
	i.will -= dt
	var ich := welt.ich
	var hin := (ich.ort - i.ort) * Vector3(1, 0, 1)
	if i.will < 0.0:
		if hin.length() < WILL_M * 2.0 and hin.length() > 1.5: # "noch einmal!"
			i.v += hin.normalized().rotated(Vector3.UP, 0.5 * sin(i.will * 2.0)) * dt * 6.0
		elif i.will < -4.0:
			i.will = randf_range(1.0, 4.0)
			i.v += Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 2.4
	var flach := Vector2(i.v.x, i.v.z)
	flach = flach.limit_length(9.0) * exp(-dt * (0.3 if i.luft else 1.5))
	i.v = Vector3(flach.x, i.v.y - 14.0 * dt, flach.y)
	var neu := i.ort + i.v * dt
	var weg_da := welt.hindernisse_weg(neu, R * GROESSE)
	if (weg_da - neu).length() > 0.001: # prallt ab
		var normal := ((weg_da - neu) * Vector3(1, 0, 1)).normalized()
		if i.v.dot(normal) < 0.0:
			i.v = i.v.bounce(normal) * Vector3(0.7, 1.0, 0.7) if normal.length() > 0.5 else i.v
		neu = Vector3(weg_da.x, neu.y, weg_da.z)
	var mitte := Vector2.ZERO if _wo != welt else Gelaende.LAGER
	var weit := Masse.rand - 0.8 if _wo != welt else 6.6
	var q := Vector2(neu.x, neu.z) - mitte
	if q.length() > weit:
		var n := q.normalized()
		q = n * weit
		neu.x = mitte.x + q.x
		neu.z = mitte.y + q.y
		i.v = i.v.bounce(Vector3(-n.x, 0, -n.y)) * 0.7 if i.v.x * n.x + i.v.z * n.y > 0.0 else i.v
	var h := welt.gelaende.hoehe(neu.x, neu.z)
	if h > i.ort.y + 0.35: # Stufe: abprallen statt hochspringen
		i.v = Vector3(-i.v.x, maxf(i.v.y, 1.0), -i.v.z) * 0.6
		neu = i.ort
		h = welt.gelaende.hoehe(neu.x, neu.z)
	var auf := h + R * GROESSE
	if neu.y <= auf:
		neu.y = auf
		if i.v.y < -3.0:
			i.v.y *= -0.45
		else:
			i.v.y = 0.0
			i.luft = false
	var schritt := (neu - i.ort) * Vector3(1, 0, 1)
	i.ort = neu
	if schritt.length() > 0.0005:
		var achse := Vector3.UP.cross(schritt).normalized()
		i.dreh = (Basis(achse, schritt.length() / (R * GROESSE)) * i.dreh).orthonormalized()
	i.n.transform = Transform3D(i.dreh.scaled_local(Vector3.ONE * GROESSE), i.ort + Vector3.UP * welt.gelaende.versatz(i.ort.x, i.ort.z))
