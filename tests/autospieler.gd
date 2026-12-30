class_name Autospieler
extends Node
## Spielt wie ein normaler Mensch: begrenztes Drehtempo, Bedenkzeit, kein Wissen, das man nicht sehen könnte.
## Speist nur die Steuerung. Gekauft wird wie über die Tafel, mit einer kurzen Pause.

signal kauf(id: String, zeit: float)

enum M { DENKEN, SAMMELN, LEEREN, MAEHEN, PFROPF, PAUSE, KNOPF, HARKEN, FADEN, HINUNTER, KITZELN, ANGELN }

var welt: Welt
var kauft := true
var drehtempo := 5.0
var pause_je_kauf := 1.6
var bedenkzeit := 0.25

var modus := M.DENKEN
var wuensche: Wunschspieler       # null: Das Schwarze Brett bleibt links liegen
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
	st.springen = false; st.springen_halten = false; st.saugen = false; st.schiessen = false; st.benutzen = false; st.werkzeug = 0; st.pressen = false; st.werfen_neu = false; st.pumpe_neu = false; st.benutzen_neu = false; st.rutschen = false
	zeiten[modus] = float(zeiten.get(modus, 0.0)) + dt
	_uhr += dt
	if _pause > 0.0:
		_pause -= dt
		return
	if kauft and _einkaufen(dt):
		return
	if Spiel.stand.schicht_nr >= 2 and not Spiel.stand.unten_offen():
		if not sp.im_nabel():
			modus = M.HINUNTER
		elif Spiel.ist_bereit():
			modus = M.FADEN
		elif modus in [M.HINUNTER, M.MAEHEN, M.PFROPF, M.KNOPF, M.FADEN]:
			_wechsel(M.DENKEN)
	elif Spiel.ist_bereit():
		modus = M.PFROPF
	elif welt._knopf and modus != M.KNOPF:
		modus = M.KNOPF
	if not Spiel.stand.angebote.is_empty():
		Spiel.versteigern()
	if sp.im_nabel() and _bergen(dt):
		return
	if wuensche and wuensche.schritt(dt):
		_freikommen(dt)
		return
	_messen_am_ring(dt)
	if welt.ich.ring.an and modus != M.HARKEN: # zum Saugen steigt man ab
		welt.ich.steuerung.springen = true
		return
	match modus:
		M.HINUNTER: _geradeaus(Vector3(0, 0, 12), dt)
		M.HARKEN: _harken(dt)
		M.FADEN: _faden(dt)
		M.KITZELN: _kitzeln(dt)
		M.ANGELN: _angeln(dt)
		M.DENKEN: _denken()
		M.SAMMELN: _sammeln(dt)
		M.LEEREN: _leeren(dt)
		M.MAEHEN: _maehen(dt)
		M.PFROPF: _pfropf(dt)
		M.KNOPF:
			if welt._knopf == null: _wechsel(M.DENKEN)
			else: _hin(welt._knopf_ort, dt)
	_tanzen()
	_freikommen(dt)

## Im Moor: Wer Spiegelstiefel hat, gleitet weite Wege. Wo es trocken ist, hüpft man von selbst im Takt mit, mal gut, mal daneben.
var tanzt := true
var _sprung_bei := 0.0

func _tanzen() -> void:
	var sw := welt.schichtwelt
	var sp := welt.ich
	if sw == null or sw.moor == null or not sp.im_nabel():
		return
	var weit := Vector2(_ziel.x - sp.ort.x, _ziel.z - sp.ort.z).length()
	sp.steuerung.rutschen = Spiel.frei("spiegelstiefel") and sp.steuerung.laufen.y > 0.5 and weit > 6.0
	if not tanzt or sp.steuerung.rutschen or not sp.am_boden or not sw.moor.karte.traegt(sp.ort.x, sp.ort.z):
		return
	if Klang.takt.schlag() >= _sprung_bei:
		sp.steuerung.springen = true
		_sprung_bei = roundf(Klang.takt.schlag()) + 4.0 + randf_range(-0.22, 0.22)

## Festgelaufen? Kurz zur Seite.
func _freikommen(dt: float) -> void:
	var sp := welt.ich
	var st := sp.steuerung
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

var runden := 0                       # geleerte Tanks, und wie viel darin war
var getragen := 0.0

