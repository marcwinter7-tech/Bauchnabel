class_name Archenbild
extends Finalebild
## Das letzte Bild eines Riesen: Milben und Spieler steigen auf die Arche, dann kommt der größte Nieser.
## Wohin er sie trägt, steht im jeweiligen Bild (bild_sprung.gd, rocko_pfeffer.gd).

const EINSTEIGEN_AB := 9.0
const EINSTEIGEN_BIS := 26.0
const HA := [1.4, 4.0, 7.6]
const STILLE := 11.6
const TSCHI := 12.9

var klein := KleinerFussel.new()
var arche: Node3D
var milben: Array[Node3D] = []
var _ap: AnimationPlayer
var _ort := Vector3.ZERO
var _grund := Basis()
var _an_bord: Dictionary = {}         # Spieler -> Platz
var u := -1.0                         # Uhr ab dem Ablegen
var haelt := false
var ruhig_ab := 16.0                  # bis hierhin wirbelt der Flug einen herum
var _hub := Feder.new(12.0, 3.0)

func _arche_holen() -> void:
	if welt.volk.arche:
		welt.volk.arche.visible = false
		welt.volk.arche.process_mode = Node.PROCESS_MODE_DISABLED
	arche = Modelle.laden("milbenarche")
	add_child(arche)
	(arche.find_child("Fallschirm", true, false) as Node3D).visible = false
	_ap = arche.find_child("AnimationPlayer", true, false)
	_ap.get_animation("schaukeln").loop_mode = Animation.LOOP_LINEAR
	_ap.play("schaukeln")
	var g := welt.gelaende
	var o := Milbenarche.ORT
	_ort = Vector3(o.x, g.hoehe(o.x, o.y) + 0.35, o.y)
	_grund = Basis(Vector3.UP, PI * 0.42)
	welt.haarfeld.raeumen(_ort, 3.0)
	for k in 10:
		var m := Modelle.laden("milbe_mittel")
		add_child(m)
		milben.append(m)
		for was: String in ["Klammer", "Zunge"]:
			var teil := m.find_child(was, true, false) as Node3D
			if teil:
				teil.visible = false
		for h: Node3D in m.find_children("Hut_*", "Node3D", true, false):
			h.visible = h.name.begins_with("Hut_" + ["nuss", "erbse", "zylinder"][k % 3])
	add_child(klein)
	klein.muetze_auf(true)
	klein.ruhe("stehen", 0.0)
	klein.position = _ort + Vector3(3.6, 0, 2.4)

## Wer drückt, steigt ein. Wer trödelt, wird mitgenommen. Sind alle an Bord, legt sie ab.
func _einsteigen() -> void:
	var t := f.t
	if t > EINSTEIGEN_BIS and u < 0.0 and int(t * 2.0) != int(f.vorher * 2.0):
		if not _an_bord.has(welt.ich.id):
			f.sagen("an_bord")
	if u < 0.0 and Spiel.bin_gastgeber() and t > EINSTEIGEN_AB + 2.0 and welt.spieler.keys().all(func(id: int) -> bool: return _an_bord.has(id)):
		f.sagen("ablegen")

## Der Bauch hebt sich mit jedem Ha.
func _luft() -> float:
	if u < 0.0 or u > TSCHI:
		return 0.0
	var l := 0.0
	for k in 3:
		l = maxf(l, [0.6, 1.3, 2.8][k] * smoothstep(0.0, [1.2, 1.9, 3.6][k], u - HA[k]) * (1.0 if k == 2 else 1.0 - smoothstep(1.4, 2.2, u - HA[k])))
	return l

func _jetzt(wann: float, dt: float) -> bool:
	return u >= wann and u - dt < wann

func _platz(k: int) -> Vector3:
	return (arche.find_child("Platz_%02d" % k, true, false) as Node3D).position

## Wo ein Spieler sitzt
func _sitz(k: int) -> Vector3:
	return _platz(k)

