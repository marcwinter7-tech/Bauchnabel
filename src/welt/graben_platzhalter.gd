class_name GrabenPlatzhalter
extends BoxenPlatzhalter
## Einzelne Dinge für Schicht 14, solange es die Blender-Modelle nicht gibt: Basskanone, Monitorbox, Regler, Stecker, Koffer, Funde.
## Was im Graben steht, benutzt boxkram.gdshader. Was auch im Lager vorkommt, die üblichen Stoffe.

const ALLE := ["funde_14", "monitorbox", "lautstaerkeregler", "riesenstecker", "mikrofonstaender", "tourkoffer", "chormuehle", "trommelsatz", "lagerbuehne"]
const KOFFER := ["Koralle", "Petrol"]
const REGLER_R := 3.0

## Der Stoff liest aus den Eckpunkten, wie frei (r) und wie abgegriffen (g) eine Stelle ist. Ohne Farbe gälte alles als blank gescheuert.
static func _griffig(netz: Mesh) -> Mesh:
	if not netz is PrimitiveMesh:
		var alt := netz as ArrayMesh
		if alt == null or alt.surface_get_format(0) & Mesh.ARRAY_FORMAT_COLOR:
			return netz
	var a := netz.surface_get_arrays(0)
	var c := PackedColorArray()
	c.resize((a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	c.fill(Color(1.0, 0.52, 0.5, 1.0))
	a[Mesh.ARRAY_COLOR] = c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

static func teil(eltern: Node3D, netz: Mesh, stoff: String, ort := Vector3.ZERO, dreh := Vector3.ZERO, mass := Vector3.ONE, name := "") -> MeshInstance3D:
	return RockoPlatzhalter.teil(eltern, _griffig(netz), stoff, ort, dreh, mass, name)

static func _hand(eltern: Node3D, netz: Mesh, stoff: String, ort := Vector3.ZERO, dreh := Vector3.ZERO, name := "") -> MeshInstance3D:
	return RockoPlatzhalter._hand(eltern, _griffig(netz), stoff, ort, dreh, name)

# ---------- In den Händen ----------

## Basskanone und Donnerwolke auf den Händen der Blubberbombe: Ohrstöpsel als Rohr, vorn die große Membran
static func in_haenden(datei: String, fremd := false) -> Node3D:
	if gibt_es(datei):
		return Look.werkzeug_laden(datei)
	var w := _griffe("blubberbombe", fremd)
	var k := w.find_child("Koerper", true, false) as MeshInstance3D
	var d := w.find_child("Duese", true, false) as MeshInstance3D
	for n: String in ["Ente", "Ballon", "Zeiger", "Seifenhaut", "Hebel"]:
		(w.find_child(n, true, false) as Node3D).visible = false
	k.mesh = _griffig(_liegend(0.105, 0.60, -0.02))
	_stoffen(k, "Overall")
	var kolben := _hand(k, _liegend(0.122, 0.055, 0.0), "Petrol", Vector3(0, 0, -0.10), Vector3.ZERO, "Kolben") # hängt an der Membran
	_hand(kolben, kasten(0.030, 0.022, 0.13), "Messing", Vector3(0, 0.128, 0.0))
	for i in 4: # je Schlag eine
		_hand(k, kugel(0.017), "Kohle", Vector3(-0.045 + 0.03 * i, 0.098, 0.265))
		_hand(k, kugel(0.019), "BSenf" if i < 3 else "BKoralle", Vector3(-0.045 + 0.03 * i, 0.099, 0.265), Vector3.ZERO, "Lampe_%d" % i)
	_hand(k, _liegend(0.112, 0.035, -0.16), "Creme")
	_hand(k, _liegend(0.085, 0.08, 0.32), "Gummi")
	_hand(k, kasten(0.05, 0.05, 0.30), "Leder", Vector3(0.077, -0.09, 0.20), Vector3(0.35, 0, 0))
	_hand(k, kasten(0.07, 0.035, 0.12), "Leder", Vector3(-0.148, -0.052, -0.116))
	for s: float in [-0.135, 0.135]: # Räder von einem Kinderwagen
		for z: float in [-0.26, 0.10]:
			_hand(k, reif(0.055, 0.012), "Gummi", Vector3(s, -0.13, z), Vector3(0, 0, PI * 0.5))
			_hand(k, kasten(0.008, 0.10, 0.012), "Stahl", Vector3(s, -0.13, z), Vector3(0.6 + z, 0, 0))
			_hand(k, kasten(0.008, 0.012, 0.10), "Stahl", Vector3(s, -0.13, z), Vector3(0.6 + z, 0, 0))
	for z: float in [-0.26, 0.10]:
		_hand(k, rolle(0.008, 0.008, 0.27), "Stahl", Vector3(0, -0.13, z), Vector3(0, 0, PI * 0.5))
	d.mesh = _griffig(_trichter(0.105, 0.225, 0.16))
	_stoffen(d, "DoseSchwarz")
	_hand(d, reif(0.225, 0.016), "Messing", Vector3(0, 0, -0.16), Vector3(PI * 0.5, 0, 0))
	for a in 6:
		var p := Vector3(cos(a * TAU / 6.0), sin(a * TAU / 6.0), 0) * 0.225
		_hand(d, kugel(0.014), "Stahl", p + Vector3(0, 0, -0.172))
	var m := Node3D.new()
	m.name = "Membran"
	m.position = Vector3(0, 0, -0.13)
	d.add_child(m)
	_hand(m, _trichter(0.07, 0.205, 0.055), "Gummi", Vector3(0, 0, 0.035))
	_hand(m, kugel(0.075), "Koralle", Vector3(0, 0, 0.02))
	if datei == "donnerwolke":
		_hand(k, _liegend(0.04, 0.10, 0.0), "Gruen", Vector3(0, 0.13, -0.05), Vector3(PI * 0.5, 0, 0))
		var z := RandomNumberGenerator.new()
		z.seed = 5
		for i in 7:
			_hand(k, kugel(z.randf_range(0.035, 0.06)), "Filz" if i % 2 else "Sturm", Vector3(z.randf_range(-0.07, 0.07), 0.20 + z.randf_range(-0.02, 0.04), -0.05 + z.randf_range(-0.07, 0.07)))
		_hand(k, kasten(0.012, 0.07, 0.03), "Gelb", Vector3(0.0, 0.17, 0.03), Vector3(0.4, 0, 0.3))
	return _fremd(w) if fremd else w

## Offener Kegelstumpf, der nach -Z weiter wird
static func _trichter(hinten: float, vorn: float, lang: float) -> ArrayMesh:
	var c := rolle(hinten, vorn, lang, 36)
	c.cap_top = false
	c.cap_bottom = true
	var st := SurfaceTool.new()
	st.append_from(c, 0, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0, -lang * 0.5)))
	c = rolle(hinten * 0.98, vorn * 0.98, lang, 36) # auch von innen zu sehen
	c.cap_top = false
	c.cap_bottom = false
	c.flip_faces = true
	st.append_from(c, 0, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0, -lang * 0.5)))
	return st.commit()

