class_name Druckwelle
extends Node3D
## Alles, was die Basskanone und ihre Verwandten auslösen, in jeder Schicht: die sichtbare Welle, Loses im Bogen, Arbeit an allem,
## was im Weg steht, und die Gewitterwolken des Umbaus. Der Gastgeber rechnet einmal, jeder Rechner zeichnet selbst.

const LAUF_S := 0.48                  # so lange läuft die Welle bis ans Ende des Kegels
const WELLEN := 6
const VIEL_LOSES := 1500              # ab hier hebt die Welle immer weniger neuen Staub vom Boden
const WOLKE_WEITER_M := 2.2
const WOLKE_KEGEL_M := 5.0
const DIREKT := 0.6                   # so viel macht beim Umbau schon der Schuss, den Rest die Wolke
const MITSCHIEBEN := 7.0              # Mitspieler im Weg rutschen ein Stück mit

class Welle:
	var bild: MeshInstance3D
	var uhr := 99.0
	var weit := 10.0
	var staerke := 1.0

class Wolke:
	var bild: Node3D
	var ort := Vector3.ZERO
	var hin := Vector3.FORWARD
	var arbeit := 0.0
	var noch := 4
	var von := 1
	var uhr := 0.0

signal geschossen(wer: int, von: Vector3, hin: Vector3, ladung: float)

var welt: Welt
var geflogen := 0                     # Teile der letzten Welle, nur zum Messen
var plektren := Plektren.new()
var boxen := Monitorboxen.new()
var _wellen: Array[Welle] = []
var _wolken: Array[Wolke] = []
var _dran := 0

func _ready() -> void:
	var netz := _segel()
	for k in WELLEN:
		var w := Welle.new()
		w.bild = MeshInstance3D.new()
		w.bild.mesh = netz
		w.bild.material_override = stoff()
		w.bild.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.bild.custom_aabb = AABB(Vector3(-12, -2, -12), Vector3(24, 6, 24))
		w.bild.visible = false
		add_child(w.bild)
		_wellen.append(w)
	plektren.welt = welt
	add_child(plektren)
	boxen.name = "Monitorboxen"
	boxen.welle = self
	boxen.welt = welt
	add_child(boxen)
	Klang.takt.geschlagen.connect(_schlag)

static func stoff() -> ShaderMaterial:
	if not Look._mat.has("luftwelle"):
		var m := ShaderMaterial.new()
		m.shader = load("res://src/welt/luftwelle.gdshader")
		m.set_shader_parameter("rausch", load("res://assets/texturen/rausch3d.res"))
		Look._mat["luftwelle"] = m
	return Look._mat["luftwelle"]

static func _segel() -> ArrayMesh:
	const N := 28
	const H := 8
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	for j in H + 1:
		for i in N + 1:
			v.append(Vector3(i * 2.0 / N - 1.0, float(j) / H, 0))
	for j in H:
		for i in N:
			var a := j * (N + 1) + i
			ix.append_array([a, a + 1, a + N + 1, a + 1, a + N + 2, a + N + 1])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

static func zahlen() -> Dictionary:
	return Boxengraben.zahlen(Spiel.bal)

static func kraft_von(wer: int) -> float:
	return float(Spiel.werte(Spiel.profil_von(wer))["loesekraft"]) * float(Spiel.bal.roh["rechenmodell"]["loese_je_kraft"])

# ---------- Ein Schuss ----------

## luft: Im Augenblick des Schusses hüpft gerade alles. Das zählt beim Schützen, nicht beim Gastgeber.
func schiessen(o: Vector3, hin: Vector3, arbeit: float, ladung: float, luft: bool, donner: bool) -> void:
	_schuss.rpc(o, hin, arbeit, ladung, luft, donner)

