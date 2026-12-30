class_name Autospieler
extends Node
## Spielt wie ein normaler Mensch: begrenztes Drehtempo, Bedenkzeit, kein Wissen, das man nicht sehen könnte.
## Speist nur die Steuerung. Gekauft wird wie über die Tafel, mit einer kurzen Pause.

signal kauf(id: String, zeit: float)

enum M { DENKEN, SAMMELN, LEEREN, MAEHEN, PFROPF, PAUSE, KNOPF }

var welt: Welt
var kauft := true
var drehtempo := 5.0
var pause_je_kauf := 1.6
var bedenkzeit := 0.25

var modus := M.DENKEN
var zeiten: Dictionary = {}       # Modus -> Sekunden
var _uhr := 0.0
var _such_uhr := 0.0
var _ziel := Vector3.ZERO
var _hat_ziel := false
var _pause := 0.0
var _kauf_uhr := 0.0
var _maeh_ziel := Vector3.ZERO
var _maeh_start := 0
var _steht := 0.0
var _alt := Vector3.ZERO
var _ausweich := 0.0
var _seite := 1.0

func schritt(dt: float) -> void:
	var sp := welt.ich
	var st := sp.steuerung
	st.laufen = Vector2.ZERO; st.dreh = Vector2.ZERO
	st.springen = false; st.saugen = false; st.schiessen = false; st.benutzen = false; st.werkzeug = 0
	zeiten[modus] = float(zeiten.get(modus, 0.0)) + dt
	_uhr += dt
	if _pause > 0.0:
		_pause -= dt
		return
	if kauft and _einkaufen(dt):
		return
	if Spiel.ist_bereit():
		modus = M.PFROPF
	elif welt._knopf and modus != M.KNOPF:
		modus = M.KNOPF
	match modus:
		M.DENKEN: _denken()
		M.SAMMELN: _sammeln(dt)
		M.LEEREN: _leeren(dt)
		M.MAEHEN: _maehen(dt)
		M.PFROPF: _pfropf(dt)
		M.KNOPF:
			if welt._knopf == null: _wechsel(M.DENKEN)
			else: _hin(welt._knopf_ort, dt)
	# festgelaufen? kurz zur Seite
	if st.laufen.length() > 0.5 and sp.ort.distance_to(_alt) < 0.6 * dt:
		_steht += dt
		if _steht > 0.4:
			_steht = 0.0; _ausweich = randf_range(0.6, 1.8); _seite = 1.0 if randf() < 0.5 else -1.0
	else:
		_steht = 0.0
	if _ausweich > 0.0:
		_ausweich -= dt
		st.laufen = Vector2(_seite, 0.3)
	_alt = sp.ort

func _wechsel(m: M) -> void:
	modus = m
	_uhr = 0.0
	_hat_ziel = false
	_such_uhr = 0.0
	_pause = bedenkzeit

func _einkaufen(dt: float) -> bool:
	_kauf_uhr += dt
	if _kauf_uhr < 1.0:
		return false
	_kauf_uhr = 0.0
	var beste := ""
	var bp := INF
	for u in Spiel.bal.upgrades:
		if Kaeufe.status(Spiel.bal, Spiel.stand, u["id"]) == Kaeufe.Status.KAUFBAR:
			var p := Kaeufe.preis(Spiel.bal, Spiel.stand, u["id"]) * (0.5 if u["art"] != "zahl" else 1.0)
			if p < bp:
				bp = p; beste = u["id"]
	if beste == "":
		return false
	Spiel.kaufen(beste)
	kauf.emit(beste, Spiel.stand.spielzeit)
	_kauf_uhr = 0.7 # was noch bezahlbar ist, wird im selben Besuch gekauft
	_pause = pause_je_kauf
	return true

func _schau(ziel: Vector3, dt: float) -> float:
	var sp := welt.ich
	var d := ziel - sp.auge()
	var g := wrapf(atan2(-d.x, -d.z) - sp.gier, -PI, PI)
	var n := clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.4, 1.4) - sp.nick
	var m := drehtempo * dt
	sp.steuerung.dreh = Vector2(clampf(g * minf(1.0, dt * 14.0), -m, m), clampf(n * minf(1.0, dt * 14.0), -m, m))
	return absf(g)

