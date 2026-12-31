class_name Saugmobil
extends Fahrzeug
## Saugmobil: Seifenschale auf Garnrollen mit großem Rüssel. Fährt über alles und schwimmt mit aufgeblasenen Reifen.
## Wer lenkt, saugt mit dem Rüssel alles vor dem Wagen auf, ohne zu zielen. Die anderen haben jeder einen Schlauch.

const RAD := 0.44
const RUESSEL_WEIT := 1.25            # so viel weiter als der Sauger zu Fuß

const NEIGT_HOECHSTENS := 0.28        # rund 16 Grad, sonst sieht er umgekippt aus

var _steil := 0.0                     # so steil ist der Hang wirklich
var _hebt := 0.0
var _rad_hub: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _rad_ruhe: Array[Vector3] = []
var _fahrer: Node3D
var _raeder: Array[Node3D] = []
var _rollt := 0.0
var _fuellung: Array[Node3D] = []
var _zeigt := -1
var _reifen_auf := false
var _reifen: Node3D
var _luft := 0.0                      # Reifen: 0 schlaff, 1 aufgeblasen
var _lenkt := 0.0
var _rad: Node3D

func kauf() -> String: return "saugmobil"
func modell() -> String: return "saugmobil"
func anrede() -> String: return "E: Ins Saugmobil steigen"
func plaetze() -> int: return 4
func breite() -> float: return 1.9
func abstand() -> float: return -0.9
func erklaerung() -> String: return "W und S fahren, A und D lenken. Linke Maustaste: Der Rüssel nimmt alles vor dem Wagen. E steigt aus."

func _gebaut() -> void:
	for a: String in ["ruhe", "benutzen"]:
		ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	for k in 4:
		_raeder.append(bild.find_child("Rad_%d" % (k + 1), true, false))
		_rad_ruhe.append(_im_modell(_raeder[k]))
	for i in 24:
		var f := bild.find_child("Fuellung_%02d" % i, true, false) as Node3D
		if f:
			_fuellung.append(f)
	_reifen = bild.find_child("Reifen", true, false)
	_reifen.scale = Vector3.ONE * 0.01
	_rad = bild.find_child("Lenkrad", true, false)
	for n: String in ["Licht_1", "Licht_2"]:
		var l := SpotLight3D.new()
		l.light_color = Color("ffe0a8")
		l.light_energy = 3.0
		l.spot_range = 16.0
		l.spot_angle = 34.0
		l.rotation.x = -0.22
		(bild.find_child(n, true, false) as Node3D).add_child(l)
	ap.play("ruhe")

## Wer selbst lenkt, sieht sich von hinten am Steuer sitzen.
func _fahrer_zeigen() -> void:
	var ich := welt.ich
	var zeigen := mein_platz() == 0 and ich.werkzeug == "sauger"
	if zeigen != ich.verfolger:
		ich.verfolger = zeigen
	if zeigen and _fahrer == null:
		_fahrer = Modelle.laden("mitspieler")
		(_fahrer.find_child("Helm", true, false) as MeshInstance3D).material_override = Look.stoff(Mitspieler.HELME[maxi(0, Netz.mitspieler.find(ich.id)) % Mitspieler.HELME.size()])
		bild.add_child(_fahrer)
		_fahrer.position = _im_modell(_sitzorte[0]) - Vector3.UP * SITZHOEHE
		var fa := _fahrer.find_child("AnimationPlayer", true, false) as AnimationPlayer
		fa.get_animation("ruhe").loop_mode = Animation.LOOP_LINEAR
		fa.play("ruhe")
	if _fahrer:
		_fahrer.visible = zeigen

