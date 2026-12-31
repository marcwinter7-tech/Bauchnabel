class_name Leuchtmilben
extends Node3D
## Milben mit kleinen Spiegeln laufen dorthin, wo ein Strahl ins Leere geht, und werfen ihn auf den nächsten Kristall.
## Der Gastgeber schickt sie, die anderen sehen sie laufen. Ihr Spiegel zählt für die Strahlen wie jeder andere.

const ZAHL := 6
const TEMPO := 5.5
const REICHT := 1.7                   # so hoch hält sie den Spiegel
const HAND := 0.62                    # Höhe des Spiegels über dem Boden
const AUSSEN := 16.0                 # dahinter steht nur noch die Wand, daran klettern sie
const SUCHT_S := 0.7
const GEDULD_S := 6.0                 # so lange ohne Licht, dann geht sie wieder

class Milbe:
	var ort := Vector3.ZERO
	var ziel := Vector3.ZERO
	var dran := false                 # hält ein Ende, sonst schlendert sie
	var steht := false
	var licht_uhr := 0.0
	var ein := Vector3.FORWARD        # Richtung des Lichts, das sie fängt
	var kristall := -1                # dorthin wirft sie es
	var r := Salzkristalle.Spiegel.new()
	var bild: Node3D
	var ap: AnimationPlayer
	var schild: Node3D
	var gier := 0.0
	var unterwegs := 0.0
	var hoch := 0.0                   # so weit klettert sie an der Wand hinauf

var werk: Lichtwerk
var milben: Array[Milbe] = []
var gefangen := 0                     # Strahlen, für die Tests
var _uhr := 0.0

func aufbauen(w: Lichtwerk) -> void:
	werk = w
	name = "Leuchtmilben"

func _da() -> bool:
	return Spiel.frei("leuchtmilben")

func _bauen() -> void:
	for i in ZAHL:
		var m := Milbe.new()
		var a := TAU * i / ZAHL
		m.ort = _boden(Vector3(sin(a), 0, cos(a)) * 12.0)
		m.ziel = m.ort
		m.bild = Modelle.laden("milbe_mittel")
		m.bild.scale = Vector3.ONE * 1.5
		add_child(m.bild)
		for n: Node in m.bild.find_children("Hut_*", "", true, false) + m.bild.find_children("Koffer", "", true, false) + m.bild.find_children("Klammer", "", true, false):
			(n as Node3D).visible = n.name == "Hut_nuss"
		m.ap = m.bild.find_child("AnimationPlayer", true, false)
		for q: String in ["ruhe", "laufen", "rennen", "tragen"]:
			if m.ap.has_animation(q):
				m.ap.get_animation(q).loop_mode = Animation.LOOP_LINEAR
		m.schild = Modelle.laden("milbenspiegel")
		m.schild.scale = Vector3.ONE * 2.4
		add_child(m.schild)
		m.r.id = -100 - i
		m.r.radius = 0.55
		milben.append(m)

func _boden(p: Vector3) -> Vector3:
	return Vector3(p.x, werk.welt.gelaende.hoehe(p.x, p.z) if Vector2(p.x, p.z).length() < AUSSEN else Look.salz_hoehe(p.x, p.z), p.z)

## Ihre Spiegel, für die Strahlen
func spiegel() -> Array[Salzkristalle.Spiegel]:
	var l: Array[Salzkristalle.Spiegel] = []
	for m in milben:
		if m.dran and m.steht and m.kristall >= 0:
			l.append(m.r)
	return l

## Nach jeder Rechnung: Wer hat noch Licht, wo geht ein neuer Strahl ins Leere?
func beschienen(ps: Array[Lichtwerk.Pointer]) -> void:
	for p in ps:
		for m in milben:
			if p.lauf.spiegel.has(m.r.id):
				m.licht_uhr = 0.0

func _process(dt: float) -> void:
	if not _da():
		return
	if milben.is_empty():
		_bauen()
	_uhr -= dt
	if _uhr <= 0.0:
		_uhr = SUCHT_S
		if Spiel.bin_gastgeber():
			_schicken()
	for i in milben.size():
		_laufen(i, dt)

## Jedes Ende bekommt die nächste freie Milbe. Der Spiegel steht so, dass das Licht auf den nächsten Kristall fällt.
func _schicken() -> void:
	var enden := []                   # [Ort im Strahl, Richtung]
	for p in werk.alle():
		if p.lauf == null:
			continue
		for s: Array in p.lauf.stuecke:
			if int(s[4]) < 0 and p.lauf.leer.has(s[1]) and enden.size() < ZAHL:
				var o := _wo(s[0], s[1])
				if o != Vector3.INF:
					enden.append([o, ((s[1] as Vector3) - s[0]).normalized()])
	for m in milben:
		if m.dran:
			m.licht_uhr += SUCHT_S if m.steht else 0.0
			if m.licht_uhr > GEDULD_S or m.kristall >= 0 and werk.kristalle().raum.hoch[m.kristall] <= 0.05:
				_schick(milben.find(m), Vector3.ZERO, Vector3.ZERO, -1)
	for e: Array in enden:
		var best := -1
		var nah := INF
		var schon := false
		for i in milben.size():
			var m := milben[i]
			schon = schon or m.dran and m.r.mitte.distance_to(e[0]) < 2.5
			var d := m.ort.distance_to(e[0])
			if not m.dran and d < nah:
				nah = d
				best = i
		if best >= 0 and not schon:
			var k := _kristall_fuer(e[0])
			if k >= 0:
				gefangen += 1
				_schick(best, e[0], e[1], k)

