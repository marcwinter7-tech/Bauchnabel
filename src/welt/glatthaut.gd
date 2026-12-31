class_name Glatthaut
extends Node3D
## Glattrasur in der Welt: Schaum und glatte Bahnen auf der Haut, Schaumröllchen und der Moment "Ganz glatt".
## Alle Netzaufrufe dazu stehen hier. Die Regeln rechnet glattrasur.gd, gezählt wird beim Gastgeber.
## Glatt und Schaum gehen als eigenes Bild an look.gd: Rot = glatt, Grün = Schaum, 0,125 m je Punkt.

enum Z { ROLLT, LIEGT, SOG, FLUG, HEIM }

const PX := 0.125
const JE_FELD := 4                    # Bildpunkte je Feld und Richtung
const B := Glattrasur.BREIT * JE_FELD
const T := Glattrasur.TIEF * JE_FELD
const FORMEN := 3
const PLATZ := 400                    # so viele Röllchen lassen sich höchstens zeichnen
const RADIUS := 0.145                 # so dick ist die Rolle ohne den losen Lappen, sonst schwebt sie
const NAH_M := 11.0
const HEIM_S := 60.0                  # danach rollen vergessene Röllchen von selbst zur Mühle
const HEIM_TEMPO := 9.0
const WELLE_S := 3.0                  # so lange wandert der Lichtstreifen
const SOG_ALLE_S := 0.03

class Roellchen:
	var nr := 0
	var form := 0
	var wert := 0.0
	var z := Z.LIEGT
	var ort := Vector3.ZERO           # Mitte, Ruhehöhe
	var von := Vector3.ZERO
	var nach := Vector3.ZERO
	var tempo := Vector3.ZERO
	var uhr := 0.0
	var dauer := 0.5
	var liegt := 0.0                  # so lange liegt es schon
	var gier := 0.0
	var roll := 0.0
	var mass := 1.0
	var wer := 0

var welt: Welt
var regel := Glattrasur.new()
var z: Dictionary                     # Zahlen aus balancing.json

var _kahl := PackedByteArray()        # Felder, auf denen in dieser Runde von Anfang an nichts wächst
var _maske := PackedByteArray()
var _textur: ImageTexture
var _schmutzig := false
var _bild_uhr := 0.0
var _haare: Dictionary = {}           # Meterzelle -> Haare
var _teile: Dictionary = {}           # Kennung -> Roellchen
var _zaehler := 0
var _nah: Array[MultiMesh] = []
var _fern: Array[MultiMesh] = []
var _welle := -1.0                    # Sekunden seit "Ganz glatt"
var _spalte := 0
var _heim_uhr := 0.0
var _funkel_uhr := 0.0
var _rest: PackedInt32Array = []      # Felder, die noch fehlen, wenn es nur noch wenige sind
var _rest_uhr := 0.0
var _sog_uhr := 0.0
var _strahlen: Dictionary = {}        # Spieler -> Schaumstrahl, falls kein Schlammsee da ist, der ihn zeigt
var _decke: MeshInstance3D             # der Schaum auf der Haut
static var _fell_dabei := false        # Fell und Unterwolle kennen das Bild auch
var _an := false                      # die Oberflächen kennen das Bild

func _init() -> void:
	name = "Glatthaut"
	_maske.resize(B * T * 2)
	_kahl.resize(Glattrasur.BREIT * Glattrasur.TIEF)

# ---------- Aufbau ----------

## Vor dem Pflanzen: wo diese Runde nichts wächst
func kahl_lesen() -> void:
	z = Glattrasur.zahlen(Spiel.bal)
	Glattrasur.auspacken(_kahl, str(Spiel.stand.glattrasur.get("kahl", "")), Glattrasur.GLATT)

func kahl(p: Vector3) -> bool:
	var i := Glattrasur.feld_bei(p.x, p.z)
	return i >= 0 and _kahl[i] != 0

## freie_orte: hier wächst kein Fell, siehe Flaum.dichte
func aufbauen(freie_orte: Array[Vector3]) -> void:
	for i in regel.felder.size():
		var p := Glattrasur.mitte(i)
		if welt.gelaende.auf_spielflaeche(p.x, p.y, -0.3):
			regel.felder[i] = Glattrasur.GEHT
			if welt.gelaende.auf_spielflaeche(p.x, p.y) and Flaum.dichte(p.x, p.y, freie_orte) >= 0.5:
				regel.felder[i] |= Glattrasur.ZAEHLT
	regel.aus_daten(Spiel.stand.glattrasur)
	_maske_laden(str(Spiel.stand.glattrasur.get("fein", "")))
	for h in welt.haarfeld.haare:
		if h.platz < 0:
			continue
		var c := Vector2i(floori(h.wurzel.x), floori(h.wurzel.z))
		if not _haare.has(c):
			_haare[c] = [] as Array[Haarfeld.Haar]
		(_haare[c] as Array[Haarfeld.Haar]).append(h)
		if regel.hat(h.wurzel.x, h.wurzel.z, Glattrasur.GLATT):
			welt.haarfeld.glaetten(h)
	for l: Array in Spiel.stand.glattrasur.get("liegt", []):
		_legen(_neue_nummer(), Vector3(l[0], 0, l[1]), float(l[2]))
	Spiel.glatt_abfragen = als_daten
	Spiel.nieser_beginnt.connect(_tank_abrechnen)
	if Netz.verbunden and not Spiel.bin_gastgeber():
		_alles_anfragen.rpc_id(1)

