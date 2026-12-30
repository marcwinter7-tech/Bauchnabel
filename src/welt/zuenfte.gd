class_name Zuenfte
extends Node3D
## Die drei Zünfte des Milbenvolks bei der Arbeit.
## Träger reichen Nussschalen voller Fusseln vom Haufen zum Trichter und singen dabei. Gräber klopfen an dem Haus,
## auf das man gerade zuläuft. Händler feilschen an den Marktständen. Geld verdient das alles über die Formel in milben.gd.

const HOECHSTENS := 16                # so viele stehen in einer Kette
const ABSTAND := 1.15
const TAKT := 0.95                    # Schalen je Sekunde
const HAELT := 0.55                   # diesen Teil der Zeit hat eine Milbe die Schale in der Hand, den Rest fliegt sie
const STAND_WINKEL: Array[float] = [1.0, 5.25, 3.9] # wo die Marktstände stehen, siehe Look.stadt_stellen
const STAND_R := 5.6
const PLAETZE: Array[Vector3] = [Vector3(0, 0, -1.05), Vector3(-0.5, 0, 1.45), Vector3(0.45, 0, 1.6), Vector3(-0.05, 0, 2.2)] # einer hinter dem Stand, drei davor

var welt: Welt
var volk: Milbenvolk
var reihe: Array[Milbenvolk.Milbe] = []
var punkte := PackedVector3Array()
var _ziel := Vector3.ZERO             # Mitte des Trichters
var _von := Vector3.INF
var _soll := 0                        # so viele Träger bräuchte die ganze Strecke
var _uhr := 0.0
var _pruef := 0.0
var _schalen: MultiMesh
var _haufen: MultiMesh
var _handel := 6.0

func _ready() -> void:
	name = "Zuenfte"

func traeger() -> bool:
	return Spiel.frei("zunft_traeger") and volk.stadt() != null and volk.arbeitet() and not volk.fest and not volk.versteckt and volk.sturm <= 0.0

## Zu welchem Trupp gehört diese Milbe? Gräber an die Kruste vor euch, Träger zum losen Haufen, alle anderen reihum.
func trupp_von(nr: int) -> Milbenvolk.Trupp:
	var hut := volk._hut(nr)
	return volk.trupps[3 if hut == 1 and nr % 12 < 6 else 1 if hut == 2 else nr % Milbenvolk.TRUPPS]

## Punkte für die Suche der Gräber: je kleiner, desto lieber. Es zählt, wohin der Nächste gerade läuft.
func graeber_punkte(ort: Vector3) -> float:
	var best := INF
	for s: Spieler in welt.spieler.values():
		var v := s.blick() * Vector3(1, 0, 1)
		best = minf(best, ort.distance_to(s.ort + v.normalized() * 5.0))
	return best

func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	_uhr += dt * TAKT
	_pruef -= dt
	if _pruef <= 0.0:
		_pruef = 0.5
		_kette_pruefen()
	_zeigen()
	_handeln(dt)

# ---------- Eimerkette ----------

func loesen() -> void:
	reihe.clear()
	punkte.clear()
	_von = Vector3.INF

func _kette_pruefen() -> void:
	var t := volk.trupps[3] if volk.trupps.size() > 3 else null
	if t == null or not traeger() or t.ort == Vector3.INF or welt.fusselfeld.trichter.is_empty():
		loesen()
		return
	for m in reihe.duplicate(): # wer gerufen oder getreten wurde, fehlt
		if m.tat != Milbenvolk.T.KETTE:
			reihe.erase(m)
	var frei := volk.liste.filter(func(m: Milbenvolk.Milbe) -> bool:
		return volk._hut(m.nr) == 1 and not m in reihe and m.tat in [Milbenvolk.T.BUMMELT, Milbenvolk.T.HIN, Milbenvolk.T.ARBEITET, Milbenvolk.T.BRINGT, Milbenvolk.T.SCHAUT] and (m.trupp == null or m.trupp in volk.trupps))
	if t.ort != _von:
		_punkte_legen(t.ort)
		_soll = punkte.size()
	var n := mini(_soll, reihe.size() + frei.size())
	if n < 4:
		for m in reihe:
			volk._wechsel(m, Milbenvolk.T.SCHAUT, 0.3)
		reihe.clear()
		return
	if n < punkte.size() or n > punkte.size() + 2: # zu wenige Träger stehen eben weiter auseinander
		_punkte_legen(t.ort, n)
	while reihe.size() > punkte.size():
		volk._wechsel(reihe.pop_back(), Milbenvolk.T.SCHAUT, 0.3)
	if reihe.size() < punkte.size():
		var mitte := punkte[punkte.size() / 2]
		frei.sort_custom(func(a: Milbenvolk.Milbe, b: Milbenvolk.Milbe) -> bool: return a.ort.distance_squared_to(mitte) < b.ort.distance_squared_to(mitte))
		for m: Milbenvolk.Milbe in frei.slice(0, punkte.size() - reihe.size()):
			m.trupp = null
			volk._wechsel(m, Milbenvolk.T.KETTE)
			reihe.append(m)
	# jede an den Platz, der ihrer Stelle entlang der Kette entspricht: So läuft keine über Kreuz
	var ab := punkte[0]
	var hin := (_ziel - ab) * Vector3(1, 0, 1)
	reihe.sort_custom(func(a: Milbenvolk.Milbe, b: Milbenvolk.Milbe) -> bool: return (a.ort - ab).dot(hin) < (b.ort - ab).dot(hin))

