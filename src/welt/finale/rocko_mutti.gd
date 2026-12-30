class_name RockoMutti
extends Finalebild
## Bild 4: Mutti. Eine Tür, eine Umarmung, zwei Herzen, die denselben Takt finden. Dann hebt sich der Stoff, und ein Auge schaut herein.

const TUER := 0.8
const ARM := 4.4                      # sie nimmt ihn in den Arm
const GLEICH := 12.4                  # ab jetzt schlagen beide Herzen zusammen
const LOS := 15.6
const HEMD := 21.6                    # "Kind, du hast ja gar kein Unterhemd an."
const HEBT := 28.6
const AUGE := 31.0
const RUND := 36.4
const LACHT := 40.6
const FLEISSIG := 42.4
const KUCHEN := 46.6
const FAELLT := 54.0
const DAUER := 60.0
const REIHE := 24.6
const KUCHEN_ORT := Vector2(9.6, 33.0)

var klein := KleinerFussel.new()
var _auge := MeshInstance3D.new()
var _stoff := ShaderMaterial.new()
var _kruemel: Node3D
var _winker: Node3D
var _milben: Array[Node3D] = []
var _phase := [0.0, 0.0]              # wo im Schlag die Herzen gerade sind: Rocko, Mutti
var _hub := Feder.new(60.0, 7.0)
var _blinzelt := 0.0

func beginnen() -> void:
	f.blende.farbe(Color("120a06"), 0.0, 1.6)
	var a: Ausguck = f.ausguck_holen()
	a.rundbild("muttis_kueche")
	a.jacke(RockoNachtfahrt.SPALT)
	a.licht(0.1)
	a.helligkeit(0.06)
	var g := welt.gelaende
	var x := -2.0 + 1.4 * mein_platz()
	hinsetzen(Vector3(x, g.hoehe(x, REIHE), REIHE), Ausguck.MITTE)
	add_child(klein)
	klein.muetze_auf(true)
	klein.position = _boden(3.0, REIHE - 1.2)
	klein.rotation.y = PI
	klein.ruhe("stehen", 0.0)
	for k in 6:
		var m := Modelle.laden("milbe_mittel")
		add_child(m)
		RockoNachtfahrt._nackt(m)
		m.position = _boden(4.6 + (k % 3) * 1.1, REIHE - 0.6 + 1.0 * (k / 3))
		m.rotation.y = PI + 0.2 * sin(k * 2.0)
		(m.find_child("AnimationPlayer", true, false) as AnimationPlayer).play("ruhe")
		_milben.append(m)
	_winker = _milben[1]
	f.glas_holen().global_position = _boden(-3.6, REIHE - 1.0)
	f.glas.rotation = Vector3(0, PI, 0)
	f.glas.winkt = 0.0
	_stoff.shader = preload("res://src/welt/finale/mutti_auge.gdshader")
	for p: String in ["schaut", "staunt", "laechelt", "zu"]:
		_stoff.set_shader_parameter(p, load("res://assets/texturen/mutti_auge_%s.webp" % p))
	var q := QuadMesh.new()
	q.size = Vector2(78.0, 52.0)
	_auge.mesh = q
	_auge.material_override = _stoff
	_auge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_auge.visible = false
	add_child(_auge)
	f.ton["kueche"] = [0.0, 1.0]
	Klang.spiele_flach("haus_tuer_0", 0.8, 0.9)

func _boden(x: float, z: float) -> Vector3:
	return Vector3(x, welt.gelaende.hoehe(x, z), z)

func schritt(dt: float) -> void:
	var t := f.t
	var a: Ausguck = f.ausguck
	var arm := smoothstep(ARM, ARM + 1.6, t) * (1.0 - smoothstep(LOS, LOS + 2.0, t))
	var hebt := smoothstep(HEBT, HEBT + 2.2, t) * (1.0 - smoothstep(FAELLT, FAELLT + 1.4, t))
	var tuer := smoothstep(TUER, TUER + 2.4, t)
	a.jacke(lerpf(lerpf(RockoNachtfahrt.SPALT, 0.0, arm), 0.86, hebt))
	a.licht(lerpf(tuer * 0.8, 0.02, arm) + 0.35 * hebt, Color("ffcf8a"))
	a.helligkeit(lerpf(0.06, 1.0, tuer) * (1.0 - 0.9 * arm))
	f.ton["kueche"] = [0.7 * smoothstep(LOS, LOS + 2.0, t), 1.0]
	if jetzt(ARM):
		Klang.spiele_flach("umarmung")
		welt.ich.wackeln(0.5)
	_herzen(dt, arm)
	for w: float in [17.4, 18.6]:
		if jetzt(w):
			Klang.spiele_flach("moebel_knarrt_%d" % int(w - 17.0), 1.0, 0.6)
	for k in 5:
		if jetzt(19.0 + k * 0.52):
			Klang.spiele_flach("kau_schritt_%d" % k, 0.7, 0.4)
	if jetzt(HEMD):
		Klang.spiele_flach("mutti_unterhemd")
		f.blende.untertitel("„Kind, du hast ja gar kein Unterhemd an.“", 3.4)
	if jetzt(HEMD + 3.5):
		f.blende.untertitel("„Und was ist das denn da?“", 3.2)
	if jetzt(HEBT):
		Klang.spiele_flach("hemd_faellt", 1.2, 0.8)
		f.ton["kueche"] = [0.25, 1.0]
	_auge_schritt(dt)
	if jetzt(AUGE + 0.9):
		klein.tut("zudecken", 0.2, "sitzen")
		klein.quiek(1.5, 0.5)
		f.glas.wurm.miene = "peinlich"
		for m in _milben:
			(m.find_child("AnimationPlayer", true, false) as AnimationPlayer).play("festhalten", 0.1)
	if jetzt(AUGE + 3.0): # eine einzige Milbe winkt
		(_winker.find_child("AnimationPlayer", true, false) as AnimationPlayer).play("winken", 0.2)
		Klang.spiele("milben_hey", _winker.global_position, 1.3, 0.35)
	if jetzt(FLEISSIG):
		Klang.spiele_flach("mutti_fleissig", 1.0, 0.9)
		f.blende.untertitel("„Na, ihr seid aber fleißig.“", 3.8)
	if jetzt(FLEISSIG + 3.2):
		klein.tut("schauen", 0.3, "stehen")
		for m in _milben:
			(m.find_child("AnimationPlayer", true, false) as AnimationPlayer).play("winken", 0.3)
	_kuchen(dt)
	if jetzt(FAELLT):
		Klang.spiele_flach("hemd_faellt", 0.9, 0.9)
	if t >= DAUER and Spiel.bin_gastgeber():
		f.weiter()