func _hin(ziel: Vector3, dt: float, bis := 0.3) -> bool:
	var sp := welt.ich
	var weg := Vector2(ziel.x - sp.ort.x, ziel.z - sp.ort.z).length()
	var ab := _schau(_herum(ziel), dt)
	if weg < bis:
		return true
	if ab < 1.0:
		sp.steuerung.laufen = Vector2(0, 1)
	return false

## Um Hütte, Tafel und Mühle herumlaufen statt dagegen: Wegsuche auf einem 1-m-Raster.
var _netz: AStarGrid2D
var _weg := PackedVector2Array()
var _weg_ziel := Vector3.INF
var _weg_uhr := 0.0

func _herum(ziel: Vector3) -> Vector3:
	if _netz == null:
		_netz = AStarGrid2D.new()
		_netz.region = Rect2i(-48, -4, 96, 54)
		_netz.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		_netz.update()
		for z in range(-4, 50):
			for x in range(-48, 48):
				var zu := not welt.gelaende.auf_spielflaeche(x, z, 0.7)
				for h in welt._hindernisse:
					zu = zu or Vector2(x - h.x, z - h.z).length() < h.y + 0.55
				_netz.set_point_solid(Vector2i(x, z), zu)
	var sp := welt.ich.ort
	_weg_uhr -= 0.03
	if ziel.distance_to(_weg_ziel) > 1.0 or _weg_uhr < 0.0:
		_weg_ziel = ziel; _weg_uhr = 0.6
		_weg = _netz.get_point_path(Vector2i(roundi(sp.x), roundi(sp.z)), Vector2i(roundi(ziel.x), roundi(ziel.z)), true)
	# so weit voraus wie geradeaus frei ist
	for k in range(_weg.size() - 1, 0, -1):
		if _frei(Vector2(sp.x, sp.z), _weg[k]):
			return ziel if k >= _weg.size() - 2 else Vector3(_weg[k].x, ziel.y, _weg[k].y)
	return ziel

func _frei(a: Vector2, b: Vector2) -> bool:
	for h in welt._hindernisse:
		var m := Vector2(h.x, h.z)
		if Geometry2D.get_closest_point_to_segment(m, a, b).distance_to(m) < minf(h.y + 0.42, a.distance_to(m) - 0.02):
			return false
	return true

func _voll() -> float:
	var sp := welt.ich
	return (sp.tank.menge + sp.saugen._unterwegs) / maxf(1.0, sp.saugen.tankgroesse())

func _denken() -> void:
	if _voll() > 0.8:
		_wechsel(M.LEEREN)
	elif _suchen():
		_wechsel(M.SAMMELN)
	elif Spiel.frei("handsauger") and welt.ich.tank.menge > 0 and _voll() > 0.5:
		_wechsel(M.LEEREN)
	else:
		_wechsel(M.MAEHEN)

## Lohnendster Fleck in Sichtweite: viel auf einem Haufen und nah.
func _suchen() -> bool:
	var sp := welt.ich
	var punkte: Array[Vector3] = []
	var gew: Array[float] = []
	for i in welt.fusselfeld.im_kegel(sp.ort, Vector3.UP, 13.0, -1.0):
		punkte.append(welt.fusselfeld.ort_von(i)); gew.append(1.0)
	if Spiel.frei("handsauger"):
		for h in welt.haarfeld.liegende_im_kegel(sp.ort, Vector3.UP, 13.0, -1.0, 400):
			punkte.append(h.p[5]); gew.append(12.0 if h.dick else 1.5)
	if Spiel.wert("schluckgroesse") >= 2.0:
		for k in welt.nester.liste.size():
			if welt.nester.menge(k) > 0:
				punkte.append(welt.nester.ort(k)); gew.append(40.0)
	if punkte.is_empty():
		return false
	var zellen: Dictionary = {}
	for k in punkte.size():
		var c := Vector2i(floori(punkte[k].x / 2.0), floori(punkte[k].z / 2.0))
		zellen[c] = float(zellen.get(c, 0.0)) + gew[k]
	var best := -1.0
	for k in punkte.size():
		var c := Vector2i(floori(punkte[k].x / 2.0), floori(punkte[k].z / 2.0))
		var d := punkte[k].distance_to(sp.ort)
		var blick := 1.0 + 0.4 * sp.blick().dot((punkte[k] - sp.auge()).normalized())
		var s: float = minf(zellen[c], 60.0) / (d + 2.5) * blick
		if s > best:
			best = s; _ziel = punkte[k]
	_hat_ziel = true
	# Kleinkram lohnt nicht, wenn man mähen kann
	return best > (0.12 if not Spiel.frei("handsauger") else 0.55)

