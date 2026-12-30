class_name BildAbschluss
extends Finalebild
## Das Ende des Spiels, solange Rocko noch zu ist, anstelle vom Sprung: alle am Nabelrand, vor einem sitzen der Kleine, seine Jungen und
## die Milben auf einer Lichterkette, draußen ist Hochzeit, Reis und Konfetti fallen, das ganze Orchester spielt. Dann kommt die Endtafel, und bei Bruno geht es von vorn los.

const ABENDS := Color("fff0d6")
const SATZ := 2.6
const JUBEL := 7.6
const ENDE := 9.2
const TAFEL := 13.5
const REIHE := 23.4                    # vorn am Nabelrand, dort ist der Blick zum Spalt frei
const KOERNER := 26
const LAMPEN := [Color("ffb347"), Color("ff7a59"), Color("ffe08a"), Color("7fd6c8"), Color("ff9fb0")]
const GAESTE := ["junges", "nuss", "zylinder", "KLEIN", "junges", "erbse"]

var hemd := Hemd.new()
var klein := KleinerFussel.new()
var _sitz := Vector3.ZERO
var _konfetti: GPUParticles3D
var _koerner: Array[Node3D] = []
var _hopp := 3.0
var _gaeste: Array[Node3D] = []        # alle auf der Lichterkette, von links nach rechts
var _seil := Seil.new("Strick")
var _birnen: Array[MeshInstance3D] = []

func beginnen() -> void:
	f.blende.farbe(ABENDS, 1.0, 0.01)
	f.orchester = 10
	f.ton["gaeste"] = [0.55, 1.0]
	hemd.welt = welt
	add_child(hemd)
	hemd.dahinter("hochzeit")
	hemd.licht(1.0)
	welt.haarfeld.raeumen(Vector3(0, 0, REIHE - 3.0), 7.5)
	var g := welt.gelaende
	var x := -1.6 + 1.2 * mein_platz()
	_sitz = Vector3(x, g.hoehe(x, REIHE) + 1.5, REIHE)
	hinsetzen(_sitz, Hemd.SPALT)
	welt.ich.sitzt = true
	welt.ich.ansicht.ruht = true
	_kette_aufhaengen()
	var licht := OmniLight3D.new()     # warmes Licht von den Birnen, sonst wäre alles nur ein Schattenriss vor dem Fenster
	licht.light_color = Color("ffc98a")
	licht.light_energy = 2.4
	licht.omni_range = 16.0
	licht.position = Vector3(_sitz.x, _sitz.y + 2.6, REIHE - 1.0)
	add_child(licht)
	_konfetti = BildSprung.konfetti(true)
	_konfetti.position = Vector3(0, 11.0, 12.0)
	_konfetti.preprocess = 2.5
	add_child(_konfetti)
	_konfetti.emitting = true
	var reis := StandardMaterial3D.new() # leuchtet ein wenig, sonst sind es vor dem hellen Fenster nur dunkle Flecken
	reis.albedo_color = Color("fff4dc")
	reis.roughness = 0.6
	reis.emission_enabled = true
	reis.emission = Color("ffe9c4")
	reis.emission_energy_multiplier = 0.35
	for k in KOERNER:
		var i := MeshInstance3D.new()
		i.mesh = Look.netz("reiskorn", "Reiskorn_%d" % (k % 3))
		i.material_override = reis
		i.scale = Vector3.ONE * (0.4 + 0.25 * fposmod(k * 0.618, 1.0))
		add_child(i)
		_koerner.append(i)
	_reis()

func _kette_aufhaengen() -> void:
	_seil.dicke = 0.045
	add_child(_seil)
	var kugel := SphereMesh.new()
	kugel.radius = 0.15
	kugel.height = 0.34
	for k in 17:
		var m := StandardMaterial3D.new()
		m.albedo_color = LAMPEN[k % LAMPEN.size()]
		m.emission_enabled = true
		m.emission = LAMPEN[k % LAMPEN.size()]
		m.emission_energy_multiplier = 1.6
		var b := MeshInstance3D.new()
		b.mesh = kugel
		b.material_override = m
		add_child(b)
		_birnen.append(b)
	for was: String in GAESTE:
		var n: Node3D
		if was == "KLEIN":
			n = klein
			add_child(klein)
			klein.muetze_auf(true)
			klein.ruhe("sitzen", 0.0)
			klein.froh()
		else:
			n = Modelle.laden("fusseljunges" if was == "junges" else "milbe_mittel")
			add_child(n)
			for h: Node3D in n.find_children("Hut_*", "Node3D", true, false):
				h.visible = h.name.begins_with("Hut_" + was)
			for teil: String in ["Klammer", "Zunge"]:
				var t := n.find_child(teil, true, false) as Node3D
				if t:
					t.visible = false
		n.scale *= 1.25
		_gaeste.append(n)
	_schaukeln()

