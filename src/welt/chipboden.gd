class_name Chipboden
extends Node3D
## Das Ende des Krümelbruchs: Der Boden ist ein einziger Kartoffelchip. Ist genug geräumt, rutscht der Schutt an den Rand,
## fünf Risse glühen auf. Sind alle fünf geknackt, zerspringt der Deckel und alles fällt in die Tiefe.

const HOEHE := -40.6              # hier liegt der Rand des Chips
const RADIUS := 14.6
const RISS_S := 8.0               # so lange dauert ein Riss mit dem Hammer
const RUTSCHEN_S := 4.0
const STILLE_S := 1.1
const SEE := -64.0                # Spiegel des Schlammsees darunter
const FALL_S := 2.3

var welt: Welt
var masse: Masse
var arbeit: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var gebrochen := false
var _teile: Dictionary = {}       # Knotenname -> Node3D
var _scherben: Array[Node3D] = []
var _flug: Array = []             # [Tempo, Drehachse, Verzögerung]
var _lichter: Array[OmniLight3D] = []
var _hoehen := PackedFloat32Array()
var _uhr := 0.0
var _rutscht := -1.0
var _frei := false                # der Schutt ist weg, die Risse leuchten
var _nochmal := false             # nach dem Laden liegen die Brocken wieder an ihrem alten Platz: noch einmal an den Rand
var _bruch := -1.0
var _treib_uhr := 0.0

static func grund_bauen() -> PackedFloat32Array:
	var h := PackedFloat32Array()
	h.resize(Masse.N * Masse.N)
	h.fill(-1000.0)
	var s: Node = load(Modelle.ORDNER + "keks_boden.glb").instantiate()
	for n: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		if n.name == "Chip_ganz" or n.name.begins_with("Heil_"):
			for f in n.mesh.get_surface_count():
				var a := n.mesh.surface_get_arrays(f)
				_eintragen(h, a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_INDEX], n.position)
	s.free()
	# außerhalb des Chips: flach unter der Wand hindurch
	for k in h.size():
		h[k] = HOEHE + (h[k] if h[k] > -999.0 else -0.8)
	return h

## Höchster Punkt des Netzes über jedem Rasterpunkt
static func _eintragen(h: PackedFloat32Array, v: PackedVector3Array, ix: PackedInt32Array, o: Vector3) -> void:
	for t in range(0, ix.size(), 3):
		var a := v[ix[t]] + o
		var b := v[ix[t + 1]] + o
		var c := v[ix[t + 2]] + o
		var x0 := ceili((minf(a.x, minf(b.x, c.x)) + Masse.HALB) / Masse.M)
		var x1 := floori((maxf(a.x, maxf(b.x, c.x)) + Masse.HALB) / Masse.M)
		var z0 := ceili((minf(a.z, minf(b.z, c.z)) + Masse.HALB) / Masse.M)
		var z1 := floori((maxf(a.z, maxf(b.z, c.z)) + Masse.HALB) / Masse.M)
		var nenner := (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z)
		if absf(nenner) < 0.000001:
			continue
		for j in range(z0, z1 + 1):
			for i in range(x0, x1 + 1):
				var x := i * Masse.M - Masse.HALB
				var z := j * Masse.M - Masse.HALB
				var u := ((b.z - c.z) * (x - c.x) + (c.x - b.x) * (z - c.z)) / nenner
				var w := ((c.z - a.z) * (x - c.x) + (a.x - c.x) * (z - c.z)) / nenner
				if u >= -0.001 and w >= -0.001 and u + w <= 1.001:
					var k := j * Masse.N + i
					h[k] = maxf(h[k], u * a.y + w * b.y + (1.0 - u - w) * c.y)

