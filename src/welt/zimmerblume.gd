class_name Zimmerblume
extends RefCounted
## Brunos Topfblume: ein trauriger Stängel, der sich nach dem Gießen aufrichtet und im Durchbruch blüht. Nur das Bild, ob sie
## gegossen ist, weiß Zimmer. Platzhalter, bis es blume.glb gibt (Formwerte aufrecht und bluete).

const GLIEDER := 7
const LANG := 0.24

static func modell() -> Node3D:
	var n := Node3D.new()
	var P := RockoPlatzhalter
	P.teil(n, P.rolle(0.52, 0.36, 0.72, 24), "Koralle", Vector3(0, 0.36, 0))
	P.teil(n, P.rolle(0.60, 0.58, 0.16, 24), "Koralle", Vector3(0, 0.72, 0))
	P.teil(n, P.rolle(0.48, 0.48, 0.05, 24), "Erde", Vector3(0, 0.76, 0))
	var eltern := n
	for k in GLIEDER:
		var g := Node3D.new()
		g.name = "Glied%d" % k
		g.position.y = 0.76 if k == 0 else LANG
		eltern.add_child(g)
		P.teil(g, P.rolle(0.042, 0.052, LANG + 0.05, 10), "Blatt", Vector3(0, LANG * 0.5, 0))
		if k in [1, 3, 4]:
			var s := 1.0 if k % 2 else -1.0
			P.teil(g, P.kugel(0.5), "BlattHell", Vector3(0.26 * s, 0.14, 0), Vector3(0, 0, -0.7 * s), Vector3(0.62, 0.05, 0.28))
		eltern = g
	var kopf := Node3D.new()
	kopf.name = "Kopf"
	kopf.position.y = LANG
	eltern.add_child(kopf)
	P.teil(kopf, P.kugel(0.13), "BlattHell", Vector3.ZERO, Vector3.ZERO, Vector3(1, 1.4, 1), "Knospe")
	var bl := Node3D.new()
	bl.name = "Bluete"
	kopf.add_child(bl)
	for k in 9:
		var a := k * TAU / 9.0
		P.teil(bl, P.kugel(0.5), "Gelb" if k % 2 else "Senf", Vector3(sin(a) * 0.27, 0.12, cos(a) * 0.27), Vector3(0.35 * cos(a), a, -0.35 * sin(a)), Vector3(0.30, 0.07, 0.46))
	P.teil(bl, P.kugel(0.16), "HolzDunkel", Vector3(0, 0.15, 0), Vector3.ZERO, Vector3(1, 0.6, 1))
	return n

## aufrecht und bluete 0 bis 1, uhr lässt sie leise schwanken
static func stellen(n: Node3D, aufrecht: float, bluete: float, uhr := 0.0) -> void:
	for k in GLIEDER:
		var g := n.find_child("Glied%d" % k, true, false) as Node3D
		if g:
			g.rotation.z = lerpf(0.08 + 0.115 * k, 0.03 * sin(k * 1.3), aufrecht) + 0.012 * sin(uhr * 1.4 + k * 0.5)
	(n.find_child("Knospe", true, false) as Node3D).scale = Vector3(1, 1.4, 1) * lerpf(0.4, 1.0, aufrecht) * (1.0 - 0.6 * bluete)
	(n.find_child("Bluete", true, false) as Node3D).scale = Vector3.ONE * maxf(0.001, bluete)