@rpc("any_peer", "call_local", "reliable")
func _schuss(o: Vector3, hin: Vector3, arbeit: float, ladung: float, luft: bool, donner: bool) -> void:
	hin *= Vector3(1, 0, 1)
	if not o.is_finite() or not is_finite(hin.length_squared()) or hin.length_squared() < 0.0001 or not is_finite(arbeit) or not is_finite(ladung):
		return
	hin = hin.normalized()
	ladung = clampf(ladung, 0.0, 1.0)
	var wer := welt._absender()
	var k: Dictionary = zahlen()["kanone"]
	donner = donner and Umbau.hat(Spiel.stand, "donnerwolke")
	var mal := float(zahlen()["umbau"]["kraft_mal"]) if donner else 1.0
	arbeit = clampf(arbeit, 0.0, kraft_von(wer) * 2.1 * float(Spiel.bal.roh["boxengraben"]["kanone"]["voll_schlaege"]) * 0.6)
	welle_zeigen(o, hin, float(k["kegel_m"]), deg_to_rad(float(k["kegel_grad"])) * 0.5, 0.35 + 0.65 * ladung)
	var ton := "kanone_wumm_%d" % (_dran % 4) if ladung > 0.3 else "kanone_klein_%d" % (_dran % 3)
	if wer == welt.ich.id:
		Klang.spiele_flach(ton, 1.0, 0.7 + 0.3 * ladung)
	else:
		Klang.spiele(ton, o, 1.0, 0.7 + 0.3 * ladung)
		_mitschieben(o, hin, ladung)
	if Spiel.frei("plektrum"):
		plektren.werfen(welt.spieler.get(wer), hin)
	geschossen.emit(wer, o, hin, ladung)
	if Spiel.bin_gastgeber():
		arbeiten(o, hin, arbeit * (DIREKT if donner else 1.0), wer)
		wegblasen(o, hin, ladung, luft, Boxengraben.WELLE_HOECHSTENS)
		boxen.angeschossen(o, hin, wer)
	if donner:
		_wolke_bauen(o + hin * 3.2, hin, arbeit * (mal - DIREKT) / 4.0, wer)

## Verteilt die Arbeit auf alles im Kegel. Steht nichts darin, bekommt sie das Nächste.
func arbeiten(o: Vector3, hin: Vector3, arbeit: float, wer: int) -> void:
	var br := welt.schichtwelt.brocken
	var trifft := PackedInt32Array()
	var reihe: Array[Vector2] = []
	for k in br.liste.size():
		if br.liste[k].frei:
			var p := br.ort(k)
			if Boxengraben.im_kegel(Spiel.bal, o, hin, p, br.liste[k].radius) and absf(p.y - o.y) < 9.0:
				trifft.append(k)
			else:
				reihe.append(Vector2(p.distance_squared_to(o), k))
	verteilen(trifft, reihe, arbeit, o, wer)

## reihe: [Entfernung, Nummer], wird sortiert
func verteilen(trifft: PackedInt32Array, reihe: Array[Vector2], arbeit: float, o: Vector3, wer: int) -> void:
	var sw := welt.schichtwelt
	if arbeit <= 0.0 or trifft.is_empty() and reihe.is_empty():
		return
	reihe.sort()
	if sw.graben == null: # andere Schichten haben ihre eigenen Regeln, da zählt es wie jeder andere Schlag
		if trifft.is_empty():
			trifft.append(int(reihe[0].y))
		for k in trifft:
			sw.brocken.arbeiten(k, arbeit / trifft.size(), kraft_von(wer), o)
		return
	var tu := sw.graben.tuerme
	var offen := PackedFloat32Array()
	for k in tu.liste.size():
		offen.append(tu.offen(k))
	var naechste := PackedInt32Array()
	for p in reihe:
		naechste.append(int(p.y))
	var teile := Boxengraben.verteilen(offen, trifft, naechste, arbeit / tu.noetig())
	for k in teile.size():
		if teile[k] > 0.0:
			tu.arbeiten(k, teile[k] * tu.noetig(), 0.0, o)

# ---------- Loses fliegt ----------

