class_name Windhose
extends RefCounted
## Sauger in der Hand und Kreise mit der Maus. Am Boden wickelt sich die Wolle um den Stab (Wolkenzieher, nur fürs Auge),
## in der Luft mit gehaltener Leertaste wird der Schlauch zum Rüssel einer Windhose und holt alles Lose im Umkreis.

const AB_RUNDEN := 0.35
const NACH_S := 0.7                   # so lange dreht sie noch, wenn man aufhört

var sp: Spieler
var kreis := Wolken.Kreis.new()
var bausch := 0.0                     # gezeigte Größe 0 bis 1
var wirbel := 0.0                     # 0 bis 1
var geholt := 0                       # nur zum Messen
var _bild: MeshInstance3D
var _stoff: ShaderMaterial
var _noch := 0.0
var _runden := 0.0
var _dreh := 0.0
var _knaeuel: MeshInstance3D

func _init(s: Spieler) -> void:
	sp = s

func dreht() -> bool:
	return wirbel > 0.02

func schritt(dt: float) -> void:
	var saugt := sp.werkzeug == "sauger" and sp.steuerung.saugen
	var runde_s := float(Wolken.zahlen(Spiel.bal)["wickeln"]["runde_s"])
	kreis.schritt(sp.steuerung.dreh, dt, runde_s)
	var neu := kreis.runden - _runden
	_runden = kreis.runden
	var luft := not sp.am_boden and sp.steuerung.springen_halten and Spiel.frei("windhose") and sp.werkzeug == "sauger"
	if luft and neu > 0.0:
		_noch = minf(NACH_S, _noch + neu * 3.0)
	else:
		_noch = maxf(0.0, _noch - dt)
	wirbel = move_toward(wirbel, 1.0 if luft and _noch > AB_RUNDEN else 0.0, dt / 0.4)
	if wirbel > 0.5:
		geholt += sp.saugen.einholen(sp.ort + Vector3.UP, float(Wolken.zahlen(Spiel.bal)["windhose"]["radius_m"]), 1.0, dt)
	_wirbel_zeigen(dt)
	if Spiel.frei("wolkenzieher"):
		_wickeln(dt, saugt, neu)

func _wickeln(dt: float, saugt: bool, neu: float) -> void:
	if not saugt and sp.tank.menge <= 0.0:
		kreis.leeren()
		_runden = 0.0
	var soll := Wolken.bausch(kreis.runden) * clampf(sp.saugen.fuellung() * 3.0, 0.0, 1.0)
	bausch = lerpf(bausch, soll, 1.0 - exp(-dt * 5.0))
	var laeuft := saugt and neu > 0.0
	_dreh += dt * (TAU / 1.6 if laeuft else 0.5)
	Klang.schleife("wickeln", 0.8 if laeuft and sp.saugen.zieht() else 0.0, 0.9 + 0.25 * bausch)
	if sp.ansicht:
		if _knaeuel == null:
			_knaeuel = WolkenPlatzhalter.woelkchen("WatteNah2", true)
			_knaeuel.layers = 2
		sp.ansicht.vorn_anstecken(_knaeuel)
		_knaeuel.visible = bausch > 0.03 and sp.werkzeug == "sauger"
		_knaeuel.scale = Vector3.ONE * lerpf(0.06, 0.34, bausch)
		_knaeuel.rotation = Vector3(0, 0, _dreh)

## Ein voller Bausch fliegt am Stück: so viel auf einmal, wie im Tank steckt
func am_stueck() -> bool:
	return Spiel.frei("wolkenzieher") and bausch > 0.85

func abgeschossen() -> void:
	Klang.spiele_flach("bausch_fliegt")
	kreis.leeren()
	_runden = 0.0
	bausch = 0.0

func _wirbel_zeigen(dt: float) -> void:
	if wirbel <= 0.0:
		if _bild:
			_bild.visible = false
		return
	if _bild == null:
		_bild = MeshInstance3D.new()
		_bild.mesh = _spirale()
		_stoff = WolkenPlatzhalter.flugstoff(Color(0.92, 0.96, 1.0, 0.16))
		_bild.material_override = _stoff
		_bild.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sp.welt.add_child(_bild)
	_bild.visible = true
	_bild.position = sp.ort + Vector3.UP * 0.6
	_bild.rotation.y += dt * 7.0
	_bild.scale = Vector3(wirbel, 1.0, wirbel)
	_stoff.set_shader_parameter("glut", wirbel)
	Klang.schleife("wind", wirbel, 1.6)

static func _spirale() -> ArrayMesh:
	var alle := ArrayMesh.new()
	for s in 5:
		var p := PackedVector3Array()
		for k in 50:
			var t := k / 49.0
			var a := s * TAU / 5.0 + t * TAU * 1.6
			p.append(Vector3(sin(a), 0, cos(a)) * lerpf(1.6, 8.5, t * t) + Vector3.UP * (1.0 - 7.0 * t))
		alle.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, WolkenPlatzhalter.band(p, 0.5, false).surface_get_arrays(0))
	return alle
