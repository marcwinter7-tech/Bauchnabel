class_name Schwarm
extends Node3D
## Der klirrende Schwarm: Metallteile, die einem Magneten nachfliegen. Die Teile gehören dem Fusselfeld (Zustand SCHWARM),
## hier steht, wohin sie fliegen, wer sie bekommt und wann sie fallen. Der Gastgeber vergibt, der Besitzer lässt los.

const VORN := 2.5
const NEBEN := Vector3(2.1, 0.5, 2.6)  # rechts, hoch, vorn: hier fliegt er mit, solange der Magnet ruht
const TOENE := [1.0, 1.125, 1.25, 1.5, 1.667, 2.0]

var welt: Welt
var _listen: Dictionary = {}           # Spieler -> Array[int] mit den Plätzen im Fusselfeld
var _alter: Dictionary = {}            # Spieler -> Sekunden seit dem letzten Ziehen
var _uhr := 0.0
var _ton := 0
var _ton_uhr := 0.0

func _ready() -> void:
	welt.fusselfeld.schwarm = self

func _exit_tree() -> void:
	for wer: int in _listen:
		for i: int in _listen[wer]:
			if welt.fusselfeld._z[i] == Fusselfeld.Z.SCHWARM:
				welt.fusselfeld.aus_dem_schwarm(i, Vector3.ZERO)
	if welt.fusselfeld.schwarm == self:
		welt.fusselfeld.schwarm = null

static func hoechstens() -> int:
	return int(Fundgrube.zahlen(Spiel.bal)["magnet"]["schwarm_teile"])

## Plätze aller Teile, die gerade zu diesem Spieler gehören.
func von(wer: int) -> Array:
	return _listen.get(wer, [])

func menge(wer: int) -> float:
	var s := 0.0
	for i: int in von(wer):
		s += welt.fusselfeld._menge[i]
	return s

# ---------- Aufnehmen: anfragen, der Gastgeber bestätigt ----------

func anfragen(kennungen: PackedInt64Array) -> void:
	if kennungen.is_empty():
		return
	if Spiel.bin_gastgeber():
		_vergeben(kennungen, welt.ich.id)
	else:
		_anfrage.rpc_id(1, kennungen)

@rpc("any_peer", "call_remote", "reliable")
func _anfrage(kennungen: PackedInt64Array) -> void:
	if Spiel.bin_gastgeber() and kennungen.size() <= hoechstens():
		_vergeben(kennungen, multiplayer.get_remote_sender_id())

func _vergeben(kennungen: PackedInt64Array, wer: int) -> void:
	var gut := PackedInt64Array()
	for nr in kennungen:
		if von(wer).size() + gut.size() < hoechstens() and welt.fusselfeld.ist_lose(nr):
			gut.append(nr)
	if not gut.is_empty():
		_dazu.rpc(gut, wer)

@rpc("authority", "call_local", "reliable")
func _dazu(kennungen: PackedInt64Array, wer: int) -> void:
	if not _listen.has(wer):
		_listen[wer] = []
	for nr in kennungen:
		var i := welt.fusselfeld.in_den_schwarm(nr, wer)
		if i >= 0:
			_listen[wer].append(i)
			welt.fusselfeld._tempo[i] = Vector3(randf_range(-1, 1), randf_range(2.5, 4.5), randf_range(-1, 1))
	_alter[wer] = 0.0

# ---------- Loslassen und werfen ----------

func fallen_lassen() -> void:
	if not von(welt.ich.id).is_empty():
		_faellt.rpc()

@rpc("any_peer", "call_local", "reliable")
func _faellt() -> void:
	var wer := multiplayer.get_remote_sender_id() if Netz.verbunden else welt.ich.id
	for i: int in von(wer).duplicate():
		welt.fusselfeld.aus_dem_schwarm(i, welt.fusselfeld._tempo[i] * 0.3 + Vector3(randf_range(-1, 1), 0.5, randf_range(-1, 1)))
	_listen.erase(wer)
	Klang.spiele("muenzlawine_klein", _mitte(wer), randf_range(0.95, 1.05), 0.7)

