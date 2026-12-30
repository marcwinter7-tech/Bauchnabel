class_name Baeche
extends Node3D
## Gelöster Schlamm läuft als Bach den steilsten Weg hinunter, gräbt eine Rinne und mündet im See.
## Wer Schaum vor die Spitze sprüht, lenkt ihn: Schaum macht den Grund rutschig. Jeder rechnet seine Bäche selbst.

const SCHRITT := 0.5                  # Meter je Wegpunkt
const HOECHSTENS_PUNKTE := 70
const RINNE_TIEF := 0.16
const RINNE_MAX := 0.75               # so tief wird eine Rinne höchstens
const LOCKT := 0.7                    # so viel tiefer wirkt der Grund, wo Schaum liegt
const NACH_S := 2.6                   # so lange läuft ein Bach nach

class Bach:
	var punkte := PackedVector3Array()
	var bild: MeshInstance3D
	var stoff: ShaderMaterial
	var uhr := 0.0                    # bis zum nächsten Wegpunkt
	var ruhe := 0.0                   # Sekunden, seit nichts mehr nachkommt
	var ladung := 0.0                 # Flocken, die noch unterwegs sind
	var breit := 1.0
	var da := false                   # hat den See erreicht
	var trichter := -1                # läuft dicht an diesem vorbei
	var voll := 0.0
	var netz_uhr := 0.0

var see: Schlammsee
var liste: Array[Bach] = []

## Lässt Flocken von einem Ort loslaufen. Läuft dort schon ein Bach, nimmt er sie mit.
func los(ort: Vector3, flocken: float) -> void:
	for b in liste:
		if b.ruhe < NACH_S and b.punkte.size() > 0 and Vector2(b.punkte[0].x - ort.x, b.punkte[0].z - ort.z).length() < 2.5:
			_dazu(b, flocken)
			return
	if liste.size() >= int(Schlamm.zahlen(Spiel.bal)["rinne"]["hoechstens_gleichzeitig"]):
		var nah := liste[0]
		for b in liste:
			if b.punkte[0].distance_to(ort) < nah.punkte[0].distance_to(ort):
				nah = b
		_dazu(nah, flocken)
		return
	var n := Bach.new()
	n.punkte.append(Vector3(ort.x, see.masse.grund(ort.x, ort.z), ort.z))
	n.bild = MeshInstance3D.new()
	n.bild.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.stoff = Look.material("schlamm_bach").duplicate()
	n.bild.material_override = n.stoff
	add_child(n.bild)
	liste.append(n)
	_dazu(n, flocken)

func _dazu(b: Bach, flocken: float) -> void:
	b.ladung += flocken
	b.ruhe = 0.0
	b.breit = clampf(b.breit + flocken * 0.012, 1.0, 2.6)

func laeuft() -> bool:
	return not liste.is_empty()

func _process(dt: float) -> void:
	position.y = see.welt.gelaende.versatz(0, 0) - see.welt.gelaende.luft
	var laut := 0.0
	for i in range(liste.size() - 1, -1, -1):
		var b := liste[i]
		b.ruhe += dt
		b.voll = move_toward(b.voll, 1.0 if b.ruhe < NACH_S else 0.0, dt * 1.2)
		b.stoff.set_shader_parameter("voll", b.voll)
		var tempo := float(Schlamm.zahlen(Spiel.bal)["rinne"]["fliesst_m_je_s"])
		b.uhr -= dt * tempo / SCHRITT
		b.netz_uhr -= dt
		var neu := false
		while b.uhr <= 0.0 and not b.da:
			b.uhr += 1.0
			neu = _weiter(b) or neu
		if (neu and b.netz_uhr <= 0.0 or b.da and b.netz_uhr > -90.0 and b.netz_uhr < 0.0) and b.punkte.size() > 2:
			b.netz_uhr = 0.12 if not b.da else -99.0
			b.bild.mesh = Look.bach_netz(_glatt(b.punkte), b.breit, see.masse.grund)
		if b.da and b.ladung > 0.0:
			see.muenden(b.punkte[-1], b.ladung, b.trichter)
			b.ladung = 0.0
		laut = maxf(laut, b.voll * clampf(1.4 - see.welt.ich.ort.distance_to(b.punkte[-1]) / 16.0, 0.0, 1.0))
		if b.ruhe > NACH_S and b.voll <= 0.0 and b.da:
			b.bild.queue_free()
			liste.remove_at(i)
	Klang.schleife("schlamm_bach", laut)

## Der nächste Wegpunkt: dorthin, wo es am steilsten hinuntergeht. In einer Mulde läuft er zur Mitte weiter.
func _weiter(b: Bach) -> bool:
	var p := b.punkte[-1]
	var m := see.masse
	if m.im_schlamm(p.x, p.z) or b.punkte.size() >= HOECHSTENS_PUNKTE:
		b.da = true
		return true
	var zuletzt := (p - b.punkte[-2]).normalized() if b.punkte.size() > 1 else Vector3.ZERO
	var beste := INF
	var hin := Vector3.ZERO
	for k in 16:
		var a := k * TAU / 16.0
		var r := Vector3(sin(a), 0, cos(a))
		var q := p + r * SCHRITT
		if Vector2(q.x, q.z).length() > Masse.rand - 0.8 or see.im_weg(q):
			continue
		# etwas Trägheit, ein leichter Zug zur Mitte und die Lust auf Schaum
		var note := m.grund(q.x, q.z) - 0.10 * r.dot(zuletzt) + 0.02 * Vector2(q.x, q.z).length() - LOCKT * see.flecken.staerke(q)
		if r.dot(zuletzt) < -0.3:
			continue
		if note < beste:
			beste = note
			hin = q
	if beste == INF:
		b.da = true
		return true
	hin.y = m.grund(hin.x, hin.z)
	b.punkte.append(hin)
	m.graben(hin.x, hin.z, RINNE_TIEF, RINNE_MAX)
	if b.trichter < 0:
		b.trichter = see.trichter_nah(hin)
	return true

## Weiche Kurve mit Punkten alle 12 cm, wie das Netz sie braucht
func _glatt(p: PackedVector3Array) -> PackedVector3Array:
	var aus := PackedVector3Array()
	for i in p.size() - 1:
		var a := p[maxi(i - 1, 0)]
		var d := p[mini(i + 2, p.size() - 1)]
		for k in 4:
			var q := p[i].cubic_interpolate(p[i + 1], a, d, k / 4.0)
			aus.append(Vector3(q.x, see.masse.grund(q.x, q.z) + 0.10, q.z))
	return aus