## Auf glatter Haut steht auch nach dem Laden und in der neuen Runde kein Fell: die Mähkarte des Flaums bekommt dort Löcher.
func flaum_text(text: String) -> String:
	if regel.glatt == 0:
		return text
	var k := Image.new()
	if text == "" or k.load_png_from_buffer(Marshalls.base64_to_raw(text)) != OK:
		k = Image.create(192, 192, false, Image.FORMAT_L8)
		k.fill(Color.WHITE)
	else:
		k.convert(Image.FORMAT_L8)
		k.resize(192, 192, Image.INTERPOLATE_BILINEAR)
	for i in regel.felder.size():
		if regel.felder[i] & Glattrasur.GLATT:
			var p := (Glattrasur.mitte(i) + Vector2.ONE * Flaum.HALB) * 192.0 / (2.0 * Flaum.HALB)
			k.set_pixel(clampi(int(p.x), 0, 191), clampi(int(p.y), 0, 191), Color.BLACK)
	return Marshalls.raw_to_base64(k.save_png_to_buffer())

func _maske_laden(text: String) -> void:
	var da := false
	if text != "":
		var b := Marshalls.base64_to_raw(text).decompress(_maske.size(), FileAccess.COMPRESSION_ZSTD)
		if b.size() == _maske.size():
			_maske = b
			da = true
	if not da and (regel.glatt > 0 or regel.felder.has(Glattrasur.GEHT | Glattrasur.GLATT)):
		var klein := PackedByteArray()
		klein.resize(regel.felder.size() * 2)
		for i in regel.felder.size():
			klein[i * 2] = 255 if regel.felder[i] & Glattrasur.GLATT else 0
			klein[i * 2 + 1] = 255 if regel.felder[i] & Glattrasur.SCHAUM else 0
		var k := Image.create_from_data(Glattrasur.BREIT, Glattrasur.TIEF, false, Image.FORMAT_RG8, klein)
		k.resize(B, T, Image.INTERPOLATE_CUBIC)
		_maske = k.get_data()
	_textur = ImageTexture.create_from_image(Image.create_from_data(B, T, false, Image.FORMAT_RG8, _maske))
	_an = false
	Look.glatt_maske_setzen(null) # die Oberflächen gehören allen Welten, auch der vorigen
	_schmutzig = da or regel.felder.has(Glattrasur.GEHT | Glattrasur.GLATT) or regel.glatt > 0 or regel.schaum > 0

func als_daten() -> Dictionary:
	var d := regel.als_daten()
	if regel.glatt > 0:
		d["fein"] = Marshalls.raw_to_base64(_maske.compress(FileAccess.COMPRESSION_ZSTD))
	d["liegt"] = []
	for r: Roellchen in _teile.values():
		d["liegt"].append([snappedf(r.ort.x, 0.01), snappedf(r.ort.z, 0.01), r.wert])
	return d

# ---------- Bahnen ----------

func geht() -> bool:
	return Spiel.frei("glattrasur") and not Riese.glatt()

## Schaum auf der Haut: eine Bahn mit runden Enden, von und bis in Meter (x, z)
func einschaeumen(von: Vector2, bis: Vector2, radius: float) -> void:
	_bahn.rpc(0, PackedVector2Array([von, bis]), radius)

## Die Klinge ist von (l0, r0) nach (l1, r1) gezogen worden.
func hobeln(l0: Vector2, r0: Vector2, l1: Vector2, r1: Vector2) -> void:
	_bahn.rpc(1, PackedVector2Array([l0, r0, l1, r1]), 0.0)
	var nrs := PackedInt32Array()
	for h in _haare_in(PackedVector2Array([l0, r0, l1, r1])):
		if h.zustand == Haarfeld.Z.STEHT:
			nrs.append(h.nr)
	if not nrs.is_empty():
		welt.haare_schneiden(nrs, 9e5)

@rpc("any_peer", "call_local", "reliable")
func _bahn(art: int, p: PackedVector2Array, radius: float) -> void:
	if p.size() != (4 if art == 1 else 2) or not geht():
		return
	for q in p:
		if not q.is_finite() or q.distance_to(p[0]) > 9.0:
			return
	if art == 0:
		regel.schaeumen(_schaum_malen(p[0], p[1], minf(radius, 4.0)))
		return
	var neu := regel.glaetten(_glatt_malen(p), float(z["trocken_wert_mal"]))
	for k in 7:
		var q := ((p[0] + p[2]) * 0.5).lerp((p[1] + p[3]) * 0.5, 0.1 + 0.8 * k / 6.0)
		welt.flaum.maehen(Vector3(q.x, 0, q.y), 0.3 + 0.5 * p[0].distance_to(p[2]))
	for h in _haare_in(p):
		welt.haarfeld.glaetten(h)
	_beiseite(p)
	if Spiel.bin_gastgeber() and neu > 0:
		_abrechnen(p)

