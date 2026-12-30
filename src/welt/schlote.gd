class_name Schlote
extends Node3D
## Schicht 8: die fünf Schlote, ihr Gas, der Wind und das Surfen auf den Böen. Dazu Schlotkonzert, Fehlzündung und der Dreh
## des Windes. Der Gastgeber zählt die Wolken, alle bewegen sie mit demselben Wind.

const DECKE := -98.0
const LUKE := 3.0                     # so weit ist die Luke in der Decke offen
const TRICHTER_AB := -84.0            # ab hier lenkt der Schacht jeden zur Luke
const RAND_R := 1.9                   # so nah an der Mitte gilt man als "auf dem Schlot"
const ANSCHWELLEN_S := 1.6
const SINKT_S := 7.0                  # so lange treibt eine Wolke, bevor sie in einer Mulde liegen bleibt
const FLAECHEN := 26                  # Gasflächen, die höchstens zugleich gezeichnet werden
const ABGLEICH_S := 1.5
const DREHT_S := 5.0
const NACH_S := 2.5                   # ein überflogener Schlot antwortet höchstens so oft
const KONZERT_S := 20.0
const KONZERT_ALLE := [360.0, 420.0]
const MELODIE := [0, 2, 4, 2, 3, 1, 0, 2, 4, 3, 1, 4, 3, 2, 1, 0] # Schlote im Takt der Mühle
const TON_S := 0.62

class Wolke:
	var id := 0
	var ort := Vector3.ZERO
	var r := 2.4
	var alter := 0.0
	var glimmt := 0.0
	var weg := -1.0                   # läuft, wenn sie vergeht
	var zufall := 0.0

var welt: Welt
var uhr := 0.0
var wolken: Array[Wolke] = []
var knoten: Array[Node3D] = []
var muendung: Array[Vector3] = []     # Ruhehöhe
var druck: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var korken := 0                       # Bits: welche Schlote verkorkt sind
var hochdruck := 0.0                  # Restzeit
var still := false                    # Orgelakkord: niemand pufft mehr
var brummt := 0.0                     # Orgelakkord: Druck unter den Korken
var wind_hin := 0.0                   # Winkel, in den es weht
var wind_ist := 0.0
var wind_kraft := 0.7
var _boe := 0.0
var _dreh_uhr := 170.0
var _naechste := 1
var _begonnen := PackedInt32Array([0, 0, 0, 0, 0])
var _gas: MultiMesh
var _schein: Array[OmniLight3D] = []  # das Gas färbt Boden, Kruste und Wand
var _schein_uhr := 0.0
var _profil: Array = []               # je Schlot der Radius in Schritten von 0,5 m
var _abgleich := 0.0
var _rosa := 0.0
var _zuletzt: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _blitze: Array = []               # Feuerbälle der Knalle: [Ort, Radius, Alter]
var konzert := -1.0
var konzert_wartet := 380.0
var _fehl := -1.0                     # Fehlzündung läuft
var _fehl_nr := 0
var fehl_wartet := 520.0
var _hochdruck_puff := [0.0, 0.0, 0.0, 0.0, 0.0]
var haelt_zu := -1                    # auf diesem Schlot liegt der Finger

func zahlen() -> Dictionary:
	return Pupsschlote.zahlen(Spiel.bal)

func aufbauen(w: Welt, d: Dictionary) -> void:
	welt = w
	name = "Schlote"
	uhr = float(d.get("uhr", 0.0))
	wind_hin = float(d.get("wind", -0.5))
	wind_ist = wind_hin
	hochdruck = float(d.get("hochdruck", 0.0))
	konzert_wartet = float(d.get("konzert", konzert_wartet))
	fehl_wartet = float(d.get("fehl", fehl_wartet))
	_dreh_uhr = float(d.get("dreht", _dreh_uhr))
	Look.schlot_decke(self)
	knoten = Look.schlote_bauen(self, Thema.schlothaut)
	for k in 5:
		(knoten[k].get_node("Kollision") as Node3D).queue_free()
		muendung.append(knoten[k].position + knoten[k].basis * (knoten[k].get_node("Oeffnung") as Node3D).position)
		_messen(k)
		_begonnen[k] = Pupsschlote.puffs(zahlen(), k, uhr)
	for i in 14:
		var a := TAU * i / 14.0 + 0.2
		var h := Thema.SCHLOTGRUND + 3.2 + 2.6 * (i % 3)
		Look.windbaender(self, Look.windplatz(a, h, h + 2.4), Vector3(-cos(a), 0, -sin(a)), 3, i)
	_gas = Look.gaswolken(self, FLAECHEN).multimesh
	_schein = Look.gasschein_bauen(self)
	for a: Array in d.get("wolken", []):
		_dazu(_naechste, Vector3(a[0], a[1], a[2]), float(a[3])).alter = SINKT_S
		_naechste += 1
	_wind_zeigen()