## Der Gastgeber sagt jedem Teil, wo es landet. Unterwegs rechnet niemand.
func wegblasen(o: Vector3, hin: Vector3, ladung: float, luft: bool, hoechstens: int, weit := 0.0) -> void:
	var ff := welt.fusselfeld
	var k: Dictionary = zahlen()["kanone"]
	weit = weit if weit > 0.0 else float(k["kegel_m"])
	var unten := Vector3(o.x, welt.gelaende.hoehe(o.x, o.z) + 0.4, o.z)
	var trichter: Array[Vector2] = []
	for q in range(1, ff.trichter.size()):
		trichter.append(Vector2(ff.trichter[q].x, ff.trichter[q].z))
	var im_weg := _im_weg(o, hin, weit + 16.0)
	var staub := clampf((VIEL_LOSES - ff.lose) / 900.0, 0.0, 1.0) # liegt schon viel herum, bleibt der Rest am Boden
	var ids := PackedInt64Array()
	var orte := PackedVector2Array()
	for i in ff.im_kegel(unten, hin, weit, cos(deg_to_rad(float(k["kegel_grad"]) * 0.5)), 0.9):
		if ids.size() >= hoechstens:
			break
		var p := ff._ort[i]
		if ff._z[i] == Fusselfeld.Z.DECKE and (randf() > staub or ff.plaetze_frei() < 800) or ff._bogen.has(i):
			continue
		var d := (p - unten) * Vector3(1, 0, 1)
		var weg := (hin * 0.72 + d.normalized() * 0.28).normalized() * Boxengraben.flugweite(ladung, clampf(d.length() / weit, 0.0, 1.0), luft, randf())
		var ziel := _ziel(Vector2(p.x, p.z), Vector2(weg.x, weg.z), im_weg, trichter, ff.trichter_radius)
		ids.append(ff.kennung(i))
		orte.append(ziel)
	geflogen = ids.size()
	if not ids.is_empty():
		_fliegen.rpc(ids, orte, luft)

## Türme, die in Reichweite stehen: x, z, Radius
func _im_weg(o: Vector3, hin: Vector3, weit: float) -> PackedVector3Array:
	var l := PackedVector3Array()
	var br := welt.schichtwelt.brocken
	for k in br.liste.size():
		var b := br.liste[k]
		var d := Vector2(b.x - o.x, b.z - o.z)
		if (b.frei or br is Boxentuerme and (br as Boxentuerme)._steht_heraus(k)) and d.length() < weit and d.dot(Vector2(hin.x, hin.z)) > -2.0:
			l.append(Vector3(b.x, b.z, b.radius + 0.25))
	return l

func _ziel(p: Vector2, weg: Vector2, im_weg: PackedVector3Array, trichter: Array[Vector2], trichter_r: float) -> Vector2:
	var l := weg.length()
	var r := weg / maxf(l, 0.001)
	for t in im_weg: # vor dem ersten Turm ist Schluss
		var d := Vector2(t.x, t.y) - p
		var vor := d.dot(r)
		var quer := absf(d.cross(r))
		if vor > 0.0 and quer < t.z:
			l = minf(l, maxf(0.0, vor - sqrt(t.z * t.z - quer * quer)))
	var z := p + r * l
	if welt.schichtwelt.graben and Boxengraben.in_schlucht(p.x, p.y):
		z = Vector2(clampf(z.x, -Boxengraben.HALB + 0.4, Boxengraben.HALB - 0.4), clampf(z.y, -Boxengraben.ENDE + 0.4, Boxengraben.ENDE - 0.4))
	var y := welt.gelaende.hoehe(p.x, p.y)
	var innen := welt.gelaende.wand_weg(Vector3(z.x, y, z.y), 0.5)
	var am_ende := Boxengraben.neben_trichter(Vector2(innen.x, innen.z), trichter, trichter_r)
	if welt.schichtwelt.graben and welt.schichtwelt.graben.aufelf.laeuft():
		var vom := am_ende - AufElf.ORT
		if vom.length() < AufElf.PLATZ_M: # nichts landet auf dem Regler
			am_ende = AufElf.ORT + (vom.normalized() if vom.length() > 0.05 else Vector2.RIGHT) * AufElf.PLATZ_M
	return am_ende