## Alle Felder im Rahmen, die begehbar sind, Punkt für Punkt. Gibt die Felder zurück, deren Mitte getroffen ist.
func _glatt_malen(p: PackedVector2Array) -> PackedInt32Array:
	var c := (p[0] + p[1] + p[2] + p[3]) * 0.25
	var klinge := (p[1] + p[3] - p[0] - p[2]).normalized()
	var nl := _nach_innen(p[0], p[2], c, klinge)
	var nr := _nach_innen(p[1], p[3], c, -klinge)
	var nv := _nach_innen(p[2], p[3], c, klinge.orthogonal())
	var nh := _nach_innen(p[0], p[1], c, klinge.orthogonal())
	var aus := PackedInt32Array()
	var rahmen := _rahmen(p, 0.3)
	for fz in range(rahmen.position.y, rahmen.end.y):
		for fx in range(rahmen.position.x, rahmen.end.x):
			var i := fz * Glattrasur.BREIT + fx
			if not regel.felder[i] & Glattrasur.GEHT:
				continue
			var mitte := Glattrasur.ECKE + Vector2(fx + 0.5, fz + 0.5) * Glattrasur.FELD
			var ml := (mitte - p[0]).dot(nl)
			var mr := (mitte - p[1]).dot(nr)
			var mv := (mitte - p[2]).dot(nv)
			var mh := (mitte - p[0]).dot(nh)
			if minf(minf(ml, mr), minf(mv, mh)) < -0.75:
				continue
			if ml >= 0.0 and mr >= 0.0 and mv >= -0.05 and mh >= -0.05:
				aus.append(i)
			for b in JE_FELD:
				for a in JE_FELD:
					var q := mitte + Vector2(a - 1.5, b - 1.5) * PX
					if (q - p[2]).dot(nv) < -0.12 or (q - p[0]).dot(nh) < -0.12:
						continue
					var deckt := clampf(0.5 + minf((q - p[0]).dot(nl), (q - p[1]).dot(nr)) / (2.0 * PX), 0.0, 1.0) # weich über zwei Punkte, das gibt die sauberste Kante
					if deckt <= 0.0:
						continue
					var k := ((fz * JE_FELD + b) * B + fx * JE_FELD + a) * 2
					var d := int(deckt * 255.0)
					if d > _maske[k]:
						_maske[k] = d
					if _maske[k + 1] > 255 - d:
						_maske[k + 1] = 255 - d
	_schmutzig = true
	return aus

## Senkrechte auf der Kante a-b, zeigt zur Mitte c. Ist die Kante zu kurz, gilt die Ersatzrichtung.
static func _nach_innen(a: Vector2, b: Vector2, c: Vector2, ersatz: Vector2) -> Vector2:
	var n := (b - a).orthogonal().normalized() if a.distance_to(b) > 0.03 else ersatz
	return n if (c - a).dot(n) >= 0.0 else -n

func _rahmen(p: PackedVector2Array, plus: float) -> Rect2i:
	var r := Rect2(p[0], Vector2.ZERO)
	for q in p:
		r = r.expand(q)
	r = r.grow(plus)
	var a := Vector2i(((r.position - Glattrasur.ECKE) / Glattrasur.FELD).floor()).clamp(Vector2i.ZERO, Vector2i(Glattrasur.BREIT, Glattrasur.TIEF))
	var e := Vector2i(((r.end - Glattrasur.ECKE) / Glattrasur.FELD).ceil()).clamp(Vector2i.ZERO, Vector2i(Glattrasur.BREIT, Glattrasur.TIEF))
	return Rect2i(a, e - a)

func _schaum_malen(von: Vector2, bis: Vector2, radius: float) -> PackedInt32Array:
	var aus := PackedInt32Array()
	var weg := bis - von
	var l2 := maxf(weg.length_squared(), 0.0001)
	var rahmen := _rahmen(PackedVector2Array([von, bis]), radius + 0.4)
	for fz in range(rahmen.position.y, rahmen.end.y):
		for fx in range(rahmen.position.x, rahmen.end.x):
			var i := fz * Glattrasur.BREIT + fx
			var f := regel.felder[i]
			if not f & Glattrasur.GEHT:
				continue
			var mitte := Glattrasur.ECKE + Vector2(fx + 0.5, fz + 0.5) * Glattrasur.FELD
			var weit := mitte.distance_to(von + weg * clampf((mitte - von).dot(weg) / l2, 0.0, 1.0))
			if weit > radius + 0.7:
				continue
			if weit <= radius:
				aus.append(i)
			var innen := weit < radius - 0.8
			if innen and f & Glattrasur.SCHAUM and _maske[((fz * JE_FELD + 1) * B + fx * JE_FELD + 1) * 2 + 1] > 250:
				continue # liegt schon satt voll
			for b in JE_FELD:
				for a in JE_FELD:
					var k := ((fz * JE_FELD + b) * B + fx * JE_FELD + a) * 2
					var deckt := 1.0
					if not innen: # weicher, welliger Rand
						var q := mitte + Vector2(a - 1.5, b - 1.5) * PX
						var d := q.distance_to(von + weg * clampf((q - von).dot(weg) / l2, 0.0, 1.0))
						deckt = smoothstep(0.0, 0.5, radius - d + 0.16 * sin(q.x * 3.1 + sin(q.y * 2.3)) + 0.12 * sin(q.y * 4.7 + q.x))
					var v := mini(int(deckt * 255.0), 255 - _maske[k])
					if v > _maske[k + 1]:
						_maske[k + 1] = v
	_schmutzig = true
	return aus

