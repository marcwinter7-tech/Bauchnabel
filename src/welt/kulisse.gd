class_name Kulisse
extends Node3D
## Haut, Licht, Haarwald ringsum, Schlafzimmer und Bruno. Das Aussehen steht in assets/look.gd, hier läuft nur der Wind.

const WIND_NORMAL := 0.35
const SCHACHT := 19.4             # so weit wird die Schüssel ausgeschnitten
const NAHT := Nabelraum.WAND_OBEN  # bis hierher bleibt die Haut auf jeden Fall, sonst klafft über der Wand ein Loch
## Der Hautring bei RAND.x verdeckt aus dem Nabel heraus, was flach dahinter steht. Seine tiefste Stelle liegt in
## Ruhe bei -0.29; RAND.y lässt Luft für Atmen und Knurren an beiden Enden der Blicklinie.
const RAND := Vector2(22.0, -2.0)
const IMMER := 1.0e9
const TIEFSTES := [[24.0, -130.0], [55.0, -10.0], [82.0, -19.0], [IMMER, -60.0]] # bis zu diesem Abstand liegt nichts tiefer
const SONNENLOS := -40.0          # die Sonne reicht bis etwa -28, der Rest ist Luft
const TIEF := 1 << 9              # Lage der Teile, deren Sonnenschatten niemand sehen kann
const TEILE_JE_BILD := 24

var welt: Welt
var _wind_zeit := 0.0
var _wind := 1.0
var zug := 0.0                    # beim Großen Nieser: unter 0 saugt Bruno Luft ein, über 0 bläst er
var _brise := Vector2(0.86, 0.5)
var _landschaft: Node3D
var _nabel_offen := false
var _licht: Dictionary
var _wald: Array[MultiMeshInstance3D] = []
var _urform: Dictionary = {}      # MultiMesh -> Puffer in der Reihenfolge der Datei
var _steil: Dictionary = {}       # MultiMesh -> wie steil man hinaufsehen muss, um Halm oder Schatten zu sehen (steilste zuerst)
var _wirft: Dictionary = {}       # Stück Haarwald -> Kasten und Weg seines Schattens
var _haarschatten := true
var _wald_stand: Array = []       # Einstellungen, nach denen der Wald zuletzt gebaut wurde
var buehne: Rockobuehne           # nur bei Rocko
var stoff: Stoffbuehne            # nur beim dritten Riesen
var alles_zeigen := false         # für den Bildvergleich in werkzeuge/bild.gd
var _tiefe: Array[Node] = []      # der Reihe nach geprüft: liegt das Teil ganz im Sonnenlosen?
var _tiefe_nr := 0
var _blick := -IMMER              # Steilheit, nach der zuletzt aussortiert wurde

func aufbauen() -> void:
	Look.tiefe_setzen(1)
	Look.schlammrand(-999.0, -999.0)
	_licht = Look.licht_aufbauen(self)
	Look.riese_setzen(Riese.look(), _licht) # Haut, Licht und Haarwald gehören allen Welten
	_landschaft = Look.landschaft_bauen(self, false)
	if Riese.bei_rocko():
		buehne = Rockobuehne.new()
		add_child(buehne)
		buehne.aufbauen(umgebung())
	elif Riese.bei_groesstem():
		stoff = Stoffbuehne.new()
		add_child(stoff)
		stoff.aufbauen(umgebung())
	_haarwald_sparen()
	sonne().shadow_caster_mask = 0xFFFFFFFF & ~TIEF
	RenderingServer.frame_pre_draw.connect(aussortieren) # erst, wenn die Kamera ihren Platz für dieses Bild hat

## Der Haarwald ist mit Abstand das Teuerste im Bild. Nahe Haare werfen ihren Schatten über ein einfaches
## Ersatznetz, und je nach Grafikstufe gibt es weniger Haare und die feinen Netze nur dichter am Spieler.
func _haarwald_sparen() -> void:
	for m: MultiMeshInstance3D in _landschaft.find_children("*", "MultiMeshInstance3D", true, false):
		if not (m.material_override in [Look.material("haar"), Look.material("flaum")]):
			continue
		_wald.append(m)
		if m.visibility_range_begin > 0.0:
			var schatten := m.duplicate() as MultiMeshInstance3D
			schatten.visibility_range_begin = 0.0
			schatten.visibility_range_end = m.visibility_range_begin
			schatten.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			m.get_parent().add_child(schatten)
			_wald.append(schatten)
		elif m.visibility_range_end > 0.0:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wuerfe_merken()
	_grafik()
	Einstellungen.grafik_geaendert.connect(_grafik)

