class_name Stadt
extends Node3D
## Die Milbenstadt selbst: Pflaster, 109 Häuser, Laternen, Licht. Hier geht nie etwas kaputt, hier geht nur Licht an.
## Welche Kruste noch liegt, weiß kruste.gd. Das Aussehen kommt aus assets/look.gd.

const UMZEICHNEN_S := 0.12
const NAH_M := 11.0
const MITTEL_M := 21.0
const KRUSTE_NAH_M := 14.0
const PLATTEN := ["Garten", "Tuer", "Fenster", "Dach"]     # die letzte in der Liste fällt zuerst
const PLATTE_MITTE := {"Dach": Vector3(0, 2.6, 0), "Fenster": Vector3(0, 1.6, 0.5), "Tuer": Vector3(0, 0.9, 1.0), "Garten": Vector3(0, 0.3, 1.3)}
const FALLEN_S := 0.62
const SCHUETTELT_AB := 0.45
const STILL_AB := 1.2
const LICHT_AB := 2.1
const TUER_AB := 2.45
const LAMPEN := 4
## Was am Markt fest steht: Brunnen, Balkon der Königin, Bühne, drei Stände. x, z, Radius, Höhe
const FESTES := [[0.0, 0.0, 2.2, 1.2], [0.0, -5.4, 1.55, 5.0], [5.3, -1.0, 1.75, 1.1], [4.71, 3.03, 1.0, 2.4], [-4.81, 2.87, 1.0, 2.4], [-3.85, -4.07, 1.0, 2.4], [3.7, -4.6, 0.8, 2.2]] # zuletzt das Schwarze Brett
const SCHILDER := ["Bäckerei", "Zimmer frei", "Bitte nicht saugen", "Frisör für acht Beine", "Hier wohnt Oma Krümel", "Hutladen", "Schuhe (nur Achterpacks)", "Flusenwäscherei",
	"Post", "Heute Suppe", "Morgen Suppe", "Schule", "Feuerwehr", "Vorsicht, Baby schläft", "Tanzstunde", "Schrauben & Söhne", "Museum für Staub", "Kein Eingang", "Doch ein Eingang",
	"Krümelbank", "Zum goldenen Fussel", "Kitzelschule", "Uhrmacher", "Assel entlaufen", "Bürgermeisterei", "Käseladen", "Optiker (große Augen)", "Betten aus Watte", "Bei Berta",
	"Pfeifenbauer", "Drei Treppen, kein Aufzug", "Bin gleich zurück", "Knopf und Zwirn", "Eis (Sorte: Fussel)", "Mittagsschlaf", "Sauberste Fenster der Stadt"]

class Bau:
	var licht := 0.0
	var staub := 0.75
	var uhr := -1.0                   # Sekunden, seit die letzte Platte fiel
	var ruck := Vector3.ZERO

class Platte:
	var bild: MultiMeshInstance3D
	var haus: Transform3D
	var mitte: Vector3
	var hin: Vector3
	var achse: Vector3
	var uhr := 0.0

signal haus_leuchtet(nr: int)         # Licht ist an
signal tuer_offen(nr: int)            # Tür geht auf, die Familie schaut heraus

var welt: Welt
var masse: StadtMasse
var kruste: Kruste
var plan: Array = Look.stadtplan()
var bauten: Array[Bau] = []
var sperren: Array = []               # [Ort, Radius, Höhe] von allem, worum man herumgehen muss
var unruhig := true                   # etwas wackelt, jedes Bild neu zeichnen
var _form := PackedInt32Array()       # je Haus: Entfernungsstufe und Zahl der Platten
var _stand: Array = []                # je Haus: Wackeln, Licht, Staub, Risse, wie zuletzt gezeichnet
var _faecher: Array = []              # je Haus: [MultiMesh, Platz darin], erst das Haus, dann die Platten
var fest := false                     # alle Laternen und Girlanden an
var brunnen := Vector3.ZERO          # so weit steht er neben seinem Platz
var loch := 0.0
var waerme := 0.0                     # 0 = dunkel und kalt, 1 = Weihnachtsmarkt