## Mitspieler, der dazukommt: Uhr, Wind und Wolken des Gastgebers
func auspacken(d: Dictionary) -> void:
	uhr = float(d.get("uhr", uhr))
	wind_hin = float(d.get("wind", wind_hin))
	wind_ist = wind_hin
	hochdruck = float(d.get("hochdruck", 0.0))
	for k in 5:
		_begonnen[k] = Pupsschlote.puffs(zahlen(), k, uhr)
	wolken.clear() # die Nummern kommen mit dem nächsten Abgleich

func packen() -> Dictionary:
	var l := []
	for q in wolken:
		if q.weg < 0.0:
			l.append([snappedf(q.ort.x, 0.1), snappedf(q.ort.y, 0.1), snappedf(q.ort.z, 0.1), snappedf(q.r, 0.01)])
	return {"uhr": snappedf(uhr, 0.1), "wind": snappedf(wind_hin, 0.01), "wolken": l, "hochdruck": snappedf(hochdruck, 0.1), "konzert": snappedf(konzert_wartet, 1.0), "fehl": snappedf(fehl_wartet, 1.0), "dreht": snappedf(_dreh_uhr, 1.0)}

## Wie dick der Schlot in jeder Höhe ist, gelesen aus dem Netz.
func _messen(k: int) -> void:
	var p := PackedFloat32Array()
	p.resize(16)
	for v: Vector3 in Look.netz("gestein_schlot", "SchlotFern%d" % k).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		var o := v * Look.SCHLOT_GROESSE
		var j := clampi(int((o.y + knoten[k].position.y - Thema.SCHLOTGRUND) * 2.0), 0, 15)
		p[j] = maxf(p[j], Vector2(o.x, o.z).length())
	for j in range(1, 16):
		if p[j] == 0.0 and (Thema.SCHLOTGRUND + j * 0.5) < muendung[k].y:
			p[j] = p[j - 1]
	_profil.append(p)

func _dick(k: int, y: float) -> float:
	return _profil[k][clampi(int((y - Thema.SCHLOTGRUND) * 2.0), 0, 15)] if y > Thema.SCHLOTGRUND - 1.0 and y < muendung[k].y else 0.0

# ---------- Im Weg und darauf ----------

func hindernis_weg(p: Vector3, r: float) -> Vector3:
	for k in 5:
		if p.y < muendung[k].y - 0.35:
			var dick := maxf(_dick(k, p.y + 0.3), _dick(k, p.y + 1.3))
			if dick > 0.0:
				p = welt._raus(p, knoten[k].position.x, knoten[k].position.z, dick * 0.93 + r)
	return p

func im_weg(p: Vector3, r: float) -> bool:
	return hindernis_weg(p, r + 0.05).distance_squared_to(p) > 0.000001

## Oben auf dem Rand kann man stehen, das Loch trägt die warme Luft.
func standhoehe(x: float, z: float, h: float) -> float:
	var fuss := welt.ich.ort.y if welt.ich else -INF
	for k in 5:
		var d := Vector2(x - muendung[k].x, z - muendung[k].z).length()
		if d < RAND_R + 0.4 and muendung[k].y < fuss + 0.75:
			h = maxf(h, muendung[k].y - 0.1)
	return h

func auf_schlot(p: Vector3) -> int:
	for k in 5:
		if Vector2(p.x - muendung[k].x, p.z - muendung[k].z).length() < RAND_R + 0.4 and p.y > muendung[k].y - 0.9 and p.y < muendung[k].y + 1.4:
			return k
	return -1

func naechster(p: Vector3) -> int:
	var best := 0
	for k in 5:
		if muendung[k].distance_squared_to(p) < muendung[best].distance_squared_to(p):
			best = k
	return best

