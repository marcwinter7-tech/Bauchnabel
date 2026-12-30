class_name Schaum
extends RefCounted
## Schaumkanone: linke Taste halten. Schaum löst Schlamminseln, wirkt aber erst nach drei Sekunden und dann von selbst weiter.
## Dicker Schaum frisst sich eine Minute lang nach, Flutschaum lädt auf und rollt als Welle los.

const TAKT_S := 0.12

var sp: Spieler
var an := false
var ziel := -1
var ladung := 0.0                     # Flutschaum, 0 bis 1
var _puffer := 0.0
var _uhr := 0.0
var _wartet: Array = []               # [Sekunden, Insel, Arbeit, Kraft]
var _frisst: Array = []               # [Restzeit, Insel, Arbeit je Sekunde]

func _init(s: Spieler) -> void:
	sp = s

func art() -> String:
	return Kaeufe.gewaehlt(Spiel.bal, Spiel.stand, Spiel.profil, "schaum")

func _werte() -> Dictionary:
	return Schlamm.zahlen(Spiel.bal)["schaum"]

func kraft() -> float:
	return Spiel.wert("loesekraft") * float(Spiel.bal.roh["rechenmodell"]["loese_je_kraft"])

## Rasierhobel gekauft: Oben auf dem Bauch legt sich der Strahl als breite Schaumbahn auf die Haut.
var _haut := Vector2.INF
var _haut_r := 0.0

func _einschaeumen(dt: float) -> bool:
	var haut := sp.welt.glatthaut
	if sp.werkzeug != "schaum" or not sp.steuerung.saugen or not haut.geht() or sp.im_nabel():
		_haut = Vector2.INF
		_haut_r = 0.0
		return false
	var p := _auftreffen()
	if p == Vector3.INF:
		return true
	var breit := float(Glattrasur.zahlen(Spiel.bal)["schaum_breite_m"]) * 0.5
	_haut_r = minf(breit, maxf(_haut_r, 0.8) + dt * 6.0) # quillt am Anfang erst auf
	var neu := Vector2(p.x, p.z)
	if _haut == Vector2.INF or _haut.distance_to(neu) > 6.0:
		_haut = neu
	_haut_uhr -= dt
	if _haut_uhr <= 0.0 and (_haut_r < breit or _haut.distance_to(neu) > 0.4):
		_haut_uhr = 0.08
		haut.einschaeumen(_haut, neu, _haut_r)
		_haut = neu
	return true

var _haut_uhr := 0.0

func schritt(dt: float) -> void:
	var sw := sp.welt.schichtwelt
	if _einschaeumen(dt):
		an = true
		ziel = -1
		ladung = 0.0
		if sw and sw.see:
			_nachwirken(sw, dt)
		return
	if sw == null or sw.see == null:
		an = false
		_wartet.clear()
		_frisst.clear()
		return
	_nachwirken(sw, dt)
	var dran := sp.werkzeug == "schaum"
	var flut := art() == "flutschaum"
	var halten := dran and sp.steuerung.saugen
	an = halten and not flut
	ziel = sw.brocken.im_blick(sp.auge(), sp.blick(), float(_werte()["reichweite_m"])) if dran else -1
	if flut:
		_fluten(sw, halten, dt)
		return
	ladung = 0.0
	if not an:
		return
	if ziel >= 0:
		_puffer += kraft() * dt
	_uhr -= dt
	if _uhr > 0.0:
		return
	_uhr = TAKT_S
	if ziel >= 0:
		sw.schaum_melden(PackedInt32Array([ziel]))
		var gleich := _puffer
		if art() == "dicker_schaum":
			var t := Schlamm.dicker_schaum(Spiel.bal, _puffer)
			gleich = t.x
			_nachfressen(ziel, t.y)
		_wartet.append([float(_werte()["wirkt_nach_s"]) * (0.6 if sw.brocken.liste[ziel].schaum < 0.3 else 1.0), ziel, gleich, _puffer / TAKT_S])
	_puffer = 0.0
	sw.fleck_melden(_treffer(sw))