func _haare_in(p: PackedVector2Array) -> Array[Haarfeld.Haar]:
	var c := (p[0] + p[1] + p[2] + p[3]) * 0.25
	var klinge := (p[1] + p[3] - p[0] - p[2]).normalized()
	var normalen := [_nach_innen(p[0], p[2], c, klinge), _nach_innen(p[1], p[3], c, -klinge), _nach_innen(p[2], p[3], c, klinge.orthogonal()), _nach_innen(p[0], p[1], c, klinge.orthogonal())]
	var r := Rect2(p[0], Vector2.ZERO)
	for q in p:
		r = r.expand(q)
	var aus: Array[Haarfeld.Haar] = []
	for zx in range(floori(r.position.x - 0.2), floori(r.end.x + 0.2) + 1):
		for zz in range(floori(r.position.y - 0.2), floori(r.end.y + 0.2) + 1):
			for h: Haarfeld.Haar in _haare.get(Vector2i(zx, zz), []):
				var w := Vector2(h.wurzel.x, h.wurzel.z)
				var plus := h.dicke + 0.12
				if (w - p[0]).dot(normalen[0]) > -plus and (w - p[1]).dot(normalen[1]) > -plus and (w - p[2]).dot(normalen[2]) > -plus and (w - p[0]).dot(normalen[3]) > -plus:
					aus.append(h)
	return aus

## Wie ist die Haut auf dieser Linie? Anteil der Punkte: x = mit Schaum, y = noch Stoppeln ohne Schaum
func vor_der_klinge(l: Vector2, r: Vector2) -> Vector2:
	var v := Vector2.ZERO
	for k in 6:
		var p := l.lerp(r, (k + 0.5) / 6.0)
		if regel.hat(p.x, p.y, Glattrasur.SCHAUM):
			v.x += 1.0 / 6.0
		elif regel.hat(p.x, p.y, Glattrasur.GEHT) and not regel.hat(p.x, p.y, Glattrasur.GLATT):
			v.y += 1.0 / 6.0
	return v

# ---------- Geld, nur beim Gastgeber ----------

func _abrechnen(p: PackedVector2Array) -> void:
	var fertig := regel.abrollen(z, Spiel.beste_einnahmen())
	var n: int = fertig[0]
	if n > 0:
		var nrs := PackedInt64Array()
		var von := PackedVector2Array()
		var nach := PackedVector2Array()
		var klinge := (p[3] - p[2]).normalized()
		var vorn := ((p[2] + p[3]) - (p[0] + p[1])).normalized()
		for k in n:
			var s := randf_range(-0.8, 0.8)
			var start := (p[2] + p[3]) * 0.5 + klinge * s
			nrs.append(_neue_nummer())
			von.append(start)
			nach.append(_erlaubt(start + vorn * randf_range(0.7, 2.0) + klinge * (signf(s) * randf_range(1.7, 2.5) - s)))
		_rollen.rpc(nrs, von, nach, fertig[1])
	if regel.fertig(z) and not Spiel.stand.glattrasur.get("abschluss", false):
		var lohn := regel.abschliessen(z, Spiel.beste_einnahmen())
		_ganz_glatt.rpc(lohn)
		Spiel.glattgeld_melden(lohn)

func _erlaubt(p: Vector2) -> Vector2:
	var q := welt.gelaende.begrenzen(Vector3(p.x, 50.0, p.y), 0.8)
	if Vector2(q.x, q.z).length() < Gelaende.INNEN + 2.5: # nicht in den offenen Nabel
		var w := Vector2(q.x, q.z).normalized() * (Gelaende.INNEN + 2.5)
		q = Vector3(w.x, 0, w.y)
	q = welt.hindernisse_weg(q, 0.4)
	return Vector2(q.x, q.z)

# ---------- Ganz glatt ----------

@rpc("authority", "call_local", "reliable")
func _ganz_glatt(lohn: float) -> void:
	Spiel.stand.glattrasur["abschluss"] = true
	for i in regel.felder.size():
		if regel.felder[i] & Glattrasur.GEHT:
			regel.felder[i] = (regel.felder[i] | Glattrasur.GLATT) & ~Glattrasur.SCHAUM
	regel.zaehlen()
	_welle = 0.0
	_spalte = 0
	Klang.spiele_flach("glatt_ping")
	get_tree().create_timer(1.1, false).timeout.connect(func() -> void: Klang.spiele_flach("bruno_seufzt"))
	# Der Lohn selbst ist noch unterwegs, darum kommt er hier dazu
	var alles := float(Spiel.stand.glattrasur.get("geld", 0.0)) + lohn
	welt.einblendung.emit("Spiegelglatt!", "+%s obendrauf. Eure ganze Rasur: %s" % [Zahlen.geld(lohn), Zahlen.geld(alles)])