## Zwischen Decke und Boden: von oben kommt man nur durch die Luke herein, von unten stößt man an die Decke.
func schranke(p: Vector3, war: Vector3) -> Vector3:
	var r := Vector2(p.x, p.z).length()
	if war.y > DECKE - 0.4:
		if p.y > TRICHTER_AB or p.y > Gelaende.LIPPE:
			return p
		var weit := lerpf(LUKE - 0.6, Gelaende.WAND - 0.7, clampf((p.y - DECKE) / (TRICHTER_AB - DECKE), 0.0, 1.0))
		return p if r <= weit else Vector3(p.x / r * weit, p.y, p.z / r * weit)
	if r > LUKE - 0.5 or p.y < war.y:
		p.y = minf(p.y, decke_ueber(p.x, p.z) - Spieler.AUGE - 0.35)
	return p

## Dieselbe Form wie Look.schlot_decke
func decke_ueber(x: float, z: float) -> float:
	var r := sqrt(x * x + z * z)
	return DECKE + minf(0.0, 0.9 * smoothstep(4.4, 3.1, r) - 1.1 * smoothstep(12.0, 19.5, r) + 0.55 * sin(x * 0.5 + 1.0) * sin(z * 0.45) + 0.28 * sin(x * 1.1 + z * 0.4) * cos(z * 1.2) - 0.35 * exp(-pow((r - 4.6) / 0.9, 2.0))) - 0.1

# ---------- Wind ----------

func windrichtung() -> Vector3:
	return Vector3(cos(wind_ist), 0, sin(wind_ist))

## Der Wind an einem Ort: überall dieselbe Richtung, an der Wand biegt er zur Seite ab, damit sich nichts staut.
func wind(o: Vector3) -> Vector3:
	var w := windrichtung()
	var aus := Vector3(o.x, 0, o.z)
	var r := aus.length()
	if r > 9.0:
		var n := aus / r
		var gegen := maxf(0.0, w.dot(n)) * smoothstep(9.0, 15.0, r)
		var quer := Vector3(-n.z, 0, n.x) * (1.0 if w.dot(Vector3(-n.z, 0, n.x)) >= 0.0 else -1.0)
		w = (w - n * gegen * 1.25 + quer * gegen * 0.8).normalized()
	return w * (0.6 + 0.6 * wind_kraft)

func _wind_zeigen() -> void:
	# steigt der Druck unter den Korken, stehen alle Bänder senkrecht
	Look.wind_setzen(windrichtung().lerp(Vector3.UP, smoothstep(0.05, 0.6, brummt)).normalized(), clampf(wind_kraft + _boe + 1.2 * brummt, 0.0, 1.4))

@rpc("authority", "call_local", "reliable")
func _wind_dreht(neu: float) -> void:
	welt.hinweis.emit("Bruno dreht sich ein Stück. Der Wind schlägt um!")
	Klang.spiele_flach("geroell_klein", 0.6)
	welt.ich.wackeln(0.4)
	await get_tree().create_timer(DREHT_S, false).timeout
	wind_hin = neu
	_boe = 0.8

# ---------- Gas ----------

func _dazu(id: int, o: Vector3, r: float) -> Wolke:
	var q := Wolke.new()
	q.id = id
	q.ort = o
	q.r = r
	q.zufall = fmod(id * 0.618, 1.0)
	wolken.append(q)
	return q

@rpc("authority", "call_local", "reliable")
func _wolke_neu(id: int, k: int) -> void:
	_dazu(id, muendung[k] + Vector3.UP * 0.9, Pupsschlote.radius(float(zahlen()["puff"]["wolke_m3"])) * (0.92 + 0.16 * fmod(id * 0.37, 1.0)))

@rpc("authority", "call_local", "reliable")
func wolke_weg(id: int) -> void:
	for q in wolken:
		if q.id == id and q.weg < 0.0:
			q.weg = 0.0

func wolke(id: int) -> Wolke:
	for q in wolken:
		if q.id == id and q.weg < 0.0:
			return q
	return null

## Alle Wolken, die noch da sind
func offene() -> Array[Wolke]:
	return wolken.filter(func(q: Wolke) -> bool: return q.weg < 0.0)

