class_name Sprayfackel
extends RefCounted
## Haarspray-Fackel: linke Taste halten, eine neun Meter lange, pinke Flamme. Sie springt auf die Nachbarhaare über.
## Wer zu nah steht, hat Ruß im Visier. Selbst schuld.

const TAKT_S := 0.15
const ZU_NAH := 2.1
const RUSS_NACH_S := 1.4
const DICK := 1.7

var sp: Spieler
var an := false
var ziel := -1
var flamme: Node3D
var _halter: Node3D
var _schein: OmniLight3D
var _glut := 0.0                      # 0 bis 1, fährt beim Anzünden hoch
var _uhr := 0.0
var _puffer := 0.0
var _nah := 0.0
var _russ := 0.0

func _init(s: Spieler) -> void:
	sp = s

func schritt(dt: float) -> void:
	var w := sp.welt.schichtwelt.brocken as Stachelwald if sp.welt.schichtwelt else null
	var dran := sp.werkzeug == "sprayfackel" and w != null
	var war := an
	an = dran and sp.steuerung.saugen
	if an != war:
		Klang.spiele_flach("spray_schuettelt" if an else "spray_aus", 1.0, 0.6)
	Klang.schleife("spray_flamme", 1.0 if an else 0.0)
	_flamme_zeigen(dt)
	_russ = maxf(0.0, _russ - dt)
	var weit := float(Haarspray.zahlen(Spiel.bal)["fackel"]["reichweite_m"])
	ziel = w.im_blick(sp.auge(), sp.blick(), weit) if dran else -1
	if not an:
		_nah = 0.0
		return
	_puffer += Spiel.wert("loesekraft") * float(Spiel.bal.roh["rechenmodell"]["loese_je_kraft"]) * dt * sp.welt.takt.arbeit_mal()
	_uhr -= dt
	if _uhr <= 0.0:
		if ziel >= 0:
			sp.welt.schichtwelt.haarspray.feuer_melden(ziel, _puffer)
		_uhr = TAKT_S
		_puffer = 0.0
	var da := ziel >= 0 and Vector2(w.liste[ziel].x - sp.ort.x, w.liste[ziel].z - sp.ort.z).length() < ZU_NAH
	_nah = _nah + dt if da else 0.0
	if _nah > RUSS_NACH_S and _russ <= 0.0:
		_russ = Russblende.DAUER + 20.0
		sp.welt.verrusst.emit()

func _flamme_zeigen(dt: float) -> void:
	_glut = move_toward(_glut, 1.0 if an else 0.0, dt / (0.18 if an else 0.25))
	if flamme == null:
		if not an:
			return
		_halter = Node3D.new()
		sp.welt.add_child(_halter)
		flamme = Look.sprayflamme_bauen(_halter, float(Haarspray.zahlen(Spiel.bal)["fackel"]["reichweite_m"]))
		_schein = OmniLight3D.new()
		_schein.light_color = Color("ff5fa8")
		_schein.omni_range = 9.0
		_halter.add_child(_schein)
	var weit := float(Haarspray.zahlen(Spiel.bal)["fackel"]["reichweite_m"])
	var o: Vector3 = sp.muendung()["ort"]
	o.y += sp.welt.gelaende.versatz(o.x, o.z)
	var hin := sp.blick()
	# Man schaut der Länge nach hindurch, darum ist sie dicker als von der Seite gemalt
	_halter.global_transform = Transform3D(Basis.looking_at(hin, Vector3.UP if absf(hin.y) < 0.95 else Vector3.RIGHT), o)
	flamme.scale = Vector3(DICK, DICK, 1.0)
	var frei := weit
	var w := sp.welt.schichtwelt.brocken as Stachelwald if sp.welt.schichtwelt else null
	if w and ziel >= 0:
		frei = Vector2(w.liste[ziel].x - o.x, w.liste[ziel].z - o.z).length() / maxf(0.2, Vector2(hin.x, hin.z).length())
	if hin.y < -0.02: # bis zum Lackboden
		frei = minf(frei, (o.y - sp.welt.standhoehe(o.x, o.z)) / -hin.y)
	_schein.position.z = -frei * 0.7
	_schein.light_energy = 2.6 * _glut * randf_range(0.85, 1.1)
	Look.sprayflamme_setzen(flamme, _glut, clampf(frei / weit, 0.05, 1.0), 1.0 if frei < weit else 0.0)
