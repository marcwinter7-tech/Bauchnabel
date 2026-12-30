class_name Sternenbahn
extends Node3D
## Milben im All: die Milchstraßenbahn mit Schienen von Planet zu Planet und Raketen aus Hustensaftkappen, dazu der Sonnenofen mit
## seinen Sternbildern und das Netz über der Mühle. Wie viel die Milben schaffen, rechnet milbenvolk.gd, hier sieht man es.

const HALTE := 6
const WAGEN := 3
const TEMPO := 9.0
const RAKETEN := 2
const RUNDE_S := 38.0
const COUNT_S := 3.6
const FLUG_S := 26.0
const BILDER := {                      # Punkte und Linien, je Werkzeug eines
	"feder": [[0, -1], [0.1, -0.3], [0.5, 0.3], [0.35, 1.0], [-0.3, 0.7], [-0.25, 0.1], [0.1, -0.3]],
	"rasierer": [[0, -1.1], [0, 0.2], [-0.7, 0.4], [-0.7, 0.8], [0.7, 0.8], [0.7, 0.4], [0, 0.2]],
	"schere": [[-0.5, -0.9], [-0.1, -0.5], [0.5, 1.0], [0, 0], [-0.5, 1.0], [0.1, -0.5], [0.5, -0.9]],
	"sauger": [[-0.9, -0.3], [-0.3, -0.6], [0.2, -0.3], [0.2, 0.3], [0.9, 0.8], [1.0, 0.4], [0.2, 0.0]],
	"hammer": [[0, -1.1], [0, 0.4], [-0.7, 0.4], [-0.7, 0.9], [0.7, 0.9], [0.9, 0.6], [0.7, 0.4], [0, 0.4]],
	"harke": [[0, -1.1], [0, 0.4], [-0.7, 0.5], [-0.75, 1.0], [-0.7, 0.5], [0, 0.45], [0, 1.0], [0, 0.45], [0.7, 0.5], [0.75, 1.0]],
	"pfeife": [[-0.9, 0.5], [-0.1, 0.5], [0.3, 0.8], [0.8, 0.4], [0.7, -0.4], [0, -0.5], [-0.1, 0.1], [-0.9, 0.1], [-0.9, 0.5]],
	"schwerkraftlasso": [[-0.6, -1.0], [-0.2, -0.4], [0, 0.1], [-0.6, 0.5], [-0.3, 1.0], [0.4, 1.0], [0.7, 0.5], [0, 0.1]],
	"stiefel": [[-0.4, 1.0], [-0.4, -0.4], [-0.5, -0.9], [0.9, -0.9], [0.8, -0.5], [0.2, -0.2], [0.2, 1.0], [-0.4, 1.0]],
	"milbe": [[-0.6, -0.6], [-0.7, 0.1], [-0.3, 0.6], [0.3, 0.6], [0.7, 0.1], [0.6, -0.6], [0, -0.8], [-0.6, -0.6]],
}

class Rakete:
	var bild: Node3D
	var milbe: Node3D
	var t := 0.0
	var ziel := -1
	var zu := Vector3.ZERO
	var zaehlt := 0

var welt: Welt
var raum: Sternenraum
var _halte := PackedInt32Array()       # Planeten, an denen sie hält
var _punkte := PackedVector3Array()
var _schiene: MeshInstance3D
var _schienenstoff: ShaderMaterial
var _wagen: Array[Node3D] = []
var _weg := 0.0
var _neu := 0.0
var _halt := -1
var _raketen: Array[Rakete] = []
var _ofen: Node3D
var _netz: Node3D
var _sternbilder: MeshInstance3D
var _bilder_da := 0
var _bild_uhr := 0.0
var _funke: MeshInstance3D
var _funke_t := -1.0
var _schnuppe := 6.0
var _benutzt := {}
var _zaehl_uhr := 0.0
var _uhr := 0.0

func aufbauen(w: Welt, r: Sternenraum) -> void:
	welt = w
	raum = r
	name = "Sternenbahn"

func _process(dt: float) -> void:
	_uhr += dt
	_zaehlen(dt)
	if not raum.drin:
		return
	if Spiel.frei("milchstrassenbahn"):
		_bahn(dt)
	if Spiel.frei("raumfahrt"):
		_fliegen(dt)
	_ofen_heizt(dt)
	_netz_faengt(dt)