func _grafik() -> void:
	von_oben(false) # gleich im nächsten Flugschritt kommt es passend zur neuen Stufe wieder
	_von_oben.clear()
	Grafik.umgebung_anpassen(_licht["umgebung"])
	Grafik.sonne_anpassen(sonne())
	_haarschatten = int(Grafik.wert("haarschatten")) >= 2
	var jetzt := [Grafik.wert("haar_nah"), Grafik.wert("haarwald")]
	if jetzt == _wald_stand:       # das Sortieren dauert, darum nur, wenn sich am Wald etwas ändert
		return
	_wald_stand = jetzt
	var nah: float = jetzt[0]
	_steil.clear()
	var fertig: Dictionary = {}    # Ort -> [Puffer, Steilheit]: nahe und ferne Halme eines Stücks sind dieselben
	for m in _wald:
		if not _steil.has(m.multimesh):
			if not _urform.has(m.multimesh):
				_urform[m.multimesh] = m.multimesh.buffer
			var zahl := int(m.multimesh.instance_count * float(jetzt[1]))
			if not fertig.has(m.position):
				fertig[m.position] = _nach_steilheit(_urform[m.multimesh], zahl, m.position, m.material_override == Look.material("haar"))
			if not fertig[m.position][0].is_empty():
				m.multimesh.buffer = fertig[m.position][0]
			_steil[m.multimesh] = fertig[m.position][1]
			m.multimesh.visible_instance_count = zahl
		if m.visibility_range_begin > 0.0:
			m.visibility_range_begin = nah
		if m.visibility_range_end > 0.0:
			m.visibility_range_end = nah
	_blick = -IMMER

## Sortiert die Halme so, dass die aus der Tiefe zuerst verdeckten hinten stehen. Gibt [Puffer, negative Steilheit] zurück.
func _nach_steilheit(puffer: PackedFloat32Array, zahl: int, mitte: Vector3, schatten: bool) -> Array:
	var reihe := PackedVector2Array()
	if puffer.is_empty():          # ohne Anzeige gibt es keine Bilddaten
		return [puffer, reihe]
	reihe.resize(zahl)
	var alle := range(puffer.size() / 20)
	if zahl < alle.size(): # die Datei ist nach Gegenden sortiert: gleichmäßig auslichten, sonst bleiben kahle Felder mit geraden Kanten
		alle.sort_custom(func(a: int, b: int) -> bool: return fposmod(a * 0.618034, 1.0) < fposmod(b * 0.618034, 1.0))
	for i in zahl:
		var o: int = alle[i] * 20
		var p := mitte + Vector3(puffer[o + 3], puffer[o + 7], puffer[o + 11])
		var laenge := Vector3(puffer[o + 1], puffer[o + 5], puffer[o + 9]).length() * 1.05
		reihe[i] = Vector2(-steilheit(p, laenge, schatten), alle[i])
	reihe.sort()
	var neu := PackedFloat32Array()
	for v in reihe:
		neu.append_array(puffer.slice(int(v.y) * 20, int(v.y) * 20 + 20))
	for i in range(zahl, alle.size()):
		neu.append_array(puffer.slice(alle[i] * 20, alle[i] * 20 + 20))
	return [neu, reihe]