var _haus_mm: Dictionary = {}         # "HausNah0" -> MultiMesh
var _kruste_mm: Dictionary = {}
var _uhr := 0.0
var _gezeichnet := Vector3.INF
var _platten: Array[Platte] = []
var _teile: Dictionary = {}
var _laterne_an := PackedByteArray()
var _licht: Dictionary
var _waerme_gesetzt := -1.0
var _karte: Image
var _karte_bild: ImageTexture
var _karte_neu := false
var _nachbarn: Dictionary = {}        # Punkt ohne eigene Wehe -> Punkte ringsum
var _haengt_an: Dictionary = {}       # Punkt mit Wehe -> Punkte ohne, die sich nach ihm richten
var _karte_bytes := PackedByteArray()
var _karte_offen: Dictionary = {}     # Punkte, die neu zu rechnen sind
var _hoefe := PackedByteArray()       # vor befreiten Häusern ist immer gekehrt
var _lampen: Array[OmniLight3D] = []
var _rauch: Array[GPUParticles3D] = []
var _marken: Dictionary = {}
var _schilder: Dictionary = {}

## Der Staub auf dem Pflaster ist derselbe Stoff, nur als Höhenfeld. Er muss da sein, bevor MasseBild ihn holt.
static func staub_stoff() -> void:
	if Look._mat.has("milben_staub"):
		return
	var m: ShaderMaterial = Look.material("milben_boden").duplicate()
	m.set_shader_parameter("hoehenfeld", true)
	m.set_shader_parameter("sauber", null)
	Look._mat["milben_staub"] = m

func aufbauen(w: Welt, m: StadtMasse, licht: Dictionary) -> void:
	welt = w
	masse = m
	_licht = licht
	name = "Stadt"
	for nr in plan.size():
		var b := Bau.new()
		bauten.append(b)
		var t: Transform3D = plan[nr][0]
		sperren.append([t.origin, 1.55 * t.basis.get_scale().x, 2.4])
	for f: Array in FESTES:
		sperren.append([Vector3(f[0], -98.0, f[1]), f[2] + 0.25, f[3]])
	Look.stadt_grund_bauen(self)
	_teile = Look.stadt_ausstatten(self, 0.0, true, 0.6)
	if _teile.has("Girlande"):
		_teile["Girlande"].visible = false
	Spiel.gekauft.connect(_gekauft)
	_laterne_an.resize(_teile["laternen"].size())
	for lod: String in ["Nah", "Mittel", "Fern"]:
		for f in 6:
			_haus_mm["Haus%s%d" % [lod, f]] = _mm("milbenhaus", "Haus%s%d" % [lod, f], "milbenhaus", 109)
	for p: String in PLATTEN:
		for lod: String in ["Nah", "Fern"]:
			for f in 6:
				_kruste_mm["Kruste%s%s%d" % [p, lod, f]] = _mm("milbenkruste", "Kruste%s%s%d" % [p, lod, f], "milbenkruste", 109)
	var quelle: Node3D = load(Look.M + "milbenhaus.glb").instantiate()
	for n: String in ["Tuer", "Schild", "Rauch"]:
		for f in 6:
			_marken[n + str(f)] = (quelle.find_child(n + str(f), true, false) as Node3D).position
	quelle.free()
	for i in LAMPEN:
		var l := OmniLight3D.new()
		l.light_color = Color("ffb868")
		l.light_energy = 0.0
		l.omni_range = 7.0
		l.omni_attenuation = 1.4
		l.shadow_enabled = false
		add_child(l)
		_lampen.append(l)
	for i in 6:
		_rauch.append(_rauch_bauen())

## Nach der Kruste: Wer schon frei ist, leuchtet sofort.
func einrichten(k: Kruste) -> void:
	kruste = k
	var lichter := []
	for nr in plan.size():
		var b := bauten[nr]
		var schon: bool = nr in Spiel.stand.haus_licht
		if kruste.platten(nr) == 0:
			b.licht = 1.0
			b.staub = 0.0 if kruste._von_haus.has(nr) else 0.35
			b.uhr = 99.0
			lichter.append([Look.licht_vor(plan[nr][0]), 1.0])
			_schild_zeigen(nr)
			_hof_kehren(nr, false)
		else:
			b.licht = 0.75 if schon else 0.0
	Look.stadt_licht(lichter)
	_laternen_pruefen(true)
	waerme = _waerme_soll()
	_karte_anlegen()
	_waerme_setzen()