# ---------- Im Graben ----------

static func gewitterwolke() -> Node3D:
	var n := Node3D.new()
	var b := Bauer.new()
	var z := RandomNumberGenerator.new()
	z.seed = 8
	for i in 13:
		var a := z.randf() * TAU
		var r := z.randf_range(0.1, 0.62)
		b.bei(kugel(z.randf_range(0.26, 0.44)), Vector3(cos(a) * r, z.randf_range(-0.10, 0.22), sin(a) * r), [Color("5d5568"), Color("736a7c"), Color("4a4456")][i % 3])
	b.filzig()
	for s: float in [-0.25, 0.3]:
		b.bei(kasten(0.07, 0.24, 0.05), Vector3(s, -0.42, 0), Color("ffc93c"), Vector3(0, 0, 0.5), 0.0, 1.0)
		b.bei(kasten(0.07, 0.24, 0.05), Vector3(s + 0.03, -0.60, 0), Color("ffc93c"), Vector3(0, 0, 0.5), 0.0, 1.0)
	bauwerk(n, b, "Wolke")
	return n

## Keilförmige Bodenbox, vorn ist +Z
func _monitorbox() -> Node3D:
	var n := Node3D.new()
	var b := Bauer.new()
	var p := PrismMesh.new()
	p.left_to_right = 0.0
	p.size = Vector3(0.62, 0.46, 0.92)
	b.bei(p, Vector3(0, 0.31, 0), Color("2f2b36"), Vector3(0, -PI * 0.5, 0))
	b.bei(kasten(0.96, 0.09, 0.66), Vector3(0, 0.045, 0), Color("1fb5bd"))
	var schraeg := -atan2(0.62, 0.46)
	for s: float in [-0.21, 0.21]:
		var l := Transform3D(Basis(Vector3.RIGHT, schraeg), Vector3(s, 0.325, 0.02))
		b.dazu(reif(0.17, 0.022), l * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), Color("ffc93c"))
		b.dazu(rolle(0.16, 0.16, 0.02, 24), l * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), Color("17151a"))
		b.dazu(kugel(0.07), l, Color("ff5a4a"), 1.0)
	for s: float in [-0.44, 0.44]:
		b.bei(kasten(0.05, 0.10, 0.30), Vector3(s * 1.09, 0.22, -0.05), Color("e8dcc4"))
	bauwerk(n, b, "Box")
	var ton := Marker3D.new()
	ton.name = "Ton"
	ton.position = Vector3(0, 0.4, 0.2)
	n.add_child(ton)
	return n