@rpc("authority", "call_remote", "unreliable_ordered")
func _stand(u: float, wi: float, hd: float, l: PackedFloat32Array) -> void:
	uhr = lerpf(uhr, u, 0.5) if absf(uhr - u) < 1.0 else u
	wind_hin = wi
	hochdruck = hd
	for i in l.size() / 4:
		var q := wolke(int(l[i * 4]))
		if q:
			q.ort = q.ort.lerp(Vector3(l[i * 4 + 1], l[i * 4 + 2], l[i * 4 + 3]), 0.4)
		else:
			_dazu(int(l[i * 4]), Vector3(l[i * 4 + 1], l[i * 4 + 2], l[i * 4 + 3]), 2.4).alter = SINKT_S

func _wolken_bewegen(dt: float) -> void:
	var i := 0
	while i < wolken.size():
		var q := wolken[i]
		q.alter += dt
		q.glimmt = maxf(0.0, q.glimmt - dt * 0.8)
		if q.weg >= 0.0:
			q.weg += dt * 1.6
			if q.weg >= 1.0:
				wolken.remove_at(i)
				continue
		i += 1
		var grund := welt.gelaende.hoehe(q.ort.x, q.ort.z) + q.r * 0.5
		var frisch := 1.0 - smoothstep(SINKT_S * 0.4, SINKT_S, q.alter)
		var o := q.ort + wind(q.ort) * dt * lerpf(0.10, 1.9, frisch)
		# am Boden fließt es in die tiefste Mulde
		var nx := welt.gelaende.hoehe(o.x - 1.2, o.z) - welt.gelaende.hoehe(o.x + 1.2, o.z)
		var nz := welt.gelaende.hoehe(o.x, o.z - 1.2) - welt.gelaende.hoehe(o.x, o.z + 1.2)
		o += Vector3(nx, 0, nz) * dt * 0.35 * (1.0 - frisch)
		for andere in wolken: # zwei Wolken liegen nebeneinander, nicht ineinander
			if andere != q and andere.weg < 0.0:
				var d := o - andere.ort
				d.y = 0.0
				if d.length() < 2.6 and d.length() > 0.01:
					o += d.normalized() * dt * 0.5
		if q.alter < 1.3:
			o.y += dt * 1.1
		else:
			o.y = lerpf(o.y, grund, 1.0 - exp(-dt * 0.55))
		var r := Vector2(o.x, o.z).length()
		if r > 14.6:
			o = Vector3(o.x / r * 14.6, o.y, o.z / r * 14.6)
		o.y = maxf(o.y, grund - q.r * 0.2)
		q.ort = o

func _schein_zeigen(dt: float) -> void:
	_schein_uhr -= dt
	if _schein_uhr > 0.0:
		return
	_schein_uhr = 0.1
	var l := []
	for q in wolken:
		l.append([q.ort, q.r, smoothstep(0.0, 1.2, q.alter) * (1.0 - maxf(q.weg, 0.0)) * (0.7 + q.glimmt)])
	Look.gasschein_setzen(_schein, l)

func _gas_zeichnen() -> void:
	var n := 0
	var nacht := 2.0 if welt.nacht.laeuft() else 1.0
	for q in wolken:
		if n >= FLAECHEN:
			break
		var da := smoothstep(0.0, 1.2, q.alter) * (1.0 - maxf(q.weg, 0.0))
		var r := q.r * lerpf(0.45, 1.0, smoothstep(0.0, 2.2, q.alter)) * (1.0 + 0.05 * sin(uhr * 0.9 + q.zufall * 20.0))
		n = _flaeche(n, q.ort, r, Color(q.zufall, da * 0.95, _rosa, maxf(q.glimmt, 0.25 * (nacht - 1.0))))
	for k in 5: # der Puff selbst: quillt aus der Öffnung
		if druck[k] > 0.02 and n < FLAECHEN and _pufft(k) > 0.02:
			var p := _pufft(k)
			var t := fmod(uhr * 0.8 + k * 0.3, 1.0)
			n = _flaeche(n, muendung[k] + Vector3.UP * (0.4 + t * 1.8) + wind(muendung[k]) * t * 0.7, 0.9 + t * 1.1, Color(k * 0.2, p * sin(t * PI), _rosa, 0.15))
	var i := 0
	while i < _blitze.size():
		var b: Array = _blitze[i]
		var t: float = b[2]
		if t >= 1.0:
			_blitze.remove_at(i)
			continue
		i += 1
		if n < FLAECHEN:
			n = _flaeche(n, b[0] + Vector3.UP * t * 1.6, b[1] * (0.35 + 1.0 * (1.0 - pow(1.0 - t, 3.0))), Color(fmod(i * 0.31, 1.0), 1.7 * (1.0 - t) * (1.0 - t), _rosa, 0.6 * (1.0 - smoothstep(0.0, 0.4, t))))
	for j in range(n, FLAECHEN):
		_gas.set_instance_custom_data(j, Color(0, 0, 0, 0))
		_gas.set_instance_transform(j, Transform3D(Basis().scaled(Vector3.ONE * 0.001), Vector3(0, -140, 0)))