func _wechsel(m: M) -> void:
	if m == M.LEEREN and modus != M.LEEREN:
		runden += 1
		getragen += welt.ich.tank.menge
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
	if Spiel.stand.umschlag > 0.0: # Rockos Umschlag liegt auf dem Tisch im Lager
		Spiel.umschlag_oeffnen()
		_pause = 4.0
		return true
	if not Spiel.stand.nachwirkung_wahl.is_empty():
		Spiel.nachwirkung_stimmen(Spiel.stand.nachwirkung_wahl[0])
	for u: Dictionary in Umbau.liste(Spiel.bal):
		if Umbau.fehlt(Spiel.bal, Spiel.stand, u["id"]) == "":
			Spiel.umbauen(u["id"])
	if Spiel.stand.nieser > 0: # der Knopf "Alles zurückkaufen"
		var r := Nieser.rueckkaeufe(Spiel.bal, Spiel.stand)
		if not r.is_empty() and Spiel.stand.geld >= float(r[mini(2, r.size() - 1)][1]):
			Spiel.alles_zurueckkaufen()
			_pause = 0.8
			return true
	var beste := ""
	var bp := INF
	# Ab Schicht 5 spart er auf den nächsten neuen Knopf und kauft Stufen nur nebenbei (schneller als nach Rückzahlzeit, gemessen)
	var spart := Spiel.stand.schicht_nr >= 5 and Spiel.bal.upgrades.any(func(u: Dictionary) -> bool: return Kaeufe.ist_einmalig(u) and Kaeufe.status(Spiel.bal, Spiel.stand, u["id"]) in [Kaeufe.Status.KAUFBAR, Kaeufe.Status.ZU_TEUER])
	for u in Spiel.bal.upgrades:
		if spart and not Kaeufe.ist_einmalig(u) and Kaeufe.preis(Spiel.bal, Spiel.stand, u["id"]) > Spiel.stand.geld * 0.3:
			continue
		if Kaeufe.status(Spiel.bal, Spiel.stand, u["id"]) == Kaeufe.Status.KAUFBAR:
			var p := Kaeufe.preis(Spiel.bal, Spiel.stand, u["id"]) * ((0.5 if Spiel.stand.schicht_nr == 1 else 0.35) if u["art"] != "zahl" else 1.0)
			if Spiel.stand.schicht_nr >= 13 and u.get("noetig") and Kaeufe.ist_einmalig(u): # das Werkzeug der Schicht kauft jeder zuerst
				p *= 0.01
			if p < bp:
				bp = p; beste = u["id"]
	if beste == "":
		return false
	Spiel.kaufen(beste)
	kauf.emit(beste, Spiel.stand.spielzeit)
	_kauf_uhr = 0.7 # was noch bezahlbar ist, wird im selben Besuch gekauft
	_pause = pause_je_kauf
	return true

## Großfund am Seil herausziehen oder am Kreuz der Karte graben. Drei von vier Schlägen trifft er.
var _schlag_nr := -1

func _bergen(dt: float) -> bool:
	var sw := welt.schichtwelt
	var sp := welt.ich
	if sw.gross == null or Spiel.stand.unten_offen():
		return false
	if sw.gross.liegt():
		var k := 0
		for i in 4:
			if sw.gross._enden[i].distance_to(sp.ort) < sw.gross._enden[k].distance_to(sp.ort):
				k = i
		if _geradeaus(sw.gross._enden[k], dt, 1.4):
			sp.steuerung.benutzen = true
			var takt := float(Hauruck.zahlen(Spiel.bal)["takt_s"])
			var nr := roundi(sw.gross._uhr / takt)
			if nr != _schlag_nr and Hauruck.im_takt(sw.gross._uhr, takt):
				_schlag_nr = nr
				sp.steuerung.benutzen_neu = nr % 4 != 0
		return true
	if sw.karte.kreuz.is_finite():
		if _geradeaus(Vector3(sw.karte.kreuz.x, 0, sw.karte.kreuz.y), dt, 1.6):
			sp.steuerung.benutzen = true
		return true
	return false

func _schau(ziel: Vector3, dt: float) -> float:
	var sp := welt.ich
	var d := sp.ring.lage.inverse() * (ziel - sp.auge()) # am Piercingring ist oben, wo der Kopf ist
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
	# Nach einem Nieser passt mehr in den Tank, als in Schicht 1 noch liegt
	return (sp.tank.menge + sp.saugen._unterwegs) / maxf(1.0, minf(sp.saugen.tankgroesse(), 250.0 if Spiel.stand.schicht_nr == 1 else INF))

# ---------- Im Nabel ----------

func _geradeaus(ziel: Vector3, dt: float, bis := 0.5) -> bool:
	var sp := welt.ich
	var um := _um_brocken(ziel, bis)
	var ab := _schau(Vector3(um.x, sp.auge().y - 0.6, um.y), dt)
	if Vector2(ziel.x - sp.ort.x, ziel.z - sp.ort.z).length() < bis:
		return true
	if ab < 1.0:
		sp.steuerung.laufen = Vector2(0, 1)
		sp.steuerung.springen = _steht > 0.2
	return false

func _rand() -> float:
	return 18.0 if welt.gelaende.stadt or not welt.gelaende.tief else 15.5

## Wegsuche im Nabel: um Bergballen und Knoten herum.
var _tal: AStarGrid2D
var _tal_uhr := 0.0
var _tal_weg := PackedVector2Array()
var _tal_ziel := Vector2.INF