## Ein Punkt auf der Kette, u von 0 bis 1. Sie hängt ein wenig durch und schaukelt.
func _auf_kette(u: float) -> Vector3:
	return Vector3(lerpf(-6.0, 6.0, u) + _sitz.x + 0.6, _sitz.y + 0.85 - 4.0 * u * (1.0 - u) + 0.05 * sin(f.t * 1.7 + u * 4.0), REIHE - 5.0 + 0.10 * sin(f.t * 1.1))

func _schaukeln() -> void:
	_seil.spannen(_auf_kette(0.0), _auf_kette(1.0), 0.48)
	for k in _birnen.size():
		var u := (k + 0.5) / _birnen.size()
		_birnen[k].position = _auf_kette(u) - Vector3.UP * 0.2
		(_birnen[k].material_override as StandardMaterial3D).emission_energy_multiplier = 1.5 + 0.6 * sin(f.t * 2.0 + k * 2.4)
	for k in _gaeste.size():
		var u := 0.16 + 0.68 * (k + 0.5) / _gaeste.size()
		var hopp := absf(sin(f.t * 4.2 + k * 0.9)) * 0.16 * smoothstep(JUBEL - 0.2, JUBEL + 0.3, f.t)
		_gaeste[k].position = _auf_kette(u) + Vector3.UP * (hopp - 0.16)
		_gaeste[k].rotation = Vector3(0, [0.7, -0.5, 0.35, -0.35, 0.5, -0.8][k], 0.05 * sin(f.t * 1.9 + k))

## Reis, der ganz langsam vorbeischwebt. Immer dieselben Körner, sie fangen oben wieder an.
func _reis() -> void:
	for k in _koerner.size():
		var a := fposmod(k * 0.618034, 1.0)
		var b := fposmod(k * 0.414214 + 0.3, 1.0)
		var u := fposmod(f.t * (0.10 + 0.05 * a) + b, 1.0)
		var i := _koerner[k]
		i.position = Vector3(lerpf(-15.0, 15.0, a) + sin(f.t * 0.7 + k) * 0.5, lerpf(19.0, -3.0, u), lerpf(4.0, 17.0, b))
		i.rotation = Vector3(f.t * (0.6 + a), f.t * (0.4 + b), k)

func schritt(_dt: float) -> void:
	var t := f.t
	welt.ich.sitzt = true
	welt.ich.ort = _sitz
	_reis()
	_schaukeln()
	if jetzt(0.25):
		f.blende.farbe(ABENDS, 0.0, 3.0)
	if jetzt(SATZ):
		f.blende.sprechen("Und so kam Bruno doch noch unter die Haube.", 4.4, 60, Color("fff0d0"), 16, 3)
	if jetzt(JUBEL):
		f.ton["gaeste"] = [1.0, 1.0]
		Klang.spiele_flach("chor_jubel", 1.0)
		klein.huepfen(1.4)
		klein.quiek(1.4)
	if jetzt(ENDE):
		Klang.spiele_flach("hauptgewinn")
		klein.tut("winken", 0.25, "sitzen")
		f.blende.sprechen("Ende", 4.0, 170, Color("ffd98a"), 34, 1)
	if t > _hopp: # der Kleine kann nicht stillsitzen
		_hopp = t + randf_range(2.2, 4.0)
		klein.huepfen(randf_range(0.7, 1.2))
	if jetzt(TAFEL):
		f.ton["gaeste"] = [0.4, 1.0]
		f.abspann.emit()

func enden() -> void:
	welt.ich.ansicht.ruht = false
	welt.ich.sitzt = false