# ---------- Milchstraßenbahn ----------

## Der Planet unter der Schiene ist weg: Sie macht einen Bogen
func planet_weg(k: int, o: Vector3) -> void:
	if k in _halte:
		_neu = 0.0
	if Spiel.frei("raumfahrt") and raum.drin:
		for r in _raketen:
			if r.ziel == k:
				r.zu = o

func _legen() -> void:
	var war := _halte.duplicate()
	_halte.clear()
	var mitte := Sternenraum.MITTE
	var l := []
	for k in raum.planeten.liste.size():
		if raum.planeten.liste[k].frei and raum.planeten.planet(k).halter.is_empty():
			var o := raum.planeten.ort(k) - mitte
			if o.length() < 38.0:
				l.append([atan2(o.x, o.z), k, o])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for q in HALTE: # rundherum verteilt
		var soll := -PI + TAU * (q + 0.5) / HALTE
		var best := -1
		var note := 0.6
		for e: Array in l:
			var d := absf(wrapf(e[0] - soll, -PI, PI)) + absf((e[2] as Vector3).y) * 0.012 - (0.25 if e[1] in war else 0.0)
			if d < note and e[1] not in _halte:
				note = d
				best = e[1]
		if best >= 0:
			_halte.append(best)
	_punkte.clear()
	var stuetzen := [welt.fusselfeld.trichter[1] + Vector3(0, 2.2, 5.0) if welt.fusselfeld.trichter.size() > 1 else mitte + Vector3(0, 4, 5)]
	for k in _halte:
		var o := raum.planeten.ort(k)
		var raus := (o - mitte).normalized()
		stuetzen.append(o - raus * (raum.planeten.groesse(raum.planeten.liste[k]) + 0.9) + Vector3.UP * 0.4)
	var n := stuetzen.size()
	if n < 3:
		return
	for i in n:
		for q in 14:
			var p: Vector3 = (stuetzen[i] as Vector3).cubic_interpolate(stuetzen[(i + 1) % n], stuetzen[posmod(i - 1, n)], stuetzen[(i + 2) % n], q / 14.0)
			_punkte.append(raum.planeten.schieben(p, 0.7))
	_punkte.append(_punkte[0])
	_schienen_bauen()

func _schienen_bauen() -> void:
	if _schiene == null:
		_schiene = MeshInstance3D.new()
		_schiene.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_schiene)
	var im := SurfaceTool.new()
	im.begin(Mesh.PRIMITIVE_TRIANGLES)
	var netz := func(a: Vector3, b: Vector3, oben: Vector3, breit: float, hoch: float) -> void:
		var z := (b - a).normalized()
		var x := oben.cross(z).normalized() * breit
		var y := z.cross(x).normalized() * hoch
		var e := [a - x - y, a + x - y, a + x + y, a - x + y, b - x - y, b + x - y, b + x + y, b - x + y]
		for f: Array in [[0, 3, 7, 4], [1, 5, 6, 2], [3, 2, 6, 7], [0, 4, 5, 1]]:
			var nn: Vector3 = ((e[f[2]] - e[f[0]]) as Vector3).cross(e[f[1]] - e[f[0]]).normalized()
			for i: int in [0, 1, 2, 0, 2, 3]:
				im.set_normal(nn)
				im.add_vertex(e[f[i]])
	for i in _punkte.size() - 1:
		var a := _punkte[i]
		var b := _punkte[i + 1]
		if a.distance_to(b) < 0.05:
			continue
		var z := (b - a).normalized()
		var x := Vector3.UP.cross(z).normalized() * 0.42
		for s: float in [-1.0, 1.0]:
			netz.call(a + x * s, b + x * s, Vector3.UP, 0.045, 0.045)
		var m := (a + b) * 0.5
		var schwellen := maxi(1, int(a.distance_to(b) / 1.3))
		for q in schwellen:
			var o := a.lerp(b, (q + 0.5) / schwellen) - Vector3.UP * 0.07
			netz.call(o - x * 1.5, o + x * 1.5, Vector3.UP, 0.09, 0.03)
		m = m
	_schiene.mesh = im.commit()
	_schiene.material_override = Look.stoff("HolzHell")