## Der Lichtstreifen läuft über den Bauch, der letzte Schaum und die letzten Stoppeln verschwinden mit ihm.
func _welle_schritt(dt: float) -> void:
	if _welle < 0.0:
		return
	_welle += dt
	if _welle < 1.4 and Einstellungen.hole("atmen"): # ein tiefer Seufzer hebt den Boden
		welt.gelaende.atem_hub = move_toward(welt.gelaende.atem_hub, 0.8, dt * 0.6)
	var t := clampf(_welle / WELLE_S, 0.0, 1.0)
	Look.glanzlauf_setzen(t if t < 1.0 else 0.0)
	var bis := int(t * Glattrasur.BREIT)
	while _spalte < bis:
		_spalte_glaetten(_spalte)
		_spalte += 1
	if t >= 1.0:
		_welle = -1.0

func _spalte_glaetten(x: int) -> void:
	var nrs := PackedInt32Array()
	var schaum := PackedVector2Array()
	for fz in Glattrasur.TIEF:
		if not regel.felder[fz * Glattrasur.BREIT + x] & Glattrasur.GEHT:
			continue
		var fehlt := false
		for b in JE_FELD:
			for a in JE_FELD:
				var k := ((fz * JE_FELD + b) * B + x * JE_FELD + a) * 2
				if _maske[k] < 255 or _maske[k + 1] > 0:
					fehlt = fehlt or _maske[k + 1] > 100
					_maske[k] = 255
					_maske[k + 1] = 0
		var p := Glattrasur.mitte(fz * Glattrasur.BREIT + x)
		welt.flaum.maehen(Vector3(p.x, 0, p.y), 0.36)
		if fehlt:
			schaum.append(p)
	if x % 2 == 0 and not schaum.is_empty(): # höchstens drei je Schritt über die Breite verteilt, sonst reicht der Vorrat nicht und Flocken verschwinden mitten im Flug
		var viele := mini(3, ceili(schaum.size() / 3.0))
		for k in viele:
			welt.effekte.zeigen("wellenschaum", _auf(schaum[int((k + randf()) * schaum.size() / viele)], 0.1))
	if x % 2 == 0:
		var mx := floori(Glattrasur.ECKE.x + x * Glattrasur.FELD)
		for mz in range(int(Glattrasur.ECKE.y), int(Glattrasur.ECKE.y + Glattrasur.TIEF * Glattrasur.FELD)):
			for h: Haarfeld.Haar in _haare.get(Vector2i(mx, mz), []):
				welt.haarfeld.glaetten(h)
				if h.zustand == Haarfeld.Z.STEHT:
					nrs.append(h.nr)
	if Spiel.bin_gastgeber() and not nrs.is_empty():
		welt.haare_schneiden(nrs, 9e5)
	_schmutzig = true

func _auf(p: Vector2, plus: float) -> Vector3:
	return Vector3(p.x, welt.gelaende.hoehe(p.x, p.y) + plus, p.y)

# ---------- Anzeige ----------

## Gibt das Bild an die Haut, den Flaum, die Stoppeln und den Schaum. Solange nichts glatt und nichts eingeschäumt ist, rechnet niemand damit.
func _zeigen() -> void:
	_textur.update(Image.create_from_data(B, T, false, Image.FORMAT_RG8, _maske))
	if not _an:
		_an = true
		if not _fell_dabei:
			_fell_dabei = true
			for stoff in ["fell", "unterwolle"]:
				Look.glatt_anmelden(Look.material(stoff))
		Look.glatt_maske_setzen(_textur)
	if regel.schaum > 0:
		if not _decke:
			_decke = Look.schaumdecke_bauen(self)
		_decke.visible = true
	elif _decke and _welle < 0.0:
		_decke.visible = false

## Kleine Zeile, solange man oben Hobel oder Schaum in der Hand hat
func zeile() -> String:
	if not geht() or welt.ich.im_nabel() or welt.ich.werkzeug not in ["hobel", "schaum"]:
		return ""
	return "Glatt: %d %%" % (100 if regel.glatt == regel.gesamt else mini(99, int(regel.anteil() * 100.0)))

## Fehlt nur noch wenig, glitzern die übrigen Stellen.
func _funkeln(dt: float) -> void:
	if zeile() == "" or regel.anteil() < 0.9 or regel.glatt == regel.gesamt:
		return
	_rest_uhr -= dt
	if _rest_uhr <= 0.0:
		_rest_uhr = 1.0
		_rest.clear()
		for i in regel.felder.size():
			if regel.felder[i] & (Glattrasur.ZAEHLT | Glattrasur.GLATT) == Glattrasur.ZAEHLT:
				_rest.append(i)
	_funkel_uhr -= dt
	if _funkel_uhr <= 0.0 and not _rest.is_empty():
		_funkel_uhr = 0.22
		var bestes := Vector2.INF
		var ich := Vector2(welt.ich.ort.x, welt.ich.ort.z)
		for k in 3: # eher in der Nähe
			var p := Glattrasur.mitte(_rest[randi() % _rest.size()])
			if p.distance_to(ich) < bestes.distance_to(ich):
				bestes = p
		welt.effekte.zeigen("funken", _auf(bestes, 0.5))

func _process(dt: float) -> void:
	if not geht() and _teile.is_empty() and not _schmutzig:
		return
	_welle_schritt(dt)
	_funkeln(dt)
	_strahlen_zeigen()
	_bild_uhr -= dt
	if _schmutzig and _bild_uhr <= 0.0:
		_schmutzig = false
		_bild_uhr = 0.03
		_zeigen()
	for r: Roellchen in _teile.values():
		_bewegen(r, dt)
	_heimschicken(dt)
	_zeichnen()

