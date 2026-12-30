class_name Wollseil
extends MeshInstance3D
## Ein Wollfaden, der wirklich hängt, schwingt und peitscht. Gerechnet in Ruhehöhe, wie alles auf dem Bauch.

const SCHWER := 22.0
const RUNDEN := 7                # so oft je Schritt wird die Länge nachgezogen

var gelaende: Gelaende
var p := PackedVector3Array()
var dick := 0.17
var lauf := 0.0                  # verschobene Meter: Der Faden läuft durch, wenn er sich abwickelt
var _alt := PackedVector3Array()
var _rest := 0.0

func anlegen(g: Gelaende, von: Vector3, bis: Vector3, punkte := 24, bogen := 0.0) -> void:
	gelaende = g
	p.resize(punkte)
	var quer := (bis - von).cross(Vector3.UP).normalized()
	for i in punkte:
		var t := i / (punkte - 1.0)
		p[i] = von.lerp(bis, t) + quer * sin(t * TAU) * bogen
	_alt = p.duplicate()

## Gibt dem Faden einen Schlag quer zu seiner Richtung, in der Mitte am stärksten.
func zupfen(stoss: Vector3) -> void:
	for i in p.size():
		_alt[i] -= stoss * sin(i / (p.size() - 1.0) * PI)

func laenge() -> float:
	var l := 0.0
	for i in p.size() - 1:
		l += p[i].distance_to(p[i + 1])
	return l

## von oder bis = Vector3.INF: Dieses Ende ist frei.
func schritt(dt: float, von: Vector3, bis: Vector3, lang: float, daempfung := 0.985) -> void:
	_rest = minf(_rest + dt, 0.05)
	while _rest >= 1.0 / 60.0:
		_rest -= 1.0 / 60.0
		_rechnen(von, bis, lang / (p.size() - 1.0), daempfung)

func _rechnen(von: Vector3, bis: Vector3, glied: float, daempfung: float) -> void:
	var n := p.size()
	for i in n:
		var q := p[i]
		p[i] = q + (q - _alt[i]) * daempfung + Vector3(0, -SCHWER / 3600.0, 0)
		_alt[i] = q
	for r in RUNDEN:
		if von != Vector3.INF: p[0] = von
		if bis != Vector3.INF: p[n - 1] = bis
		for i in n - 1:
			var d := p[i + 1] - p[i]
			var l := d.length()
			if l < 0.0001:
				continue
			var k := d * ((l - glied) / l) * 0.5
			p[i] += k
			p[i + 1] -= k
	if von != Vector3.INF: p[0] = von
	if bis != Vector3.INF: p[n - 1] = bis
	for i in range(1 if von != Vector3.INF else 0, n - (1 if bis != Vector3.INF else 0)):
		var h := gelaende.hoehe(p[i].x, p[i].z) + dick * 0.8
		if p[i].y < h:
			p[i].y = h
			_alt[i] = _alt[i].lerp(p[i], 0.35) # der Boden bremst

func zeichnen() -> void:
	mesh = Knoten.schlauch(p, dick, 8, lauf)

## Nur mit dem Atem auf und ab, ohne das Netz neu zu bauen.
func atmen() -> void:
	var m := p[p.size() / 2]
	position.y = gelaende.versatz(m.x, m.z)