func _bahn(dt: float) -> void:
	_neu -= dt
	if _neu <= 0.0:
		_neu = 9.0
		_legen()
	if _punkte.size() < 10:
		return
	if _wagen.is_empty():
		_wagen_bauen()
	var lang := _punkte.size() - 1.0
	var i := int(_weg)
	var stueck := maxf(0.2, _punkte[i % int(lang)].distance_to(_punkte[(i + 1) % int(lang)]))
	var an_halt := fposmod(_weg, 14.0)
	var langsam := lerpf(0.35, 1.0, smoothstep(0.4, 3.0, minf(an_halt, 14.0 - an_halt)))
	_weg = fposmod(_weg + dt * TEMPO * langsam / stueck, lang)
	var naechster := int(ceilf(_weg / 14.0)) % maxi(1, _halte.size() + 1)
	if naechster != _halt and an_halt > 5.0:
		_halt = naechster
		if _halt > 0 and _halt <= _halte.size():
			Klang.spiele("bahn_ansage_%d" % (_halt % 6), _wagen[0].position)
			if welt.ich.ort.distance_to(_wagen[0].position) < 16.0:
				welt.hinweis.emit("„Nächster Halt: %s. Ausstieg in Fahrtrichtung unten.“" % Sternstaub.NAMEN[raum.planeten.planet(_halte[_halt - 1]).sorte_nr])
	for k in _wagen.size():
		var w := fposmod(_weg - k * 1.9 / stueck, lang)
		var a := _punkte[int(w)]
		var b := _punkte[(int(w) + 1) % _punkte.size()]
		var o := a.lerp(b, fmod(w, 1.0))
		var hin := (b - a).normalized()
		_wagen[k].position = _wagen[k].position.lerp(o, 1.0 - exp(-dt * 14.0)) if _wagen[k].position.distance_to(o) < 5.0 else o
		if absf(hin.y) < 0.98 and hin.length_squared() > 0.5:
			_wagen[k].basis = _wagen[k].basis.orthonormalized().slerp(Basis.looking_at(-hin), 1.0 - exp(-dt * 5.0))

func _wagen_bauen() -> void:
	for k in WAGEN:
		var n := Node3D.new()
		add_child(n)
		SternPlatzhalter.teil(n, SternPlatzhalter.kasten(0.95, 0.12, 1.5), "HolzDunkel", Vector3(0, 0.22, 0))
		for s: float in [-1.0, 1.0]:
			SternPlatzhalter.teil(n, SternPlatzhalter.kasten(0.06, 0.40, 1.5), ["Koralle", "Senf", "Petrol"][k], Vector3(0.46 * s, 0.46, 0))
			SternPlatzhalter.teil(n, SternPlatzhalter.kasten(0.95, 0.40, 0.06), ["Koralle", "Senf", "Petrol"][k], Vector3(0, 0.46, 0.74 * s))
			for z: float in [-0.48, 0.48]:
				SternPlatzhalter.teil(n, SternPlatzhalter.rolle(0.17, 0.17, 0.08, 16), "Messing", Vector3(0.42 * s, 0.16, z), Vector3(0, 0, PI * 0.5))
		if k == 0:
			var m := SternPlatzhalter.raumfahrerin()
			m.scale = Vector3.ONE * 0.85
			m.position.y = 0.28
			n.add_child(m)
			SternPlatzhalter.teil(n, SternPlatzhalter.kugel(0.13), "Glut", Vector3(0, 0.55, 0.80))
		else: # beladen
			for q in 7:
				var f := MeshInstance3D.new()
				f.mesh = SternPlatzhalter.netz("Staub%dMittel" % (q % 3))
				f.material_override = SternPlatzhalter.staubstoff("sternstaub")
				f.scale = Vector3.ONE * (0.32 + 0.04 * (q % 3))
				f.position = Vector3(0.24 * sin(q * 2.4), 0.62 + 0.07 * (q % 3), 0.5 * cos(q * 1.9))
				n.add_child(f)
		_wagen.append(n)

# ---------- Raumfahrt ----------