func _um_brocken(ziel: Vector3, bis: float) -> Vector2:
	var o := Vector2(welt.ich.ort.x, welt.ich.ort.z)
	var z := Vector2(ziel.x, ziel.z)
	_tal_uhr -= 0.034
	if _tal_uhr <= 0.0 or z.distance_to(_tal_ziel) > 1.0:
		_tal_uhr = 0.7
		_tal_ziel = z
		if _tal == null:
			_tal = AStarGrid2D.new()
			_tal.region = Rect2i(-20, -20, 41, 41)
			_tal.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
			_tal.update()
		_tal.fill_solid_region(_tal.region, false)
		var b := welt.schichtwelt.brocken
		var h: Array[Vector3] = [Vector3(0, 4.6 if welt.schichtwelt.knoten else 0.0, 0)]
		for k in b.liste.size():
			if b.liste[k].frei and b.ort(k).y + b.groesse(b.liste[k]) * 0.5 > welt.ich.ort.y:
				h.append(Vector3(b.liste[k].x, b.groesse(b.liste[k]) * 0.88 + 0.5, b.liste[k].z))
		if welt.schichtwelt.stadt: # auch fertige Häuser stehen im Weg
			for s: Array in welt.schichtwelt.stadt.sperren:
				if absf(s[0].y - welt.ich.ort.y) < 2.4:
					h.append(Vector3(s[0].x, s[1] + 0.35, s[0].z))
		for s in welt.schichtwelt.trichter.liste:
			h.append(Vector3(s.x, 2.4, s.z))
			for q in s.bahn.get_baked_points(): # das Rohr kommt schräg herunter
				if q.y > welt.ich.ort.y - 0.3 and q.y < welt.ich.ort.y + Fangtrichter.KOPF_FREI:
					h.append(Vector3(q.x, Fangtrichter.HALM_R + Fangtrichter.HALM_LUFT + 0.6, q.z))
		if welt.schichtwelt.trommel._bild:
			h.append(Vector3(welt.schichtwelt.trommel._ort.x, 1.9, welt.schichtwelt.trommel._ort.z))
		# Auf einer Terrasse außen herum gehen, nicht quer durch die Luft
		var hier := Look.stadt_hoehe(o.x, o.y)
		var eben: bool = welt.schichtwelt.stadt != null and absf(Look.stadt_hoehe(z.x, z.y) - hier) < 1.5
		for x in range(-20, 21):
			for y in range(-20, 21):
				var p := Vector2(x, y)
				var zu := p.length() > _rand() + 0.3 or eben and absf(Look.stadt_hoehe(x, y) - hier) > 1.5
				for q in h:
					zu = zu or p.distance_to(Vector2(q.x, q.z)) < q.y
				_tal.set_point_solid(Vector2i(x, y), zu and p.distance_to(o) > 0.8)
		_tal_weg = _tal.get_point_path(Vector2i(clampi(roundi(o.x), -20, 20), clampi(roundi(o.y), -20, 20)), Vector2i(clampi(roundi(z.x), -20, 20), clampi(roundi(z.y), -20, 20)), true)
	if _tal_weg.is_empty() or _tal_weg[-1].distance_to(z) > 3.0: # zugestellt: drüberklettern
		return z
	while _tal_weg.size() > 1 and o.distance_to(_tal_weg[0]) < 1.3:
		_tal_weg.remove_at(0)
	if _tal_weg.size() <= 1 or o.distance_to(z) < bis + 1.5:
		return z
	return _tal_weg[0]

func _denken_im_nabel() -> void:
	if _voll() > 0.75:
		_wechsel(M.LEEREN)
		return
	if Spiel.frei("kitzelrausch") and welt.kitzel.regel.pause <= 0.0 and not welt.kitzel.lacht() and not welt.kitzel._verhindert():
		_wechsel(M.KITZELN)
		return
	if Spiel.frei("angel") and welt.ich.angel._pause <= 0.0 and _runde % 6 == 5 and not welt.kitzel.lacht():
		_runde += 1
		_wechsel(M.ANGELN)
		return
	if welt.schichtwelt.moor and Spiel.frei("discokugel") and not Umbau.hat(Spiel.stand, "discolaser"): # steht die Kugel still, stößt man sie im Vorbeigehen wieder an
		var kugel: Discokugeln.Kugel = welt.schichtwelt.moor.kugeln.liste.get(welt.ich.id)
		if kugel == null or kugel.dreht < 7.0 or kugel.leer > 4.0:
			_brocken = _naechster_brocken()
			if _brocken >= 0:
				_wechsel(M.HARKEN)
				return
	# abwechselnd saugen und lösen, wie es jemand mit neuer Harke tut
	# Ab Schicht 5 liegt oft noch viel herum: Dann räumt man erst das weg
	var zaeh := welt.schichtwelt.moor and not Spiel.frei("discokugel") # im Moor mit dem Hammer gibt jeder nach einem Versuch auf
	if Spiel.frei(_loeser()) and not zaeh and _runde % 3 == 2 and (Spiel.stand.schicht_nr < 5 or welt.fusselfeld.lose < (260 if welt.schichtwelt.thema.lack else 160) or welt.schichtwelt.thema.rost):
		_brocken = _naechster_brocken()
		if _brocken >= 0:
			_wechsel(M.HARKEN)
			return
	_wechsel(M.SAMMELN)

var _runde := 0
var _tank_alt := 0.0
var _leer_uhr := 0.0
var _brocken := -1

func _naechster_brocken() -> int:
	var b := welt.schichtwelt.brocken
	var best := 17.0
	var k := -1
	for i in b.liste.size():
		if b.liste[i].frei:
			var d := b.ort(i).distance_to(welt.ich.ort)
			if d < best:
				best = d; k = i
	return k

func _loeser() -> String:
	if welt.schichtwelt.thema.lack:
		return "scheitelschlag"
	if welt.schichtwelt.thema.schlamm and Spiel.frei("schaum"):
		return "schaum"
	if welt.schichtwelt.thema.kaugummi and Spiel.frei("frost"):
		return "frost"
	if welt.schichtwelt.thema.fundgrube and Spiel.frei("magnet"):
		return "magnet"
	if welt.schichtwelt.thema.moor and Umbau.hat(Spiel.stand, "discolaser"):
		return "discolaser"
	if welt.schichtwelt.thema.moor and Spiel.frei("discokugel"):
		return "discokugel"
	if welt.schichtwelt.thema.rost and Spiel.frei("stimmgabel"):
		return "stimmgabel"
	return "hammer" if welt.schichtwelt.thema.stein else "harke"