func _trichter_bei(p: Vector3) -> Vector3:
	var best := Vector3.INF
	for t in welt.fusselfeld.trichter.slice(1): # der erste ist die Mühle oben im Lager
		if best == Vector3.INF or t.distance_to(p) < best.distance_to(p):
			best = t
	return best

func bis_trichter(p: Vector3) -> float:
	var t := _trichter_bei(p)
	return Vector2(t.x - p.x, t.z - p.z).length() if t != Vector3.INF else 99.0

func _punkte_legen(von: Vector3, hoechstens := HOECHSTENS) -> void:
	_von = von
	punkte.clear()
	_ziel = _trichter_bei(von)
	if _ziel == Vector3.INF:
		return
	var weg := (_ziel - von) * Vector3(1, 0, 1)
	var lang := weg.length() - 3.0
	if lang < ABSTAND * 2.0:
		return
	var n := mini(hoechstens, int(lang / ABSTAND) + 1)
	var hin := weg.normalized()
	for i in n:
		var p := _ziel * Vector3(1, 0, 1) - hin * (3.0 + (n - 1 - i) * lang / (n - 1))
		punkte.append(_daneben(p, hin))

## Steht dort ein Haus, geht die Kette im Bogen darum herum.
func _daneben(p: Vector3, hin: Vector3) -> Vector3:
	var quer := Vector3(-hin.z, 0, hin.x)
	for k in 12:
		var q := volk._auf(p + quer * (0.5 * ceilf(k * 0.5) * (1.0 if k % 2 == 0 else -1.0)))
		if volk.platz_frei(q):
			return q
	return volk._auf(p)

func _voll() -> bool:
	return punkte.size() >= 3 and reihe.size() == punkte.size()

## Was eine Milbe in der Kette tut: hinlaufen, dann im Takt von hinten nach vorn drehen.
func schritt(m: Milbenvolk.Milbe, dt: float) -> void:
	var i := reihe.find(m)
	if i < 0 or i >= punkte.size():
		volk._naechste_tat(m)
		return
	m.rennt = true
	if not volk._gehen(m, punkte[i], Milbenvolk.RENNT, dt, 0.22):
		return
	m.laeuft = false
	var vor := (punkte[i + 1] if i + 1 < punkte.size() else _ziel) - m.ort
	m.gier = lerp_angle(m.gier, atan2(vor.x, vor.z) - _drehung(), 1.0 - exp(-dt * 12.0))
	var p := _phase()
	if p > HAELT - 0.12 and p < HAELT + 0.02 and m.hoch <= 0.0: # Schwung beim Weiterreichen
		m.steigt = 0.9

## 0 bis 1: bis HAELT dreht sie sich mit der Schale nach vorn, danach leer zurück
func _phase() -> float:
	return fposmod(_uhr, 1.0)

func _drehung() -> float:
	var p := _phase()
	var w := smoothstep(0.05, HAELT, p) if p < HAELT else 1.0 - smoothstep(HAELT + 0.08, 0.98, p)
	return (1.0 - w) * PI * 0.82

func _hand(i: int, gier: float) -> Vector3:
	return punkte[i] + Vector3(sin(gier) * 0.34, 0.40, cos(gier) * 0.34)