func _fliegen(dt: float) -> void:
	while _raketen.size() < RAKETEN:
		var r := Rakete.new()
		r.bild = SternPlatzhalter.rakete()
		r.bild.scale = Vector3.ONE * 0.62
		add_child(r.bild)
		r.t = RUNDE_S * 0.5 * _raketen.size()
		r.milbe = SternPlatzhalter.raumfahrerin()
		r.milbe.scale = Vector3.ONE * 0.8
		add_child(r.milbe)
		_raketen.append(r)
	for k in _raketen.size():
		_rakete(_raketen[k], k, dt)

func _rampe(k: int) -> Vector3:
	var a := 2.5 + 0.75 * k
	var o := Vector3(sin(a), 0, cos(a)) * 5.2
	o.y = welt.schichtwelt.masse.hoehe(o.x, o.z)
	return o

func _rakete(r: Rakete, k: int, dt: float) -> void:
	var vor := r.t
	r.t += dt
	var start := _rampe(k)
	var flamme := r.bild.find_child("Flamme", true, false) as Node3D
	r.milbe.position = start + (Sternenraum.MITTE * Vector3(1, 0, 1) - start * Vector3(1, 0, 1)).normalized() * 1.4
	r.milbe.position.y = welt.schichtwelt.masse.hoehe(r.milbe.position.x, r.milbe.position.z)
	r.milbe.rotation.y = atan2(start.x - r.milbe.position.x, start.z - r.milbe.position.z)
	r.milbe.visible = r.t < RUNDE_S - FLUG_S - 0.4 or r.t > RUNDE_S - 1.0
	var ab := RUNDE_S - FLUG_S
	if vor < ab - COUNT_S and r.t >= ab - COUNT_S:
		Klang.spiele("countdown_%d" % (r.zaehlt % 3), start) # manchmal verzählt sich eine bei drei
		r.zaehlt += 1
		var frei := []
		for q in raum.planeten.liste.size():
			if raum.planeten.liste[q].frei and raum.planeten.ort(q).distance_to(Sternenraum.MITTE) > 22.0:
				frei.append(q)
		r.ziel = frei[(r.zaehlt * 13 + k * 7) % frei.size()] if not frei.is_empty() else -1
		r.zu = raum.planeten.ort(r.ziel) if r.ziel >= 0 else Sternenraum.MITTE + Vector3(20, 25, 10)
	if vor < ab and r.t >= ab:
		Klang.spiele("rakete_brause", start)
		welt.effekte.zeigen("staub", start)
	if r.t < ab:
		r.bild.position = start + Vector3.UP * 0.15 + Vector3(sin(_uhr * 47.0), 0, cos(_uhr * 41.0)) * 0.015 * smoothstep(ab - 1.0, ab, r.t)
		r.bild.basis = Basis(Vector3.UP, 0.6 + k).scaled(Vector3.ONE * 0.62)
		flamme.visible = r.t > ab - 0.25
		return
	var u := (r.t - ab) / FLUG_S
	if r.ziel >= 0 and raum.planeten.liste[r.ziel].frei:
		r.zu = raum.planeten.ort(r.ziel)
	var weg := (r.zu - start).normalized()
	var landung := r.zu - weg * ((raum.planeten.groesse(raum.planeten.liste[r.ziel]) if r.ziel >= 0 else 2.0) + 1.4)
	var p := func(x: float) -> Vector3:
		var hoch := start + Vector3.UP * 9.0
		var q := smoothstep(0.0, 1.0, x / 0.42) if x < 0.42 else 1.0 if x < 0.55 else 1.0 - smoothstep(0.0, 1.0, (x - 0.55) / 0.45)
		return start.lerp(hoch, q).lerp(hoch.lerp(landung, q), q)
	var o: Vector3 = p.call(clampf(u, 0.0, 1.0))
	var o2: Vector3 = p.call(clampf(u + 0.004, 0.0, 1.0))
	var zeigt := (o2 - o).normalized() if o2.distance_to(o) > 0.002 else r.bild.basis.y.normalized()
	if u > 0.86: # landet rückwärts
		zeigt = Vector3.UP
	r.bild.position = raum.planeten.schieben(o, 0.6)
	var war := r.bild.basis.orthonormalized()
	var x := war.y.cross(zeigt)
	if x.length() > 0.001:
		war = Basis(x.normalized(), minf(war.y.angle_to(zeigt), dt * 2.6)) * war
	r.bild.basis = war.orthonormalized().scaled(Vector3.ONE * 0.62)
	flamme.visible = u < 0.40 or u > 0.56 and u < 0.985
	flamme.scale = Vector3(1, 0.85 + 0.25 * sin(_uhr * 37.0), 1)
	if u >= 1.0:
		r.t = 0.0
		Klang.spiele("sternbild_2", start)