## Piercingring: zum nächsten Bauch gehen, notfalls kopfüber, ansetzen und halten. Wandert er weiter, geht man hinterher.
var am_ring_s := 0.0                  # nur zum Messen: Zeit in Schicht 13, davon senkrecht oder kopfüber, davon im Bauch
var schraeg_s := 0.0
var gabel_s := 0.0
var bauch_s := 0.0
var _daneben := 0.0

func _messen_am_ring(dt: float) -> void:
	var sp := welt.ich
	if welt.schichtwelt == null or welt.schichtwelt.piercing == null or not sp.im_nabel():
		return
	am_ring_s += dt
	schraeg_s += dt if sp.ring.lage.y.y < 0.35 else 0.0
	gabel_s += dt if sp.gabel.an else 0.0
	bauch_s += dt if sp.gabel.an and sp.gabel.bauch >= 0 else 0.0

func _ring_ziel() -> int:
	var sp := welt.ich
	var p := welt.schichtwelt.piercing
	var schuhe := Spiel.frei("magnetschuhe")
	var hoch := Spiel.frei("hoher_ton") and Stimmgabel.art_von(Spiel.profil) == "hoher_ton"
	var best := INF
	var aus := -1
	for k in p.rost.liste.size():
		if not p.rost.liste[k].frei:
			continue
		var o := p.rost.ort(k)
		if p.rost.am_ring(k) and not schuhe and o.y > welt.gelaende.hoehe(o.x, o.z) + 4.5 and not hoch:
			continue
		var note := o.distance_to(sp.ort) + (0.0 if p.bauch_bei(k) >= 0 else 16.0) + (0.0 if p.rost.am_ring(k) or not schuhe else 6.0)
		if note < best:
			best = note
			aus = k
	return aus

func _klingen(dt: float) -> void:
	var sp := welt.ich
	var p := welt.schichtwelt.piercing
	if sp.werkzeug != "stimmgabel":
		sp.steuerung.werkzeug = 2
		return
	if _uhr > 75.0 or _uhr > (30.0 if sp.ring.an else 18.0) and welt.fusselfeld.lose > 70: # am Ring lohnt sich der Weg erst nach einer Weile
		_runde += 1
		_wechsel(M.DENKEN)
		return
	_daneben = _daneben + dt if sp.gabel.an and sp.gabel.bauch < 0 and p.rost.am_ring(_brocken) else 0.0
	if _brocken < 0 or not p.rost.liste[_brocken].frei or _daneben > 1.5:
		_brocken = _ring_ziel()
		_daneben = -4.0
		if _brocken < 0:
			_runde += 1
			_wechsel(M.DENKEN)
			return
	var o := p.rost.ort(_brocken)
	var weit := sp.gabel.reichweite() + 0.8
	var ab := _schau(o, dt)
	if o.distance_to(sp.auge()) < weit:
		sp.steuerung.saugen = ab < 0.4
	elif sp.ring.an: # greedy auf dem Metall entlang
		if ab < 1.0:
			sp.steuerung.laufen = Vector2(0, 1)
	elif p.rost.am_ring(_brocken) and Spiel.frei("magnetschuhe"): # erst einmal an den Ring heran
		var seite := 1.0 if sp.ort.x >= 0.0 else -1.0
		_geradeaus(Vector3(11.2 * seite, 0, 0), dt, 0.2)
		if absf(sp.ort.x - 11.2 * seite) < 4.0 and absf(sp.ort.z) < 4.5:
			_schau(Vector3(11.4 * seite, sp.auge().y, 0), dt)
			sp.steuerung.laufen = Vector2(0, 1)
	else:
		_geradeaus(Vector3(o.x, 0, o.z), dt, 1.5)

## Glockenschlag: mit vollem Tank kurz auf eine blanke Stelle schießen
var _glocke_uhr := 0.0

func _glocke(dt: float) -> bool:
	var sp := welt.ich
	if welt.schichtwelt == null or welt.schichtwelt.piercing == null or not sp.im_nabel() or not welt.glocke.bereit() or sp.tank.menge <= 0.0 or sp.ring.an:
		_glocke_uhr = 0.0
		return false
	var r := welt.schichtwelt.piercing.rost
	var best := 16.0
	var ziel := Vector3.INF
	for k in r.ring.size():
		var o := r.ort_metall(k)
		if not r.sitzt(k) and r.im_boden[k] == 0 and r.norm(k).dot(sp.auge() - o) > 0.5 and o.distance_to(sp.auge()) < best:
			best = o.distance_to(sp.auge())
			ziel = o
	if ziel == Vector3.INF:
		return false
	_glocke_uhr += dt
	if _glocke_uhr > 5.0: # klappt gerade nicht, später noch einmal
		_glocke_uhr = -10.0 if _glocke_uhr < 90.0 else 0.0
	if _glocke_uhr < 0.0:
		return false
	sp.steuerung.schiessen = _schau(ziel, dt) < 0.08 and absf(sp.steuerung.dreh.y) < 0.01
	return true