## Wirft den ganzen Schwarm. Trifft er einen Trichter, fällt ein Viertel hinein, der Rest prallt ab und bleibt darum herum liegen.
func werfen() -> void:
	var ich := welt.ich
	var m: Dictionary = Fundgrube.zahlen(Spiel.bal)["magnet"]
	var von_ort := _mitte(ich.id)
	var ziel := _trichter_im_blick(float(m["wurf_m"]) + VORN)
	var g := Fusselfeld.SCHWERKRAFT
	var nummern := PackedInt64Array()
	var tempo := PackedVector3Array()
	var hinein := PackedByteArray()
	var jedes := maxi(1, roundi(1.0 / float(m["wurf_direkt_anteil"])))
	var n := 0
	for i: int in von(ich.id):
		var p := welt.fusselfeld._ort[i]
		nummern.append(welt.fusselfeld.kennung(i))
		if ziel == Vector3.INF:
			tempo.append((ich.blick() + Vector3.UP * 0.4).normalized() * Fundgrube.wurf_tempo(float(m["wurf_m"]), g) * randf_range(0.8, 1.05) + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.9)
			hinein.append(0)
		else:
			var trifft := n % jedes == 0
			var a := randf() * TAU
			var neben := Vector3(cos(a), 0, sin(a)) * (randf() * welt.fusselfeld.trichter_radius * 0.5 if trifft else welt.fusselfeld.trichter_radius + randf_range(0.6, 2.6))
			var d := ziel + neben - p
			var t := clampf(Vector2(d.x, d.z).length() / 13.0, 0.55, 1.5)
			tempo.append(Vector3(d.x / t, d.y / t + g * t * 0.5, d.z / t))
			hinein.append(1 if trifft else 0)
		n += 1
	if n > 0:
		_wurf.rpc(nummern, tempo, hinein)

func _trichter_im_blick(weite: float) -> Vector3:
	var ich := welt.ich
	for tr in welt.fusselfeld.trichter:
		var d := tr - ich.auge()
		var flach := Vector2(d.x, d.z).length()
		if flach < weite and absf(d.y) < 9.0 and absf(wrapf(atan2(-d.x, -d.z) - ich.gier, -PI, PI)) < 0.25 + 1.2 / maxf(flach, 1.0):
			return tr
	return Vector3.INF

@rpc("any_peer", "call_local", "reliable")
func _wurf(nummern: PackedInt64Array, tempo: PackedVector3Array, hinein: PackedByteArray) -> void:
	var wer := multiplayer.get_remote_sender_id() if Netz.verbunden else welt.ich.id
	var f := welt.fusselfeld
	for k in mini(nummern.size(), mini(tempo.size(), hinein.size())):
		var i: int = f._nach_schl.get(nummern[k], -1)
		if i >= 0 and f._z[i] == Fusselfeld.Z.SCHWARM and f._wer[i] == wer and tempo[k].is_finite():
			f.aus_dem_schwarm(i, tempo[k].limit_length(40.0), hinein[k] == 1)
	_listen.erase(wer)
	Klang.spiele("schwarm_wurf", _mitte(wer))

# ---------- Bewegen ----------

func _mitte(wer: int) -> Vector3:
	var s: Spieler = welt.spieler.get(wer)
	if s == null:
		return Vector3.ZERO
	var m := s.auge() + s.blick() * VORN - Vector3.UP * 0.25
	if not zieht(s):
		var vorn := Vector3(-sin(s.gier), 0, -cos(s.gier))
		m = s.auge() + vorn * NEBEN.z + Vector3(-vorn.z, 0, vorn.x) * NEBEN.x + Vector3.UP * NEBEN.y
	m.y = maxf(m.y, welt.gelaende.hoehe(m.x, m.z) + 1.3)
	return m

static func zieht(s: Spieler) -> bool:
	return s.werkzeug == "magnet" and (s.magnet.an if s.lokal else s.figur.arbeitet)

## Magnetsturm: weit um den Spieler herum statt als Knäuel davor
static func stuermt(s: Spieler) -> bool:
	return s.magnet.stuermt() if s.lokal else s.figur.stuermt