## Jedes Rad federt auf seinen eigenen Boden, denn der Wagen selbst neigt sich nur leicht.
func _federn(dt: float) -> void:
	var f := 1.0 - exp(-dt * 16.0)
	var hoch := 0.0
	var steht := 1.0 - _luft
	for k in _raeder.size():
		var am_ort := neigung * Vector3(_rad_ruhe[k].x, 0, _rad_ruhe[k].z)
		var luecke := _hoehe(ort + am_ort) - (ort.y + am_ort.y)
		hoch = maxf(hoch, luecke - 0.12)
		_rad_hub[k] = lerpf(_rad_hub[k], clampf(luecke - _hebt, -0.5, 0.16) * steht, f)
		_raeder[k].position = _raeder[k].get_parent_node_3d().global_transform.affine_inverse() * (bild.global_transform * (_rad_ruhe[k] + Vector3.UP * _rad_hub[k]))
	_hebt = lerpf(_hebt, minf(hoch, 0.7) * steht, f)

func _schwimmt(p: Vector3) -> bool:
	return welt.schichtwelt.see != null and welt.schichtwelt.see.masse.im_schlamm(p.x, p.z)

func _tief() -> float:
	return -0.3 * _luft + _hebt

func _fahren(dt: float) -> void:
	var st := welt.ich.steuerung
	var g := welt.gelaende
	var hoechst := float(Schlamm.zahlen(Spiel.bal)["saugmobil"]["tempo_m_s"])
	var nass := _schwimmt(ort)
	if nass:
		hoechst *= 0.8
	var gas := st.laufen.y
	var vorn := Vector3(-sin(gier), 0, -cos(gier))
	var fahrt := tempo.dot(vorn)
	_lenkt = move_toward(_lenkt, -st.laufen.x, dt * 4.0)
	# lenkt wie ein Wagen, dreht aber auch auf der Stelle, damit man nie festhängt
	_dreh = lerpf(_dreh, _lenkt * (0.9 + minf(absf(fahrt), 6.0) * 0.16) * (-1.0 if fahrt < -1.0 else 1.0), 1.0 - exp(-dt * 8.0))
	gier = wrapf(gier + _dreh * dt, -PI, PI)
	var hang := g.normale(ort.x, ort.z)
	if not nass:
		tempo += Vector3(hang.x, 0, hang.z) * (5.0 + 30.0 * smoothstep(0.45, 0.9, _steil)) * dt # wo es zu steil wird, rutscht er wieder hinunter
	var neu := _gleiten(dt, gas * (17.0 if gas > 0.0 else 12.0), 2.2 if nass else 6.0, 0.9 if absf(gas) > 0.1 else 2.2, hoechst)
	var boden := _hoehe(neu)
	if neu.y > boden + 0.05: # über eine Kante gesprungen
		tempo.y -= 20.0 * dt
		neu.y = maxf(boden, ort.y + tempo.y * dt)
		if neu.y <= boden and tempo.y < -5.0:
			_stoss.rpc(neu, -tempo.y * 0.7)
	else:
		neu.y = lerpf(ort.y, boden, 1.0 - exp(-dt * 14.0))
		tempo.y = 0.0
	ort = neu
	var n := _mittlere_normale(vorn) if not nass else Vector3.UP
	_steil = lerpf(_steil, n.angle_to(Vector3.UP), 1.0 - exp(-dt * 8.0))
	if n.angle_to(Vector3.UP) > NEIGT_HOECHSTENS:
		n = Vector3.UP.slerp(n, NEIGT_HOECHSTENS / n.angle_to(Vector3.UP))
	var soll := Basis.looking_at((vorn - n * vorn.dot(n)).normalized(), n) * Basis(Vector3.BACK, _dreh * minf(absf(fahrt), 8.0) * -0.012) * Basis(Vector3.RIGHT, clampf(gas * 0.04, -0.05, 0.05))
	neigung = neigung.orthonormalized().slerp(soll.orthonormalized(), 1.0 - exp(-dt * 8.0))