## Discokugel aufhängen, wo Klumpen stehen, dann hinzielen und halten. Mit dem Discolaser reicht es, danebenzustehen.
var _wurf_uhr := 0.0

func _leuchten(dt: float) -> void:
	var sp := welt.ich
	var br := welt.schichtwelt.brocken as Moorklumpen
	var kug := welt.schichtwelt.moor.kugeln
	var ding := _loeser()
	if sp.werkzeug != ding:
		sp.steuerung.werkzeug = 7 if ding == "discolaser" else 2
		return
	_wurf_uhr -= dt
	var meine: Discokugeln.Kugel = kug.liste.get(sp.id)
	if _uhr > 14.0 or welt.fusselfeld.lose > 60 and meine and (meine.laser or meine.dreht > 28.0 and _uhr > 1.2 and meine.leer < 1.0):
		_runde += 1
		_wechsel(M.DENKEN)
		return
	if _brocken < 0 or not br.liste[_brocken].frei:
		_brocken = _naechster_brocken()
		if _brocken < 0:
			_runde += 1
			_wechsel(M.DENKEN)
			return
	_ziel = br.ort(_brocken)
	if Spiel.frei("glitzerbombe") and welt.schichtwelt.moor.bombe_wartet <= 0.0 and _schau(_ziel, dt) < 0.4:
		sp.steuerung.werfen_neu = true
	if ding == "discolaser":
		_geradeaus(_ziel, dt, 7.0)
		return
	var k: Discokugeln.Kugel = kug.liste.get(sp.id)
	if k == null or k.leer > 3.0 or br.im_kreis(k.ort, 10.0).size() < 2 and _wurf_uhr <= 0.0:
		if _schau(_ziel + Vector3.UP * 5.0, dt) < 0.15 and _wurf_uhr <= 0.0:
			sp.steuerung.saugen = true
			_wurf_uhr = 6.0
		return
	if k.ort.distance_to(sp.ort) > 22.0:
		_geradeaus(k.ort, dt, 12.0)
	elif _schau(k.ort, dt) < 0.2 and _wurf_uhr < 4.8:
		sp.steuerung.saugen = true

## Einfrieren und zerschlagen. Mit der Splitterkette wartet ein Mensch gern, bis noch ein Nachbar Glas ist.
var _wartet := 0.0

func _frieren(dt: float) -> void:
	var sp := welt.ich
	var kl := welt.schichtwelt.brocken as Klumpen
	if sp.werkzeug != "frost":
		sp.steuerung.werkzeug = 2
		return
	if _brocken < 0 or kl.liste[_brocken].rest <= 0.0 or _uhr > 70.0:
		_runde += 1
		_wechsel(M.DENKEN)
		return
	var o := kl.ort(_brocken)
	if o.distance_to(sp.auge()) - kl.groesse(kl.liste[_brocken]) > sp.frost.weite() - 1.0:
		_geradeaus(o, dt)
		return
	var ab := _schau(o, dt)
	if not kl.gefroren(_brocken):
		_wartet = 0.0
		sp.steuerung.saugen = true
		return
	_wartet += dt
	var glas := Kaugummi.kette(_brocken, kl.faeden.nachbarn, kl.gefroren, 4).size()
	if Spiel.frei("splitterkette") and glas < 3 and _wartet < 7.0:
		sp.steuerung.saugen = true
	elif ab < 0.15:
		sp.steuerung.schiessen = true

var im_takt := 0.5                    # so oft trifft er den Schlag. 0 = nie, 1 = immer
var schlaege := [0, 0]                # alle Schläge mit dem Kamm, davon im Takt
var _will_takt := false

## Loslassen: im Takt genau auf der Vier, sonst irgendwann nach gut zwei Sekunden, aber sicher daneben
func _loslassen(ladung: float) -> bool:
	var t := Klang.takt
	if ladung < (1.1 if _will_takt else 2.0):
		return false
	return t.auf_der_vier() and t.treffer() == 2 if _will_takt else t.treffer() == 0

## Mit Kamm und Fackel im Wechsel an die Stachelhaare. Eine Reihe macht er fertig, bevor er weitergeht.
func _kaemmen(dt: float) -> void:
	var sp := welt.ich
	var w := welt.schichtwelt.brocken as Stachelwald
	var ding := "sprayfackel" if Spiel.frei("sprayfackel") and _runde % 2 == 0 else "kamm"
	if sp.werkzeug != ding:
		sp.steuerung.werkzeug = 2 if Engine.get_process_frames() % 6 == 0 else 0
		return
	if _brocken < 0 or not w.liste[_brocken].frei or _uhr > 60.0:
		if _uhr < 25.0 and _voll() < 0.6: # daneben steht meist noch eins
			_brocken = _naechster_brocken()
			if _brocken >= 0 and w.ort(_brocken).distance_to(sp.ort) < 6.0:
				return
		_runde += 1
		_wechsel(M.DENKEN)
		return
	var o := Vector3(w.liste[_brocken].x, sp.auge().y, w.liste[_brocken].z)
	if Vector2(o.x - sp.ort.x, o.z - sp.ort.z).length() > (6.5 if ding == "sprayfackel" else 3.6):
		_geradeaus(o, dt)
		return
	_schau(o, dt)
	if ding == "sprayfackel":
		sp.steuerung.saugen = true
		return
	if sp.kamm.an and _loslassen(sp.kamm.ladung):
		schlaege[0] += 1
		schlaege[1] += 1 if Klang.takt.treffer() > 0 else 0
		_will_takt = randf() < im_takt
		return
	sp.steuerung.saugen = sp.kamm.schlagpause <= 0.0