func _mm(datei: String, netz: String, stoff: String, n: int) -> MultiMesh:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_custom_data = true
	m.mesh = Look.netz(datei, netz)
	m.instance_count = n
	m.visible_instance_count = 0
	var i := MultiMeshInstance3D.new()
	i.multimesh = m
	i.material_override = Look.material(stoff)
	i.custom_aabb = AABB(Vector3(-21, -100, -21), Vector3(42, 30, 42))
	add_child(i)
	return m

## Ist die Wand der untersten Stufe in dieser Richtung frei von Treppen, Leitern und Trichtern?
func wand_frei(w: float) -> bool:
	for q: Array in Look.RAMPEN:
		if q[0] < 10.0 and absf(angle_difference(w, q[1])) < 0.24:
			return false
	for i in 4:
		if absf(angle_difference(w, TAU * i / 4.0 + 0.95)) < 0.12:
			return false
	for t in welt.schichtwelt.trichter.liste:
		if Vector2(t.x - sin(w) * 9.0, t.z - cos(w) * 9.0).length() < 3.6:
			return false
	return true

## Die Milben heben den Brunnen an und tragen ihn beiseite.
func brunnen_setzen(weg: Vector3, hoch: float) -> void:
	(_teile["Brunnen"].multimesh as MultiMesh).set_instance_transform(0, Transform3D(Basis(), Vector3(0, -98, 0) + weg + Vector3.UP * hoch))
	brunnen = weg
	sperren[plan.size()][0] = Vector3(0, -98, 0) + weg

## Die Kellerluke ist offen: Im Pflaster ist ein Loch, und man fällt hindurch.
func loch_auf(radius: float) -> void:
	loch = radius
	for n: String in ["milben_boden", "milben_staub"]:
		Look.material(n).set_shader_parameter("schacht", radius)

func _exit_tree() -> void:
	if loch > 0.0:
		loch_auf(0.0)

## Der Finger tippt aufs Dach: Das Haus gibt nach und federt zurück.
func stupsen(nr: int) -> void:
	var tw := create_tween()
	tw.tween_method(func(f: float) -> void:
		bauten[nr].ruck = Vector3(0, -0.5 * exp(-f * 5.0) * cos(f * 15.0), 0)
		unruhig = true, 0.0, 1.0, 0.8)
	tw.tween_callback(func() -> void: bauten[nr].ruck = Vector3.ZERO)

func frei(nr: int) -> bool:
	return kruste.platten(nr) == 0

func befreite() -> int:
	var n := 0
	for nr in plan.size():
		if frei(nr):
			n += 1
	return n

func marke(nr: int, was: String) -> Vector3:
	return (plan[nr][0] as Transform3D) * (_marken[was + str(plan[nr][1])] as Vector3)

# ---------- Zeichnen ----------

func _process(dt: float) -> void:
	position.y = welt.gelaende.versatz(0, 9)
	_uhr += dt
	_wachen(dt)
	_platten_bewegen(dt)
	var auge := welt.ich.auge()
	if unruhig or (_uhr > UMZEICHNEN_S and auge.distance_to(_gezeichnet) > 1.2):
		_zeichnen(auge)
	_waerme_nachziehen(dt)
	_karte_schreiben()
	_lampen_stellen(auge, dt)
	_rauchen(auge, dt)

## Welches Netz ein Haus zeigt, ändert sich selten. Solange alle dabei bleiben, wird nur neu geschrieben, was wackelt oder leuchtet.
func _zeichnen(auge: Vector3) -> void:
	_uhr = 0.0
	_gezeichnet = auge
	unruhig = false
	var neu := _form.size() != plan.size()
	if neu:
		_form.resize(plan.size())
		_stand.resize(plan.size())
		_faecher.resize(plan.size())
	for nr in plan.size():
		var d := auge.distance_to((plan[nr][0] as Transform3D).origin)
		var form := (0 if d < NAH_M else 1 if d < MITTEL_M else 2) + 3 * kruste.platten(nr) + (0 if d < KRUSTE_NAH_M else 100)
		if form != _form[nr]:
			_form[nr] = form
			neu = true
	if neu:
		_faecher_verteilen()
	for nr in plan.size():
		var b := bauten[nr]
		var ruck := b.ruck + kruste.ruck(nr)
		var stand := [ruck, b.licht, b.staub, kruste.risse(nr)]
		if not neu and stand == _stand[nr]:
			continue
		_stand[nr] = stand
		var t: Transform3D = plan[nr][0]
		var z: float = plan[nr][2]
		if ruck != Vector3.ZERO:
			t = Transform3D(Basis(Vector3(ruck.z, 0, -ruck.x).normalized() if absf(ruck.x) + absf(ruck.z) > 0.0001 else Vector3.RIGHT, Vector2(ruck.x, ruck.z).length() * 0.35) * t.basis.scaled_local(Vector3(1.0 - ruck.y * 0.3, 1.0 + ruck.y * 0.5, 1.0 - ruck.y * 0.3)), t.origin)
		var l: Array = _faecher[nr]
		for i in l.size(): # zuerst das Haus, dann seine Platten, die äußerste hat Risse
			var m: MultiMesh = l[i][0]
			m.set_instance_transform(l[i][1], t)
			m.set_instance_custom_data(l[i][1], Color(b.licht, b.staub, 0, z) if i == 0 else Color(stand[3] if i == l.size() - 1 else 0.0, 0, 0, z))