# ---------- Sonnenofen und Sternbilder ----------

## Merkt sich, womit ihr am meisten arbeitet. Daraus werden die Bilder am Himmel.
func _zaehlen(dt: float) -> void:
	var s := welt.ich
	if s and (s.steuerung.saugen or s.steuerung.schiessen):
		_benutzt[s.werkzeug] = float(_benutzt.get(s.werkzeug, 0.0)) + dt
	_zaehl_uhr += dt
	if _zaehl_uhr > 20.0 and Spiel.bin_gastgeber() and not _benutzt.is_empty():
		_zaehl_uhr = 0.0
		var alle: Dictionary = (Spiel.stand.sterne.get("benutzt", {}) as Dictionary).duplicate()
		for w: String in _benutzt:
			alle[w] = snappedf(float(alle.get(w, 0.0)) + _benutzt[w], 0.1)
		_benutzt.clear()
		Spiel.stern_merken("benutzt", alle)

static func bilderliste(stand: Spielstand) -> Array:
	var b: Dictionary = stand.sterne.get("benutzt", {})
	var l := b.keys().filter(func(w: String) -> bool: return BILDER.has(w))
	l.sort_custom(func(x: String, y: String) -> bool: return float(b[x]) > float(b[y]))
	l = l.slice(0, 5)
	for w: String in ["feder", "rasierer", "sauger"]:
		if l.size() < 5 and w not in l:
			l.append(w)
	return l + ["milbe", "stiefel"]

func _ofen_heizt(dt: float) -> void:
	if not Spiel.frei("sonnenofen"):
		return
	var tr := welt.fusselfeld.trichter
	if _ofen == null and tr.size() > 1:
		_ofen = SternPlatzhalter.sonnenofen()
		add_child(_ofen)
		var o := Vector3(tr[1].x + 2.9, 0, tr[1].z + 0.6)
		o.y = welt.schichtwelt.masse.hoehe(o.x, o.z)
		_ofen.position = o
		for k in 2:
			var m := SternPlatzhalter.raumfahrerin()
			m.scale = Vector3.ONE * 0.8
			m.position = Vector3(1.25 if k else -1.25, 0, 0.3)
			m.rotation.y = -PI * 0.5 if k else PI * 0.5
			_ofen.add_child(m)
		_funke = MeshInstance3D.new()
		_funke.mesh = SternPlatzhalter.kugelnetz(2)
		_funke.material_override = SternPlatzhalter.leuchtstoff(Color("ffe2a0"), 1.6)
		_funke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_funke.visible = false
		add_child(_funke)
		_bilder_da = int(Spiel.stand.sterne.get("bilder", 0))
		_bilder_zeichnen()
	if _ofen == null:
		return
	var glut := _ofen.find_child("Glut", true, false) as Node3D
	glut.rotate_y(dt * 0.5)
	glut.scale = Vector3.ONE * (0.52 + 0.015 * sin(_uhr * 2.1))
	_bild_uhr += dt
	if _funke_t < 0.0 and _bild_uhr > 7.0 and _bilder_da < sterne_alle(): # ein Funke steigt auf und wird ein Stern
		_bild_uhr = 0.0
		_funke_t = 0.0
	if _funke_t >= 0.0:
		_funke_t += dt / 5.0
		var ziel := Sternenraum.MITTE + _sternort(_bilder_da) * 76.0
		_funke.visible = true
		_funke.position = _ofen.position.lerp(_ofen.position + Vector3.UP * 30.0, _funke_t).lerp(ziel, smoothstep(0.1, 1.0, _funke_t))
		_funke.scale = Vector3.ONE * lerpf(0.09, 0.5, _funke_t)
		if _funke_t >= 1.0:
			_funke_t = -1.0
			_funke.visible = false
			_bilder_da += 1
			Klang.spiele_flach("sternbild_%d" % (_bilder_da % 8), 1.0, 0.5)
			_bilder_zeichnen()
			if Spiel.bin_gastgeber() and _bilder_da % 4 == 0:
				Spiel.stern_merken("bilder", _bilder_da)