func aufbauen(w: Welt, m: Masse, gesichert: Dictionary) -> void:
	welt = w
	masse = m
	for k in mini(5, (gesichert.get("risse", []) as Array).size()):
		arbeit[k] = float(gesichert["risse"][k])
	_frei = bool(gesichert.get("frei", false))
	_nochmal = _frei
	gebrochen = Spiel.stand.unten_offen()
	position.y = HOEHE
	var modell := Modelle.laden("keks_boden")
	add_child(modell)
	for n: MeshInstance3D in modell.find_children("*", "MeshInstance3D", true, false):
		_teile[String(n.name)] = n
		if n.name.begins_with("Scherbe_"):
			_scherben.append(n)
			n.visible = false
	for k in 5:
		var l := OmniLight3D.new()
		l.light_color = Color("ff9a3c")
		l.omni_range = 7.0
		l.light_energy = 0.0
		l.position = (_teile["Riss_%d" % (k + 1)] as Node3D).position + Vector3.UP * 1.0
		add_child(l)
		_lichter.append(l)
	if gebrochen:
		visible = false
		tiefe_oeffnen()
	_risse_zeigen()

func riss_ort(k: int) -> Vector3:
	return (_teile["Riss_%d" % (k + 1)] as Node3D).position + Vector3.UP * HOEHE

func offen(k: int) -> bool:
	return _frei and not gebrochen and arbeit[k] < 1.0

## Welcher Riss liegt im Blick? -1 = keiner
func im_blick(auge: Vector3, blick: Vector3, weite: float) -> int:
	var bestes := -1
	var beste := 1.6
	for k in 5:
		var d := riss_ort(k) - auge
		if not offen(k) or d.length() > weite + 1.5:
			continue
		var quer := (d - blick * d.dot(blick)).length()
		if d.dot(blick) > 0.0 and quer < beste:
			beste = quer
			bestes = k
	return bestes

## Alle: am Riss wird gehämmert. s = Sekunden Arbeit
func hauen(k: int, s: float) -> void:
	if not offen(k):
		return
	arbeit[k] = minf(1.0, arbeit[k] + s / RISS_S)
	if arbeit[k] >= 1.0:
		var fehlen := 0
		for a in arbeit:
			fehlen += int(a < 1.0)
		var o := riss_ort(k)
		Klang.spiele("keks_bricht", o, 0.55)
		welt.effekte.zeigen("staub", o)
		welt.effekte.zeigen("funken", o)
		welt.ich.wackeln(0.9)
		if fehlen > 0:
			welt.hinweis.emit("Knacks! Noch %d %s." % [fehlen, "Risse" if fehlen > 1 else "Riss"])
		elif Spiel.bin_gastgeber():
			welt.schichtwelt.chip_bricht.rpc()
	_risse_zeigen()

func _risse_zeigen() -> void:
	for k in 5:
		(_teile["Riss_%d" % (k + 1)] as Node3D).visible = arbeit[k] > 0.0 or _frei
		(_teile["Heil_%d" % (k + 1)] as Node3D).visible = not (arbeit[k] > 0.0 or _frei)

func brechen() -> void:
	if gebrochen:
		return
	gebrochen = true
	_bruch = 0.0
	Klang.alle_schleifen_aus()
	welt.hinweis.emit("…")

func _process(dt: float) -> void:
	_uhr += dt
	position.y = HOEHE + welt.gelaende.versatz(0, 0)
	if _bruch >= 0.0:
		_brechen(dt)
		return
	if gebrochen:
		return
	if Spiel.ist_bereit() and not _frei and _rutscht < 0.0:
		_rutscht = 0.0
		welt.hinweis.emit("Der ganze Bruch rutscht! Darunter ist … EIN Kartoffelchip.")
		Klang.spiele_flach("geroell", 0.7)
		welt.ich.wackeln(1.2)
		_an_den_rand()
	elif _nochmal and Spiel.ist_bereit():
		_rutscht = 0.0
		_an_den_rand()
	_nochmal = false
	if _frei and Spiel.bin_gastgeber() and _uhr > 1.5 and arbeit.min() >= 1.0: # gespeichert, als der letzte Riss schon offen war
		welt.schichtwelt.chip_bricht.rpc()
	if _rutscht >= 0.0:
		_rutschen(dt)
	for k in 5:
		_lichter[k].light_energy = (2.6 + 1.6 * sin(_uhr * 5.0 + k * 1.7)) * (0.5 + arbeit[k]) if offen(k) else (0.5 if _frei else 0.0)

func _an_den_rand() -> void:
	welt.schichtwelt.brocken.an_den_rand(RADIUS + 1.2, RUTSCHEN_S)
	welt.schichtwelt.decke.ausduennen(RADIUS - 0.8)

