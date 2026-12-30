class_name Scheinwerfer
extends Node3D
## Stagehand-Sprung: Ein Pfiff mit der Milbenpfeife nach oben, und ein Scheinwerfer sucht einen, findet einen und wird fest.
## In seinem Strahl rutscht man dorthin, wohin man zeigt. Leertaste steigt vorher aus. Gilt in allen Schichten.
## Jeder Rechner bewegt seinen eigenen Spieler, die anderen sehen Lampe und Strahl.

const NACH_OBEN := 0.42               # so steil muss man beim Pfeifen nach oben schauen
const SUCHT_S := 0.75
const PAUSE_S := 1.2
const HOCH := 13.0                    # so hoch hängt die Lampe über einem
const BOGEN := 0.16                   # Anteil des Wegs, um den der Strahl einen anhebt

class Lampe:
	var bild: Node3D
	var kegel: MeshInstance3D
	var licht: SpotLight3D
	var da := 0.0                     # 0 bis 1 eingeblendet
	var an := false
	var ort := Vector3.ZERO
	var seit := 0.0

var welt: Welt
var _lampen: Dictionary = {}          # Spieler -> Lampe
var _t := -1.0                        # eigene Fahrt: Zeit seit dem Pfiff, unter 0 = keine
var _pause := 0.0
var _von := Vector3.ZERO
var _nach := Vector3.INF
var _dauer := 1.0

func _zahlen() -> Dictionary:
	return Ohrwurm.zahlen(Spiel.bal)["scheinwerfer"]

func faehrt() -> bool:
	return _t >= SUCHT_S

## Ein kurzer Pfiff. true = Er galt dem Scheinwerfer, die Milben laufen dann nirgendwohin.
func pfeifen(sp: Spieler) -> bool:
	if not Spiel.frei("scheinwerfer") or sp.blick().y < NACH_OBEN or sp.gebunden or sp.sitzt:
		return false
	if _t < 0.0 and _pause <= 0.0:
		_t = 0.0
		_nach = Vector3.INF
		Klang.spiele_flach("pfiff_triller", 1.15)
		_ruft.rpc(true, sp.ort)
	return true

## Vor dem Laufen gerufen. true = Der Strahl bewegt den Spieler gerade.
func schritt(sp: Spieler, dt: float) -> bool:
	_pause -= dt
	if _t < 0.0:
		return false
	_t += dt
	if _t < SUCHT_S:
		return false
	if _nach == Vector3.INF:
		_los(sp)
	var u := (_t - SUCHT_S) / _dauer
	if u >= 1.0 or sp.steuerung.springen:
		_aussteigen(sp, u < 1.0)
		return false
	var weit := Vector2(_nach.x - _von.x, _nach.z - _von.z).length()
	var p := _von.lerp(_nach, u) + Vector3.UP * sin(u * PI) * clampf(weit * BOGEN, 0.6, 4.0)
	p = welt.hindernisse_weg(p, 0.4, false)
	p = welt.gelaende.begrenzen(p, 0.9)
	p.y = maxf(p.y, welt.standhoehe(p.x, p.z) + 0.15)
	sp.tempo = (p - sp.ort) / maxf(dt, 0.001)
	sp.ort = p
	sp.am_boden = false
	return true

func _los(sp: Spieler) -> void:
	_von = sp.ort
	_nach = ziel(sp)
	_dauer = maxf(0.35, _von.distance_to(_nach) / float(_zahlen()["tempo_m_s"]))
	Klang.spiele_flach("spot_reise")
	sp.kopfstoss(Vector3(0, -1.0, 0))
	if not Spiel.stand.rocko.get("festhalten_gesagt", false):
		Spiel.stand.rocko["festhalten_gesagt"] = true
		welt.hinweis.emit("„Bitte festhalten.“")

## Wohin man zeigt: die Stelle am Boden, höchstens so weit, wie der Strahl reicht. Wer noch nach oben schaut, fliegt geradeaus.
func ziel(sp: Spieler) -> Vector3:
	var weit := float(_zahlen()["reichweite_m"])
	var g := welt.gelaende
	var p := sp.auge()
	var letzter := p
	for k in 100:
		p += sp.blick() * (weit / 100.0)
		if sp.im_nabel() and Vector2(p.x, p.z).length() > Masse.rand - 1.2 or p.y < g.hoehe(p.x, p.z) + 0.1:
			break
		letzter = p
	letzter = g.begrenzen(letzter, 0.9)
	letzter = welt.hindernisse_weg(letzter, 0.5, false)
	return Vector3(letzter.x, welt.standhoehe(letzter.x, letzter.z), letzter.z)