## Drehknopf, 6 m breit, liegt auf dem Boden. "Knopf" dreht sich um Y, die Skala steht still.
func _lautstaerkeregler() -> Node3D:
	var n := Node3D.new()
	var b := Bauer.new()
	b.bei(rolle(REGLER_R + 1.15, REGLER_R + 1.0, 0.22, 64), Vector3(0, 0.11, 0), Color("2c2833"))
	b.bei(reif(REGLER_R + 1.05, 0.06), Vector3(0, 0.20, 0), Color("c9ced2"))
	for k in 21:
		var a := _winkel(k * 0.5)
		b.dazu(kasten(0.09 if k % 2 == 0 else 0.05, 0.03, 0.34 if k % 2 == 0 else 0.2), Transform3D(Basis(Vector3.UP, a), Vector3(sin(a), 0, cos(a)) * (REGLER_R + 0.30) + Vector3.UP * 0.225), Color("f3ead8"))
	bauwerk(n, b, "Sockel")
	for k in 11:
		_ziffer(n, str(k), _winkel(k), 0.62, Color("f3ead8"))
	var elf := _ziffer(n, "11", _winkel(11.0), 0.86, Color("ff5a4a")) # die hat jemand mit Filzstift dazugemalt
	elf.rotation.z = 0.18
	elf.name = "Elf"
	var knopf := Node3D.new()
	knopf.name = "Knopf"
	n.add_child(knopf)
	b = Bauer.new()
	b.bei(rolle(REGLER_R, REGLER_R - 0.18, 0.9, 64), Vector3(0, 0.66, 0), Color("4b4552"))
	b.bei(rolle(REGLER_R - 0.55, REGLER_R - 0.62, 0.10, 64), Vector3(0, 1.14, 0), Color("aeb4bd"))
	b.bei(reif(REGLER_R - 0.35, 0.10), Vector3(0, 1.10, 0), Color("ffc93c"))
	for k in 48: # Riffelrand
		var a := k * TAU / 48.0
		b.dazu(kasten(0.16, 0.86, 0.14), Transform3D(Basis(Vector3.UP, a), Vector3(sin(a), 0, cos(a)) * (REGLER_R - 0.06) + Vector3.UP * 0.66), Color("37323f"))
	b.bei(kasten(0.20, 0.06, 1.7), Vector3(0, 1.20, REGLER_R - 1.15), Color("ff5a4a"), Vector3.ZERO, 0.0, 0.6)
	for k in 4:
		var a := (k + 0.5) * TAU / 4.0
		var weg := Vector3(sin(a), 0, cos(a))
		b.dazu(rolle(0.09, 0.09, 1.0, 14), Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, PI * 0.5), weg * (REGLER_R + 0.4) + Vector3.UP * 0.95), Color("c9ced2"))
		b.bei(kugel(0.17), weg * (REGLER_R + 0.92) + Vector3.UP * 0.95, Color("e2502f"))
		var g := Marker3D.new()
		g.name = "Griff_%d" % (k + 1)
		g.position = weg * (REGLER_R + 0.85) + Vector3.UP * 0.95
		knopf.add_child(g)
	bauwerk(knopf, b, "Knopfnetz")
	return n