## Der Rest der Schicht rutscht vom Chip herunter und bleibt als Halde an der Wand liegen.
func _rutschen(dt: float) -> void:
	_rutscht += dt
	var tempo := 1.0 - exp(-dt * 3.0 * smoothstep(0.0, 1.0, _rutscht))
	for k in masse.hoch.size():
		if masse._drin[k] == 0:
			continue
		var r := Vector2(k % Masse.N, k / Masse.N).distance_to(Vector2.ONE * (Masse.N / 2)) * Masse.M
		var soll := masse.boden[k] + 2.8 * smoothstep(RADIUS - 1.2, 17.0, r)
		if absf(masse.hoch[k] - soll) > 0.01:
			masse.hoch[k] = lerpf(masse.hoch[k], soll, tempo)
			masse.geaendert[k] = true
	welt.ich.wackeln(0.15)
	_treib_uhr -= dt
	if _treib_uhr <= 0.0:
		_treib_uhr = 0.1
		welt.fusselfeld.hinaustreiben(RADIUS - 0.4, 5.0)
	if _rutscht > RUTSCHEN_S + 1.0:
		_rutscht = -1.0
		if _frei:
			return
		_frei = true
		_risse_zeigen()
		Klang.spiele_flach("bereit")
		welt.hinweis.emit("Fünf Risse glühen. Hämmert sie auf, oder werft Sprengbrause hinein!")

## Stille. Ein einzelnes Knacks. Dann läuft ein Riss quer durch, und alle fallen.
func _brechen(dt: float) -> void:
	var vorher := _bruch
	_bruch += dt
	if vorher < STILLE_S and _bruch >= STILLE_S:
		Klang.spiele_flach("chip_knacks")
		for n: String in _teile:
			(_teile[n] as Node3D).visible = n.begins_with("Scherbe_")
	if vorher < STILLE_S + 0.9 and _bruch >= STILLE_S + 0.9:
		Klang.spiele_flach("chip_bricht")
		welt.ich.wackeln(2.2)
		var z := RandomNumberGenerator.new()
		z.seed = 77
		for s in _scherben:
			var r := Vector2(s.position.x, s.position.z).length()
			_flug.append([Vector3(z.randf_range(-0.8, 0.8), z.randf_range(0.0, 2.4), z.randf_range(-0.8, 0.8)), Vector3(z.randf_range(-1, 1), z.randf_range(-0.3, 0.3), z.randf_range(-1, 1)).normalized() * z.randf_range(0.4, 1.5), r * 0.05])
		tiefe_oeffnen()
		welt.schichtwelt.brocken.abstuerzen()
		welt.schichtwelt.decke.leeren()
		for k in 5:
			welt.effekte.zeigen("staub", Vector3(z.randf_range(-9, 9), HOEHE + 1.0, z.randf_range(-9, 9)))
	if _bruch >= STILLE_S + 0.9:
		for k in _scherben.size():
			_flug[k][2] -= dt
			if _flug[k][2] <= 0.0:
				_flug[k][0].y -= 14.0 * dt
				_scherben[k].position += _flug[k][0] * dt
				_scherben[k].rotate((_flug[k][1] as Vector3).normalized(), (_flug[k][1] as Vector3).length() * dt)
	if vorher < STILLE_S + FALL_S and _bruch >= STILLE_S + FALL_S and Spiel.bin_gastgeber():
		welt.durchbruch()
	if _bruch > STILLE_S + 6.0:
		_bruch = -1.0
		visible = false

## Unter dem Chip: Schacht und Schlammsee, ringsum ein schmales Ufer.
func tiefe_oeffnen() -> void:
	for k in masse.hoch.size():
		var r := Vector2(k % Masse.N, k / Masse.N).distance_to(Vector2.ONE * (Masse.N / 2)) * Masse.M
		masse.boden[k] = SEE - 0.9 + 2.2 * smoothstep(9.0, 16.0, r) + 0.25 * sin(k * 0.37)
		masse.hoch[k] = masse.boden[k]
		masse.geaendert[k] = true
	welt.schichtwelt.raum.tiefer(SEE - 6.0)
	welt.schichtwelt.bild.alles_neu()

func packen() -> Dictionary:
	return {"risse": arbeit.map(func(a: float) -> float: return snappedf(a, 0.01)), "frei": _frei}