## Im Schlammsee zeigt der See den Strahl der Schaumkanone. In allen anderen Schichten hier.
func _strahlen_zeigen() -> void:
	var see := welt.schichtwelt and welt.schichtwelt.see
	for id: int in _strahlen.keys():
		if not welt.spieler.has(id):
			(_strahlen[id] as Node).queue_free()
			_strahlen.erase(id)
	for id: int in welt.spieler:
		var s: Spieler = welt.spieler[id]
		var spritzt: bool = not see and s.werkzeug == "schaum" and (s.schaum.an if s.lokal else s.figur.arbeitet) and not s.im_nabel()
		if spritzt and not _strahlen.has(id):
			_strahlen[id] = Schaumstrahl.new()
			add_child(_strahlen[id])
		if _strahlen.has(id):
			(_strahlen[id] as Schaumstrahl).zeigen(spritzt, s.ansicht.muendung_welt() if s.lokal else (s.muendung()["ort"] as Vector3) + Vector3.UP * welt.gelaende.versatz(s.ort.x, s.ort.z), s.blick())

# ---------- Schaumröllchen ----------

func _neue_nummer() -> int:
	_zaehler += 1
	return Netz.eigene_id() * 1000000 + _zaehler

func _neues(nr: int, wert: float) -> Roellchen:
	var r := Roellchen.new()
	r.nr = nr
	r.wert = wert
	r.form = nr % FORMEN
	r.gier = float(nr * 7919 % 628) * 0.01
	r.mass = 1.0 + float(nr * 31 % 10) * 0.025
	_teile[nr] = r
	return r

func _legen(nr: int, p: Vector3, wert: float) -> void:
	var r := _neues(nr, wert)
	r.ort = Vector3(p.x, welt.gelaende.hoehe(p.x, p.z) + RADIUS * r.mass, p.z)

@rpc("authority", "call_local", "reliable")
func _rollen(nrs: PackedInt64Array, von: PackedVector2Array, nach: PackedVector2Array, wert: float) -> void:
	for k in nrs.size():
		var r := _neues(nrs[k], wert)
		r.ort = _auf(von[k], RADIUS)
		_los(r, nach[k], 0.75)
	Klang.spiele("roellchen", _auf(von[0], 0.3)) # die Töne steigen von selbst, wenn es schnell geht

func _los(r: Roellchen, nach: Vector2, dauer: float) -> void:
	r.z = Z.ROLLT
	r.von = r.ort
	r.nach = _auf(nach, RADIUS * r.mass)
	r.uhr = 0.0
	r.dauer = dauer
	r.gier = atan2(-(r.nach.x - r.von.x), -(r.nach.z - r.von.z))

## Was in der Bahn liegt, schiebt die Klinge zur näheren Seite. Rechnet bei allen gleich.
func _beiseite(p: PackedVector2Array) -> void:
	var mitte := (p[2] + p[3]) * 0.5
	var klinge := (p[3] - p[2]).normalized()
	var halb := p[2].distance_to(p[3]) * 0.5
	for r: Roellchen in _teile.values():
		if r.z != Z.LIEGT:
			continue
		var d := Vector2(r.ort.x, r.ort.z) - mitte
		var s := d.dot(klinge)
		if absf(s) < halb and absf(d.dot(klinge.orthogonal())) < 0.45:
			var alt := r.liegt
			_los(r, _erlaubt(mitte + d + klinge * (signf(s) * (halb + 0.45) - s)), 0.45)
			r.liegt = alt

func _bewegen(r: Roellchen, dt: float) -> void:
	r.uhr += dt
	var vorher := r.ort
	match r.z:
		Z.LIEGT:
			r.liegt += dt
			return
		Z.ROLLT:
			var t := clampf(r.uhr / r.dauer, 0.0, 1.0)
			var weg := 1.0 - (1.0 - t) * (1.0 - t)
			var p := r.von.lerp(r.nach, weg)
			r.ort = Vector3(p.x, welt.gelaende.hoehe(p.x, p.z) + RADIUS * r.mass + 1.1 * maxf(0.0, t * (0.55 - t) * 4.0), p.z)
			if t >= 1.0:
				r.z = Z.LIEGT
		Z.SOG:
			var m: Dictionary = welt.fusselfeld.muendungen.get(r.wer, {})
			if m.is_empty(): # wer gezogen hat, ist weg
				r.z = Z.LIEGT
				return
			var t := clampf(r.uhr / r.dauer, 0.0, 1.0)
			r.ort = r.von.lerp(m["ort"], t * t) + Vector3.UP * sin(t * PI) * 0.35
			if t >= 1.0:
				_teile.erase(r.nr)
				if r.wer == welt.ich.id:
					_verschluckt(r)
				return
		Z.FLUG:
			_fliegen(r, dt)
		Z.HEIM:
			_heimrollen(r, dt)
	var strecke := Vector2(r.ort.x - vorher.x, r.ort.z - vorher.z).length()
	r.roll += strecke / (RADIUS * r.mass)