## Drehwinkel der Raste: 0 links unten, 10 rechts unten, 11 noch ein Stück weiter
static func _winkel(raste: float) -> float:
	return deg_to_rad(150.0 - raste * 27.0) + PI

func _ziffer(eltern: Node3D, text: String, a: float, gross: float, farbe: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = Stil.anzeige()
	l.font_size = 128
	l.pixel_size = gross / 128.0
	l.outline_size = 0
	l.modulate = farbe
	l.shaded = false
	l.double_sided = false
	l.position = Vector3(sin(a), 0, cos(a)) * (REGLER_R + 0.78) + Vector3.UP * 0.24
	l.basis = Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -PI * 0.5)
	eltern.add_child(l)
	return l

## Stecker und Dose, je so groß wie ein Haus. "Stecker" wird in Richtung +Z in die "Dose" geschoben.
func _riesenstecker() -> Node3D:
	var n := Node3D.new()
	var b := Bauer.new()
	b.bei(kasten(3.4, 3.2, 0.7), Vector3(0, 1.6, 0.35), Color("f3ead8"))
	b.bei(rolle(1.25, 1.25, 0.12, 40), Vector3(0, 1.6, -0.02), Color("d8cbb2"), Vector3(PI * 0.5, 0, 0))
	for s: float in [-0.5, 0.5]:
		b.bei(rolle(0.17, 0.17, 0.05, 18), Vector3(s, 1.6, -0.09), Color("17151a"), Vector3(PI * 0.5, 0, 0))
	b.bei(kasten(0.5, 0.14, 0.06), Vector3(1.25, 2.9, -0.02), Color("6fd86a"), Vector3.ZERO, 0.0, 1.0)
	# von hinten: Gehäuse, Lüftungsschlitze, Schrauben und das dicke Kabel zur Bühne
	b.bei(kasten(3.7, 0.36, 1.1), Vector3(0, 0.18, 0.45), Color("2c2833"))
	b.bei(kasten(2.7, 2.3, 0.34), Vector3(0, 1.75, 0.80), Color("1f8f93"))
	for k in 5:
		b.bei(kasten(1.7, 0.10, 0.06), Vector3(0, 2.62 - k * 0.2, 0.98), Color("17151a"))
	for x: float in [-1.5, 1.5]:
		for y: float in [0.55, 2.95]:
			b.bei(rolle(0.09, 0.09, 0.06, 14), Vector3(x, y, 0.72), Color("ffc93c"), Vector3(PI * 0.5, 0, 0))
	for k in 6:
		b.bei(kasten(0.26, 0.30, 0.03), Vector3(-1.05 + k * 0.42, 1.28, 0.975), Color("ffc93c") if k % 2 else Color("17151a"), Vector3(0, 0, 0.35))
	b.bei(rolle(0.34, 0.40, 0.4, 24), Vector3(0, 0.82, 1.1), Color("37323f"), Vector3(PI * 0.5, 0, 0))
	var kabel := PackedVector3Array()
	for k in 12:
		var t := k / 11.0
		kabel.append(Vector3(-t * t * 3.2, lerpf(0.82, 0.22, smoothstep(0.0, 0.5, t)), 1.2 + sin(t * PI * 0.5) * 2.0))
	b.schlauch(kabel, 0.22, Color("2c2833"), 10, false)
	bauwerk(n, b, "Dose")
	var st := Node3D.new()
	st.name = "Stecker"
	n.add_child(st)
	b = Bauer.new()
	b.bei(rolle(1.12, 1.2, 1.5, 32), Vector3(0, 1.6, -1.75), Color("2c2833"), Vector3(PI * 0.5, 0, 0))
	b.bei(rolle(0.55, 1.1, 0.9, 32), Vector3(0, 1.6, -2.9), Color("37323f"), Vector3(PI * 0.5, 0, 0))
	for k in 4:
		b.bei(reif(0.52 - k * 0.05, 0.09), Vector3(0, 1.6, -3.4 - k * 0.2), Color("2c2833"), Vector3(PI * 0.5, 0, 0))
	for s: float in [-0.5, 0.5]:
		b.bei(rolle(0.14, 0.14, 1.0, 18), Vector3(s, 1.6, -0.55), Color("c9ced2"), Vector3(PI * 0.5, 0, 0))
	b.bei(kasten(0.30, 0.9, 0.05), Vector3(0, 2.80, -1.75), Color("ffc93c"), Vector3(PI * 0.5, 0, 0.78))
	var linie := PackedVector3Array()
	for k in 14:
		var t := k / 13.0
		linie.append(Vector3(sin(t * 5.0) * 1.1 * t, lerpf(1.6, 0.22, smoothstep(0.0, 0.45, t)), -4.0 - t * 6.0))
	b.schlauch(linie, 0.22, Color("2c2833"), 10, false)
	bauwerk(st, b, "Steckernetz")
	for k in 4:
		var m := Marker3D.new()
		m.name = "Schieben_%d" % (k + 1)
		m.position = Vector3([-1.5, 1.5, -1.2, 1.2][k], 0, [-1.4, -1.4, -2.8, -2.8][k])
		st.add_child(m)
	return n