func _mitfahren(_dt: float) -> void:
	var ich := welt.ich
	ich.sitzt = true
	ich.ort = arche.transform * (_sitz(_an_bord[ich.id]) + Vector3(0, -0.35, 0)) - Vector3.UP * welt.gelaende.versatz(ich.ort.x, ich.ort.z)
	haelt = ich.steuerung.benutzen and u > HA[0]
	if u > TSCHI: # wer hält, dem bleibt der Blick ruhig, die anderen wirbelt es herum
		var wild := (0.10 if haelt else 0.45) * (1.0 if Einstellungen.hole("wackeln") else 0.2) * (1.0 - smoothstep(ruhig_ab - 0.6, ruhig_ab, u))
		var her := u - TSCHI
		ich.schieflage = Vector3(sin(her * 3.1) * wild * 0.6, 0, sin(her * 2.2) * wild)
		if u < ruhig_ab: # danach darf jeder schauen, wohin er will
			ich.gier = lerp_angle(ich.gier, 0.0, 0.06)
			ich.nick = lerpf(ich.nick, 0.0, 0.05)

func _milben_rennen() -> void:
	for k in milben.size():
		var m := milben[k]
		var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var ab := EINSTEIGEN_AB - 1.0 + k * 0.5
		var x := clampf((f.t - ab) / 3.4, 0.0, 1.0)
		m.visible = f.t > ab
		if not m.visible:
			continue
		var w := 0.6 + k * 0.45
		var von := _ort + Vector3(sin(w) * 11.0, 0, absf(cos(w)) * 9.0 + 2.0)
		var ziel := arche.transform * _platz(4 + k)
		if x < 1.0:
			var p := von.lerp(ziel, x)
			p.y = lerpf(welt.gelaende.hoehe(p.x, p.z) + welt.gelaende.versatz(p.x, p.z), ziel.y, smoothstep(0.82, 1.0, x)) + sin(smoothstep(0.82, 1.0, x) * PI) * 1.2
			m.position = p
			m.rotation = Vector3(0, atan2(ziel.x - von.x, ziel.z - von.z), 0)
			if ap.current_animation != "rennen":
				ap.play("rennen", 0.1)
		else:
			m.transform = arche.transform * Transform3D(Basis(Vector3.UP, k * 1.7), _platz(4 + k))
			var a := "festhalten" if u > HA[1] else "winken" if k % 3 == 0 else "ruhe"
			if ap.current_animation != a:
				ap.play(a, 0.15)

func _klein_an_bord(_dt: float) -> void:
	var x := smoothstep(0.0, 1.0, (f.t - EINSTEIGEN_AB) / 3.0)
	var ziel := arche.transform * _platz(18)
	var von := _ort + Vector3(3.6, 0, 2.4)
	von.y = welt.gelaende.hoehe(von.x, von.z) + welt.gelaende.versatz(von.x, von.z)
	klein.position = von.lerp(ziel, x) + Vector3.UP * sin(x * PI) * 1.4
	if x >= 1.0:
		klein.basis = arche.basis.orthonormalized()
		if klein._ruhe != "sitzen":
			klein.ruhe("sitzen")
	else:
		klein.rotation = Vector3(0, atan2(ziel.x - von.x, ziel.z - von.z), 0)
	if u >= 0.0 and jetzt(EINSTEIGEN_AB + 3.0):
		klein.tut("muetze_richten")

func _nah() -> bool:
	return f.t > EINSTEIGEN_AB and u < 0.0 and not _an_bord.has(welt.ich.id) and welt.ich.ort.distance_to(_ort) < 5.2

func aufforderung() -> String:
	if u < 0.0:
		return "E: Auf die Arche springen" if _nah() else "Zur Arche!" if f.t > EINSTEIGEN_AB and not _an_bord.has(welt.ich.id) else ""
	if u > HA[0] and u < TSCHI:
		return "Gut festhalten …" if haelt else "E halten: FESTHALTEN!"
	return ""

func benutzen() -> bool:
	if _nah():
		f.sagen("an_bord")
		return true
	return u >= 0.0

func gesagt(wer: int, was: String, _wert: Variant) -> void:
	if was == "an_bord" and not _an_bord.has(wer):
		_an_bord[wer] = [1, 14, 15, 3][_an_bord.size() % 4]
		Klang.spiele("springen", _ort, 0.9)
		if wer == welt.ich.id:
			welt.ich.kopfstoss(Vector3(0, -1.6, 0))
			welt.ich.blicke_zu(Hemd.SPALT)
	elif was == "ablegen" and u < 0.0:
		u = 0.0

func packen() -> Dictionary:
	return {"bord": _an_bord, "u": u}

func auspacken(d: Dictionary) -> void:
	_an_bord = d["bord"]
	u = d["u"]

func enden() -> void:
	welt.ich.sitzt = false
	welt.ich.schieflage = Vector3.ZERO
	welt.gelaende.luft = 0.0
	Einstellungen.verstummen(0.0)