func _zeigen() -> void:
	var laut := 0.0
	var n := 0
	if _voll() and traeger():
		if _schalen == null:
			_schalen = _vielfach(Look.netz("milbe", "Hut_nuss"), Look.stoff((Look.netz("milbe", "Hut_nuss").surface_get_material(0) as Material).resource_name))
			_haufen = _vielfach(Look.netz("staubfluse", "FluseMittel0"), Look.material("fluse"))
		var p := _phase()
		var auge := welt.ich.auge()
		for i in reihe.size():
			laut = maxf(laut, 1.0 - punkte[i].distance_to(auge) / 16.0)
			var m := reihe[i]
			if m.laeuft or m.ort.distance_to(punkte[i]) > 0.5:
				continue # hier fehlt noch jemand
			var o: Vector3
			if p < HAELT:
				o = _hand(i, m.gier)
			else:
				var f := (p - HAELT) / (1.0 - HAELT)
				var vor := (punkte[i + 1] if i + 1 < punkte.size() else _ziel) - punkte[i]
				var g := atan2(vor.x, vor.z)
				var ab := _hand(i, g)
				var an := _hand(i + 1, g + PI) if i + 1 < punkte.size() else _ziel + Vector3.UP * 0.2
				o = ab.lerp(an, f) + Vector3.UP * sin(f * PI) * (0.35 if i + 1 < punkte.size() else 1.1)
			var kipp := Basis(Vector3(cos(m.gier), 0, -sin(m.gier)), sin(_uhr * TAU + i) * 0.18)
			_schalen.set_instance_transform(n, Transform3D(kipp * Basis(Vector3.RIGHT, PI).scaled(Vector3.ONE * 1.35), o + Vector3.UP * 0.12))
			_haufen.set_instance_transform(n, Transform3D((kipp * Basis(Vector3.UP, i * 2.1)).scaled(Vector3.ONE * 0.22), o + Vector3.UP * 0.16))
			_haufen.set_instance_color(n, Color.from_hsv(fmod(0.55 + i * 0.13, 1.0), 0.18, 0.88))
			_haufen.set_instance_custom_data(n, Color(fmod(i * 0.618, 1.0), 0.5, 0, 0))
			n += 1
	if _schalen:
		_schalen.visible_instance_count = n
		_haufen.visible_instance_count = n
	Klang.schleife("eimerkette", 0.8 * smoothstep(0.0, 0.8, laut) if n > 0 else 0.0)

func _vielfach(netz: Mesh, stoff: Material) -> MultiMesh:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.use_custom_data = true
	m.mesh = netz
	m.instance_count = HOECHSTENS
	var i := MultiMeshInstance3D.new()
	i.multimesh = m
	i.material_override = stoff
	i.custom_aabb = AABB(Vector3(-21, -110, -21), Vector3(42, 40, 42))
	add_child(i)
	return m

# ---------- Händler ----------

## Zwei Drittel der Händler stehen am Markt, der Rest hilft beim Räumen.
func haendler(nr: int) -> bool:
	return volk._hut(nr) == 3 and nr % 18 != 14 and volk.stadt() != null and not volk.fest and not volk.versteckt

func _stand(k: int) -> Transform3D:
	var w := STAND_WINKEL[k % STAND_WINKEL.size()]
	return Transform3D(Basis(Vector3.UP, w + PI), Vector3(sin(w) * STAND_R, 0, cos(w) * STAND_R))

func stand_platz(nr: int) -> Vector3:
	var k := nr / 6
	var p := PLAETZE[(k / 3) % PLAETZE.size()]
	if k % 3 == 0 and Spiel.frei("basar") and p.z < 0.0: # dort bedient schon das Personal vom Basar
		p = Vector3(0.9, 0, 1.9)
	var ring := float(k / 12)
	return volk.aus_dem_weg(volk._auf(_stand(k) * (p * Vector3(1.0 + ring * 0.5, 1, 1.0 + ring * 0.45))))

## Käufer und Verkäufer reden abwechselnd mit Händen und Füßen.
func gebaerde(m: Milbenvolk.Milbe) -> String:
	return ["winken", "ruhe", "jubeln", "ruhe"][(int(m.uhr / 1.3 + m.zufall) + (0 if (m.nr / 18) % 4 == 0 else 1)) % 4]

func handel_schritt(m: Milbenvolk.Milbe, dt: float) -> void:
	var s := _stand(m.nr / 6).origin
	volk._drehen(m, Vector3(s.x - m.ort.x, 0, s.z - m.ort.z), dt, 6.0)
	if m.uhr > m.dauer or not haendler(m.nr):
		volk._naechste_tat(m)

func _handeln(dt: float) -> void:
	_handel -= dt
	if _handel > 0.0:
		return
	_handel = randf_range(5.0, 11.0)
	for m in volk.liste:
		if m.tat == Milbenvolk.T.HANDELT and m.nr / 18 == 0 and m.ort.distance_to(welt.ich.ort) < 14.0 and randf() < 0.6: # ein Geschäft ist gemacht
			m.steigt = 2.2
			Klang.spiele("handschlag", m.ort + Vector3.UP * 0.5, randf_range(1.1, 1.3), 0.45)
			welt.effekte.zeigen("muenzen", m.ort + Vector3.UP * 0.7)
			return