## Vor der Tolle stehen und viermal im Takt zuschlagen
func _tolle(dt: float) -> void:
	var sp := welt.ich
	if not welt.schichtwelt.haarspray.tolle.steht():
		return
	if sp.werkzeug != "kamm":
		sp.steuerung.werkzeug = 2 if Engine.get_process_frames() % 6 == 0 else 0
	if Vector2(sp.ort.x, sp.ort.z).length() > 6.0:
		_geradeaus(Vector3.ZERO, dt, 5.0)
		return
	_schau(Vector3(0, sp.auge().y + 1.0, 0), dt)
	if sp.kamm.an and _loslassen(sp.kamm.ladung):
		_will_takt = randf() < im_takt
		return
	sp.steuerung.saugen = sp.kamm.schlagpause <= 0.0

func _harken(dt: float) -> void:
	if welt.schichtwelt.thema.lack:
		_kaemmen(dt)
		return
	if _loeser() == "frost":
		_frieren(dt)
		return
	if _loeser() == "stimmgabel":
		_klingen(dt)
		return
	if _loeser() in ["discokugel", "discolaser"]:
		_leuchten(dt)
		return
	var sp := welt.ich
	var b := welt.schichtwelt.brocken
	var ding := _loeser()
	if sp.werkzeug != ding:
		sp.steuerung.werkzeug = 2
	if sp.harke.an and sp.harke.ziel >= 0:
		_brocken = sp.harke.ziel
	if sp.hammer.an and sp.hammer.ziel >= 0:
		_brocken = sp.hammer.ziel
	if sp.magnet.an and sp.magnet.ziel >= 0:
		_brocken = sp.magnet.ziel
	if ding == "magnet" and welt.schichtwelt.schwarm.von(sp.id).size() > 52: # der Schwarm ist voll: einsaugen
		_wechsel(M.SAMMELN)
		return
	if _brocken < 0 or not b.liste[_brocken].frei or _uhr > 60.0:
		_runde += 1
		_wechsel(M.DENKEN)
		return
	if sp.schaum.an and sp.schaum.ziel >= 0:
		_brocken = sp.schaum.ziel
	var o := b.ort(_brocken)
	if Spiel.frei("sprengbrause") and welt.schichtwelt.brause.vorrat == 3 and o.distance_to(sp.ort) < 9.0 and _schau(o, dt) < 0.2:
		sp.steuerung.werfen_neu = true
	if o.distance_to(sp.auge()) - b.groesse(b.liste[_brocken]) > (7.0 if ding in ["schaum", "magnet"] else 4.0):
		_geradeaus(o, dt)
	else:
		_schau(o, dt)
		sp.steuerung.saugen = true

## Der dickste Haufen in der Nähe: dort lohnt sich das Saugen
func _suchen_im_nabel() -> void:
	var sp := welt.ich
	var m := welt.schichtwelt.masse
	var best := -INF
	for k in 26:
		var w := k * 2.4 + _runde
		var r := 1.5 + 0.42 * k
		var p := Vector2(sp.ort.x + sin(w) * r, sp.ort.z + cos(w) * r)
		if p.length() > _rand():
			continue
		var s := m.dicke(p.x, p.y) * 0.5 - r * 0.7 + minf(2.0, m.hoehe(p.x, p.y) - sp.ort.y) * 0.4
		if s > best:
			best = s
			_ziel = Vector3(p.x, m.hoehe(p.x, p.y), p.y)

var _gabel_ruht := 0.0

func _faden(dt: float) -> void:
	if welt.schichtwelt.haarspray:
		_tolle(dt)
		return
	if welt.schichtwelt.chip:
		_risse(dt)
		return
	if welt.schichtwelt.blase:
		if _geradeaus(Vector3(0, 0, 0), dt, 2.6):
			welt.ich.steuerung.benutzen = true
		return
	if welt.schichtwelt.moor:
		var ball := welt.schichtwelt.moor.ball
		if ball.phase == Buehnenkugel.P.ZIEHEN:
			_ziel = Vector3(Buehnenkugel.STELLEN[0].x, 0, Buehnenkugel.STELLEN[0].y)
			if _geradeaus(_ziel, dt, 1.6):
				welt.ich.steuerung.benutzen = true
		elif ball.phase == Buehnenkugel.P.HAENGT:
			_schau(ball._ort(), dt)
		return
	if welt.schichtwelt.piercing: # anschubsen wie eine Schaukel, mal gut, mal daneben
		var l := welt.schichtwelt.piercing.laeuten
		if l.phase == Laeuten.P.PENDELT and _geradeaus(Vector3(-4.0, 0, 1.0), dt, 5.0):
			_schau(l._bild.position, dt)
			var t := l._bis_umkehr()
			if absf(t) > 1.9:
				_gabel_ruht = randf_range(-0.7, 0.7)
			welt.ich.steuerung.benutzen = t > -1.4 and t < _gabel_ruht
		return
	if welt.schichtwelt.murmel:
		_murmeln(dt)
		return
	if welt.schichtwelt.fest:
		_feiern(dt)
		return
	if welt.schichtwelt.stoepsel:
		if _geradeaus(Vector3(0, 0, 0), dt, 4.5):
			welt.ich.steuerung.benutzen = true
		return
	var kn := welt.schichtwelt.knoten
	for k in 3:
		if not kn.geloest[k]:
			if _geradeaus(kn.ende_ort(k), dt, 3.4):
				welt.ich.steuerung.benutzen = true
			return

