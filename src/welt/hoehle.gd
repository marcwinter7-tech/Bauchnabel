class_name Hoehle
extends Node3D
## Die Kaugummihöhle: Decke mit Abflussloch, Weg hinein, Splitter, Froststrahlen und was ein Schuss trifft.

const DECKE := -56.0
const LOCH := 2.2
const TRICHTER_AB := -30.0            # ab hier lenkt der Schacht jeden zum Loch
const SPLITTER := 600
const SPLITTER_S := 2.0
const JE_KLUMPEN := 60

var welt: Welt
var licht: Dictionary                 # Rückgabe von Look.nabel_licht
var laternen: Array = []
var nacht := 0.0
var _klumpen: Klumpen
var _splitter: Array[MultiMesh] = []
var _scherben: Array = []             # [Netz, Platz, Ort, Tempo, Drehachse, Alter, Größe]
var _voll: PackedInt32Array = PackedInt32Array()
var _strahlen: Dictionary = {}        # Spieler -> Froststrahl
var _decke_hoch := PackedFloat32Array()
var _schuss_uhr := 0.0

func aufbauen(w: Welt, k: Klumpen, li: Dictionary) -> void:
	welt = w
	_klumpen = k
	name = "Hoehle"
	licht = li
	for l: OmniLight3D in li["laternen"]:
		laternen.append(l.position)
	Look.kaugummi_licht(laternen, Vector3(0, DECKE - 0.2, 0))
	var d := Modelle.laden("kaugummi_decke")
	d.position.y = DECKE
	add_child(d)
	(d.find_child("Kollision*", true, false) as Node3D).hide()
	var sichtbar := d.find_child("Decke*", true, false) as MeshInstance3D
	sichtbar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	_decke_messen(sichtbar.mesh)
	for i in 6:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Look.netz("eissplitter", "Splitter%d" % i)
		mm.instance_count = SPLITTER / 6
		mm.visible_instance_count = 0
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = Look.material("eissplitter")
		mi.custom_aabb = AABB(Vector3(-20, -80, -20), Vector3(40, 40, 40))
		add_child(mi)
		_splitter.append(mm)

## Höhe der Deckenunterseite auf einem 1-m-Raster, damit niemand mit dem Kopf darin steckt.
func _decke_messen(m: Mesh) -> void:
	_decke_hoch.resize(41 * 41)
	_decke_hoch.fill(0.0)
	for v: Vector3 in m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		for dx: int in [0, 1]:
			for dz: int in [0, 1]:
				var k := clampi(floori(v.z) + dz + 20, 0, 40) * 41 + clampi(floori(v.x) + dx + 20, 0, 40)
				_decke_hoch[k] = minf(_decke_hoch[k], v.y)

func decke_ueber(x: float, z: float) -> float:
	return DECKE + minf(-0.1, _decke_hoch[clampi(roundi(z) + 20, 0, 40) * 41 + clampi(roundi(x) + 20, 0, 40)])

## Hält einen Spieler im Raum: oben im Schacht rutscht man zum Loch, darunter stößt man an die Decke.
func schranke(p: Vector3, war: Vector3) -> Vector3:
	var r := Vector2(p.x, p.z).length()
	if war.y > DECKE - 0.6:
		if p.y > TRICHTER_AB or p.y > Gelaende.LIPPE:
			return p
		var weit := lerpf(LOCH - 0.8, Gelaende.WAND - 0.7, clampf((p.y - DECKE) / (TRICHTER_AB - DECKE), 0.0, 1.0))
		return p if r <= weit else Vector3(p.x / r * weit, p.y, p.z / r * weit)
	if r > LOCH - 0.5:
		p.y = minf(p.y, decke_ueber(p.x, p.z) - Spieler.AUGE - 0.35)
	return p

# ---------- Schüsse ----------

## Alles, was fliegt, zerschlägt Gefrorenes. Jeder prüft nur seine eigenen Schüsse.
func _schuesse_pruefen() -> void:
	var glas := PackedInt32Array()
	for k in _klumpen.liste.size():
		if _klumpen.gefroren(k):
			glas.append(k)
	if glas.is_empty():
		return
	for o in welt.fusselfeld.schuesse_von(welt.ich.id):
		for k in glas:
			if _klumpen.ort(k).distance_squared_to(o) < pow(_klumpen.groesse(_klumpen.liste[k]) + 0.45, 2.0):
				welt.schichtwelt.schlag_melden(k)
				return

# ---------- Splitter ----------

func splittern(o: Vector3, g: float) -> void:
	welt.effekte.zeigen("frost", o)
	welt.effekte.zeigen("eisstaub", o)
	for n in JE_KLUMPEN:
		if _scherben.size() >= SPLITTER:
			break
		var r := Vector3(randfn(0, 1), randfn(0.15, 0.8), randfn(0, 1)).normalized()
		_scherben.append([n % 6, o + r * g * randf_range(0.4, 1.0), r * randf_range(2.0, 9.0) + Vector3.UP * 1.5, Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5).normalized() * randf_range(3.0, 12.0), 0.0, randf_range(0.18, 0.6) * clampf(g / 1.6, 0.6, 1.4), Basis.from_euler(Vector3(randf(), randf(), randf()) * TAU)])