func _faecher_verteilen() -> void:
	var n: Dictionary = {}
	for nr in plan.size():
		var f: int = plan[nr][1]
		var form := _form[nr] % 100
		var l := [_haus_mm["Haus%s%d" % [["Nah", "Mittel", "Fern"][form % 3], f]]]
		for i in form / 3:
			l.append(_kruste_mm["Kruste%s%s%d" % [PLATTEN[i], "Nah" if _form[nr] < 100 else "Fern", f]])
		for i in l.size():
			var platz: int = n.get(l[i], 0)
			n[l[i]] = platz + 1
			l[i] = [l[i], platz]
		_faecher[nr] = l
	for q: Dictionary in [_haus_mm, _kruste_mm]:
		for m: MultiMesh in q.values():
			m.visible_instance_count = n.get(m, 0)

# ---------- Platten fallen, das Haus wacht auf ----------

func platten_fallen(nr: int, vorher: int, nachher: int, hin: Vector3) -> void:
	for i in range(nachher, vorher):
		var p := Platte.new()
		p.haus = plan[nr][0]
		p.mitte = PLATTE_MITTE[PLATTEN[i]]
		p.hin = hin
		p.achse = Vector3.UP.cross(hin).normalized()
		var m := _mm("milbenkruste", "Kruste%sNah%d" % [PLATTEN[i], plan[nr][1]], "milbenkruste", 1)
		m.visible_instance_count = 1
		m.set_instance_transform(0, p.haus)
		m.set_instance_custom_data(0, Color(1, 0, 0, plan[nr][2]))
		p.bild = get_child(get_child_count() - 1)
		_platten.append(p)
	unruhig = true

func platten_weg(nr: int, _vorher: int) -> void:
	welt.effekte.zeigen("staub", marke(nr, "Tuer") + Vector3.UP)
	unruhig = true

func _platten_bewegen(dt: float) -> void:
	for p: Platte in _platten.duplicate():
		p.uhr += dt
		var t := p.uhr
		var um := p.haus * p.mitte
		var weg := p.hin * (1.9 * t) + Vector3.DOWN * maxf(0.0, 6.5 * t * t - 0.5 * t)
		var tief := um.y + weg.y - (p.haus.origin.y + 0.2)
		if t > FALLEN_S or tief < 0.0 and t > 0.25:
			var o := um + weg
			o.y = maxf(o.y, p.haus.origin.y + 0.3)
			for k in 3:
				welt.effekte.zeigen("staub", o + p.achse * (k - 1) * 0.8)
			welt.effekte.zeigen("kruemel", o)
			p.bild.queue_free()
			_platten.erase(p)
			continue
		var dreh := Basis(p.achse, minf(1.5, 3.4 * t * t))
		p.bild.multimesh.set_instance_transform(0, Transform3D(dreh, um + weg) * Transform3D(p.haus.basis, p.haus.origin - um))

func befreien(nr: int) -> void:
	bauten[nr].uhr = 0.0
	Spiel.haus_befreit(nr)
	unruhig = true