## Seins schnell, ihres langsam, nach acht Schlägen im selben Takt. Beide Klänge haben vier Schläge in vier Sekunden,
## Rockos läuft anfangs mit 1,6-facher Geschwindigkeit und wird zu ihrem hingezogen. Der Boden hebt sich bei jedem Schlag.
func _herzen(dt: float, arm: float) -> void:
	var t := f.t
	var laut := smoothstep(ARM + 0.4, ARM + 1.4, t) * (1.0 - smoothstep(LOS + 0.5, LOS + 3.5, t))
	if laut > 0.0:
		var ihres := Klang.stelle("herz_mutti")
		var seins := Klang.stelle("herz_rocko")
		var tempo := lerpf(1.6, 1.0, smoothstep(ARM + 1.0, GLEICH - 1.5, t))
		if ihres >= 0.0 and seins >= 0.0:
			var fehlt := fposmod(ihres - seins + 0.5, 1.0) - 0.5
			tempo += fehlt * 0.8 * smoothstep(GLEICH - 4.0, GLEICH - 1.5, t)
			for k in 2:
				var p := fposmod([seins, ihres][k], 1.0)
				if p < _phase[k] - 0.5:
					_hub.v.y += 1.6 if k == 0 else 2.2
					if arm > 0.6:
						welt.ich.kopfstoss(Vector3(0, -0.35, 0))
				_phase[k] = p
		Klang.schleife("herz_mutti", laut)
		Klang.schleife("herz_rocko", laut, tempo)
	welt.gelaende.luft = _hub.schritt(dt).y * 0.5

func _auge_schritt(dt: float) -> void:
	var t := f.t
	var her := smoothstep(AUGE, AUGE + 2.6, t) * (1.0 - smoothstep(FAELLT - 1.6, FAELLT + 0.2, t))
	_auge.visible = her > 0.0
	if not _auge.visible:
		return
	# sie beugt sich von oben herunter, bis die Brillengläser fast den Stoff berühren
	_auge.position = Ausguck.MITTE + Vector3(1.5 * sin(t * 0.5), lerpf(46.0, 4.0, her) + 0.5 * sin(t * 0.8), lerpf(-58.0, -30.0, her))
	_auge.rotation = Vector3(0.10 * (1.0 - her), 0, 0.03 * sin(t * 0.6))
	_blinzelt = 0.0
	for w: float in [AUGE + 3.6, RUND + 2.6, LACHT + 4.2, LACHT + 8.0]:
		_blinzelt = maxf(_blinzelt, smoothstep(w, w + 0.10, t) * (1.0 - smoothstep(w + 0.14, w + 0.30, t)))
	_stoff.set_shader_parameter("w_staunt", smoothstep(RUND, RUND + 0.35, t) * (1.0 - smoothstep(LACHT, LACHT + 0.9, t)))
	_stoff.set_shader_parameter("w_laechelt", smoothstep(LACHT, LACHT + 0.9, t))
	_stoff.set_shader_parameter("w_zu", _blinzelt)

## Ein Kuchenkrümel, so groß wie ein Haus, ganz vorsichtig neben das Lager gelegt
func _kuchen(dt: float) -> void:
	var t := f.t
	if t < KUCHEN:
		return
	var ziel := _boden(KUCHEN_ORT.x, KUCHEN_ORT.y)
	if _kruemel == null:
		_kruemel = WurmPlatzhalter.holen("kuchenkruemel")
		add_child(_kruemel)
		welt.haarfeld.raeumen(ziel, 3.0)
	var u := smoothstep(0.0, 1.0, (t - KUCHEN) / 4.6)
	_kruemel.position = (Ausguck.MITTE + Vector3(6, 20, -10)).lerp(ziel, u) + Vector3.UP * sin(u * PI) * 6.0
	_kruemel.rotation.y = 1.2 * (1.0 - u)
	if jetzt(KUCHEN + 4.6):
		Klang.spiele("landen", ziel, 0.6, 0.9)
		Klang.spiele("keks_bricht", ziel, 0.7, 0.4)
		_hub.v.y -= 3.0
		for k in 8:
			var w := k * TAU / 8.0
			welt.effekte.zeigen("staub", ziel + Vector3(cos(w) * 2.4, 0.3, sin(w) * 2.4))

func enden() -> void:
	welt.gelaende.luft = 0.0
	Klang.schleife("herz_mutti", 0.0)
	Klang.schleife("herz_rocko", 0.0)