func _splitter_bewegen(dt: float) -> void:
	var n := [0, 0, 0, 0, 0, 0]
	var i := 0
	while i < _scherben.size():
		var s: Array = _scherben[i]
		s[4] += dt
		if s[4] > SPLITTER_S:
			_scherben[i] = _scherben[-1]
			_scherben.pop_back()
			continue
		i += 1
		var o: Vector3 = s[1]
		var v: Vector3 = s[2]
		v.y -= 14.0 * dt
		o += v * dt
		var boden := welt.gelaende.hoehe(o.x, o.z) + 0.08
		if o.y < boden:
			o.y = boden
			v = Vector3(v.x * 0.4, -v.y * 0.35, v.z * 0.4)
			s[3] *= 0.4
		s[1] = o
		s[2] = v
		var dreh: Vector3 = s[3]
		if dreh.length() > 0.1:
			s[6] = (s[6] as Basis).rotated(dreh.normalized(), dreh.length() * dt)
		var art: int = s[0]
		var gr: float = s[5] * (1.0 - smoothstep(1.4, SPLITTER_S, s[4]))
		if n[art] < _splitter[art].instance_count:
			_splitter[art].set_instance_transform(n[art], Transform3D((s[6] as Basis).scaled(Vector3.ONE * maxf(gr, 0.001)), o))
			n[art] += 1
	for a in 6:
		_splitter[a].visible_instance_count = n[a]

## Bruno kaut im Schlaf: Alle weichen Fäden schwingen, der Boden drückt, alle federn mit.
const KAUT_S := 9.0
var _kaut := -1.0

func kaut() -> bool:
	return _kaut >= 0.0

func kauen() -> void:
	_kaut = 0.0
	welt.hinweis.emit("Bruno kaut im Schlaf. Alles federt!")

func _kauen(dt: float) -> void:
	var takt := 0.9
	var war := int(_kaut / takt)
	_kaut += dt
	var stark := 1.0 - smoothstep(KAUT_S - 2.0, KAUT_S, _kaut)
	Klang.schleife("bruno_kaut", stark if _kaut < KAUT_S else 0.0)
	if _kaut >= KAUT_S:
		_kaut = -1.0
		return
	if int(_kaut / takt) == war:
		return
	var i := 0
	for f in _klumpen.faeden.liste:
		if f.da and f.frost < 0.5:
			i += 1
			if i % 3 == war % 3:
				_klumpen.faeden.zupfen(f, 0.8)
	for b in _klumpen.liste:
		b.neig.stoss(Vector3(randf_range(-1, 1), 2.2, randf_range(-1, 1)) * stark)
	var ich := welt.ich
	ich.wackeln(0.35 * stark)
	if ich.am_boden and ich.im_nabel() and not ich.gebunden and not ich.sitzt and ich.ort.y < DECKE:
		ich.schleudern(ich.tempo + Vector3.UP * 5.0 * stark)
		ich.geschleudert = false

func _process(dt: float) -> void:
	if _kaut >= 0.0:
		_kauen(dt)
	_splitter_bewegen(dt)
	_schuss_uhr -= dt
	if _schuss_uhr <= 0.0:
		_schuss_uhr = 0.033
		_schuesse_pruefen()
	for id: int in welt.spieler:
		var p: Spieler = welt.spieler[id]
		if not _strahlen.has(id):
			_strahlen[id] = Froststrahl.new()
			add_child(_strahlen[id])
		var an := p.werkzeug == "frost" and (p.frost.an if p.lokal else p.figur.arbeitet)
		var o := p.ansicht.muendung_welt() if p.lokal else (p.muendung()["ort"] as Vector3) + Vector3.UP * welt.gelaende.versatz(p.ort.x, p.ort.z)
		(_strahlen[id] as Froststrahl).zeigen(an, o, p.blick(), p.frost.art() if p.lokal else "")
	for id: int in _strahlen.keys():
		if not welt.spieler.has(id):
			(_strahlen[id] as Node).queue_free()
			_strahlen.erase(id)

## Der geschnippte Eiswürfel: fliegt sichtbar hin.
func wurf_zeigen(von: Vector3, nach: Vector3, dauer: float) -> void:
	var w := MeshInstance3D.new()
	w.mesh = Look.netz("eissplitter", "Splitter%d" % (randi() % 6))
	w.material_override = Look.material("eissplitter")
	w.scale = Vector3.ONE * 0.4
	w.position = von
	add_child(w)
	var t := w.create_tween().set_parallel()
	t.tween_property(w, "position", nach, dauer)
	t.tween_property(w, "rotation", Vector3(9, 4, 6), dauer)
	t.chain().tween_callback(w.queue_free)
