class_name Roadies
extends Node3D
## Vier kräftige Milben tragen einen Fangtrichter dorthin, wo man mit der Milbenpfeife hinzeigt (rechte Taste).
## Der Gastgeber sucht den nächsten Trichter aus, getragen wird bei allen nach derselben Uhr.

const TRAEGER := 4
const ABSTAND := 1.75
const NICKEN_S := 1.4                 # so lange stehen sie danach noch da und nicken
const HALM_S := 0.25                  # so oft wird der Halm unterwegs neu gelegt

class Fuhre:
	var nr := 0
	var von := Vector2.ZERO
	var nach := Vector2.ZERO
	var uhr := 0.0
	var steht := false
	var halm := 0.0
	var leute: Array[Node3D] = []

var welt: Welt
var fuhren: Array[Fuhre] = []

func _zahlen() -> Dictionary:
	return Glitzermoor.zahlen(Spiel.bal)["roadies"]

## true = sie kommen, der Triller fällt aus
func rufen(ziel: Vector3) -> bool:
	if not Spiel.frei("roadies") or not ziel.is_finite() or not welt.ich.im_nabel():
		return false
	if not Masse.liegt_drin(ziel.x * 1.12, ziel.z * 1.12):
		welt.hinweis.emit("Der Trichter passt nur in den Nabel.")
		return true
	_rufen.rpc_id(1, ziel.x, ziel.z)
	return true

@rpc("any_peer", "call_local", "reliable")
func _rufen(x: float, z: float) -> void:
	if not Spiel.bin_gastgeber() or not Spiel.frei("roadies") or not Masse.liegt_drin(x, z) or Spiel.stand.unten_offen():
		return
	var best := float(_zahlen()["reichweite_m"])
	var nr := -1
	var l := welt.schichtwelt.trichter.liste
	for k in l.size():
		var d := Vector2(l[k].x, l[k].z).distance_to(Vector2(x, z))
		if d < best and not unterwegs(k) and not welt.schichtwelt.trichter.fahrt.values().any(func(f: Array) -> bool: return f[0] == k):
			best = d
			nr = k
	if nr >= 0 and best > 1.5:
		_tragen.rpc(nr, Vector2(l[nr].x, l[nr].z), Vector2(x, z))

func unterwegs(nr: int) -> bool:
	return fuhren.any(func(f: Fuhre) -> bool: return f.nr == nr and not f.steht)

@rpc("authority", "call_local", "reliable")
func _tragen(nr: int, von: Vector2, nach: Vector2) -> void:
	if nr >= welt.schichtwelt.trichter.liste.size():
		return
	var f := Fuhre.new()
	f.nr = nr
	f.von = von
	f.nach = nach
	for k in TRAEGER:
		var m := Modelle.laden("milbe")
		for n: String in ["Hut_*", "Koffer", "Klammer", "Zunge"]:
			for h: Node3D in m.find_children(n, "Node3D", true, false):
				h.visible = false
		RockoPlatzhalter.teil(m, RockoPlatzhalter.kugel(0.28), "Kohle", Vector3(0, 0.88, 0), Vector3.ZERO, Vector3(1.0, 0.6, 1.0)) # Mütze
		RockoPlatzhalter.teil(m, RockoPlatzhalter.reif(0.09, 0.035), "Stahl", Vector3(0.34, 0.34, 0), Vector3(0, 0, PI * 0.5)) # Klebeband am Gürtel
		m.scale = Vector3.ONE * 1.35
		add_child(m)
		_spielen(m, "tragen")
		f.leute.append(m)
	fuhren.append(f)
	Klang.spiele("roadies", Vector3(von.x, welt.gelaende.hoehe(von.x, von.y) + 1.0, von.y))

func _spielen(m: Node3D, was: String) -> void:
	var ap: AnimationPlayer = m.find_child("AnimationPlayer", true, false)
	for name: String in [was, "ruhe", "tanzen"]:
		if ap and ap.has_animation(name):
			ap.get_animation(name).loop_mode = Animation.LOOP_LINEAR
			ap.play(name)
			return

func _process(dt: float) -> void:
	for f: Fuhre in fuhren.duplicate():
		f.uhr += dt
		var lang := float(_zahlen()["aufbau_s"])
		var t := welt.schichtwelt.trichter
		var a := smoothstep(0.08, 0.92, f.uhr / lang)
		var o := f.von.lerp(f.nach, a)
		if f.uhr < lang:
			var s := t.liste[f.nr]
			s.x = o.x
			s.z = o.y
			f.halm -= dt
			if f.halm <= 0.0:
				f.halm = HALM_S
				s.halm_y = INF
			s.stoss.ziel.y = 1.6 * sin(minf(1.0, f.uhr / lang) * PI)
		elif not f.steht:
			f.steht = true
			t.liste[f.nr].stoss.ziel.y = 0.0
			t.setzen(f.nr, f.nach.x, f.nach.y)
			var da := Vector3(f.nach.x, welt.gelaende.hoehe(f.nach.x, f.nach.y), f.nach.y)
			Klang.spiele("trichter_stellen", da)
			Klang.spiele("klebeband", da)
			welt.effekte.zeigen("staub", da)
			for m in f.leute:
				_spielen(m, "ruhe")
		var her := f.uhr - lang
		var hin := (f.nach - f.von).normalized()
		for k in f.leute.size():
			var w := (k + 0.5) * TAU / TRAEGER
			var p := o + Vector2(sin(w), cos(w)) * (ABSTAND + maxf(0.0, her - NICKEN_S) * 5.0)
			var m := f.leute[k]
			var hops := absf(sin(f.uhr * 11.0 + k)) * 0.12 if her < 0.0 or her > NICKEN_S else 0.0
			m.position = Vector3(p.x, welt.standhoehe(p.x, p.y) + welt.gelaende.versatz(p.x, p.y) + hops, p.y)
			var blick := hin if her < 0.0 else (o - p if her < NICKEN_S else p - o)
			m.rotation = Vector3(0.22 * maxf(0.0, sin(her * 9.0)) if her > 0.0 and her < NICKEN_S else 0.0, atan2(blick.x, blick.y), 0)
			m.scale = Vector3.ONE * 1.35 * (1.0 - smoothstep(NICKEN_S + 0.5, NICKEN_S + 1.0, her))
		if her > NICKEN_S + 1.0:
			for m in f.leute:
				m.queue_free()
			fuhren.erase(f)

func _exit_tree() -> void:
	fuhren.clear()