func _verschluckt(r: Roellchen) -> void:
	welt.ich.saugen.angekommen({"menge": anteil_am_tank(), "wert": r.wert, "farbe": Color("f6ece0"), "art": Tank.ROELLCHEN})
	Klang.spiele_flach("roellchen", 1.0, 0.8)
	welt.ich.ansicht.rueckstoss(Vector3(0, 0.05, 0.3))

## 80 Röllchen füllen jeden Tank.
func anteil_am_tank() -> float:
	return welt.ich.saugen.tankgroesse() / float(z["roellchen_je_tank"])

## Der Sauger zieht auch Röllchen. Gibt zurück, wie viel Platz damit schon vergeben ist.
func ansaugen(von: Vector3, hin: Vector3, weite: float, cos_winkel: float, frei: float, dt: float) -> float:
	_sog_uhr -= dt
	if _teile.is_empty() or _sog_uhr > 0.0:
		return 0.0
	var bestes: Roellchen = null
	var nah := weite
	for r: Roellchen in _teile.values():
		if r.z != Z.LIEGT and r.z != Z.ROLLT and r.z != Z.HEIM or r.wer == -1:
			continue
		var d := r.ort - von
		var l := d.length()
		if l < nah and (l < 1.6 or d.dot(hin) > l * cos_winkel):
			nah = l
			bestes = r
	if bestes == null or frei <= 0.0:
		return 0.0
	_sog_uhr = SOG_ALLE_S
	bestes.wer = -1 # schon gefragt
	_sog_anfragen.rpc_id(1, bestes.nr)
	return anteil_am_tank()

@rpc("any_peer", "call_local", "reliable")
func _sog_anfragen(nr: int) -> void:
	if not Spiel.bin_gastgeber():
		return
	var wer := welt._absender()
	var r: Roellchen = _teile.get(nr)
	if r and r.z in [Z.LIEGT, Z.ROLLT, Z.HEIM]:
		_sog.rpc(nr, wer)
	else:
		_sog_nein.rpc_id(wer)

@rpc("authority", "call_local", "reliable")
func _sog_nein() -> void:
	welt.ich.saugen.abgelehnt(anteil_am_tank())

@rpc("authority", "call_local", "reliable")
func _sog(nr: int, wer: int) -> void:
	var r: Roellchen = _teile.get(nr)
	if r == null:
		return
	r.z = Z.SOG
	r.wer = wer
	r.von = r.ort
	r.uhr = 0.0
	var m: Dictionary = welt.fusselfeld.muendungen.get(wer, {})
	r.dauer = 0.18 + 0.05 * r.ort.distance_to(m.get("ort", r.ort))

func schiessen(ort: Vector3, tempo: Vector3, wert: float) -> void:
	_schuss.rpc(_neue_nummer(), ort, tempo, wert)

@rpc("any_peer", "call_local", "reliable")
func _schuss(nr: int, ort: Vector3, tempo: Vector3, wert: float) -> void:
	var r := _neues(nr, wert)
	r.z = Z.FLUG
	r.wer = welt._absender()
	r.ort = ort
	r.tempo = tempo

## Ob es trifft, entscheidet, wer geschossen hat.
func _fliegen(r: Roellchen, dt: float) -> void:
	r.tempo.y -= Fusselfeld.SCHWERKRAFT * dt
	var q := welt.gelaende.wand_weg(r.ort + r.tempo * dt, 0.3)
	var meins := r.wer == welt.ich.id
	if not meins and Spiel.bin_gastgeber() and r.uhr > 8.0: # der Schütze ist weg
		_liegt.rpc(r.nr, q)
		return
	if r.tempo.y < 0.0 and meins:
		for tr in welt.fusselfeld.trichter:
			if r.ort.y < tr.y or q.y > tr.y:
				continue
			var s := r.ort.lerp(q, (r.ort.y - tr.y) / maxf(r.ort.y - q.y, 0.0001))
			if Vector2(s.x - tr.x, s.z - tr.z).length() <= welt.fusselfeld.trichter_radius:
				welt.sogklang.treffen(s)
				Spiel.glattgeld_melden(r.wert)
				_weg.rpc(r.nr)
				return
	if q.y < welt.gelaende.hoehe(q.x, q.z) + RADIUS:
		if meins:
			_liegt.rpc(r.nr, q)
		else: # wartet auf Nachricht vom Schützen
			r.tempo = Vector3.ZERO
			q = r.ort
	r.ort = q

@rpc("any_peer", "call_local", "reliable")
func _weg(nr: int) -> void:
	_teile.erase(nr)

@rpc("any_peer", "call_local", "reliable")
func _liegt(nr: int, ort: Vector3) -> void:
	var r: Roellchen = _teile.get(nr)
	if r:
		r.z = Z.LIEGT
		r.wer = 0
		r.ort = Vector3(ort.x, welt.gelaende.hoehe(ort.x, ort.z) + RADIUS * r.mass, ort.z)

# ---------- Vergessene Röllchen rollen heim ----------

func _heimschicken(dt: float) -> void:
	_heim_uhr -= dt
	if _heim_uhr > 0.0 or not Spiel.bin_gastgeber():
		return
	_heim_uhr = 0.15
	for r: Roellchen in _teile.values():
		if r.z == Z.LIEGT and r.liegt > HEIM_S:
			_heim.rpc(r.nr)
			return