## Straßenfest: alle acht Gruppen abholen, zum Balkon, dann den Schlüssel drehen
func _feiern(dt: float) -> void:
	var f := welt.schichtwelt.fest
	match f.phase:
		Strassenfest.P.TANZ:
			for k in Strassenfest.GRUPPEN:
				if not f.maske & (1 << k):
					_geradeaus(f.orte[k], dt, 1.5)
					return
		Strassenfest.P.BALKON:
			_geradeaus(Strassenfest.BALKON + Vector3(2.5, 0, 3.5), dt, 1.0)
		Strassenfest.P.DREHEN:
			if _geradeaus(Vector3.ZERO, dt, 3.2):
				welt.ich.steuerung.benutzen = true

## Außen herum hinter die Riesenmurmel und dagegenlaufen
func _murmeln(dt: float) -> void:
	var m := welt.schichtwelt.murmel
	var p := welt.ich.ort
	var d := Vector2(p.x, p.z) - m.richtung * m.weg
	if m.nah(p):
		_geradeaus(Vector3(m.richtung.x, 0, m.richtung.y) * m.weg, dt, 0.5)
		return
	var quer := Vector2(-m.richtung.y, m.richtung.x)
	if d.dot(m.richtung) < 1.0:
		var q := m.richtung * m.weg + quer * signf(d.dot(quer) + 0.01) * 5.4 + m.richtung * (1.5 if absf(d.dot(quer)) > 4.0 else -3.0)
		_geradeaus(Vector3(q.x, p.y, q.y), dt, 0.6)
	else:
		_geradeaus(Vector3(m.richtung.x, 0, m.richtung.y) * m.weg, dt, 0.5)

## Die fünf glühenden Risse im Kartoffelchip
func _risse(dt: float) -> void:
	var sp := welt.ich
	var c := welt.schichtwelt.chip
	if sp.werkzeug != "hammer":
		sp.steuerung.werkzeug = 2
	for k in 5:
		if c.offen(k):
			var o := c.riss_ort(k)
			if Vector2(o.x - sp.ort.x, o.z - sp.ort.z).length() > 3.0:
				_geradeaus(o, dt, 2.8)
			else:
				_schau(o, dt)
				sp.steuerung.saugen = sp.hammer.riss >= 0
			return

func _denken() -> void:
	if Spiel.stand.schicht_nr >= 2 and not Spiel.stand.unten_offen():
		_denken_im_nabel()
		return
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

## Tauchpumpe: in den Brei schauen, werfen, dann nur noch saugen.
func _pumpen(dt: float) -> bool:
	var sp := welt.ich
	var sw := welt.schichtwelt
	if sw == null or sw.see == null or not Spiel.frei("pumpe") or sw.see.masse.brei < 30.0:
		return false
	var p: Tauchpumpe.Pumpe = sw.pumpen.pumpen.get(sp.id)
	if sw.pumpen.bereit(sp.id):
		sp.steuerung.saugen = true
		if sp.tank.menge > _tank_alt: _leer_uhr = 0.0
		_tank_alt = sp.tank.menge
		_leer_uhr += dt
		if _leer_uhr > 5.0: # treibt zu lange im Leeren
			_leer_uhr = 0.0
			sp.steuerung.pumpe_neu = true
		return true
	if p != null:
		if p.zustand == Tauchpumpe.Z.LIEGT and _uhr > 0.3:
			_uhr = 0.0
			sp.steuerung.pumpe_neu = true
		return true
	_such_uhr -= dt
	if _such_uhr <= 0.0:
		_such_uhr = 3.0
		var best := -1
		for k in 14:
			var o := Vector3(randf_range(-13, 13), sw.see.masse.spiegel, randf_range(-13, 13))
			if o.distance_to(sp.ort) < 13.0 and sw.see.masse.im_schlamm(o.x, o.z):
				var n := welt.fusselfeld.im_kegel(o, Vector3.UP, 4.0, -1.0).size()
				if n > best:
					best = n; _ziel = o
	if _schau(_ziel, dt) < 0.1 and _uhr > 0.5:
		sp.steuerung.pumpe_neu = true
		_uhr = 0.0
	return true