## Wie steil man aus dem Nabel über den Rand hinaufsehen muss, damit irgendetwas aus der Kugel um p zu sehen ist,
## auf Wunsch samt allem, worauf ihr Schatten fallen kann. Immer eher zu steil geschätzt, nie zu flach.
static func steilheit(p: Vector3, radius: float, schatten: bool) -> float:
	var wo := Vector2(p.x, p.z)
	var s := _ueber_rand(p.y + radius, wo.length() - radius)
	if not schatten or s >= IMMER:
		return s
	# Der Schatten läuft mit dem Licht hinab, bis er unter dem Rand liegt und von unten nicht mehr zu sehen ist
	var l := Look.SONNE_RICHTUNG
	var flach := Vector2(l.x, l.z) / -l.y
	var tief := p.y + radius - RAND.y
	const STUECKE := 10
	for k in STUECKE:
		var a := wo + flach * tief * k / STUECKE
		var b := wo + flach * tief * (k + 1) / STUECKE
		var r := Geometry2D.get_closest_point_to_segment(Vector2.ZERO, a, b).length() - radius
		s = maxf(s, _ueber_rand(p.y + radius - tief * k / STUECKE, r))
		if s >= IMMER:
			break
	return s

static func _ueber_rand(hoehe: float, r: float) -> float:
	if r <= RAND.x + 0.05:
		return IMMER
	return (hoehe - RAND.y) / (r - RAND.x)

## Steilheit des flachsten Blicks, der von hier noch über den Rand kommt. Von oben ist alles zu sehen.
func _blick_messen(k: Camera3D) -> float:
	if k == null or welt == null or alles_zeigen or welt.gelaende.luft < -0.01:
		return -IMMER
	var o := k.global_position
	var r := Vector2(o.x, o.z).length()
	return (RAND.y - o.y) / (RAND.x + r) if r < RAND.x and o.y < RAND.y else -IMMER

## Läuft direkt vor jedem Bild und lässt nur weg, was darin nicht zu sehen ist: Halme, die der Nabelrand samt ihrem
## Schatten verdeckt, und Schatten, die nirgends im Blickfeld landen.
func aussortieren() -> void:
	if not is_inside_tree():
		return
	_tief_sortieren()
	var k := get_viewport().get_camera_3d()
	var b := _blick_messen(k)
	if b < _blick or b >= _blick + 0.06:
		_blick = b - 0.03 if b > -IMMER else b
		for m: MultiMesh in _steil:
			var reihe: PackedVector2Array = _steil[m]
			if not reihe.is_empty():
				m.visible_instance_count = reihe.bsearch(Vector2(-_blick, 0.0), true)
	var sicht: Array[Plane] = []
	if k and not alles_zeigen:
		sicht = k.get_frustum()
	for m in _wald:
		var da := m.multimesh.visible_instance_count > 0
		if _wirft.has(m):
			var faellt := _haarschatten and _schatten_im_bild(_wirft[m], sicht)
			if m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
				da = da and faellt
			else:
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if faellt else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = da

## Die Sonne steht so schräg, dass sie höchstens 28 m tief in den Nabel scheint. Was ganz darunter liegt, wirft für sie nur
## Schatten auf Dunkles: Es kommt in eine eigene Lage, die beim Sonnenschatten ausgelassen wird. Lampen zeichnen seinen Schatten weiter.
## Je Bild ein paar Teile, reihum. Wer aufsteigt, bekommt seinen Schatten lange vor dem ersten Sonnenstrahl zurück.
func _tief_sortieren() -> void:
	if welt == null or welt.schichtwelt == null or Spiel.stand.schicht_nr < 4:
		return
	welt.fusselfeld.tief_sortieren(alles_zeigen)
	if _tiefe_nr >= _tiefe.size():
		_tiefe = welt.schichtwelt.find_children("*", "GeometryInstance3D", true, false)
		_tiefe_nr = 0
	for k in mini(TEILE_JE_BILD, _tiefe.size() - _tiefe_nr):
		var g: Variant = _tiefe[_tiefe_nr]
		_tiefe_nr += 1
		if not is_instance_valid(g) or not (g.layers in [1, TIEF]) or not g.is_inside_tree():
			continue
		var tief: bool = not alles_zeigen and (g is MasseBild or (g.global_transform * g.get_aabb()).end.y < SONNENLOS)
		if tief != (g.layers == TIEF):
			g.layers = TIEF if tief else 1

## Der Kasten und sein ganzer Weg mit dem Licht: Liegt beides jenseits einer Seite des Blickfelds, trifft der Schatten nichts Sichtbares.
static func _schatten_im_bild(w: PackedVector3Array, sicht: Array[Plane]) -> bool:
	for e in sicht:
		var n := e.normal
		if n.dot(w[0]) - n.abs().dot(w[1]) + minf(0.0, n.dot(w[2])) > e.d:
			return false
	return true