@rpc("authority", "call_local", "reliable")
func _heim(nr: int) -> void:
	var r: Roellchen = _teile.get(nr)
	if r:
		r.z = Z.HEIM
		r.wer = 0
		r.uhr = 0.0

func _heimrollen(r: Roellchen, dt: float) -> void:
	var tr := welt.fusselfeld.trichter[0]
	var weg := Vector2(tr.x - r.ort.x, tr.z - r.ort.z)
	var l := weg.length()
	if l < 0.4 or r.ort.y < Gelaende.LIPPE:
		if Spiel.bin_gastgeber():
			Spiel.glattgeld_melden(r.wert)
			_weg.rpc(r.nr)
		return
	var n := weg / l
	r.gier = atan2(-n.x, -n.y)
	var p := Vector2(r.ort.x, r.ort.z) + n * minf(l, HEIM_TEMPO * minf(1.0, 0.25 + r.uhr) * dt)
	# Das letzte Stück hüpft es im Bogen in den Trichter
	var hoch := smoothstep(4.0, 0.6, l)
	r.ort = Vector3(p.x, lerpf(welt.gelaende.hoehe(p.x, p.y) + RADIUS * r.mass + 0.12 * absf(sin(r.uhr * 7.0)), tr.y + 0.6 * sin(hoch * PI), hoch), p.y)

## Beim Nieser wird der Tank geleert. Die Röllchen darin zählen vorher noch, beim Gastgeber macht das neue_runde().
func _tank_abrechnen() -> void:
	if Spiel.bin_gastgeber():
		return
	var summe := 0.0
	var tank := welt.ich.tank
	for k in range(tank.inhalt.size() - 1, -1, -1):
		if tank.inhalt[k]["art"] == Tank.ROELLCHEN:
			summe += tank.inhalt[k]["wert"]
			tank.menge = maxf(0.0, tank.menge - tank.inhalt[k]["menge"])
			tank.inhalt.remove_at(k)
	if summe > 0.0:
		Spiel.glattgeld_melden(summe)

# ---------- Zeichnen ----------

func _netze_bauen() -> void:
	for stufe: Array in [["schaumroellchen", _nah], ["schaumroellchen_fern", _fern]]:
		for k in FORMEN:
			var netz := (Look.netz(stufe[0], "Roellchen_%d" % k) as Mesh).duplicate() as Mesh
			for f in netz.get_surface_count():
				var m := netz.surface_get_material(f)
				netz.surface_set_material(f, Look.stoff(m.resource_name if m else "Schaumweiss"))
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = netz
			mm.instance_count = PLATZ
			mm.visible_instance_count = 0
			(stufe[1] as Array[MultiMesh]).append(mm)
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.custom_aabb = AABB(Vector3(-60, -120, -60), Vector3(120, 160, 120))
			if stufe[1] == _fern:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)

func _zeichnen() -> void:
	if _nah.is_empty():
		if _teile.is_empty():
			return
		_netze_bauen()
	var n := [0, 0, 0, 0, 0, 0]
	var auge := welt.ich.auge()
	var hopst := welt.kitzel.lacht()
	for r: Roellchen in _teile.values():
		var fern := r.ort.distance_squared_to(auge) > NAH_M * NAH_M
		var platz := r.form + (FORMEN if fern else 0)
		if n[platz] >= PLATZ:
			continue
		var o := r.ort + Vector3.UP * welt.gelaende.versatz(r.ort.x, r.ort.z)
		if hopst and r.z == Z.LIEGT:
			o.y += absf(sin(r.uhr * 6.0 + r.nr)) * 0.5
		var g := r.mass * (smoothstep(0.0, 0.25, r.uhr) if r.z in [Z.ROLLT, Z.FLUG] and r.liegt == 0.0 else 1.0)
		if r.z == Z.SOG:
			g *= 1.0 - 0.6 * r.uhr / r.dauer
		var b := (Basis(Vector3.UP, r.gier) * Basis(Vector3.RIGHT, -r.roll)).scaled(Vector3.ONE * maxf(g, 0.01))
		(_fern[r.form] if fern else _nah[r.form]).set_instance_transform(n[platz], Transform3D(b, o))
		n[platz] += 1
	for k in FORMEN:
		_nah[k].visible_instance_count = n[k]
		_fern[k].visible_instance_count = n[k + FORMEN]

# ---------- Wer später dazukommt ----------

@rpc("any_peer", "call_remote", "reliable")
func _alles_anfragen() -> void:
	if not Spiel.bin_gastgeber():
		return
	var da := []
	for r: Roellchen in _teile.values():
		if r.z != Z.SOG:
			da.append([r.nr, r.ort, r.wert])
	_alles_empfangen.rpc_id(multiplayer.get_remote_sender_id(), als_daten(), da)

@rpc("authority", "call_remote", "reliable")
func _alles_empfangen(d: Dictionary, da: Array) -> void:
	regel.aus_daten(d)
	_maske_laden(str(d.get("fein", "")))
	for c: Vector2i in _haare:
		for h: Haarfeld.Haar in _haare[c]:
			if regel.hat(h.wurzel.x, h.wurzel.z, Glattrasur.GLATT):
				welt.haarfeld.glaetten(h)
	_teile.clear()
	for l: Array in da:
		_legen(int(l[0]), l[1], float(l[2]))