## Vier Räder tasten den Boden ab, sonst zappelt der Wagen auf jedem Krümel.
func _mittlere_normale(vorn: Vector3) -> Vector3:
	var quer := vorn.cross(Vector3.UP)
	var h: Array[float] = []
	for k in 4:
		var p := ort + vorn * (1.4 if k < 2 else -1.4) + quer * (-1.0 if k % 2 == 0 else 1.0)
		h.append(_hoehe(p))
	var a := vorn * 2.8 + Vector3.UP * ((h[0] + h[1] - h[2] - h[3]) * 0.5)
	var b := quer * 2.0 + Vector3.UP * ((h[1] + h[3] - h[0] - h[2]) * 0.5)
	return b.cross(a).normalized()

func _bewegt(dt: float) -> void:
	var vorn := Vector3(-sin(gier), 0, -cos(gier))
	_rollt += tempo.dot(vorn) * dt / RAD
	for r in _raeder:
		r.rotation.x = -_rollt
	_federn(dt)
	_fahrer_zeigen()
	_rad.rotation.z = lerpf(_rad.rotation.z, _lenkt * 1.6, minf(1.0, dt * 8.0))
	var nass := _schwimmt(ort)
	if nass != _reifen_auf:
		_reifen_auf = nass
		Klang.spiele("reifen_auf" if nass else "reifen_ab", ort)
	_luft = move_toward(_luft, 1.0 if nass else 0.0, dt / 0.7)
	var t := _luft
	_reifen.scale = Vector3.ONE * maxf(0.01, t * (1.0 + 0.25 * sin(t * PI)))
	var fahrer: Spieler = welt.spieler.get(sitze[0])
	var saugt := fahrer != null and (fahrer.saugen.an if fahrer.lokal else fahrer.figur.arbeitet)
	var soll := "benutzen" if saugt else "ruhe"
	if ap.current_animation not in ["anwerfen", "stoss"] or not ap.is_playing():
		if ap.current_animation != soll:
			Nachlauf.spiele(ap, soll, 0.3)
	var weit := ort.distance_to(welt.ich.ort)
	Klang.schleife("mobil_motor", (0.35 + 0.65 * clampf(tempo.length() / 9.0, 0.0, 1.0)) * clampf(1.0 - weit / 28.0, 0.0, 1.0) if besetzt() else 0.0, 0.8 + tempo.length() * 0.045 + (0.12 if saugt else 0.0))
	if mein_platz() >= 0 and not welt.ich.gefuehrt.is_valid(): # am Lenkrad braucht man die Hände
		welt.ich.ansicht.visible = mein_platz() != 0 or welt.ich.werkzeug != "sauger"
	if fahrer and fahrer.lokal:
		var voll := ceili(fahrer.saugen.fuellung() * _fuellung.size() - 0.01)
		if voll != _zeigt:
			_zeigt = voll
			for i in _fuellung.size():
				_fuellung[i].visible = i < voll
	if tempo.length() > 6.0 and randf() < dt * 8.0:
		welt.effekte.zeigen("schlammspritzer" if nass else "staub", ort - vorn * 1.8 + Vector3.UP * 0.2)

func _eingestiegen(platz: int) -> void:
	super(platz)
	if platz == 0:
		if mein_platz() == 0:
			welt.ich.werkzeug_waehlen(1)
		ap.play("anwerfen")
		Klang.spiele("mobil_hupe", ort)

func schuss() -> void:
	ap.play("stoss")

func _aufprall(p: Vector3, wucht: float) -> void:
	welt.effekte.zeigen("schlammspritzer" if _schwimmt(ort) else "staub", p)
	Klang.spiele("boot_rammt", p, 0.7, clampf(wucht * 0.07, 0.15, 0.7))

## Der große Rüssel: Ort und Richtung in Ruhehöhe
func ruessel() -> Dictionary:
	var m := bild.find_child("Muendung_1", true, false) as Node3D
	return {"ort": m.global_position - Vector3.UP * welt.gelaende.versatz(ort.x, ort.z), "richtung": -neigung.z}

func auswurf() -> Vector3:
	return (bild.find_child("Auswurf", true, false) as Node3D).global_position - Vector3.UP * welt.gelaende.versatz(ort.x, ort.z)

func _exit_tree() -> void:
	Klang.schleife("mobil_motor", 0.0)