func _process(dt: float) -> void:
	_uhr += dt
	_ton_uhr -= dt
	for wer: int in _listen.keys():
		var l: Array = _listen[wer]
		_listen[wer] = l.filter(func(i: int) -> bool: return welt.fusselfeld._z[i] == Fusselfeld.Z.SCHWARM and welt.fusselfeld._wer[i] == wer)
		if (_listen[wer] as Array).is_empty() or not welt.spieler.has(wer):
			for i: int in _listen[wer]: # wer geht, lässt seinen Schwarm da
				welt.fusselfeld.aus_dem_schwarm(i, Vector3.ZERO)
			_listen.erase(wer)
			continue
		_alter[wer] = 0.0 if zieht(welt.spieler[wer]) else float(_alter.get(wer, 0.0)) + dt
	if float(_alter.get(welt.ich.id, 0.0)) > float(Fundgrube.zahlen(Spiel.bal)["magnet"]["verliert_nach_s"]):
		_alter[welt.ich.id] = 0.0
		fallen_lassen()
	var n := von(welt.ich.id).size()
	Klang.schleife("schwarm_klirrt", 0.0 if n == 0 else 0.25 + 0.6 * n / hoechstens(), 0.92 + 0.16 * clampf(welt.ich.tempo.length() / 9.0, 0.0, 1.0))

## Vom Fusselfeld gerufen, jedes Bild je Teil: erst steht es auf und zittert, dann reißt es los und kreist.
func bewegen(i: int, dt: float) -> bool:
	var f := welt.fusselfeld
	var wer := f._wer[i]
	if not welt.spieler.has(wer):
		f.aus_dem_schwarm(i, Vector3.ZERO)
		return true
	var war := f._uhr[i]
	f._uhr[i] += dt
	var t := f._uhr[i]
	var eigen := fmod(absf(float(f._schl[i] % 1000)) * 0.6180339, 1.0)
	var m := _mitte(wer)
	var w := eigen * TAU * 7.0 + _uhr * (2.2 + 1.8 * eigen)
	var r := 0.5 + 0.85 * fmod(eigen * 5.3, 1.0)
	var neig := (fmod(eigen * 3.7, 1.0) - 0.5) * 1.9
	var ziel := m + Vector3(cos(w) * r, sin(w) * r * neig + 0.12 * sin(_uhr * 3.0 + eigen * 9.0), sin(w) * r)
	if stuermt(welt.spieler[wer]):
		var s: Spieler = welt.spieler[wer]
		w = eigen * TAU * 7.0 + _uhr * (3.6 + 0.8 * eigen)
		r = float(Fundgrube.zahlen(Spiel.bal)["magnetsturm"]["radius_m"]) * (0.72 + 0.3 * fmod(eigen * 5.3, 1.0))
		ziel = s.ort + Vector3(cos(w) * r, 0.5 + 2.4 * fmod(eigen * 3.7, 1.0) + 0.25 * sin(w * 2.0), sin(w) * r)
		ziel.y = maxf(ziel.y, welt.gelaende.hoehe(ziel.x, ziel.z) + 0.5)
	var d := ziel - f._ort[i]
	var los := smoothstep(0.12, 0.7, t)
	var v := f._tempo[i]
	v += (d * 34.0 * los - v * (5.0 + 5.0 * los)) * dt
	if t < 0.35: # richtet sich auf und zittert
		v += Vector3(randf_range(-1, 1), randf_range(-0.4, 1.2), randf_range(-1, 1)) * 26.0 * dt
	f._tempo[i] = v.limit_length(30.0)
	var p := f._ort[i] + f._tempo[i] * dt
	p.y = maxf(p.y, welt.gelaende.hoehe(p.x, p.z) + f._groesse[i] * 0.3)
	f._ort[i] = p
	if war < 90.0 and d.length() < 1.2 and t > 0.3: # angekommen: ein Ton, der höchste kommt mit dem vollen Schwarm
		f._uhr[i] = 100.0
		if _ton_uhr <= 0.0:
			_ton_uhr = 0.045
			_ton += 1
			Klang.spiele("schwarm_pling", p, TOENE[_ton % TOENE.size()] * (1.0 + 0.5 * von(wer).size() / hoechstens()), 0.55 if wer == welt.ich.id else 0.35)
	var g := f._groesse[i]
	if wer == welt.ich.id: # dicht vor dem Gesicht kleiner, damit man noch etwas sieht
		g *= clampf(p.distance_to(welt.ich.auge()) / 2.6, 0.25, 0.8)
	f._dreh[i] = f._dreh[i].rotated(Vector3(sin(eigen * 20.0), cos(eigen * 31.0), 0.4).normalized(), dt * (3.0 + 5.0 * eigen)).orthonormalized()
	f._zeigen(i, f._dreh[i].scaled(Vector3.ONE * g))
	return true
