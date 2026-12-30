class_name RockoNachtfahrt
extends Finalebild
## Bild 3: Nachtfahrt. Man sitzt am Nabelrand wie auf einer Fensterbank, der Reißverschluss steht eine Handbreit offen.
## Draußen Regen, Laternen und ein Tunnel mit sechzig Lampen. Es gibt nichts zu tun. Wer will, hält das Glas hoch.

const DAUER := 70.0
const TEMPO := 8.0                    # Meter je Sekunde, dann kommen nie mehr als zwei Lichter in der Sekunde
const TUNNEL := Vector2(165.0, 405.0) # 60 Lampen, alle 4 m eine
const SPALT := 0.30                   # so weit steht die Jacke offen
const REIHE := 23.4                   # vorn am Nabelrand
const MILBEN := 5

var weg := 0.0
var _platz := Vector3.ZERO
var _stoff: ShaderMaterial
var _halter := 0                      # wer das Glas hochhält, 0 = niemand
var _hielt := false
var _hoch := 0.0
var _glas_steht := Vector3.ZERO
var _milben: Array[Node3D] = []
var _kurve := 0.0
var klein := KleinerFussel.new()

func beginnen() -> void:
	f.blende.farbe(Color("0a0d16"), 0.0, 2.5)
	var a: Ausguck = f.ausguck_holen()
	a.jacke(SPALT)
	a.licht(0.30, Color("9fb4ff"))
	a.helligkeit(1.0)
	var n := a.rundbild("muttis_kueche") # nur das Netz, gemalt wird die Straße
	_stoff = ShaderMaterial.new()
	_stoff.shader = preload("res://src/welt/finale/nachtfahrt.gdshader")
	_stoff.set_shader_parameter("haeuser", load("res://assets/texturen/haeuser_nacht.webp"))
	_stoff.set_shader_parameter("rausch", load("res://assets/texturen/rausch3d.res"))
	_stoff.set_shader_parameter("tunnel_ab", TUNNEL.x)
	_stoff.set_shader_parameter("tunnel_bis", TUNNEL.y)
	n.material_override = _stoff
	var x := -2.4 + 1.3 * mein_platz()
	_platz = _boden(x, REIHE) + Vector3.UP * 0.5
	hinsetzen(_platz, Ausguck.MITTE)
	welt.ich.sitzt = true
	for k in MILBEN:
		var m := Modelle.laden("milbe_mittel")
		add_child(m)
		_nackt(m)
		m.position = _boden(3.4 + k * 0.85, REIHE - 0.4 + 0.3 * sin(k * 2.0))
		m.rotation.y = PI
		var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
		ap.play("winken" if k % 2 else "ruhe")
		ap.seek(k * 0.4)
		_milben.append(m)
	add_child(klein)
	klein.muetze_auf(true)
	klein.position = _boden(-4.2, REIHE - 0.2)
	klein.rotation.y = PI
	klein.ruhe("sitzen", 0.0)
	_glas_steht = _boden(-3.3, REIHE - 0.6)
	var g: Wurmglas = f.glas_holen()
	g.global_position = _glas_steht
	g.rotation = Vector3(0, PI, 0)
	g.winkt = 0.0
	g.wurm.miene = "lauschen"

func _boden(x: float, z: float) -> Vector3:
	return Vector3(x, welt.gelaende.hoehe(x, z), z)

static func _nackt(m: Node3D) -> void:
	for was: String in ["Klammer", "Zunge", "Koffer"]:
		var teil := m.find_child(was, true, false) as Node3D
		if teil:
			teil.visible = false
	var huete := m.find_children("Hut_*", "Node3D", true, false)
	for h: Node3D in huete:
		h.visible = h.name.begins_with("Hut_nuss")

func weg_bei(t: float) -> float:
	var bremst := maxf(0.0, t - (DAUER - 7.0)) # vor Muttis Haus wird er langsamer
	return TEMPO * t - TEMPO * bremst * bremst / 14.0

