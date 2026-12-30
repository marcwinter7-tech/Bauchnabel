class_name Zimmerblume
extends RefCounted
## Brunos Topfblume: ein trauriger Stängel, der sich nach dem Gießen aufrichtet und im Durchbruch blüht. Nur das Bild, ob sie
## gegossen ist, weiß Zimmer. Das Modell blume.glb besteht aus Gliedern (Glied0 bis Glied6, Kopf, Knospe, Bluete), die hier gebogen werden.

const GLIEDER := 7

static func modell() -> Node3D:
	return Modelle.laden("blume")

## aufrecht und bluete 0 bis 1, uhr lässt sie leise schwanken
static func stellen(n: Node3D, aufrecht: float, bluete: float, uhr := 0.0) -> void:
	for k in GLIEDER:
		var g := n.find_child("Glied%d" % k, true, false) as Node3D
		if g:
			g.rotation.z = lerpf(0.08 + 0.115 * k, 0.03 * sin(k * 1.3), aufrecht) + 0.012 * sin(uhr * 1.4 + k * 0.5)
	(n.find_child("Knospe", true, false) as Node3D).scale = Vector3(1, 1.4, 1) * lerpf(0.4, 1.0, aufrecht) * (1.0 - 0.6 * bluete)
	(n.find_child("Bluete", true, false) as Node3D).scale = Vector3.ONE * maxf(0.001, bluete)