func _mikrofonstaender() -> Node3D:
	var n := Node3D.new()
	var b := Bauer.new()
	b.bei(rolle(0.42, 0.38, 0.09, 30), Vector3(0, 0.045, 0), Color("37323f"))
	b.bei(rolle(0.035, 0.035, 1.55, 12), Vector3(0, 0.82, 0), Color("c9ced2"))
	b.bei(rolle(0.055, 0.055, 0.16, 12), Vector3(0, 1.0, 0), Color("2c2833"))
	b.bei(rolle(0.06, 0.09, 0.42, 16), Vector3(0, 1.62, 0.12), Color("2c2833"), Vector3(1.05, 0, 0))
	b.bei(kugel(0.15), Vector3(0, 1.76, 0.36), Color("aeb4bd"))
	b.bei(reif(0.145, 0.018), Vector3(0, 1.74, 0.33), Color("ffc93c"), Vector3(1.05, 0, 0))
	bauwerk(n, b, "Staender")
	var m := Marker3D.new()
	m.name = "Sprechen"
	m.position = Vector3(0, 0, 1.0)
	n.add_child(m)
	return n

func _funde_14() -> Node3D:
	var n := Node3D.new()
	var b := Bauer.new()
	b.bei(rolle(0.05, 0.035, 1.15, 14), Vector3.ZERO, Color("e8c48a"))
	b.bei(kugel(0.062), Vector3(0, 0.60, 0), Color("f3ead8"))
	b.bei(rolle(0.053, 0.053, 0.22, 14), Vector3(0, -0.38, 0), Color("c8402c"))
	_fund(n, b, "trommelstock")
	b = Bauer.new()
	b.bei(reif(0.40, 0.03), Vector3.ZERO, Color("ff4fa0"), Vector3(PI * 0.5, 0, 0))
	b.dazu(rolle(0.415, 0.415, 0.20, 36), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), Color("ff4fa0"))
	b.bei(kasten(0.36, 0.30, 0.05), Vector3(0, -0.42, 0.0), Color("ffc93c"))
	b.bei(kasten(0.24, 0.05, 0.06), Vector3(0, -0.38, 0.0), Color("2b2730"))
	b.bei(kasten(0.24, 0.05, 0.06), Vector3(0, -0.47, 0.0), Color("2b2730"))
	_fund(n, b, "baendchen")
	b = Bauer.new()
	b.bei(kasten(0.42, 0.78, 0.18), Vector3(0, -0.12, 0), Color("1fb5bd"))
	b.bei(kasten(0.40, 0.20, 0.17), Vector3(0, 0.36, 0), Color("c9ced2"))
	b.bei(rolle(0.08, 0.08, 0.20, 16), Vector3(0.10, 0.48, 0), Color("4b4552"), Vector3(PI * 0.5, 0, 0))
	b.bei(kugel(0.09), Vector3(-0.09, 0.60, 0), Color("ffb02a"), Vector3.ZERO, 0.0, 1.0)
	_fund(n, b, "feuerzeug")
	b = Bauer.new()
	for k in 5:
		b.bei(reif(0.42 - k * 0.035, 0.016), Vector3(0, 0, 0.02 * k), Color("d99c3a"), Vector3(PI * 0.5 + 0.08 * k, 0, 0.3 * k))
	b.bei(rolle(0.06, 0.06, 0.07, 14), Vector3(0, -0.48, 0), Color("c9ced2"))
	_fund(n, b, "saite")
	b = Bauer.new()
	var fell := Color("b9804a")
	b.bei(kugel(0.30), Vector3(0, -0.18, 0), fell)
	b.bei(kugel(0.25), Vector3(0, 0.26, 0.02), fell)
	for s: float in [-1.0, 1.0]:
		b.bei(kugel(0.10), Vector3(s * 0.19, 0.46, 0), fell.darkened(0.15))
		b.bei(kugel(0.13), Vector3(s * 0.17, -0.44, 0.14), fell.darkened(0.1))
		b.bei(kugel(0.11), Vector3(s * 0.29, -0.06, 0.12), fell.darkened(0.1))
	b.filzig()
	for s: float in [-1.0, 1.0]:
		b.bei(kugel(0.035), Vector3(s * 0.09, 0.32, 0.23), Color("17151a"))
	b.bei(kugel(0.05), Vector3(0, 0.23, 0.26), Color("5b1f18"))
	b.bei(kasten(0.44, 0.30, 0.03), Vector3(0, -0.14, 0.32), Color("f3ead8"), Vector3(-0.15, 0, 0.08))
	b.bei(kugel(0.04), Vector3(0, -0.10, 0.345), Color("c8402c"))
	_fund(n, b, "stofftier")
	b = Bauer.new() # ein leerer Koffer, ordentlich beschriftet
	b.bei(rolle(0.30, 0.30, 0.20, 32), Vector3(0, -0.30, 0), Color("4a2f24"), Vector3(PI * 0.5, 0, 0))
	b.bei(rolle(0.24, 0.24, 0.20, 32), Vector3(0, 0.02, 0), Color("4a2f24"), Vector3(PI * 0.5, 0, 0))
	b.bei(kasten(0.17, 0.62, 0.19), Vector3(0, 0.42, 0), Color("4a2f24"))
	b.bei(kasten(0.28, 0.14, 0.03), Vector3(0, -0.12, 0.115), Color("f3ead8"))
	for y: float in [0.03, -0.03]:
		b.bei(kasten(0.20, 0.018, 0.035), Vector3(0, -0.12 + y, 0.117), Color("2b2730"))
	b.bei(kasten(0.06, 0.18, 0.05), Vector3(0.31, -0.16, 0), Color("d99c3a"))
	_fund(n, b, "luftgitarre")
	return n