func _flaeche(n: int, o: Vector3, r: float, c: Color) -> int:
	_gas.set_instance_transform(n, Transform3D(Basis().scaled(Vector3.ONE * r), o + Vector3.UP * welt.gelaende.versatz(o.x, o.z)))
	_gas.set_instance_custom_data(n, c)
	return n + 1

## Ein Feuerball aus Gas. Nicht grell, eher Waldmeister, der aufleuchtet.
func aufblitzen(o: Vector3, r: float) -> void:
	_blitze.append([o, r, 0.0])

# ---------- Puffen ----------

func _pufft(k: int) -> float:
	if still or korken & (1 << k) or haelt_zu == k:
		return 0.0
	if konzert >= 0.0:
		var nr := int(konzert / TON_S) % MELODIE.size()
		return (1.0 - smoothstep(0.25, 0.5, fmod(konzert, TON_S))) if MELODIE[nr] == k else 0.0
	if hochdruck > 0.0:
		return 0.75 + 0.25 * sin(uhr * 5.0 + k * 1.7)
	if _fehl >= 0.0 and k == _fehl_nr:
		return 0.0
	return Pupsschlote.puff(zahlen(), k, uhr)

## Sekunden, seit dieser Schlot zu puffen begann, INF = er ruht
func seit_puff(k: int) -> float:
	if still or korken & (1 << k) or haelt_zu == k:
		return INF
	if hochdruck > 0.0 or konzert >= 0.0:
		return 0.0 if _pufft(k) > 0.1 else INF
	var z := zahlen()
	var t := uhr - float(Pupsschlote.ERSTER_PUFF[k])
	if t < 0.0:
		return INF
	t = fmod(t, float(z["puff"]["alle_s"][k]))
	return t if t < float(z["puff"]["dauer_s"]) else INF

func _druck_fuehren(dt: float) -> void:
	for k in 5:
		var soll := 0.0
		if korken & (1 << k):
			soll = 0.55 + 0.45 * brummt + 0.05 * sin(uhr * 23.0 + k)
		elif _fehl >= 0.0 and k == _fehl_nr:
			soll = smoothstep(0.0, 3.4, _fehl) if _fehl < 4.2 else 0.0
		elif haelt_zu == k:
			soll = 0.95
		elif hochdruck > 0.0 or konzert >= 0.0:
			soll = _pufft(k) * 0.8
		else:
			var bis := Pupsschlote.bis_puff(zahlen(), k, uhr)
			soll = _pufft(k) * 0.55 if bis <= 0.0 else 0.85 * (1.0 - smoothstep(0.0, ANSCHWELLEN_S, bis))
		var neu := lerpf(druck[k], soll, 1.0 - exp(-dt * (14.0 if konzert >= 0.0 else 6.0)))
		if absf(neu - druck[k]) > 0.002 or (neu > 0.01 and Engine.get_process_frames() % 4 == 0):
			Look.schlot_druck(knoten[k], neu)
		druck[k] = neu

func _puffen(dt: float) -> void:
	var z := zahlen()
	var luftig := not still and konzert < 0.0
	for k in 5:
		var da := Pupsschlote.puffs(z, k, uhr)
		if da > _begonnen[k]:
			_begonnen[k] = da
			if luftig and hochdruck <= 0.0 and korken & (1 << k) == 0 and haelt_zu != k and not (_fehl >= 0.0 and _fehl_nr == k):
				_puff_klingt(k, 1.0)
				if Spiel.bin_gastgeber():
					get_tree().create_timer(1.4, false).timeout.connect(_wolke_machen.bind(k))
		if hochdruck > 0.0 and luftig and korken & (1 << k) == 0:
			_hochdruck_puff[k] -= dt
			if _hochdruck_puff[k] <= 0.0:
				_hochdruck_puff[k] = 3.1 + k * 0.45
				_puff_klingt(k, 1.12)
				if Spiel.bin_gastgeber():
					_wolke_machen(k)