func _sammeln(dt: float) -> void:
	var sp := welt.ich
	if sp.werkzeug in ["schere", "rasierer"]:
		sp.steuerung.werkzeug = 1
	if _voll() >= 0.97:
		_wechsel(M.LEEREN); return
	_such_uhr -= dt
	if _such_uhr <= 0.0:
		_such_uhr = 0.45
		if not _suchen():
			_wechsel(M.DENKEN if _uhr > 0.6 else M.MAEHEN); return
	var weite := (Spiel.wert("saug_reichweite") if Spiel.frei("handsauger") else 2.0) * 0.6
	_hin(_ziel, dt, weite)
	sp.steuerung.saugen = Spiel.frei("handsauger") or sp.ort.distance_to(_ziel) < 3.0

func _leeren(dt: float) -> void:
	var sp := welt.ich
	if sp.werkzeug in ["schere", "rasierer"]:
		sp.steuerung.werkzeug = 1
	if sp.tank.menge <= 0.0:
		_wechsel(M.DENKEN); return
	var t := welt.fusselfeld.trichter
	var d := Vector2(t.x - sp.ort.x, t.z - sp.ort.z).length()
	var ab := _schau(t, dt)
	var weit := (Spiel.wert("schussweite") - 1.5) if Spiel.frei("handsauger") else 6.0
	if d > weit and ab < 1.0:
		sp.steuerung.laufen = Vector2(0, 1)
	sp.steuerung.schiessen = d <= weit + 0.6 and ab < 0.2

func _maehen(dt: float) -> void:
	var sp := welt.ich
	if sp.werkzeug not in ["schere", "rasierer"]:
		sp.steuerung.werkzeug = 2
	if not _hat_ziel:
		_hat_ziel = true
		_maeh_start = welt.haare_gefaellt
		_maeh_ziel = _naechstes_haar()
	var genug := Spiel.wert("tank") if Spiel.frei("handsauger") else 5.0
	if welt.haare_gefaellt - _maeh_start > genug * 0.9 or _uhr > 14.0:
		_wechsel(M.DENKEN); return
	var baum := sp.schneiden.ziel
	if baum and baum.zustand == Haarfeld.Z.STEHT:
		_schau(baum.wurzel + Vector3.UP * 1.2, dt)
		sp.steuerung.saugen = true
		return
	if _hin(_maeh_ziel, dt, 1.0):
		_maeh_ziel = _naechstes_haar()
	if sp.werkzeug == "schere" and not welt.haarfeld.duenne_vor(sp.ort, sp.blick(), 2.5, 2.0, 4).is_empty():
		sp.steuerung.laufen *= 0.25
	sp.steuerung.saugen = true

func _naechstes_haar() -> Vector3:
	var sp := welt.ich
	var m := welt.muehle.ruhe
	var best := INF
	var o := sp.ort
	for h in welt.haarfeld.haare:
		if h.zustand != Haarfeld.Z.STEHT or h.platz < 0 or (h.dick and not Spiel.frei("rasierer")):
			continue
		var d := h.wurzel.distance_to(sp.ort)
		if d < 1.5 and not h.dick:
			continue
		var s := d + 0.5 * maxf(0.0, h.wurzel.distance_to(m) - 9.0) - (5.0 if h.dick else 0.0) - 1.5 * sp.blick().dot((h.wurzel - sp.ort).normalized())
		if s < best:
			best = s; o = h.wurzel
	return o

func _pfropf(dt: float) -> void:
	if _hin(welt.pfropf.haar_ort(), dt, 3.0):
		welt.ich.steuerung.benutzen = true