func _fund(n: Node3D, b: Bauer, name: String) -> void:
	bauwerk(n, b, "Fund_" + name)

# ---------- Auch im Lager ----------

## Rollkoffer, 1,6 m. "Deckel" klappt nach oben auf, "Innen" ist die Stelle, an der man verschwindet.
func _tourkoffer() -> Node3D:
	return koffer(0)

static func koffer(art: int) -> Node3D:
	var n := Node3D.new()
	var haut: String = KOFFER[art % 2]
	var unten := teil(n, kasten(1.5, 0.56, 1.05), haut, Vector3(0, 0.44, 0), Vector3.ZERO, Vector3.ONE, "Unten")
	for y: float in [-0.24, 0.24]:
		teil(unten, kasten(1.55, 0.06, 1.10), "Stahl", Vector3(0, y, 0))
	for x: float in [-0.66, 0.66]:
		for z: float in [-0.42, 0.42]:
			teil(n, rolle(0.09, 0.09, 0.08), "Gummi", Vector3(x, 0.09, z), Vector3(0, 0, PI * 0.5))
	teil(n, kasten(1.38, 0.03, 0.94), "StoffRot", Vector3(0, 0.73, 0), Vector3.ZERO, Vector3.ONE, "Futter")
	var d := Node3D.new()
	d.name = "Deckel"
	d.position = Vector3(0, 0.74, -0.52)
	n.add_child(d)
	teil(d, kasten(1.5, 0.30, 1.05), haut, Vector3(0, 0.16, 0.52))
	teil(d, kasten(1.55, 0.05, 1.10), "Stahl", Vector3(0, 0.30, 0.52))
	teil(d, kasten(0.46, 0.05, 0.10), "Leder", Vector3(0, 0.36, 0.52))
	for x: float in [-0.4, 0.4]:
		teil(d, kasten(0.12, 0.16, 0.05), "Messing", Vector3(x, 0.02, 1.06))
	var z := RandomNumberGenerator.new()
	z.seed = 31 + art
	var bunt := ["Gelb", "Weiss", "Rosa", "Gruen", "Blau", "Koralle", "Petrol", "Lila"]
	for k in 9: # Aufkleber von unterwegs
		var x := -0.6 + 0.15 * k
		teil(n, rolle(0.10, 0.10, 0.012), bunt[(k * 3 + art) % 8], Vector3(x, z.randf_range(0.30, 0.60), 0.531), Vector3(PI * 0.5, 0, 0), Vector3(1, 1, z.randf_range(0.7, 1.1)))
	var i := Marker3D.new()
	i.name = "Innen"
	i.position = Vector3(0, 0.8, 0)
	n.add_child(i)
	return n