## Die Reihenfolge trägt den Moment: Schütteln, Stille, Licht, Tür.
func _wachen(dt: float) -> void:
	for nr in bauten.size():
		var b := bauten[nr]
		if b.uhr < 0.0 or b.uhr > 6.0:
			continue
		var vor := b.uhr
		b.uhr += dt
		unruhig = true
		var t := b.uhr
		var o: Vector3 = (plan[nr][0] as Transform3D).origin
		if _ab(vor, t, SCHUETTELT_AB):
			Klang.spiele("haus_schuettelt", o)
			for k in 4:
				welt.effekte.zeigen("staub", o + Vector3(cos(k * 1.6), 1.0 + 0.5 * k, sin(k * 1.6)))
			welt.effekte.zeigen("kruemel", o + Vector3.UP * 2.0)
		if t > SCHUETTELT_AB and t < STILL_AB:
			var a := sin((t - SCHUETTELT_AB) / (STILL_AB - SCHUETTELT_AB) * PI)
			b.ruck = Vector3(sin(t * 52.0), 0.35 * sin(t * 38.0), cos(t * 47.0) * 0.6) * 0.32 * a
			b.staub = lerpf(0.75, 0.0, smoothstep(SCHUETTELT_AB, STILL_AB, t))
		elif t < LICHT_AB:
			b.ruck = Vector3.ZERO
			b.staub = 0.0 if t > STILL_AB else b.staub
		else: # Licht flackert einmal und bleibt, das Haus streckt sich
			var s := t - LICHT_AB
			b.licht = 1.0 if s > 0.22 or s < 0.07 else 0.25
			b.ruck = Vector3(0, 0.22 * exp(-s * 5.0) * sin(s * 17.0), 0)
		if _ab(vor, t, LICHT_AB):
			Klang.spiele("haus_licht", o)
			Look.stadt_licht_dazu(Look.licht_vor(plan[nr][0]))
			_hof_kehren(nr, true)
			_laternen_pruefen(false)
			haus_leuchtet.emit(nr)
		if _ab(vor, t, TUER_AB):
			Klang.spiele("haus_tuer", marke(nr, "Tuer"), Milben.tonhoehe(Spiel.stand.haus_licht.size()))
			welt.effekte.zeigen("funken", marke(nr, "Tuer") + Vector3.UP * 1.2)
			_schild_zeigen(nr, true)
			tuer_offen.emit(nr)
		if t > 5.0:
			b.ruck = Vector3.ZERO
			b.licht = 1.0

static func _ab(vor: float, jetzt: float, wann: float) -> bool:
	return vor < wann and jetzt >= wann