func sterne_alle() -> int:
	var n := 0
	for w: String in bilderliste(Spiel.stand):
		n += BILDER[w].size()
	return n

static func _bildachse(nr: int) -> Vector3:
	var a := nr * 0.9 - 0.4
	return Vector3(sin(a), 0.42 + 0.16 * (nr % 3), -cos(a)).normalized()

func _sternort(k: int) -> Vector3:
	var nr := 0
	for w: String in bilderliste(Spiel.stand):
		if k < BILDER[w].size():
			return _punkt(nr, BILDER[w][k])
		k -= BILDER[w].size()
		nr += 1
	return Vector3.UP

static func _punkt(nr: int, p: Array) -> Vector3:
	var o := _bildachse(nr)
	var x := o.cross(Vector3.UP).normalized()
	return (o + x * float(p[0]) * 0.17 + x.cross(o) * float(p[1]) * 0.17).normalized()

func _bilder_zeichnen() -> void:
	if _sternbilder == null:
		_sternbilder = MeshInstance3D.new()
		_sternbilder.material_override = SternPlatzhalter.leuchtstoff(Color(0.78, 0.84, 1.0, 0.75), 1.0, true)
		_sternbilder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_sternbilder.position = Sternenraum.MITTE
		add_child(_sternbilder)
	if _bilder_da == 0:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var k := 0
	var nr := 0
	for w: String in bilderliste(Spiel.stand):
		var war := Vector3.INF
		for p: Array in BILDER[w]:
			if k >= _bilder_da:
				break
			var o := _punkt(nr, p) * 77.0
			var x := o.cross(Vector3.UP).normalized()
			var y := x.cross(o).normalized()
			for s: Array in [[x, y], [y, x]]: # Stern aus zwei schmalen Rauten
				for e: Array in [[1, 0.13], [-1, 0.13]]:
					var a: Vector3 = o + s[0] * 0.95 * e[0]
					for v: Vector3 in [a, o + s[1] * e[1], o - s[1] * e[1]]:
						st.add_vertex(v)
			if war != Vector3.INF:
				var q := (o - war).cross(o).normalized() * 0.045
				for v: Vector3 in [war - q, war + q, o + q, war - q, o + q, o - q]:
					st.add_vertex(v)
			war = o
			k += 1
		nr += 1
	_sternbilder.mesh = st.commit()

# ---------- Netz ----------

func _netz_faengt(dt: float) -> void:
	if not Spiel.frei("sternschnuppennetz") or welt.fusselfeld.trichter.size() < 2:
		return
	var o: Vector3 = welt.fusselfeld.trichter[1] + Vector3(0, 5.2, 0)
	if _netz == null:
		_netz = SternPlatzhalter.schnuppennetz()
		add_child(_netz)
		_netz.position = o
		_netz.rotation.x = 0.12
		if _funke == null:
			_funke = MeshInstance3D.new()
	_schnuppe -= dt
	if _schnuppe <= 0.0:
		_schnuppe = randf_range(14.0, 26.0)
		var m := MeshInstance3D.new()
		m.mesh = SternPlatzhalter.netz("Staub2Nah")
		m.material_override = SternPlatzhalter.leuchtstoff(Color("fff0c0"), 1.5)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		m.position = o + Vector3(randf_range(-30, 30), 38, randf_range(-30, 30))
		m.scale = Vector3.ONE * 0.5
		var tw := m.create_tween()
		tw.tween_property(m, "position", o - Vector3.UP * 0.5, 1.5)
		tw.tween_callback(func() -> void: Klang.spiele("sternbild_4", o))
		tw.tween_property(_netz, "scale", Vector3(1.0, 1.3, 1.0), 0.10)
		tw.tween_property(_netz, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(m, "scale", Vector3.ONE * 0.01, 1.2)
		tw.tween_callback(m.queue_free)
