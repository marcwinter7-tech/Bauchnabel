class_name Kristallsegel
extends Node3D
## Kristallsegel: in der Luft Leertaste halten. Ist die Kaugummiblase verbraucht, klappt am Rucksack ein Segel aus Salz auf.
## Über Kristallen, in denen Licht ist, steigt warme Luft. Der Schatten des Segels ist ein Regenbogen am Boden.
## Hängt an jedem Spieler, den man sieht, auch am eigenen.

const AB_S := 0.35                    # so lange muss man schon in der Luft sein
const WARM_M := 2.6                   # so weit neben einem Kristall trägt die Luft noch
const HOCH_M := 9.0                   # und so hoch über ihm

var sp: Spieler
var auf := false
var luft_s := 0.0                     # insgesamt geflogen, für Hinweis und automatischen Spieler
var warm := false
var _druck := 0.0
var _modell: Node3D
var _ap: AnimationPlayer
var _zeigt := false
var _offen := 0.0                    # 0 = weg, 1 = ganz da
var _bogen: MeshInstance3D

## Im Laufen: true = das Segel trägt, Fallen und Lenken übernimmt es.
func schritt(dt: float) -> bool:
	_druck = 0.0 if sp.steuerung.springen else _druck + dt
	var will := Spiel.frei("kristallsegel") and sp.steuerung.springen_halten and not sp.am_boden and not sp.kleben.haelt and sp.kleben.blase <= 0.0
	if auf:
		auf = will
	elif will and sp._luftzeit > AB_S and sp.tempo.y < 0.5 and _druck > 0.12 and not (Spiel.frei("blasenflug") and sp.kleben._blase_voll >= 1.0):
		auf = true
		Klang.spiele_flach("segel_auf")
	if not auf:
		warm = false
		return false
	luft_s += dt
	var z: Dictionary = Salzkristalle.zahlen(Spiel.bal)["segel"]
	warm = _warm()
	sp.geschleudert = false
	sp.tempo.y = lerpf(sp.tempo.y, float(z["aufwind_m_s"]) if warm else -float(z["sinkt_m_s"]), 1.0 - exp(-dt * (2.5 if warm else 5.0)))
	var soll := Vector3(-sin(sp.gier), 0, -cos(sp.gier)) * float(z["tempo_m_s"])
	if sp.laufwunsch.length_squared() > 0.05:
		soll = soll.lerp(sp.laufwunsch * float(z["tempo_m_s"]), 0.7)
	if sp.steuerung.laufen.y < -0.1:
		soll *= 0.3
	var flach := Vector3(sp.tempo.x, 0, sp.tempo.z).lerp(soll, 1.0 - exp(-dt * 2.2))
	sp.tempo = Vector3(flach.x, sp.tempo.y, flach.z)
	return true

func _warm() -> bool:
	var sw := sp.welt.schichtwelt
	if sw == null or not sw.licht:
		return false
	var r := (sw.brocken as Kristalle).raum
	for k: int in sw.licht.ziele:
		var o := r.mitte[k]
		var oben := o.y + r.hoch[k]
		if r.hoch[k] > 0.05 and sp.ort.y < oben + HOCH_M and Vector2(o.x - sp.ort.x, o.z - sp.ort.z).length() < r.dick[k] + WARM_M:
			return true
	return false

func _process(dt: float) -> void:
	var an := auf if sp.lokal else sp.figur.segelt
	if sp.lokal:
		Klang.schleife("segel", clampf(sp.tempo.length() / 13.0, 0.2, 1.0) if auf else 0.0, 0.9 + sp.tempo.length() * 0.014 + 0.12 * float(warm))
	rotation.y = sp.gier
	if an != _zeigt:
		_zeigt = an
		_umschalten(an)
	if _modell == null:
		return
	_offen = move_toward(_offen, float(an), dt / 0.3)
	_modell.visible = _offen > 0.0 # faltet sich zusammen und schlüpft dabei in den Rucksack
	_modell.scale = Vector3.ONE * lerpf(0.12, 1.0, smoothstep(0.0, 0.45, _offen))
	_bogen.visible = _offen > 0.0
	if _bogen.visible:
		_schatten(dt)

func _umschalten(an: bool) -> void:
	if _modell == null:
		_modell = Modelle.laden("kristallsegel")
		add_child(_modell)
		_ap = _modell.find_child("AnimationPlayer", true, false)
		_ap.get_animation("gleiten").loop_mode = Animation.LOOP_LINEAR
		_modell.position = Vector3(0, 2.8, -0.95) if sp.lokal else Vector3(0, 1.45, 0.25) # man selbst sieht die Flügel links und rechts über sich
		_bogen_bauen()
	if an:
		_ap.play("oeffnen")
		_ap.queue("gleiten")
	else:
		_ap.play("schliessen")

func _bogen_bauen() -> void:
	_bogen = MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(3.6, 1.8)
	_bogen.mesh = q
	var m := ShaderMaterial.new()
	m.shader = preload("res://src/welt/segelschatten.gdshader")
	_bogen.material_override = m
	_bogen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bogen.top_level = true
	add_child(_bogen)

func _schatten(_dt: float) -> void:
	var o := sp.ort
	var b := sp.welt.gelaende.hoehe(o.x, o.z)
	_bogen.global_transform = Transform3D(Basis(Vector3.UP, sp.gier), Vector3(o.x, b + 0.16, o.z))
	_bogen.set_instance_shader_parameter("kraft", clampf(1.2 - (o.y - b) / 26.0, 0.25, 1.0) * _offen)