## An der Wand klettert sie bis zum Strahl hinauf, davor erreicht sie ihn nur vom Boden aus.
func _wo(a: Vector3, b: Vector3) -> Vector3:
	for f: float in [0.95, 0.85, 0.65, 0.45]:
		var p := a.lerp(b, f)
		var h := p.y - _boden(p).y
		if h > 0.1 and h < (6.0 if Vector2(p.x, p.z).length() > AUSSEN + 1.0 else REICHT) and not werk.kristalle().im_weg(_boden(p), 0.3):
			return p
	return Vector3.INF

func _kristall_fuer(o: Vector3) -> int:
	var r := werk.kristalle().raum
	var best := -1
	var nah := 16.0
	for k in r.fuss.size():
		var d := Vector2(r.mitte[k].x - o.x, r.mitte[k].z - o.z).length()
		if r.hoch[k] > 0.05 and d < nah and d > r.dick[k] + 0.6 and not werk.ziele.has(k):
			nah = d
			best = k
	return best if best >= 0 else Salzkristalle.naechster(r, o)

func _schick(i: int, o: Vector3, ein: Vector3, k: int) -> void:
	_geht.rpc(i, o, ein, k)

@rpc("authority", "call_local", "reliable")
func _geht(i: int, o: Vector3, ein: Vector3, k: int) -> void:
	if i < 0 or i >= milben.size() or k >= werk.kristalle().liste.size():
		return
	var m := milben[i]
	m.dran = k >= 0
	m.steht = false
	m.unterwegs = 0.0
	m.licht_uhr = 0.0
	m.kristall = k
	if m.dran:
		var r := werk.kristalle().raum
		var hin := (r.mitte[k] + Vector3.UP * clampf(r.hoch[k] * 0.4, 0.3, 2.0) - o).normalized()
		m.ein = ein
		m.r.mitte = o
		m.r.normale = (hin - ein).normalized()
		m.ziel = _boden(o)
		m.hoch = maxf(0.0, o.y - m.ziel.y - REICHT)
	else:
		m.hoch = 0.0
		var a := randf() * TAU
		m.ziel = _boden(Vector3(sin(a), 0, cos(a)) * randf_range(8.0, 15.0))

func _laufen(i: int, dt: float) -> void:
	var m := milben[i]
	var weg := Vector3(m.ziel.x - m.ort.x, 0, m.ziel.z - m.ort.z)
	var geht := weg.length() > 0.15
	if geht:
		var tempo := TEMPO if m.dran else TEMPO * 0.35
		var neu := m.ort + weg.limit_length(tempo * dt)
		m.unterwegs += dt
		if m.unterwegs < 14.0 and not werk.kristalle().im_weg(m.ort, 0.25): # wer eingeklemmt ist, schlüpft hindurch
			for w in 9: # am Kristall vorbei, immer auf derselben Seite herum
				neu = m.ort + weg.limit_length(tempo * dt).rotated(Vector3.UP, w * 0.35 * (1.0 if i % 2 else -1.0))
				if not werk.kristalle().im_weg(neu, 0.3) and Vector2(neu.x, neu.z).length() < 17.8:
					break
		m.ort = _boden(neu)
		if weg.length() < 0.8 and m.dran: # das letzte Stück ohne Umweg
			m.ort = m.ort.move_toward(m.ziel, tempo * dt)
		m.gier = lerp_angle(m.gier, atan2(weg.x, weg.z), 1.0 - exp(-dt * 9.0))
	elif m.dran and not m.steht:
		m.steht = true
		Klang.spiele("spiegel_rastet", m.ort, 1.5, 0.5)
	if m.steht:
		m.gier = lerp_angle(m.gier, atan2(m.r.normale.x, m.r.normale.z), 1.0 - exp(-dt * 9.0))
	var anim := ("rennen" if m.dran else "laufen") if geht else "ruhe"
	if m.ap.current_animation != anim:
		Nachlauf.spiele(m.ap, anim, 0.15)
	m.bild.position = m.bild.position.lerp(m.ort + Vector3.UP * m.hoch * smoothstep(2.5, 0.0, weg.length()), 1.0 - exp(-dt * 12.0))
	m.bild.rotation.y = m.gier
	var vor := Vector3(sin(m.gier), 0, cos(m.gier))
	if m.steht: # hebt ihn genau in den Strahl
		var n := m.r.normale
		var quer := Vector3.UP.cross(n).normalized() if absf(n.y) < 0.98 else Vector3.RIGHT
		m.schild.transform = Transform3D(Basis(quer, n.cross(quer).normalized(), n).scaled(Vector3.ONE * 2.4), m.schild.position.lerp(m.r.mitte, 1.0 - exp(-dt * 8.0)))
	else:
		m.schild.transform = Transform3D(Basis(Vector3.UP, m.gier).scaled(Vector3.ONE * 2.4), m.bild.position + Vector3.UP * HAND + vor * 0.35)

func packen() -> Array:
	return milben.map(func(m: Milbe) -> Array: return [m.dran, m.r.mitte, m.ein, m.kristall])