func _aussteigen(sp: Spieler, vorher: bool) -> void:
	_t = -1.0
	_pause = PAUSE_S
	sp.tempo = sp.tempo.limit_length(9.0) * 0.5 + Vector3.UP * (Spieler.SPRUNG if vorher else 0.0)
	sp.steuerung.springen = false
	sp.geschleudert = false
	_ruft.rpc(false, sp.ort)

# ---------- Was alle sehen ----------

@rpc("any_peer", "call_local", "reliable")
func _ruft(ja: bool, o: Vector3) -> void:
	var wer := welt._absender()
	if not o.is_finite():
		return
	if not _lampen.has(wer):
		_lampen[wer] = _bauen()
	var l: Lampe = _lampen[wer]
	l.an = ja
	if ja:
		l.seit = 0.0
		var zur_mitte := Vector3(-o.x, 0, -o.z).limit_length(5.0) if o.y < -10.0 else Vector3(0, 0, -5.0)
		l.ort = o + zur_mitte + Vector3.UP * HOCH

func _bauen() -> Lampe:
	var l := Lampe.new()
	l.bild = Modelle.laden("scheinwerfermilbe")
	var ap := l.bild.find_child("AnimationPlayer", true, false) as AnimationPlayer
	ap.get_animation("schwenken").loop_mode = Animation.LOOP_LINEAR
	ap.play("schwenken")
	var milbe := Modelle.laden("milbe")
	for n: Node3D in milbe.find_children("Hut_*", "Node3D", true, false) + milbe.find_children("Koffer", "Node3D", true, false) + milbe.find_children("Traegt", "Node3D", true, false) + milbe.find_children("Klammer", "Node3D", true, false):
		n.visible = false
	l.bild.find_child("Milbe", true, false).add_child(milbe)
	add_child(l.bild)
	l.kegel = MeshInstance3D.new()
	var m := RockoPlatzhalter.rolle(1.1, 0.42, 1.0, 28)
	m.cap_top = false
	m.cap_bottom = false
	l.kegel.mesh = m
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	s.cull_mode = BaseMaterial3D.CULL_DISABLED
	s.albedo_color = Color(1.0, 0.9, 0.62, 0.10)
	l.kegel.material_override = s
	l.kegel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(l.kegel)
	l.licht = SpotLight3D.new()
	l.licht.light_color = Color("ffe6a8")
	l.licht.spot_range = 30.0
	l.licht.spot_angle = 9.0
	add_child(l.licht)
	return l

func _process(dt: float) -> void:
	for wer: int in _lampen.keys():
		var l: Lampe = _lampen[wer]
		var s: Spieler = welt.spieler.get(wer)
		l.seit += dt
		l.da = move_toward(l.da, 1.0 if l.an and s else 0.0, dt * (5.0 if l.an else 2.0))
		if l.da <= 0.0 or s == null:
			l.bild.queue_free()
			l.kegel.queue_free()
			l.licht.queue_free()
			_lampen.erase(wer)
			continue
		var zu := s.position + Vector3.UP * 0.9
		if l.seit < SUCHT_S: # erst sucht er, dann hat er einen
			var such := 1.0 - smoothstep(0.35, SUCHT_S, l.seit)
			zu += Vector3(sin(l.seit * 13.0), 0, cos(l.seit * 9.0)) * 5.0 * such
		var hin := zu - l.ort
		if l.an and hin.length() > 22.0: # fährt an seiner Schiene mit
			l.ort += hin * (1.0 - 22.0 / hin.length()) * Vector3(1, 0.3, 1)
			hin = zu - l.ort
		l.bild.position = l.ort
		l.bild.basis = Basis.looking_at(-hin.normalized(), Vector3.UP if absf(hin.normalized().y) < 0.98 else Vector3.RIGHT).scaled(Vector3.ONE * maxf(0.01, l.da))
		l.kegel.transform = Transform3D(Basis(Quaternion(Vector3.DOWN, hin.normalized())).scaled_local(Vector3(l.da, hin.length(), l.da)), (zu + l.ort) * 0.5)
		l.licht.position = l.ort
		l.licht.look_at(zu + Vector3(0.01, 0, 0))
		l.licht.light_energy = 11.0 * l.da