## Alles Lose in einem Kreis hüpft über den Rand hinaus. decke = auch, was oben auf dem Staub liegt
func platz_machen(mitte: Vector2, radius: float, decke: bool, hoechstens := 300) -> int:
	var ff := welt.fusselfeld
	var trichter: Array[Vector2] = []
	for q in range(1, ff.trichter.size()):
		trichter.append(Vector2(ff.trichter[q].x, ff.trichter[q].z))
	var ids := PackedInt64Array()
	var orte := PackedVector2Array()
	for i in ff.im_kegel(Vector3(mitte.x, welt.gelaende.hoehe(mitte.x, mitte.y), mitte.y), Vector3.FORWARD, radius + 1.0, -2.0):
		var p := Vector2(ff._ort[i].x, ff._ort[i].z)
		if p.distance_to(mitte) > radius or ff._bogen.has(i) or ff._z[i] == Fusselfeld.Z.DECKE and not decke:
			continue
		var weg := (p - mitte).normalized() if p.distance_to(mitte) > 0.05 else Vector2.from_angle(randf() * TAU)
		ids.append(ff.kennung(i))
		orte.append(_ziel(p, weg * (radius - p.distance_to(mitte) + randf_range(0.5, 3.5)), PackedVector3Array(), trichter, ff.trichter_radius))
		if ids.size() >= hoechstens:
			break
	if not ids.is_empty():
		_fliegen.rpc(ids, orte, true)
	return ids.size()

@rpc("authority", "call_local", "reliable")
func _fliegen(ids: PackedInt64Array, orte: PackedVector2Array, luft: bool) -> void:
	var ff := welt.fusselfeld
	var decke := welt.schichtwelt.decke
	for q in mini(ids.size(), orte.size()):
		var i: int = ff._nach_schl.get(ids[q], -1)
		if i < 0:
			continue
		if ff._z[i] == Fusselfeld.Z.DECKE and not decke.hergeben(i, Vector3.ZERO):
			continue
		var p := ff._ort[i]
		var weit := Vector2(p.x, p.z).distance_to(orte[q])
		var nach := Vector3(orte[q].x, p.y, orte[q].y)
		nach.y = welt.gelaende.ablage(nach) + ff._groesse[i] * 0.42
		ff.werfen(ids[q], nach, (1.1 + weit * 0.17) if luft else (0.25 + weit * 0.075), 0.34 + weit * (0.058 if luft else 0.045))

## Wer davorsteht, wird sanft mitgenommen, aber nie über eine Kante und nie in den Trichter.
func _mitschieben(o: Vector3, hin: Vector3, ladung: float) -> void:
	var ich := welt.ich
	if ich.sitzt or ich.gebunden or not ich.am_boden or not Boxengraben.im_kegel(Spiel.bal, o, hin, ich.ort):
		return
	if absf(ich.ort.y - o.y) < 3.0 and darf_schieben(ich, hin, 1.5):
		ich.tempo += hin * MITSCHIEBEN * (0.4 + 0.6 * ladung)
		ich.wackeln(0.3 * ladung)

## Geht es in dieser Richtung eben weiter?
func darf_schieben(s: Spieler, hin: Vector3, weit: float) -> bool:
	for t: float in [0.5, 1.0]:
		var p := s.ort + hin * weit * t
		if welt.standhoehe(p.x, p.z) < s.ort.y - 0.7:
			return false
		for q in range(1, welt.fusselfeld.trichter.size()):
			if Vector2(p.x, p.z).distance_to(Vector2(welt.fusselfeld.trichter[q].x, welt.fusselfeld.trichter[q].z)) < welt.fusselfeld.trichter_radius + 0.5:
				return false
	return true

# ---------- Zu sehen ----------