func _puff_klingt(k: int, hoehe: float) -> void:
	Klang.spiele("schlot_puff_%d" % k, muendung[k], hoehe * (2.0 if haelt_zu >= 0 else 1.0))
	welt.effekte.zeigen("russ", muendung[k] + Vector3.UP * 0.5)
	welt.fusselfeld.stossen(muendung[k] - Vector3.UP * 5.0, 4.5, windrichtung() * 3.0 + Vector3.UP * 3.0) # die Asche wirbelt auf

## Einer wird zugehalten, das Gas muss durch die anderen: ein Pfiff, doppelt so hoch
func pfeifen(k: int) -> void:
	_puff_klingt(k, 1.0)
	if Spiel.bin_gastgeber():
		_wolke_machen(k)

func _wolke_machen(k: int) -> void:
	if not is_inside_tree() or still or korken & (1 << k):
		return
	var da := offene()
	if da.size() >= int(zahlen()["puff"]["wolken_hoechstens"]):
		wolke_weg.rpc(da[0].id)
	_wolke_neu.rpc(_naechste, k)
	_naechste += 1

## Die Bohne ist angekommen: Alle Schlote puffen ohne Pause, die Kraft verdoppelt sich.
@rpc("authority", "call_local", "reliable")
func hochdruck_an() -> void:
	var b: Dictionary = zahlen()["bohne"]
	hochdruck = float(b["hochdruck_s"])
	Spiel.wunsch_setzen({"loesekraft": float(b["loesekraft_mal"])}, hochdruck, "Hochdruck! Doppelte Kraft, noch")
	welt.einblendung.emit("Hochdruck!", "Alle Schlote puffen, euer Gas knallt doppelt so stark")
	welt.ich.wackeln(0.9)

# ---------- Ereignisse ----------

func laeuft() -> bool:
	return konzert >= 0.0 or _fehl >= 0.0

@rpc("authority", "call_local", "reliable")
func _konzert_an() -> void:
	welt.hinweis.emit("Die Schlote stimmen sich ein … gleich spielen sie euer Mühlenlied!")
	await get_tree().create_timer(6.0, false).timeout
	konzert = 0.0
	welt.einblendung.emit("Schlotkonzert", "Surft auf den Ton, der gerade dran ist")

var _ton := -1
var mitgespielt := 0

func _konzert_spielen(dt: float) -> void:
	if konzert < 0.0:
		return
	konzert += dt
	var t := int(konzert / TON_S)
	if t != _ton and konzert < KONZERT_S:
		_ton = t
		var k: int = MELODIE[t % MELODIE.size()]
		_puff_klingt(k, 1.0)
		if auf_schlot(welt.ich.ort) == k or surft and Vector2(welt.ich.ort.x - muendung[k].x, welt.ich.ort.z - muendung[k].z).length() < 3.0:
			mitgespielt += 1
			Klang.spiele_flach("ring_pling", 1.0 + 0.06 * mini(mitgespielt, 12))
			welt.effekte.zeigen("konfetti", welt.ich.ort + Vector3.UP)
	if konzert >= KONZERT_S:
		konzert = -1.0
		_ton = -1
		if mitgespielt >= 3:
			welt.hinweis.emit("%d Töne mitgespielt. Bruno schmunzelt im Schlaf." % mitgespielt)
		mitgespielt = 0

@rpc("authority", "call_local", "reliable")
func _fehlzuendung(k: int) -> void:
	welt.hinweis.emit("Der Schlot da hinten verschluckt sich …")
	_fehl_nr = k
	_fehl = 0.0
	Klang.spiele("schlot_verschluckt", muendung[k])