## Ein Brett an der Hauswand, das nach dem Aufhängen noch kurz schaukelt.
func _schild_zeigen(nr: int, schwingt := false) -> void:
	if _schilder.has(nr):
		return
	var t: Transform3D = plan[nr][0]
	var n := Node3D.new()
	n.transform = Transform3D(t.basis, marke(nr, "Schild") + t.basis.z * 0.22)
	var brett := MeshInstance3D.new()
	var form := BoxMesh.new()
	form.size = Vector3(0.95, 0.42, 0.045)
	brett.mesh = form
	brett.position.y = -0.24
	brett.material_override = Look.stoff("HolzHell")
	n.add_child(brett)
	var schrift := Label3D.new()
	schrift.text = SCHILDER[(nr * 7) % SCHILDER.size()]
	schrift.font = Stil.anzeige()
	schrift.font_size = 44
	schrift.outline_size = 0
	schrift.pixel_size = 0.0021
	schrift.width = 400
	schrift.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	schrift.line_spacing = -8
	schrift.modulate = Color("3a2016")
	schrift.position = Vector3(0, -0.24, 0.03)
	schrift.visibility_range_end = 13.0
	n.add_child(schrift)
	add_child(n)
	_schilder[nr] = n
	if schwingt:
		n.rotation.z = 0.7
		var tw := n.create_tween()
		tw.tween_property(n, "rotation:z", t.basis.get_euler().z, 1.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

# ---------- Licht ----------

func _waerme_soll() -> float:
	return 1.0 if fest else clampf(befreite() / 62.0, 0.0, 0.9)

func _waerme_nachziehen(dt: float) -> void:
	waerme = move_toward(waerme, _waerme_soll(), dt * 0.05)
	if absf(waerme - _waerme_gesetzt) > 0.004:
		_waerme_setzen()

func _waerme_setzen() -> void:
	_waerme_gesetzt = waerme
	Look.stadt_setzen(waerme, _licht)
	_putzen()

## Je mehr Häuser frei sind, desto weniger Staub liegt auf Bühne, Treppen und Ständen. Der Stand des Basars ist immer geputzt.
func _putzen() -> void:
	if fest:
		return
	for n: String in _teile:
		if n in ["laternen", "Laterne"]:
			continue
		var mm: MultiMesh = _teile[n].multimesh
		for i in mm.instance_count:
			var c := mm.get_instance_custom_data(i)
			var basar := n == "Marktstand" and i == 0 and Spiel.frei("basar")
			mm.set_instance_custom_data(i, Color(1.0 if basar else 0.0, 0.0 if basar else 0.6 * (1.0 - waerme), c.b, c.a))

func _gekauft(id: String, _stufe := 1) -> void:
	if id == "basar":
		_putzen()

## Eine Laterne geht an, sobald in ihrer Nähe jemand wohnt. Drei am Markt brennen von Anfang an.
func _laternen_pruefen(alles: bool) -> void:
	var mm: MultiMesh = _teile["Laterne"].multimesh
	for i in _laterne_an.size():
		var o: Vector3 = _teile["laternen"][i][0].origin
		var an := fest or i in [0, 3, 5]
		for nr in plan.size():
			if not an and bauten[nr].licht > 0.9 and (plan[nr][0] as Transform3D).origin.distance_to(o) < 3.4:
				an = true
		if (an and _laterne_an[i] == 0) or alles:
			var c := mm.get_instance_custom_data(i)
			mm.set_instance_custom_data(i, Color(1.0 if an else 0.0, 0.25 if an else 0.6, c.b, c.a))
			if an:
				Look.stadt_licht_dazu(_teile["laternen"][i][0] * Vector3(0.06, 1.6, 0.62), 0.8)
		_laterne_an[i] = 1 if an else 0

## Straßenfest: alles an, auf einen Schlag.
func fest_an() -> void:
	fest = true
	_laternen_pruefen(false)
	for n: String in _teile:
		if n != "laternen":
			var mm: MultiMesh = _teile[n].multimesh
			for i in mm.instance_count:
				var c := mm.get_instance_custom_data(i)
				mm.set_instance_custom_data(i, Color(1.0, 0.0, c.b, c.a))
	if _teile.has("Girlande"):
		_teile["Girlande"].visible = true
	Look.stadt_licht_dazu(Vector3(0, -95.5, -4.4), 1.4)
	Look.stadt_licht_dazu(Vector3(4.2, -96, -1.0), 1.2)

## Wenige echte Lampen, sie stehen immer vor den nächsten hellen Türen.
func _lampen_stellen(auge: Vector3, dt: float) -> void:
	var nah: Array = []
	for nr in plan.size():
		if bauten[nr].licht > 0.9:
			nah.append([auge.distance_to((plan[nr][0] as Transform3D).origin), nr])
	nah.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var soll: Array[int] = []
	for i in mini(LAMPEN, nah.size()):
		soll.append(nah[i][1])
	for l in _lampen:
		var nr: int = l.get_meta("haus", -1)
		if nr >= 0 and nr in soll:
			soll.erase(nr)
			l.light_energy = move_toward(l.light_energy, 1.25, dt * 2.0)
		else:
			l.light_energy = move_toward(l.light_energy, 0.0, dt * 2.5)
	for l in _lampen:
		if l.light_energy <= 0.0 and not soll.is_empty():
			var nr: int = soll.pop_front()
			l.set_meta("haus", nr)
			l.position = Look.licht_vor(plan[nr][0]) + Vector3.UP * 0.7

# ---------- Gekehrtes Pflaster ----------

func _karte_anlegen() -> void:
	var n := Masse.N
	_hoefe.resize(n * n)
	for k in n * n:
		if masse.anfang[k] > 0.12:
			continue
		var l := PackedInt32Array()
		for r: int in [2, 4, 6]:
			for d: Vector2i in [Vector2i(r, 0), Vector2i(-r, 0), Vector2i(0, r), Vector2i(0, -r), Vector2i(r, r), Vector2i(-r, r), Vector2i(r, -r), Vector2i(-r, -r)]:
				var i := k % n + d.x
				var j := k / n + d.y
				if i >= 0 and j >= 0 and i < n and j < n and masse.anfang[j * n + i] > 0.12:
					l.append(j * n + i)
			if l.size() >= 3:
				break
		_nachbarn[k] = l
		for q in l:
			_haengt_an.get_or_add(q, []).append(k)
	_karte = Image.create(n, n, false, Image.FORMAT_L8)
	_karte_bild = ImageTexture.create_from_image(_karte)
	Look.material("milben_boden").set_shader_parameter("sauber", _karte_bild)
	_karte_neu = true

## punkte = was sich geändert hat, leer = alles. Ganz neu gerechnet kostet die Karte rund 8 ms, darum nur, was betroffen ist.
func gekehrt(punkte: Dictionary) -> void:
	_karte_neu = true
	if punkte.is_empty():
		_karte_bytes.resize(0)
	for k: int in punkte:
		_karte_offen[k] = true
		for q: int in _haengt_an.get(k, []):
			_karte_offen[q] = true

func _hof_kehren(nr: int, _jetzt: bool) -> void:
	_hoefe.resize(Masse.N * Masse.N)
	var t: Transform3D = plan[nr][0]
	var o := t * Vector3(0, 0, 1.7)
	var r := 5
	var ci := roundi((o.x + Masse.HALB) / Masse.M)
	var cj := roundi((o.z + Masse.HALB) / Masse.M)
	for j in range(maxi(0, cj - r), mini(Masse.N, cj + r + 1)):
		for i in range(maxi(0, ci - r), mini(Masse.N, ci + r + 1)):
			var g := smoothstep(2.6, 1.3, Vector2(i - ci, j - cj).length() * Masse.M)
			var k := j * Masse.N + i
			_hoefe[k] = maxi(_hoefe[k], int(g * 255.0))
			_karte_offen[k] = true
	_karte_neu = true

var _karte_uhr := 0.0

func _karte_schreiben() -> void:
	_karte_uhr += get_process_delta_time()
	if not _karte_neu or _karte_uhr < 0.25:
		return
	_karte_uhr = 0.0
	_karte_neu = false
	if _karte_bytes.is_empty():
		_karte_bytes.resize(Masse.N * Masse.N)
		for k in _karte_bytes.size():
			_karte_offen[k] = true
	for k: int in _karte_offen:
		var s := masse.sauber(k)
		if s < 0.0:
			s = 0.0
			var l: PackedInt32Array = _nachbarn.get(k, PackedInt32Array())
			for q in l:
				s += masse.sauber(q)
			s = s / maxi(1, l.size())
		_karte_bytes[k] = maxi(_hoefe[k], int(clampf(s * 1.15, 0.0, 1.0) * 255.0))
	_karte_offen.clear()
	_karte.set_data(Masse.N, Masse.N, false, Image.FORMAT_L8, _karte_bytes)
	_karte_bild.update(_karte)

# ---------- Schornsteine ----------

func _rauch_bauen() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 9
	p.lifetime = 3.2
	p.emitting = false
	p.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 6, 4))
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3.UP
	m.spread = 14.0
	m.initial_velocity_min = 0.35
	m.initial_velocity_max = 0.6
	m.gravity = Vector3(0.08, 0.1, 0.05)
	m.scale_min = 0.6
	m.scale_max = 1.1
	var k := Curve.new()
	k.add_point(Vector2(0, 0.25))
	k.add_point(Vector2(1, 1.0))
	var kt := CurveTexture.new()
	kt.curve = k
	m.scale_curve = kt
	var g := Gradient.new()
	g.set_color(0, Color(0.95, 0.88, 0.82, 0.0))
	g.add_point(0.15, Color(0.95, 0.88, 0.82, 0.34))
	g.set_color(g.get_point_count() - 1, Color(0.8, 0.78, 0.85, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.62, 0.62)
	var s := StandardMaterial3D.new()
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.vertex_color_use_as_albedo = true
	s.albedo_texture = Effekte._weich()
	q.material = s
	p.draw_pass_1 = q
	add_child(p)
	return p

var _rauch_uhr := 0.0

## Rauch steigt nur aus den nächsten bewohnten Häusern, reihum.
func _rauchen(auge: Vector3, dt: float) -> void:
	_rauch_uhr -= dt
	if _rauch_uhr > 0.0:
		return
	_rauch_uhr = 1.0
	var nah: Array = []
	for nr in plan.size():
		if bauten[nr].licht > 0.9 and bauten[nr].uhr > 3.0 and int(plan[nr][2] * 10.0) % 2 == 0:
			nah.append([auge.distance_to((plan[nr][0] as Transform3D).origin), nr])
	nah.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in _rauch.size():
		var p := _rauch[i]
		p.emitting = i < nah.size()
		if p.emitting:
			p.position = marke(nah[i][1], "Rauch")