func _sammeln(dt: float) -> void:
	var sp := welt.ich
	if sp.werkzeug in ["schere", "rasierer", "harke", "hammer", "schaum", "frost", "feder", "angel", "kamm", "sprayfackel", "discokugel", "discolaser", "stimmgabel"]:
		sp.steuerung.werkzeug = 1
	if _voll() >= 0.97:
		_wechsel(M.LEEREN); return
	if _pumpen(dt):
		return
	if sp.im_nabel():
		_such_uhr -= dt
		if _such_uhr <= 0.0 or sp.ort.distance_to(_ziel) < 1.6:
			_such_uhr = 1.4
			_suchen_im_nabel()
		if sp.ort.distance_to(_ziel) > 2.2:
			_geradeaus(_ziel, dt)
		else:
			_schau(_ziel, dt)
		sp.steuerung.saugen = true
		if sp.tank.menge > _tank_alt:
			_leer_uhr = 0.0
		_tank_alt = sp.tank.menge
		_leer_uhr += dt
		if _leer_uhr > 4.0: # hier kommt nichts, woanders weiter
			_leer_uhr = 0.0
			_runde += 1
			_ziel = Vector3(randf_range(-11, 11), 0, randf_range(-11, 11))
			_ziel.y = welt.gelaende.hoehe(_ziel.x, _ziel.z)
			_such_uhr = 4.0
		if _uhr > 40.0:
			_wechsel(M.LEEREN)
		return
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
	if sp.werkzeug in ["schere", "rasierer", "harke", "hammer", "schaum", "frost", "feder", "angel", "kamm", "sprayfackel", "discokugel", "discolaser", "stimmgabel"]:
		sp.steuerung.werkzeug = 1
	if sp.tank.menge <= 0.0:
		_runde += 1
		_wechsel(M.DENKEN); return
	if _glocke(dt):
		return
	# Mit Pumpe und Gegenstrom saugt man weiter, während man presst und schießt
	var neben := sp.im_nabel() and Spiel.frei("gegenstrom") and welt.schichtwelt.pumpen.bereit(sp.id) and _uhr < 45.0
	sp.steuerung.saugen = neben
	var lose := 0.0
	for t in sp.tank.inhalt:
		if Tank.stufe_von(t["art"]) == 0: lose += t["menge"]
	if neben and sp.presse.fortschritt == 0.0 and lose < sp.saugen.tankgroesse() * 0.4 and sp.tank.menge > lose + 1.0:
		pass # erst das Gepresste wegschießen
	elif sp.tank.pressbar(int(Spiel.wert("fusionsstufe")), 100.0) >= 1 and Spiel.frei("fusionsstufe"):
		zeiten["pressen"] = float(zeiten.get("pressen", 0.0)) + dt
		sp.steuerung.pressen = not sp.presse._gesperrt # vor dem Schießen pressen, dazwischen loslassen
		return
	var t := welt.fusselfeld.trichter[0]
	for q in welt.fusselfeld.trichter: # der nächste zählt
		if q.distance_to(sp.ort) < t.distance_to(sp.ort) or (sp.im_nabel() and t == welt.fusselfeld.trichter[0]):
			t = q
	var d := Vector2(t.x - sp.ort.x, t.z - sp.ort.z).length()
	var ab := 9.0
	var weit := (Spiel.wert("schussweite") - 1.5) if Spiel.frei("handsauger") else 6.0
	if d > weit and sp.im_nabel():
		zeiten["zum_trichter"] = float(zeiten.get("zum_trichter", 0.0)) + dt
		_geradeaus(t, dt)
		return
	ab = _schau(t, dt)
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
	var genug := minf(Spiel.wert("tank"), 120.0) if Spiel.frei("handsauger") else 5.0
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

var rauschs := 0
var faenge := 0

## Zur Wand oder zum nächsten Kicherpunkt, streichen bis die Anzeige voll ist, dann C
func _kitzeln(dt: float) -> void:
	var sp := welt.ich
	var k := welt.kitzel
	if k.regel.voll(k.zahlen()):
		sp.steuerung.kitzeln_neu = true
		rauschs += 1
		_wechsel(M.SAMMELN)
		return
	if _uhr > 70.0 or k.regel.pause > 0.0 or not sp.im_nabel():
		_wechsel(M.SAMMELN)
		return
	if sp.werkzeug != "feder":
		sp.steuerung.werkzeug = 5
	var ziel := Vector3(sp.ort.x, 0, sp.ort.z).normalized() * (Gelaende.WAND if not welt.gelaende.stadt else 9.7) + Vector3.UP * (sp.ort.y + 2.4)
	if Spiel.frei("kicherpunkte"):
		var best := INF
		for o in k._orte:
			if o.distance_to(sp.ort) < best:
				best = o.distance_to(sp.ort); ziel = o
	if sp.feder.trifft == Vector3.INF or (Spiel.frei("kicherpunkte") and sp.feder.punkt < 0 and _uhr < 40.0):
		_geradeaus(ziel, dt)
	else:
		_schau(ziel, dt)
	sp.steuerung.saugen = sp.feder.trifft != Vector3.INF

func _angeln(dt: float) -> void:
	var sp := welt.ich
	var a := sp.angel
	if sp.werkzeug != "angel":
		sp.steuerung.werkzeug = 6
		return
	if _uhr > 45.0 or (a.zustand == Angel.Z.BEREIT and (a._pause > 0.0 or _uhr > 12.0)):
		faenge += 1 if a._pause > 0.0 else 0
		_wechsel(M.SAMMELN)
		return
	match a.zustand:
		Angel.Z.BEREIT:
			_schau(sp.ort + Vector3(-sp.ort.x, 0, -sp.ort.z).normalized() * 7.0, dt)
			sp.steuerung.saugen = _uhr > 1.0 and not a._war
		Angel.Z.BEISST:
			sp.steuerung.saugen = a._uhr > 0.35 and not a._war
		Angel.Z.DRILL:
			sp.steuerung.saugen = not a.rot and a.spannung < 0.85