func _fehlzuenden(dt: float) -> void:
	if _fehl < 0.0:
		return
	var vorher := _fehl
	_fehl += dt
	if vorher < 2.2 and _fehl >= 2.2:
		Klang.spiele("schlot_verschluckt", muendung[_fehl_nr], 0.8)
	if vorher < 5.6 and _fehl >= 5.6: # alle warten auf den Knall, dann kommt nur das
		Klang.spiele("schlot_piep", muendung[_fehl_nr])
		welt.effekte.zeigen("staub", muendung[_fehl_nr] + Vector3.UP * 0.3)
	if _fehl > 6.4:
		_fehl = -1.0

func _ereignisse(dt: float) -> void:
	if not Spiel.bin_gastgeber() or still or korken != 0 or Spiel.stand.unten_offen() or Spiel.ist_bereit():
		return
	var ruhe := welt.schichtwelt.ruhig() and not welt.kitzel.lacht() and hochdruck <= 0.0
	konzert_wartet -= dt
	fehl_wartet -= dt
	_dreh_uhr -= dt
	if konzert_wartet <= 0.0 and ruhe:
		konzert_wartet = randf_range(KONZERT_ALLE[0], KONZERT_ALLE[1])
		_konzert_an.rpc()
	elif fehl_wartet <= 0.0 and ruhe:
		fehl_wartet = randf_range(560.0, 900.0)
		_fehlzuendung.rpc(randi() % 5)
	elif _dreh_uhr <= 0.0 and ruhe:
		_dreh_uhr = randf_range(150.0, 260.0)
		_wind_dreht.rpc(wrapf(wind_hin + randf_range(1.4, 2.6) * (1.0 if randf() < 0.5 else -1.0), -PI, PI))

# ---------- Schlotsurfen ----------

var surft := false
var rest := 0.0                       # so viele Meter Höhe hat die Böe noch in sich
var luftzeit := 0.0                   # für die Messung: Sekunden in der Luft
var _antwort: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _surf_s := 0.0

## Rechnet das Fliegen auf der Böe. true = der Spieler wird getragen, die normale Bewegung ruht.
func surfen(s: Spieler, dt: float) -> bool:
	if s.gebunden or s.sitzt or not s.im_nabel() or s.ort.y > DECKE:
		_aus(s)
		return false
	for k in 5:
		_antwort[k] = maxf(0.0, _antwort[k] - dt)
	var z: Dictionary = zahlen()["surfen"]
	var k := auf_schlot(s.ort)
	if k >= 0 and not surft:
		var seit := seit_puff(k)
		var kann := Spiel.frei("schlotsurfen")
		if seit < INF and _antwort[k] <= 0.0:
			var fenster := float(z["fenster_s"])
			if kann and s.steuerung.springen_halten and seit <= fenster + 0.05:
				_hoch(s, k, float(z["hoch_m"]))
				return true
			if seit > fenster or not kann:
				_hoch(s, k, float(z["hoch_m"]) * 12.0 / 26.0 if kann else 4.5)
				return kann
	if not surft:
		return false
	_surf_s += dt
	# über einem Schlot antwortet die nächste Böe
	for q in 5:
		if _antwort[q] <= 0.0 and korken & (1 << q) == 0 and not still and _surf_s > 0.8 and Vector2(s.ort.x - muendung[q].x, s.ort.z - muendung[q].z).length() < 2.6:
			_hoch(s, q, float(z["hoch_m"]) * 0.7)
			break
	var st := s.steuerung
	var hin := Vector3(s.blick().x, 0, s.blick().z).normalized()
	var tempo := float(z["tempo_m_s"]) * (1.0 if st.laufen.y >= 0.0 else 0.35)
	var steigt := s.tempo.y
	if rest > 0.0:
		steigt = lerpf(steigt, clampf(rest * 2.2, 3.0, 19.0), 1.0 - exp(-dt * 9.0))
		rest -= maxf(steigt, 2.4) * dt
	else:
		steigt = lerpf(steigt, -2.0 + minf(0.0, s.blick().y) * 9.0 - (8.0 if st.rutschen else 0.0), 1.0 - exp(-dt * 2.4))
	var flach := Vector3(s.tempo.x, 0, s.tempo.z).lerp(hin * tempo * (0.25 if _surf_s < 0.45 else 1.0), 1.0 - exp(-dt * 3.4))
	s.tempo = Vector3(flach.x, steigt, flach.z)
	var neu := s.ort + s.tempo * dt
	neu = schranke(welt.gelaende.begrenzen(neu, 0.7), s.ort)
	neu = hindernis_weg(neu, 0.4)
	if neu.y < s.ort.y + s.tempo.y * dt - 0.001: # unter der Decke entlang
		s.tempo.y = minf(s.tempo.y, 0.0)
	var boden := welt.standhoehe(neu.x, neu.z)
	s.am_boden = false
	s.geschleudert = false
	luftzeit += dt
	Klang.schleife("surf", clampf(flach.length() / tempo, 0.3, 1.0), 0.9 + flach.length() * 0.012)
	if neu.y <= boden or st.benutzen_neu:
		neu.y = maxf(neu.y, boden)
		s.ort = neu
		_aus(s)
		return false
	s.ort = neu
	return true