## Winzige zweite Mühle mit Fliege um den Hals. "Mund" geht beim Singen auf, "Kurbel" dreht sich.
func _chormuehle() -> Node3D:
	var n := Node3D.new()
	teil(n, kasten(0.62, 0.70, 0.52), "HolzHell", Vector3(0, 0.40, 0))
	teil(n, kasten(0.70, 0.07, 0.60), "HolzDunkel", Vector3(0, 0.035, 0))
	teil(n, kasten(0.68, 0.06, 0.58), "HolzDunkel", Vector3(0, 0.77, 0))
	teil(n, rolle(0.10, 0.27, 0.30, 24), "Messing", Vector3(0, 0.95, 0))
	for s: float in [-0.13, 0.13]:
		teil(n, kugel(0.065), "Auge", Vector3(s, 0.60, 0.25))
		teil(n, kugel(0.032), "Kohle", Vector3(s, 0.61, 0.305))
	var m := teil(n, kugel(0.09), "Kohle", Vector3(0, 0.44, 0.26), Vector3.ZERO, Vector3(1, 0.35, 0.3), "Mund")
	m.set_meta("zu", 0.35)
	for s: float in [-1.0, 1.0]:
		teil(n, rolle(0.0, 0.10, 0.17, 4), "Koralle", Vector3(s * 0.095, 0.27, 0.29), Vector3(0, 0, s * PI * 0.5), Vector3(1, 1, 0.5))
	teil(n, kugel(0.038), "Koralle", Vector3(0, 0.27, 0.30))
	var k := Node3D.new()
	k.name = "Kurbel"
	k.position = Vector3(0.33, 0.45, 0)
	n.add_child(k)
	teil(k, rolle(0.02, 0.02, 0.12), "Stahl", Vector3(0.05, 0, 0), Vector3(0, 0, PI * 0.5))
	teil(k, kasten(0.03, 0.24, 0.03), "Stahl", Vector3(0.11, 0.10, 0))
	teil(k, kugel(0.04), "Koralle", Vector3(0.15, 0.21, 0))
	return n