func welle_zeigen(o: Vector3, hin: Vector3, weit: float, halb: float, staerke: float) -> void:
	_dran += 1
	var w := _wellen[_dran % WELLEN]
	w.uhr = 0.0
	w.weit = weit
	w.staerke = staerke
	var unten := minf(o.y - 1.1, welt.gelaende.hoehe(o.x + hin.x * 2.0, o.z + hin.z * 2.0) + 0.2)
	w.bild.transform = Transform3D(Basis(Vector3.UP, atan2(-hin.x, -hin.z)), Vector3(o.x, unten - 0.3 + welt.gelaende.versatz(o.x, o.z), o.z))
	w.bild.set_instance_shader_parameter("halb", halb)
	w.bild.visible = true
	_welle_stellen(w)
	for k: float in [-0.55, 0.0, 0.55]:
		var r := hin.rotated(Vector3.UP, k * halb) * weit * 0.45
		get_tree().create_timer(LAUF_S * 0.4 + absf(k) * 0.05, false).timeout.connect(func() -> void:
			var p := o + r
			p.y = welt.gelaende.hoehe(p.x, p.z) + 0.2
			welt.effekte.zeigen("staubrolle", p))

func _welle_stellen(w: Welle) -> void:
	var t := w.uhr / LAUF_S
	var weit := 1.0 - pow(1.0 - clampf(t, 0.0, 1.0), 1.7)
	w.bild.set_instance_shader_parameter("radius", 0.9 + (w.weit - 0.9) * weit)
	w.bild.set_instance_shader_parameter("hoch", (1.5 + 2.7 * weit) * (0.7 + 0.3 * w.staerke))
	w.bild.set_instance_shader_parameter("kraft", w.staerke * (1.0 - smoothstep(0.75, 1.5, t)))

func _process(dt: float) -> void:
	for w in _wellen:
		if w.bild.visible:
			w.uhr += dt
			w.bild.visible = w.uhr < LAUF_S * 1.5
			_welle_stellen(w)
	for w in _wolken:
		_wolke_zeigen(w, dt)

# ---------- Umbau: Donnerwolke ----------

func _wolke_bauen(o: Vector3, hin: Vector3, arbeit: float, wer: int) -> void:
	var w := Wolke.new()
	w.ort = Vector3(o.x, welt.gelaende.hoehe(o.x, o.z) + 1.7, o.z)
	w.hin = hin
	w.arbeit = arbeit
	w.von = wer
	w.bild = GrabenPlatzhalter.gewitterwolke()
	add_child(w.bild)
	_wolken.append(w)
	_wolke_zeigen(w, 0.0)

func _wolke_zeigen(w: Wolke, dt: float) -> void:
	w.uhr += dt
	var p := w.ort + Vector3.UP * (0.12 * sin(w.uhr * 3.0) + welt.gelaende.versatz(w.ort.x, w.ort.z))
	w.bild.position = w.bild.position.lerp(p, 1.0 - exp(-dt * 9.0)) if dt > 0.0 else p
	w.bild.scale = Vector3.ONE * smoothstep(0.0, 0.25, w.uhr) * (1.0 + 0.35 * exp(-Klang.takt.phase() * 6.0))

## Auf jeden Schlag ein kleiner Knall, jedes Mal ein Stück weiter.
func _schlag(_nr: int) -> void:
	for w: Wolke in _wolken.duplicate():
		if w.uhr < 0.12:
			continue
		w.noch -= 1
		welle_zeigen(w.ort, w.hin, WOLKE_KEGEL_M, 1.2, 0.45)
		Klang.spiele("kanone_klein_%d" % (w.noch % 3), w.ort, 1.15, 0.7)
		welt.effekte.zeigen("russ", w.ort)
		if Spiel.bin_gastgeber():
			arbeiten(w.ort, w.hin, w.arbeit, w.von)
			wegblasen(w.ort, w.hin, 0.35, true, 60, WOLKE_KEGEL_M)
		w.ort += w.hin * WOLKE_WEITER_M
		w.ort.y = welt.gelaende.hoehe(w.ort.x, w.ort.z) + 1.7
		if w.noch <= 0 or Vector2(w.ort.x, w.ort.z).length() > 16.5:
			w.bild.queue_free()
			_wolken.erase(w)