## Wohin der Strahl fällt: auf die Insel oder auf den Boden davor
func _treffer(sw: Schichtwelt) -> Vector3:
	if ziel >= 0:
		var b := sw.brocken.liste[ziel]
		var weg := (sp.ort - sw.brocken.ort(ziel)) * Vector3(1, 0, 1)
		return sw.brocken.ort(ziel) + weg.normalized() * sw.brocken.groesse(b) * randf_range(0.9, 1.3) + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6))
	return _auftreffen()

func _auftreffen() -> Vector3:
	var p := sp.auge()
	var v := sp.blick() * Schaumstrahl.TEMPO
	for k in 24:
		p += v * 0.03
		v.y -= 7.0 * 0.03
		if p.y <= sp.welt.gelaende.hoehe(p.x, p.z):
			return p
	return Vector3.INF

func _nachfressen(k: int, arbeit: float) -> void:
	var dauer := float(_werte()["dick_nachfressen_s"])
	for f: Array in _frisst:
		if f[1] == k:
			f[2] = f[2] * f[0] / dauer + arbeit / dauer
			f[0] = dauer
			return
	_frisst.append([dauer, k, arbeit / dauer])

func _nachwirken(sw: Schichtwelt, dt: float) -> void:
	var je_insel: Dictionary = {}
	for i in range(_wartet.size() - 1, -1, -1):
		_wartet[i][0] -= dt
		if _wartet[i][0] <= 0.0:
			var w: Array = _wartet[i]
			var d: Array = je_insel.get(w[1], [0.0, 0.0])
			je_insel[w[1]] = [d[0] + w[2], maxf(d[1], w[3])]
			_wartet.remove_at(i)
	for k: int in je_insel:
		sw.arbeit_melden(k, je_insel[k][0], je_insel[k][1])
	_fress_uhr += dt
	if _fress_uhr < 0.5:
		return
	for i in range(_frisst.size() - 1, -1, -1):
		var f: Array = _frisst[i]
		var t := minf(_fress_uhr, f[0])
		f[0] -= t
		if sw.brocken.liste[f[1]].rest > 0.0:
			sw.arbeit_melden(f[1], f[2] * t, kraft())
		if f[0] <= 0.0 or sw.brocken.liste[f[1]].rest <= 0.0:
			_frisst.remove_at(i)
	_fress_uhr = 0.0

var _fress_uhr := 0.0

func frisst_noch() -> int:
	return _frisst.size() + _wartet.size()

## Aufladen, dann rollt eine Welle los und verteilt ihre Kraft auf alles, was sie trifft.
func _fluten(sw: Schichtwelt, halten: bool, dt: float) -> void:
	var w := _werte()
	if not halten:
		ladung = move_toward(ladung, 0.0, dt * 1.5)
		return
	ladung += dt / float(w["flut_ladezeit_s"])
	if ladung < 1.0:
		return
	ladung = 0.0
	var hin := Vector3(sp.blick().x, 0, sp.blick().z).normalized()
	var trifft := PackedInt32Array()
	for k in sw.brocken.liste.size():
		if not sw.brocken.liste[k].frei:
			continue
		var d := sw.brocken.ort(k) - sp.ort
		var vorn := d.dot(hin)
		if vorn > -1.0 and vorn < float(w["flut_laenge_m"]) + 1.0 and absf(d.dot(hin.cross(Vector3.UP))) < float(w["flut_breite_m"]) * 0.5 + 1.0:
			trifft.append(k)
	var arbeit := kraft() * float(w["flut_ladezeit_s"])
	for k in trifft:
		var weit := (sw.brocken.ort(k) - sp.ort).length()
		_wartet.append([0.6 + weit / 9.0, k, arbeit / trifft.size(), arbeit / trifft.size() / 2.0])
	sw.welle_melden(sp.ort, hin, trifft)
	sp.ansicht.rueckstoss(Vector3(0, 0.6, 2.4), Vector3(1.6, 0, 0))
	sp.wackeln(0.5)