## Trommeln für Milben: Fingerhut, Dose, Kronkorken als Becken. Jedes Stück ein eigener Knoten.
func _trommelsatz() -> Node3D:
	var n := Node3D.new()
	var f := Node3D.new()
	f.name = "Fingerhut"
	n.add_child(f)
	teil(f, rolle(0.17, 0.20, 0.30, 20), "Stahl", Vector3(0, 0.15, 0))
	teil(f, reif(0.20, 0.018), "Messing", Vector3(0, 0.30, 0))
	teil(f, rolle(0.185, 0.185, 0.02, 20), "StoffCreme", Vector3(0, 0.305, 0))
	var d := Node3D.new()
	d.name = "Dose"
	d.position = Vector3(0.5, 0, 0)
	n.add_child(d)
	teil(d, rolle(0.27, 0.27, 0.42, 24), "Koralle", Vector3(0, 0.21, 0))
	for y: float in [0.02, 0.41]:
		teil(d, reif(0.265, 0.02), "Stahl", Vector3(0, y, 0))
	teil(d, rolle(0.25, 0.25, 0.02, 24), "StoffCreme", Vector3(0, 0.42, 0))
	var k := Node3D.new()
	k.name = "Becken"
	k.position = Vector3(-0.45, 0, 0)
	n.add_child(k)
	teil(k, rolle(0.012, 0.012, 0.62, 8), "Stahl", Vector3(0, 0.31, 0))
	teil(k, rolle(0.21, 0.05, 0.05, 24), "Messing", Vector3(0, 0.63, 0), Vector3(0.12, 0, 0))
	return n

## Kleine Bühne aus Streichhölzern für die Milbenband, mit zwei Boxen als Bänken
func _lagerbuehne() -> Node3D:
	var n := Node3D.new()
	for k in 14:
		var x := -1.95 + k * 0.3
		teil(n, kasten(0.27, 0.12, 2.3), "HolzHell" if k % 3 else "Holz", Vector3(x, 0.42, 0))
		teil(n, kasten(0.29, 0.14, 0.22), "Koralle", Vector3(x, 0.42, 1.24 if k % 2 else -1.24))
	for x: float in [-1.9, 1.9]:
		for z: float in [-1.0, 1.0]:
			teil(n, kasten(0.18, 0.40, 0.18), "HolzDunkel", Vector3(x, 0.19, z))
		teil(n, kasten(0.14, 2.3, 0.14), "HolzHell", Vector3(x, 1.55, -1.1))
		teil(n, kugel(0.15), "Koralle", Vector3(x, 2.75, -1.1))
	teil(n, kasten(3.9, 0.12, 0.12), "HolzHell", Vector3(0, 2.6, -1.1))
	teil(n, kasten(3.7, 1.6, 0.03), "StoffRot", Vector3(0, 1.72, -1.13))
	for k in 9:
		teil(n, kugel(0.07), ["LampionGelb", "LampionRosa", "LampionMint"][k % 3], Vector3(-1.7 + k * 0.425, 2.46 - 0.14 * sin(k * PI / 8.0), -1.02))
	for k in 4:
		var m := Marker3D.new()
		m.name = "Musiker_%d" % (k + 1)
		m.position = Vector3([-1.2, -0.4, 0.55, 1.45][k], 0.48, [0.25, -0.35, -0.45, 0.35][k])
		n.add_child(m)
	for k in 2:
		var bank := Node3D.new()
		bank.name = "Bank_%d" % (k + 1)
		bank.position = Vector3(-1.2 + 2.4 * k, 0, 2.9)
		n.add_child(bank)
		teil(bank, kasten(1.5, 0.5, 0.6), "StoffSchwarz", Vector3(0, 0.27, 0))
		for s: float in [-0.4, 0.4]:
			teil(bank, reif(0.17, 0.025), "Messing", Vector3(s, 0.27, 0.30), Vector3(PI * 0.5, 0, 0))
			teil(bank, kugel(0.11), "Gummi", Vector3(s, 0.27, 0.27), Vector3.ZERO, Vector3(1, 1, 0.5))
	return n

## Rolle, die entlang der Blickrichtung liegt. mitte = Verschiebung nach hinten
static func _liegend(r: float, lang: float, mitte: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.append_from(RockoPlatzhalter.rolle(r, r, lang, 24), 0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, mitte)))
	return st.commit()