func schritt(dt: float) -> void:
	haltung("sitzen_kante")
	var t := f.t
	weg = weg_bei(t)
	var tempo := (weg_bei(t + 0.1) - weg) * 10.0 / TEMPO
	var drin := smoothstep(TUNNEL.x - 4.0, TUNNEL.x + 6.0, weg) * (1.0 - smoothstep(TUNNEL.y - 6.0, TUNNEL.y + 4.0, weg))
	var mal := 1.0 if Einstellungen.hole("wackeln") else 0.0
	_kurve = 0.05 * sin(t * 0.31) + 0.02 * sin(t * 0.83)
	_stoff.set_shader_parameter("weg", weg)
	_stoff.set_shader_parameter("neigung", _kurve * mal)
	f.ton["moped"] = [0.8 * clampf(tempo * 1.4, 0.0, 1.0), 0.72 + 0.3 * tempo]
	f.ton["regen_strasse"] = [0.75 * (1.0 - drin) * (0.35 + 0.65 * tempo), 1.0]
	f.ton["tunnel"] = [0.8 * drin, 1.0]
	f.ton["wind"] = [0.25 * tempo, 0.9]
	var lampe := pow(maxf(0.0, cos((weg / 4.0) * TAU)), 3.0) # jede Lampe wischt einmal über die Haut
	f.ausguck.licht(lerpf(0.22, 0.24 + 0.22 * lampe, drin), Color("93a9f0").lerp(Color("ffb060"), maxf(drin, 0.35 * pow(maxf(0.0, cos(weg / 10.0 * TAU)), 4.0))))
	welt.gelaende.luft = 0.05 * sin(t * 23.0) * tempo * mal
	welt.ich.ort = _platz
	_glas(dt)
	for k in _milben.size():
		_milben[k].position.y = _boden(_milben[k].position.x, _milben[k].position.z).y + 0.04 * absf(sin(t * 11.5 + k))
	if t > DAUER - 1.6:
		f.blende.farbe(Color("120a06"), 1.0, 1.4)
	if t >= DAUER and Spiel.bin_gastgeber():
		f.weiter()

## Wer E hält, hebt das Glas vor den Spalt, und der Wurm schaut hinaus.
func _glas(dt: float) -> void:
	var h := welt.ich.steuerung.benutzen and (_halter == 0 or _halter == welt.ich.id)
	if h != _hielt:
		_hielt = h
		f.sagen("glas", h)
	var g: Wurmglas = f.glas
	var s: Spieler = welt.spieler.get(_halter)
	_hoch = move_toward(_hoch, 1.0 if s else 0.0, dt * 1.8)
	var oben := _glas_steht
	if s:
		oben = s.auge() + Vector3(0.75, -0.85, -2.1)
		set_meta("oben", oben)
	elif has_meta("oben"):
		oben = get_meta("oben")
	var u := smoothstep(0.0, 1.0, _hoch)
	g.global_position = _glas_steht.lerp(oben, u)
	g.rotation.y = PI + 0.12 * sin(f.t * 0.9)
	g.wurm.miene = "staunen" if _hoch > 0.5 else "lauschen"
	g.winkt = u

func gesagt(wer: int, was: String, wert: Variant) -> void:
	if was != "glas":
		return
	if wert and _halter == 0:
		_halter = wer
		Klang.spiele("wurm_ton_summt_0", f.glas.global_position, 1.2, 0.6)
	elif not wert and _halter == wer:
		_halter = 0

func aufforderung() -> String:
	return "E halten: Dem Ohrwurm die Lichter zeigen" if f.t > 9.0 and f.t < 24.0 and _halter == 0 else ""

func benutzen() -> bool:
	return true

func packen() -> Dictionary:
	return {"halter": _halter}

func auspacken(d: Dictionary) -> void:
	_halter = int(d["halter"])

func enden() -> void:
	welt.ich.sitzt = false
	welt.gelaende.luft = 0.0