## [Mitte, halbe Größe, Weg des Schattens] für jedes Stück Haarwald, das Schatten wirft
func _wuerfe_merken() -> void:
	for m in _wald:
		if m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			continue
		var kasten := m.custom_aabb.grow(1.0) # Atmen, Knurren und der weiche Rand des Schattens
		kasten.position += m.position
		_wirft[m] = PackedVector3Array([kasten.get_center(), kasten.size * 0.5, _schattenweg(kasten)])

## So weit läuft der Schatten eines Kastens mit dem Licht, bis er ganz unter der Haut ist
static func _schattenweg(kasten: AABB) -> Vector3:
	var l := Look.SONNE_RICHTUNG / -Look.SONNE_RICHTUNG.y
	var k := AABB(kasten.position, kasten.size)
	for schritt in 200:
		var r := Vector2(clampf(0.0, k.position.x, k.end.x), clampf(0.0, k.position.z, k.end.z)).length()
		for stufe: Array in TIEFSTES:
			if r < stufe[0]:
				if k.end.y < stufe[1]:
					return l * (schritt + 1)
				break
		k.position += l
	return l * 200.0

## Ab Schicht 3 fehlt der Boden der Hautschüssel: Darunter geht der Schacht weiter, nur die Lippe am Rand bleibt.
func nabel_oeffnen(offen: bool) -> void:
	if offen == _nabel_offen:
		return
	_nabel_offen = offen
	for n: MeshInstance3D in _landschaft.find_children("*", "MeshInstance3D", true, false):
		if n.material_override != Look.material("haut"):
			continue
		if not offen:
			n.mesh = n.get_meta("ganz", n.mesh)
			continue
		n.set_meta("ganz", n.mesh)
		var neu := ArrayMesh.new()
		for f in n.mesh.get_surface_count():
			var a := n.mesh.surface_get_arrays(f)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var bleibt := PackedInt32Array()
			for t in range(0, ix.size(), 3):
				var innen := true
				for e in 3:
					var p := n.transform * v[ix[t + e]]
					innen = innen and p.x * p.x + p.z * p.z < SCHACHT * SCHACHT and p.y < 0.0
				if not innen:
					bleibt.append_array([ix[t], ix[t + 1], ix[t + 2]])
				else:
					_abschneiden(a, n.transform, [ix[t], ix[t + 1], ix[t + 2]], bleibt)
			a[Mesh.ARRAY_INDEX] = bleibt
			neu.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, n.mesh.surface_get_format(f) & ~Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		n.mesh = neu

## Behält von einem Dreieck der Schüssel, was über der Naht liegt. Dort, wo der Rand flach ausläuft, reicht die Wand nicht bis an die Haut.
static func _abschneiden(a: Array, lage: Transform3D, ecken: Array, bleibt: PackedInt32Array) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var y := ecken.map(func(i: int) -> float: return (lage * v[i]).y - NAHT)
	if y.max() <= 0.0:
		return
	var rest := PackedInt32Array()
	for e in 3:
		var f := (e + 1) % 3
		if y[e] > 0.0:
			rest.append(ecken[e])
		if (y[e] > 0.0) != (y[f] > 0.0):
			rest.append(_zwischen(a, ecken[e], ecken[f], y[e] / (y[e] - y[f])))
	for e in range(1, rest.size() - 1):
		bleibt.append_array([rest[0], rest[e], rest[e + 1]])

## Neuer Eckpunkt zwischen i und j, mit allem, was dazugehört
static func _zwischen(a: Array, i: int, j: int, t: float) -> int:
	var zahl: int = a[Mesh.ARRAY_VERTEX].size()
	for art in Mesh.ARRAY_INDEX:
		if a[art] == null:
			continue
		var feld: Variant = a[art]
		var je: int = feld.size() / zahl
		for q in je: # Zahlenfelder wie die Tangenten haben mehrere Werte je Ecke
			var neu: Variant = lerp(feld[i * je + q], feld[j * je + q], t)
			feld.append(neu.normalized() if art == Mesh.ARRAY_NORMAL else neu)
		a[art] = feld
	return zahl