func _hoch(s: Spieler, k: int, hoch: float) -> void:
	_antwort[k] = NACH_S
	if not Spiel.frei("schlotsurfen"):
		s.schleudern(Vector3(s.tempo.x, sqrt(2.0 * Spieler.FALL * hoch), s.tempo.z) + windrichtung() * 2.0)
		return
	if not surft:
		_surf_s = 0.0
	surft = true
	rest = hoch
	s.am_boden = false
	s.kopfstoss(Vector3(0, -1.6, 0))
	s.wackeln(0.5)
	_hochgeschossen.rpc(k, hoch > 20.0)

func _aus(_s: Spieler) -> void:
	if surft:
		surft = false
		rest = 0.0
		Klang.schleife("surf", 0.0)

@rpc("any_peer", "call_local", "reliable")
func _hochgeschossen(k: int, genau: bool) -> void:
	if k < 0 or k > 4:
		return
	Klang.spiele("surf_hoch", muendung[k], 1.0 if genau else 0.86)
	welt.effekte.zeigen("staub", muendung[k])
	welt.effekte.zeigen("russ", muendung[k] + Vector3.UP * 0.4)
	if genau and welt._absender() == welt.ich.id:
		welt.hinweis.emit("Genau auf dem Puff! Ganz nach oben.")

# ---------- Jeder Frame ----------

func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	if welt == null:
		return
	uhr += dt
	hochdruck = maxf(0.0, hochdruck - dt)
	_boe = maxf(0.0, _boe - dt * 0.25)
	var drehen := angle_difference(wind_ist, wind_hin + 0.35 * sin(uhr * 0.05))
	wind_ist = wrapf(wind_ist + clampf(drehen, -0.9 * dt, 0.9 * dt), -PI, PI)
	var kraft_soll := 0.55 + 0.2 * sin(uhr * 0.31) + 0.1 * sin(uhr * 0.83 + 1.0)
	for k in 5:
		kraft_soll += 0.10 * _pufft(k)
	wind_kraft = lerpf(wind_kraft, 0.0 if still else kraft_soll, 1.0 - exp(-dt * 1.5))
	_wind_zeigen()
	_rosa = move_toward(_rosa, 1.0 if welt.kitzel.lacht() and Spiel.frei("lachgas") else 0.0, dt * 1.5)
	_konzert_spielen(dt)
	_fehlzuenden(dt)
	_puffen(dt)
	_druck_fuehren(dt)
	_wolken_bewegen(dt)
	for b: Array in _blitze:
		b[2] += dt / 0.75
	_gas_zeichnen()
	_schein_zeigen(dt)
	Look.glut_setzen(lerpf(0.5, 1.0, maxf(clampf(hochdruck / 2.0, 0.0, 1.0), brummt)))
	_ereignisse(dt)
	var nah := 0.0
	for q in wolken:
		nah = maxf(nah, 1.0 - q.ort.distance_to(welt.ich.auge()) / 6.0)
	Klang.schleife("gas_treibt", clampf(nah, 0.0, 1.0))
	if Netz.verbunden and Spiel.bin_gastgeber():
		_abgleich -= dt
		if _abgleich <= 0.0:
			_abgleich = ABGLEICH_S
			var l := PackedFloat32Array()
			for q in offene():
				l.append_array([q.id, q.ort.x, q.ort.y, q.ort.z])
			_stand.rpc(uhr, wind_hin, hochdruck, l)

func _exit_tree() -> void:
	for n: String in ["gas_treibt", "surf"]:
		Klang.schleife(n, 0.0)