func umgebung() -> Environment:
	return _licht["umgebung"]

func sonne() -> DirectionalLight3D:
	return get_node("Sonne")

## So hell ist die Sonne ohne Finger, Nacht und andere Schatten. Nie den Wert von gerade eben merken: Läuft dann schon ein
## anderer Schatten oder bricht mittendrin die Schicht durch, bliebe es für immer dunkel.
func sonnenkraft() -> float:
	return float(Look.RIESEN[Look.riese]["staerke"])

## staerke 1 = normale Brise, 6 = Bruno schnarcht.
func wind(dt: float, staerke: float) -> void:
	_wind = lerpf(_wind, staerke, 1.0 - exp(-dt * 2.0))
	_wind_zeit += dt * (0.7 + 0.3 * _wind)
	RenderingServer.global_shader_parameter_set("wind_zeit", _wind_zeit)
	var w := _brise * WIND_NORMAL * _wind / (1.0 + absf(zug) * 3.0) + Vector2(0, zug)
	RenderingServer.global_shader_parameter_set("wind_staerke", w.length())
	RenderingServer.global_shader_parameter_set("wind_richtung", w.normalized())

# ---------- Von oben gesehen (nur beim Fliegen im Admin-Modus) ----------

const DUENN_AB := 96.0           # ab hier werden die Haare zum Rand hin kürzer und weniger
const DUENN_BIS := 138.0
var _von_oben := {}              # Stück Haarwald -> [dicht, dünn]
var _oben := false
var _himmel_unten: Shader = null

## Vom Boden aus sieht man nie, wo der Haarwald aufhört. Aus der Luft läuft er deshalb weich aus.
func von_oben(ja: bool) -> void:
	if ja == _oben:
		return
	_oben = ja
	_himmel_von_oben(ja)
	if ja:
		for m: MultiMeshInstance3D in _wald:
			if m.material_override == Look.material("flaum"):
				if not _von_oben.has(m):
					_von_oben[m] = [m.multimesh, _auslaufend(m.multimesh, m.position)]
				m.multimesh = _von_oben[m][1]
	else:
		for m: MultiMeshInstance3D in _von_oben:
			m.multimesh = _von_oben[m][0]

## Unter dem gemalten Zimmer zieht das Rundbild sonst Streifen. Das sieht man nur von so weit oben.
func _himmel_von_oben(ja: bool) -> void:
	var m := umgebung().sky.sky_material as ShaderMaterial
	if m == null or not m.get_shader_parameter("bild"):
		return
	if _himmel_unten == null:
		_himmel_unten = m.shader
	m.shader = load("res://assets/shader/himmel_oben.gdshader") if ja else _himmel_unten

static func _auslaufend(dicht: MultiMesh, mitte: Vector3) -> MultiMesh:
	var b := dicht.buffer
	if b.is_empty(): # ohne Anzeige gibt es keine Bilddaten
		return dicht
	var weg := PackedFloat32Array()
	for i in dicht.instance_count:
		var o := i * 20
		var r := Vector2(b[o + 3] + mitte.x, b[o + 11] + mitte.z).length()
		var g := 1.0 - smoothstep(DUENN_AB, DUENN_BIS, r)
		if g < fposmod(i * 0.618034, 1.0) * 0.9: # erst werden es weniger ...
			continue
		var h := b.slice(o, o + 20)
		for k: int in [0, 1, 2, 4, 5, 6, 8, 9, 10]: # ... und die übrigen kürzer
			h[k] *= 0.25 + 0.75 * g
		weg.append_array(h)
	var mm := dicht.duplicate() as MultiMesh
	mm.instance_count = weg.size() / 20
	mm.visible_instance_count = mm.instance_count
	mm.buffer = weg
	return mm

## Unter der Wolkendecke von Schicht 19 ist vom Bauch nichts zu sehen, und er soll dort auch keinen Schatten werfen.
func landschaft_zeigen(da: bool) -> void:
	if _landschaft and _landschaft.visible != da:
		_landschaft.visible = da
