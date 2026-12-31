class_name Autospieler
extends Node
## Spielt wie ein normaler Mensch: begrenztes Drehtempo, Bedenkzeit, kein Wissen, das man nicht sehen könnte.
## Speist nur die Steuerung. Gekauft wird wie über die Tafel, mit einer kurzen Pause.

signal kauf(id: String, zeit: float)

enum M { DENKEN, SAMMELN, LEEREN, MAEHEN, PFROPF, PAUSE, KNOPF, HARKEN, FADEN, HINUNTER, KITZELN, ANGELN, BOHNE }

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
	_bohne_spaeter -= dt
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
	if _tauziehen(dt):
		return
	_berg_sperre -= dt
	if sp.im_nabel() and _berg_sperre <= 0.0 and _bergen(dt):
		_berg_uhr = 0.0 if sp.steuerung.benutzen else _berg_uhr + dt
		if _berg_uhr > 30.0: # kommt nicht ans Seil: erst weiterräumen, später noch einmal
			print("BERGEN später: Ort %s, sitzt %s" % [sp.ort.snappedf(0.1), sp.sitzt])
			_berg_uhr = 0.0
			_berg_sperre = 45.0
		return
	if wuensche and wuensche.schritt(dt):
		_freikommen(dt)
		return
	_messen_am_ring(dt)
	if welt.ich.ring.an and modus != M.HARKEN: # zum Saugen steigt man ab
		welt.ich.steuerung.springen = true
		return
	if _aufstehen(dt):
		return
	match modus:
		M.HINUNTER: _geradeaus(Vector3(0, 0, 12), dt)
		M.HARKEN: _harken(dt)
		M.FADEN: _faden(dt)
		M.KITZELN: _kitzeln(dt)
		M.ANGELN: _angeln(dt)
		M.BOHNE:
			var bk := welt.schichtwelt.bohnen
			var tr := welt.schichtwelt.trichter.liste[0]
			var aussen := bk._platz + (Vector3(bk._platz.x - tr.x, 0, bk._platz.z - tr.z)).normalized() * 3.5
			if _uhr < 9.0 and not bk.nah(sp.ort) and not _aussen: # von außen heran, zwischen Trichter und Fahrzeugen klemmt es
				_aussen = _geradeaus(aussen, dt, 1.6)
			elif _geradeaus(bk._platz, dt, 2.2) or bk.nah(sp.ort):
				sp.steuerung.benutzen_neu = fmod(_uhr, 0.4) < dt
			if not bk.bereit() or _uhr > 15.0:
				if bk.bereit():
					_bohne_spaeter = 60.0
					print("Bohne verpasst: %.1f m weg, sitzt %s, gebunden %s, %s" % [Vector2(sp.ort.x - bk._platz.x, sp.ort.z - bk._platz.z).length(), sp.sitzt, sp.gebunden, sp.ort.snappedf(0.1)])
				_aussen = false
				_wechsel(M.DENKEN)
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

## Aus Versehen in ein Fahrzeug gestiegen? Beim Saugen und Schießen wieder aussteigen.
var _sitz_uhr := 0.0

func _aufstehen(dt: float) -> bool:
	var sp := welt.ich
	if not sp.sitzt or modus not in [M.SAMMELN, M.LEEREN]:
		_sitz_uhr = 0.0
		return false
	_sitz_uhr += dt
	if _sitz_uhr < 4.0:
		return false
	sp.steuerung.benutzen_neu = fmod(_sitz_uhr, 1.0) < dt
	return true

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
	_gelegt = 0
	_glas = 0
	_gas_weiter(G.FUELLEN)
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
	# Ab Schicht 9 wie im Rechenmodell: Neues Können zuerst. Fehlt dazu nur noch ein Fünftel, kauft er bloß noch ganz billige Stufen
	var neues := Spiel.stand.schicht_nr >= 9 and Spiel.bal.upgrades.any(func(u: Dictionary) -> bool: return Kaeufe.ist_einmalig(u) and Kaeufe.status(Spiel.bal, Spiel.stand, u["id"]) == Kaeufe.Status.KAUFBAR)
	var knapp := Spiel.stand.schicht_nr >= 9 and Spiel.bal.upgrades.any(func(u: Dictionary) -> bool: return Kaeufe.ist_einmalig(u) and Kaeufe.status(Spiel.bal, Spiel.stand, u["id"]) == Kaeufe.Status.ZU_TEUER and Kaeufe.preis(Spiel.bal, Spiel.stand, u["id"]) < Spiel.stand.geld * 1.25)
	for u in Spiel.bal.upgrades:
		if spart and not Kaeufe.ist_einmalig(u) and Kaeufe.preis(Spiel.bal, Spiel.stand, u["id"]) > Spiel.stand.geld * (0.08 if knapp else 0.3):
			continue
		if neues and not Kaeufe.ist_einmalig(u): # erst das neue Können, dann Stufen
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
var _berg_uhr := 0.0
var _berg_sperre := 0.0

func _bergen(dt: float) -> bool:
	var sw := welt.schichtwelt
	var sp := welt.ich
	if sw.festplatz and not Spiel.stand.unten_offen() and _besuchen(dt):
		return true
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

## Festival: das verlorene Kind heimbringen und in die Garderobe schauen
func _besuchen(dt: float) -> bool:
	var fp := welt.schichtwelt.festplatz
	var sp := welt.ich
	if not sp.im_nabel() or fp.zug.von(sp.id).size() > 0:
		return false
	var e := fp.ereignisse
	var ziel := Vector2.INF
	if e.kind == Festivalereignisse.K.WARTET and not e.laeuft():
		ziel = e.kind_ort
	elif e.kind == Festivalereignisse.K.GETRAGEN:
		ziel = Festplatz.INFO * 0.82
	elif Spiel.frei("buehnenpass") and not fp._tuer_auf:
		ziel = fp._tuer_ort()
	if not ziel.is_finite():
		return false
	if _geradeaus(Vector3(ziel.x, 0, ziel.y), dt, 1.6):
		sp.steuerung.benutzen_neu = true
	return true

## Mottenlampe: das nächste Nest anleuchten, den Schweif in Richtung Trichter führen und dort das Licht ausmachen
var fuehrte := [0, 0.0]               # nur zum Messen: Schwärme, Sekunden mit Schwarm
var _bringt := false

func _locken(dt: float) -> void:
	var sp := welt.ich
	var br := welt.schichtwelt.brocken as Mottennester
	var zug := welt.schichtwelt.festplatz.zug
	var ding := _loeser()
	if sp.werkzeug != ding:
		sp.steuerung.werkzeug = 7 if ding == "mottenschwarm" else 2 if Engine.get_process_frames() % 6 == 0 else 0
		return
	var n := zug.von(sp.id).size()
	var alter := float(zug._alter.get(sp.id, 0.0))
	if n > 0:
		fuehrte[1] += dt
	if n > 70 or n > 0 and (_brocken < 0 or not br.liste[_brocken].frei) and _uhr > 6.0:
		_bringt = true
	if _bringt:
		var t := welt.fusselfeld.trichter[mini(1, welt.fusselfeld.trichter.size() - 1)]
		var weit := Vector2(zug._mitte(sp.id).x - t.x, zug._mitte(sp.id).z - t.z).length()
		if n == 0 or weit < 6.2 or alter > 8.5:
			_bringt = false
			fuehrte[0] += 1
			_runde += 1
			_wechsel(M.SAMMELN)
			_ziel = Vector3(zug._mitte(sp.id).x, sp.ort.y, zug._mitte(sp.id).z)
			_such_uhr = 5.0
			return
		_schau(Vector3(t.x, welt.gelaende.hoehe(t.x, t.z) + 1.5, t.z), dt)
		if Vector2(sp.ort.x - t.x, sp.ort.z - t.z).length() > 8.0:
			sp.steuerung.laufen = Vector2(0, 1)
		sp.steuerung.saugen = true
		return
	if _brocken < 0 or not br.liste[_brocken].frei:
		_brocken = _naechster_brocken()
		if _brocken < 0 or _uhr > 60.0:
			_runde += 1
			_wechsel(M.DENKEN)
			return
	if _uhr > 60.0:
		_bringt = n > 0
		if not _bringt:
			_runde += 1
			_wechsel(M.DENKEN)
			return
	var o := br.ort(_brocken)
	if o.distance_to(sp.auge()) - br.groesse(br.liste[_brocken]) > 11.0:
		_geradeaus(o, dt)
	elif _schau(o, dt) < 0.5:
		sp.steuerung.saugen = true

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

## Schicht 10: Sobald der Ring wackelt, ans nächste Seil und E im Trommeltakt.
func _tauziehen(dt: float) -> bool:
	var nest := welt.schichtwelt.nest if welt.schichtwelt else null
	if nest == null or not nest.tau.an or not welt.ich.im_nabel():
		return false
	var o := nest.tau.seil_ort(0)
	for k in 4:
		if nest.tau.seil_ort(k).distance_to(welt.ich.ort) < o.distance_to(welt.ich.ort):
			o = nest.tau.seil_ort(k)
	if _geradeaus(o, dt, 1.6):
		welt.ich.steuerung.benutzen = true
		welt.ich.steuerung.benutzen_neu = fmod(nest.tau._uhr, nest.tau._takt()) < 0.034
	return true

func _geradeaus(ziel: Vector3, dt: float, bis := 0.5) -> bool:
	var sp := welt.ich
	var um := _um_brocken(ziel, bis)
	var ab := _schau(Vector3(um.x, sp.auge().y - 0.6, um.y), dt)
	if Vector2(ziel.x - sp.ort.x, ziel.z - sp.ort.z).length() < bis:
		return true
	if ab < 1.0:
		sp.steuerung.laufen = Vector2(0, 1)
		sp.steuerung.springen = _steht > 0.2
		if welt.schichtwelt.festplatz and Vector2(ziel.x - sp.ort.x, ziel.z - sp.ort.z).length() > 7.0 and welt.surfen.pause <= 0.0 and not welt.surfen.an and ab < 0.3:
			sp.steuerung.rutschen = Engine.get_process_frames() % 3 == 0 # La Ola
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
			if welt.schichtwelt.festplatz and (b as Mottennester).haengt(k): # darunter läuft man hindurch
				continue
			if not welt.schichtwelt.schlote and not welt.schichtwelt.licht and not welt.schichtwelt.zimmer and b.liste[k].frei and b.ort(k).y + b.groesse(b.liste[k]) * 0.5 > welt.ich.ort.y:
				h.append(Vector3(b.liste[k].x, b.groesse(b.liste[k]) * 0.88 + 0.5, b.liste[k].z))
		if welt.schichtwelt.licht: # unter einem Bogen geht man hindurch
			var ro := (b as Kristalle).raum
			for q in ro.wessen.size():
				if ro.rollen[q * 5 + 3] < welt.ich.ort.y + 1.8 and ro.rollen[q * 5 + 4] > welt.ich.ort.y + 0.4:
					h.append(Vector3(ro.rollen[q * 5], ro.rollen[q * 5 + 2] + 0.45, ro.rollen[q * 5 + 1]))
		if welt.schichtwelt.festplatz:
			h.append(Vector3(Festplatz.GARDEROBE.x, 3.3, Festplatz.GARDEROBE.y))
			h.append(Vector3(Festplatz.INFO.x, 1.8, Festplatz.INFO.y))
			for q: Vector2 in Festplatz.ZELTE:
				h.append(Vector3(q.x, 1.8, q.y))
		if welt.schichtwelt.stand._bild:
			h.append(Vector3(welt.schichtwelt.stand.ort().x, 1.8, welt.schichtwelt.stand.ort().z))
		if welt.schichtwelt.stadt: # auch fertige Häuser stehen im Weg
			for s: Array in welt.schichtwelt.stadt.sperren:
				if absf(s[0].y - welt.ich.ort.y) < 2.4:
					h.append(Vector3(s[0].x, s[1] + 0.35, s[0].z))
		if welt.schichtwelt.schlote:
			for m in welt.schichtwelt.schlote.muendung:
				h.append(Vector3(m.x, 2.85, m.z))
		if welt.schichtwelt.bohnen and welt.schichtwelt.bohnen.da() and modus != M.BOHNE:
			h.append(Vector3(welt.schichtwelt.bohnen._platz.x, 1.9, welt.schichtwelt.bohnen._platz.z))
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
				if welt.schichtwelt.zimmer and not zu: # Möbel und Wände sind Kästen, Türen bleiben offen
					var q3 := Vector3(x, welt.ich.ort.y, y)
					zu = b.im_weg(q3, 0.45) or welt.schichtwelt.zimmer.hindernis_weg(q3, 0.45) != q3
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
	if Spiel.frei("kitzelrausch") and welt.kitzel.regel.pause <= 0.0 and not welt.kitzel.lacht() and not welt.kitzel.verhindert():
		_wechsel(M.KITZELN)
		return
	if welt.schichtwelt.bohnen and Spiel.frei("bohnenkanone") and welt.schichtwelt.bohnen.bereit() and _bohne_spaeter <= 0.0:
		_wechsel(M.BOHNE)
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
	if welt.schichtwelt.wolken: # die Blitze arbeiten allein weiter: neue holt man, wenn die alten verpufft sind
		if Spiel.frei("blitz") and welt.ich.blitzgabel.stellen.is_empty() and welt.fusselfeld.lose < 260 and _turm() >= 0:
			_wechsel(M.HARKEN)
			return
		_wechsel(M.SAMMELN)
		return
	# abwechselnd saugen und lösen, wie es jemand mit neuer Harke tut
	# Ab Schicht 5 liegt oft noch viel herum: Dann räumt man erst das weg
	_gedacht += 1
	var zaeh := welt.schichtwelt.moor and not Spiel.frei("discokugel") # im Moor mit dem Hammer gibt jeder nach einem Versuch auf
	if welt.schichtwelt.thema.urnest and Spiel.frei("wirbelsturm") and _runde % 2 == 1: # der Sturm trägt das Lose gleich mit, der lohnt immer
		_brocken = _naechster_brocken()
		if _brocken >= 0:
			_wechsel(M.HARKEN)
			return
	if welt.schichtwelt.rakete.bereit() and welt.schichtwelt.rakete.ort().distance_to(welt.ich.ort) < 8.0:
		welt.schichtwelt.rakete.zuenden()
	if Spiel.frei("laser" if _loeser() == "laserpointer" else "mottenlampe" if _loeser() == "mottenschwarm" else _loeser()) and not zaeh and (_runde % 3 == 2 and _loeser() not in ["gasballon", "laserpointer"] or _loeser() in ["gasballon", "laserpointer"] and _gas_dran()) and (Spiel.stand.schicht_nr < 5 or welt.schichtwelt.schlote or welt.schichtwelt.licht or welt.fusselfeld.lose < (260 if welt.schichtwelt.thema.lack else 160) or welt.schichtwelt.thema.rost):
		_brocken = _naechster_brocken()
		if _brocken >= 0:
			_wechsel(M.HARKEN)
			return
	if welt.schichtwelt.zimmer and Spiel.frei("schwarzes_loch") and _runde % 4 != 3:
		_brocken = _naechster_brocken()
		if _brocken >= 0:
			_wechsel(M.HARKEN)
			return
	_wechsel(M.SAMMELN)

var _runde := 0
var _gedacht := 0
var _bohne_spaeter := 0.0
var _aussen := false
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
			if welt.schichtwelt.licht or welt.schichtwelt.thema.urnest: # angeschnittene zuerst
				d = maxf(0.5, d - 8.0 * b.liste[i].arbeit)
			if d < best:
				best = d; k = i
	return k

func _loeser() -> String:
	if welt.schichtwelt.thema.urnest: # vor dem Glas zupft er nichts, ein Büschel dauert mit der Harke Minuten
		return "wirbelsturm"
	if welt.schichtwelt.thema.lack:
		return "scheitelschlag"
	if welt.schichtwelt.thema.schlamm and Spiel.frei("schaum"):
		return "schaum"
	if welt.schichtwelt.thema.kaugummi and Spiel.frei("frost"):
		return "frost"
	if welt.schichtwelt.thema.fundgrube and Spiel.frei("magnet"):
		return "magnet"
	if welt.schichtwelt.thema.festival and Spiel.frei("mottenlampe"):
		return "mottenschwarm" if Umbau.hat(Spiel.stand, "mottenschwarm") else "mottenlampe"
	if welt.schichtwelt.thema.schlote and Spiel.frei("gasballon"):
		return "gasballon"
	if welt.schichtwelt.thema.salz: # ohne Laser rührt er die Kristalle nicht an, das dauert zehn Minuten für einen
		return "laserpointer"
	if welt.schichtwelt.thema.moor and Umbau.hat(Spiel.stand, "discolaser"):
		return "discolaser"
	if welt.schichtwelt.thema.moor and Spiel.frei("discokugel"):
		return "discokugel"
	if welt.schichtwelt.thema.rost and Spiel.frei("stimmgabel"):
		return "stimmgabel"
	if welt.schichtwelt.thema.zimmer and Spiel.frei("schwarzes_loch"):
		return "beutel"
	return "hammer" if welt.schichtwelt.thema.stein else "harke"

## Laserpointer: Kristall aussuchen, hinleuchten, das nächste angeschnittene Stück zuerst. Danach auf den Ständer damit,
## er schneidet mit halber Kraft weiter, während gesaugt wird. Zweimal stellt er einen Spiegel in den Strahl.
var _gesetzt := 0
var _leuchtet := 0.0

func _leuchten(dt: float) -> void:
	var sp := welt.ich
	var ks := welt.schichtwelt.brocken as Kristalle
	var l := welt.schichtwelt.licht
	var st := l.mein_staender()
	if _uhr > 32.0: # irgendwo hängen geblieben: erst etwas anderes tun
		print("LEUCHTEN HÄNGT bei %s, Ständer %s, Kristall %d, Werkzeug %s, geleuchtet %.0f s" % [sp.ort, st.ort if st else "keiner", _brocken, sp.werkzeug, _leuchtet])
		_wechsel(M.SAMMELN)
		return
	if st: # erst zum Ständer und ihn holen
		if _geradeaus(st.ort, dt, 1.7):
			sp.steuerung.benutzen_neu = fmod(_uhr, 0.6) < dt
		_leuchtet = 0.0
		if _uhr > 14.0:
			_runde += 1
			_wechsel(M.DENKEN)
		return
	if sp.werkzeug != "laserpointer":
		sp.steuerung.werkzeug = 2 if fmod(_uhr, 0.4) < dt else 0
		return
	if _brocken < 0 or ks.liste[_brocken].rest <= 0.0:
		_brocken = _naechster_brocken()
	if _brocken < 0:
		_wechsel(M.DENKEN)
		return
	var o := ks.raum.mitte[_brocken] + Vector3.UP * minf(1.6, ks.raum.hoch[_brocken] * 0.6)
	if o.distance_to(sp.auge()) > 9.0 and _uhr < 20.0:
		_geradeaus(o, dt, 7.0)
		sp.steuerung.saugen = true # im Gehen bleibt das Licht an
		return
	_schau(o, dt)
	_leuchtet += dt
	if _leuchtet > 14.0 or _uhr > 20.0: # weiter zum Saugen, der Ständer übernimmt
		if welt.blickwahl.ist("") and welt.schrubbi.nah(sp) < 0:
			sp.steuerung.benutzen_neu = fmod(_uhr, 0.6) < dt
		else: # ein Mensch schaut dafür kurz von Halm, Fahrzeug oder Schrubbi weg
			sp.laser.abstellen()
		return
	sp.steuerung.saugen = true

## Mit Taschenspiegel in der Tasche: Steht der Pointer, kommt noch ein Spiegel davor.
func _spiegeln(dt: float) -> bool:
	var sp := welt.ich
	var l := welt.schichtwelt.licht
	if l == null or not Spiel.frei("spiegel") or _gesetzt >= 3 or l.mein_staender() == null or l.dunkel:
		return false
	if sp.werkzeug != "taschenspiegel":
		sp.steuerung.werkzeug = 2 if fmod(_uhr, 0.4) < dt else 0
		return _uhr < 4.0
	var s := l.mein_staender()
	var ziel := s.ort + s.hin * 4.0
	if _schau(ziel, dt) < 0.15 and _uhr > 1.2:
		sp.steuerung.saugen = _uhr < 3.0
	if _uhr > 3.2:
		_gesetzt += 1
	return true

## Angeschnittene Kristalle verschluckt der Schlund am Stück.
func _schluckt(dt: float) -> bool:
	var sp := welt.ich
	var sw := welt.schichtwelt
	if not sw.thema.salz or Spiel.wert("schluckgroesse") < 5.0 or sp.werkzeug != "sauger" or _voll() > 0.8:
		return false
	var ks := sw.brocken as Kristalle
	var best := -1
	var nah := 9.0
	for k in ks.liste.size():
		if ks.schluckbar(k) and ks.raum.mitte[k].distance_to(sp.ort) - ks.raum.dick[k] < nah:
			nah = ks.raum.mitte[k].distance_to(sp.ort) - ks.raum.dick[k]
			best = k
	if best < 0:
		return false
	var o := ks.raum.mitte[best] + Vector3.UP * minf(1.4, ks.raum.hoch[best] * 0.5)
	if nah > 3.0:
		_geradeaus(o, dt, 2.0)
	else:
		_schau(o, dt)
	sp.steuerung.saugen = true
	return true

## Durchbruch der Salzkristalle: fünf alte Spiegel absaugen und zur Mitte drehen
func _alte_spiegel(dt: float) -> void:
	var sp := welt.ich
	var s := welt.schichtwelt.schnitt
	if s.phase != Regenbogenschnitt.P.SPIEGEL:
		return
	var i := s.naechster(sp.ort)
	if i < 0:
		return
	var a: Variant = s.alte[i]
	if a.frei < 1.0:
		if sp.werkzeug != "sauger":
			sp.steuerung.werkzeug = 1
		if a.ort.distance_to(sp.ort) > 3.2:
			_geradeaus(a.ort, dt, 3.0)
		else:
			_schau(a.mitte, dt)
			sp.steuerung.saugen = true
	elif s.nah(sp.ort) != i:
		_geradeaus(a.ort, dt, 1.2)
	else:
		_schau(Vector3(0, welt.gelaende.hoehe(0, 0) + 2.6, 0), dt)
		sp.steuerung.benutzen = true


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

func _discoleuchten(dt: float) -> void:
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

## Gasballon: am nächsten Schlot oder an einer Wolke füllen, mit dem Ballon zu den dicksten Platten gehen, absetzen,
## weggehen, Funke werfen. Mit der Kettenreaktion legt er erst zwei Ballons, beim großen Rums reicht einer.
enum G {FUELLEN, TRAGEN, AB, WEG, FUNKE, SCHAUEN}
var _gas := G.FUELLEN
var _gas_uhr := 0.0
var _gas_ziel := Vector3.ZERO
var _gelegt := 0
var baelle := 0                       # für die Messung
var knalle := 0

## Erst liegt viel lose Asche da. Je dicker der Tank im Vergleich zur Kraft, desto mehr Zeit gehört den Platten.
func _gas_dran() -> bool:
	var asche := welt.schichtwelt.masse.flocken()
	if welt.schichtwelt.licht: # der Ständer arbeitet weiter, also wird vor allem gesaugt, solange etwas herumliegt
		var alles := 0.0
		for m: Variant in zeiten:
			alles += float(zeiten[m]) if m is int else 0.0
		var liegt := asche + welt.fusselfeld.lose # auch was von den gefallenen Stücken herumliegt
		var anteil_licht := 0.35 if liegt < 250.0 else 0.22 if liegt < 1500.0 else 0.1
		return welt.schichtwelt.licht.mein_staender() == null or float(zeiten.get(M.HARKEN, 0.0)) < anteil_licht * alles
	var r := Kaufmodell.raten(Spiel.bal, Spiel.stand)
	var anteil := clampf(r[4] / maxf(0.1, r[3] + r[4] + r[5] + r[6]), 0.2, 0.6)
	if asche < 8.0 * Spiel.wert("tank") / Spiel.bal.flocke(8): # keine acht Tankfüllungen mehr da
		anteil = 0.75
	var z := 0.0
	for m: Variant in zeiten:
		z += float(zeiten[m]) if m is int else 0.0
	return float(zeiten.get(M.HARKEN, 0.0)) < anteil * z

func _gas_weiter(g: G) -> void:
	_gas = g
	_gas_uhr = 0.0

func _gasen(dt: float) -> void:
	var sp := welt.ich
	var gas := welt.schichtwelt.gas
	var platten := gas.platten()
	zeiten["gas_" + str(G.keys()[_gas]).to_lower()] = float(zeiten.get("gas_" + str(G.keys()[_gas]).to_lower(), 0.0)) + dt
	if _uhr > 150.0:
		_runde += 1
		_wechsel(M.DENKEN)
		return
	_gas_uhr += dt
	if sp.werkzeug != "gasballon":
		sp.steuerung.werkzeug = 2 if fmod(_gas_uhr, 0.4) < dt else 0
		return
	var weit := Pupsschlote.reisst_um(gas.zahlen(), gas.wahl(sp.id))
	match _gas:
		G.FUELLEN:
			var s := welt.schichtwelt.schlote
			if sp.ballon.quelle().is_empty() or sp.ballon.ladung <= 0.0 and _gas_uhr < 0.2:
				var best := Vector3.INF
				for m in s.muendung:
					if Vector2(m.x - sp.ort.x, m.z - sp.ort.z).length() < Vector2(best.x - sp.ort.x, best.z - sp.ort.z).length():
						best = m
				_geradeaus(best, dt, 4.0)
				if sp.ballon.quelle().is_empty():
					return
			else:
				_schau(sp.ballon.quelle()[0], dt)
			sp.steuerung.saugen = true
			if sp.ballon.ladung >= 1.0:
				_gas_ziel = _beste_stelle(weit)
				_gas_weiter(G.TRAGEN)
		G.TRAGEN:
			sp.steuerung.saugen = true # die Schnur festhalten
			if _geradeaus(_gas_ziel, dt, 2.0) or _gas_uhr > 9.0:
				_gas_weiter(G.AB)
		G.AB:
			_schau(_gas_ziel + Vector3.UP, dt)
			if _gas_uhr > 0.7 and _gas_uhr - dt <= 0.7:
				sp.steuerung.schiessen = true
				_gelegt += 1
				baelle += 1
			if _gas_uhr > 1.0:
				if not Spiel.frei("zuender"): # er sickert von selbst aus
					_runde += 1
					_wechsel(M.DENKEN)
				elif _gelegt < (2 if Spiel.frei("kettenreaktion") and gas.wahl(sp.id) != "der_grosse_rums" else 1):
					_gas_weiter(G.FUELLEN)
				else:
					_gas_weiter(G.WEG)
		G.WEG:
			var ab := Vector3(sp.ort.x - _gas_ziel.x, 0, sp.ort.z - _gas_ziel.z)
			if ab.length() > weit + 1.5 or _gas_uhr > 4.0:
				_gas_weiter(G.FUNKE)
			else:
				var hin := -_gas_ziel.normalized() * 9.0
				_geradeaus(_gas_ziel + Vector3(hin.x, 0, hin.z).normalized() * (weit + 4.0), dt, 0.5)
		G.FUNKE:
			var b: Gas.Ballon = null
			for q in gas.eigene(sp.id):
				if b == null or q.ort.distance_to(sp.ort) < b.ort.distance_to(sp.ort):
					b = q
			if b == null or _gas_uhr > 12.0:
				knalle += 1
				_gas_weiter(G.SCHAUEN)
			elif b.ort.distance_to(sp.ort) > 13.0:
				_geradeaus(b.ort, dt, 9.0)
			elif _schau(b.mitte() + Vector3.UP * 0.02 * b.ort.distance_to(sp.ort), dt) < 0.12:
				sp.steuerung.schiessen = fmod(_gas_uhr, 1.2) < dt
		G.SCHAUEN:
			if _gas_uhr > 1.2:
				_gelegt = 0
				_runde += 1
				_wechsel(M.DENKEN)

## Wo liegen die meisten Platten beieinander, nicht zu weit weg? Das sieht man mit einem Blick.
func _beste_stelle(weit: float) -> Vector3:
	var sp := welt.ich
	var l := welt.schichtwelt.brocken.liste
	var schon := welt.schichtwelt.gas.eigene(sp.id)
	var best := -INF
	var o := sp.ort
	for b in l:
		if b.rest <= 0.0:
			continue
		var n := 0.0
		for c in l:
			if c.rest > 0.0 and Vector2(c.x - b.x, c.z - b.z).length() < weit:
				n += 1.0
		for q in schon: # der nächste Ballon kommt daneben, nah genug für die Kette
			var d := Vector2(q.ort.x - b.x, q.ort.z - b.z).length()
			n -= 6.0 if d < 4.0 or d > 6.6 else 0.0
		n += 8.0 * b.arbeit # wo es schon glüht
		n -= 0.12 * Vector2(b.x - sp.ort.x, b.z - sp.ort.z).length()
		if n > best:
			best = n
			o = Vector3(b.x, b.y, b.z)
	return o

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

## Wirbelsturm im Glas: laden, werfen, und während das nächste Glas lädt, schaut er weiter hin und hält den Sturm dort fest.
## Vor einer Kruste greift er zu dem Werkzeug, das Taste 2 ihm gibt.
var glaeser := 0
var krusten_gut := 0
var _glas := 0

func _stuermen(dt: float) -> void:
	var sp := welt.ich
	var b := welt.schichtwelt.brocken as Fell
	if _glas == 0 and sp.glas.ladung == 0.0:
		if b.zeigt_krusten: # frisch aufgerollte Krusten fallen jedem zuerst auf
			for k in range(Urnest.FELL, mini(Urnest.AM_LEIB, b.liste.size())):
				if b.liste[k].frei and Urnest.griff(Urnest.kruste(k)) not in ["", "gasballon"]:
					_brocken = k
	if _brocken < 0 or not b.liste[_brocken].frei or _uhr > 75.0 or (_glas >= 1 and sp.glas._wurf < 0.0):
		if OS.get_cmdline_user_args().has("sturm=1") and _brocken >= 0: print("  Werkzeug %s, will %s, weit %.1f, Blick daneben %.2f, Tank %.2f, ich %s, dort %s" % [sp.werkzeug, Urnest.griff(Urnest.kruste(_brocken)) if Urnest.kruste(_brocken) >= 0 else "glas", b.ort(_brocken).distance_to(sp.auge()) - b.groesse(b.liste[_brocken]), sp.blick().angle_to(b.ort(_brocken) - sp.auge()), _voll(), sp.ort, b.ort(_brocken)])
		if OS.get_cmdline_user_args().has("sturm=1"): print("STURM b %d arbeit %.2f uhr %.1f glas %d ort %s, Akt %d, %d %%" % [_brocken, b.liste[_brocken].arbeit if _brocken >= 0 else -1.0, _uhr, _glas, sp.ort.snappedf(0.1), welt.schichtwelt.nest.akt, roundi(welt.schichtwelt.nest.anteil() * 100)])
		krusten_gut += 1 if _brocken >= 0 and Urnest.kruste(_brocken) >= 0 and not b.liste[_brocken].frei else 0
		_runde += 1
		_wechsel(M.DENKEN)
		return
	var o := b.ort(_brocken)
	var kruste := Urnest.kruste(_brocken) if b.zeigt_krusten else -1
	var ding := Urnest.griff(kruste) if kruste >= 0 else "wirbelglas"
	if kruste >= 0: # Sie sitzt vielleicht auf seiner anderen Seite, dann geht man um ihn herum
		var fig := welt.schichtwelt.nest.figur
		var ich := Vector2(sp.ort.x - fig.ort.x, sp.ort.z - fig.ort.z)
		var sie := Vector2(o.x - fig.ort.x, o.z - fig.ort.z)
		if absf(ich.angle_to(sie)) > 0.6:
			var p := ich.normalized().rotated(clampf(ich.angle_to(sie), -0.7, 0.7)) * (fig.radius() + 3.0)
			_geradeaus(fig.ort + Vector3(p.x, 1.7, p.y), dt)
			return
	var weit := o.distance_to(sp.auge()) - b.groesse(b.liste[_brocken])
	if weit > (12.0 if ding == "wirbelglas" else 7.0 if ding in ["schaum", "magnet", "laserpointer"] else 3.2):
		_geradeaus(o, dt)
		return
	var ab := _schau(o, dt)
	if sp.werkzeug != ding:
		if ab < 0.15 and Engine.get_process_frames() % 12 == 0:
			sp.steuerung.werkzeug = 2
		return
	if ding != "wirbelglas":
		sp.steuerung.saugen = true
		return
	if sp.glas._wurf >= 0.0:
		return
	if sp.glas.ladung >= sp.glas.voll_s() - 0.02 and ab < 0.15:
		glaeser += 1
		_glas += 1
		return # losgelassen
	sp.steuerung.saugen = true

## Überdruck: wo viel liegt, drei Sekunden die Luft anhalten
func _luft_anhalten() -> bool:
	var sp := welt.ich
	sp.steuerung.luft = false
	if not sp.im_nabel() or not Spiel.frei("ueberdruck"):
		return false
	if sp.druck.zustand == Ueberdruck.Z.BEREIT and (_voll() > 0.5 or welt.fusselfeld.im_kegel(sp.ort, Vector3.UP, 9.0, -1.0).size() < 60):
		return false
	sp.steuerung.luft = sp.druck.zustand in [Ueberdruck.Z.BEREIT, Ueberdruck.Z.HAELT]
	return sp.druck.zustand in [Ueberdruck.Z.HAELT, Ueberdruck.Z.ZIEHT]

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

## Der nächste Gewitterberg, der noch etwas hat. Wer fliegen kann, holt auch die weiten.
func _turm() -> int:
	var b := welt.schichtwelt.wolken.berge
	var best := INF
	var aus := -1
	for k in b.liste.size():
		if b.liste[k].frei and b.liste[k].rest > 0.0 and b.ort(k).distance_to(welt.ich.ort) < best:
			best = b.ort(k).distance_to(welt.ich.ort)
			aus = k
	return aus

## Doppelter Druck auf die Leertaste, dann zum Ziel schauen und losfliegen
func _hinfliegen(ziel: Vector3, dt: float, bis: float) -> bool:
	var sp := welt.ich
	var ab := _schau(ziel, dt)
	if sp.auge().distance_to(ziel) < bis:
		return true
	if Spiel.frei("fliegen") and not sp.flug.an:
		_druck_uhr -= dt
		if _druck_uhr <= 0.0:
			_druck_uhr = 0.3
			sp.steuerung.springen = true
	elif ab < 0.6:
		sp.steuerung.laufen = Vector2(0, 1)
	return false

func _landen(dt: float) -> bool:
	var sp := welt.ich
	if not sp.flug.an:
		return true
	_hinfliegen(Vector3(6, -90, 6), dt, 0.5)
	return false

var _druck_uhr := 0.0
var _wirft := false
var _klick := 0.0

func _blitzen(dt: float) -> void:
	var sp := welt.ich
	var gabel := sp.blitzgabel
	var amboss := welt.schichtwelt.wolken.amboss
	if sp.werkzeug != "blitzgabel":
		sp.steuerung.werkzeug = 2
		_wirft = false
		return
	var ziel: Vector3
	if amboss.phase == Amboss.P.SAMMELN:
		ziel = Amboss.MITTE if _wirft else amboss._reste[0].position if not amboss._reste.is_empty() else Amboss.MITTE
	else:
		var k := _turm()
		if k < 0 or _uhr > 60.0:
			_runde += 1
			_wechsel(M.SAMMELN)
			return
		ziel = welt.schichtwelt.wolken.berge.ort(k)
	if _wirft:
		_klick -= dt
		if gabel.glas.is_empty():
			_wirft = false
			if amboss.phase != Amboss.P.SAMMELN:
				_runde += 1
				_wechsel(M.SAMMELN)
			return
		if _schau(ziel, dt) < 0.15 and _klick <= 0.0:
			sp.steuerung.saugen = true
			_klick = 0.8
		return
	if gabel.glas.size() >= int(Wolken.zahlen(Spiel.bal)["blitz"]["ladungen"]):
		_wirft = true
		_klick = 0.2
		return
	var da := sp.auge().distance_to(ziel) < Blitzgabel.FANG_WEIT
	if not da and Spiel.frei("fliegen"):
		da = _hinfliegen(ziel, dt, 14.0)
	elif not da:
		_geradeaus(Vector3(ziel.x, sp.ort.y, ziel.z).limit_length(13.0) if absf(sp.ort.y) > 0.0 else ziel, dt, 1.0)
		if _uhr > 14.0:
			_wechsel(M.SAMMELN)
	if da and _schau(ziel, dt) < 0.12:
		sp.steuerung.schiessen = true

## Beutel hinaus und hängen lassen: Er faltet und saugt zugleich.
func _beuteln(dt: float) -> void:
	var sp := welt.ich
	var b := welt.schichtwelt.brocken
	if sp.beutel.aussen and sp.beutel.ziel >= 0:
		_brocken = sp.beutel.ziel
	if _voll() >= 0.97 or _brocken < 0 or not b.liste[_brocken].frei or _uhr > 60.0:
		_runde += 1
		_wechsel(M.LEEREN if _voll() > 0.75 else M.DENKEN)
		return
	if sp.werkzeug != "beutel":
		sp.steuerung.werkzeug = 2
		return
	var o := b.ort(_brocken)
	if o.distance_to(sp.auge()) > 11.0:
		_geradeaus(o, dt)
	else:
		_schau(o, dt)
	sp.steuerung.saugen = o.distance_to(sp.auge()) < 14.0

func _harken(dt: float) -> void:
	if welt.schichtwelt.wolken:
		_blitzen(dt)
		return
	if _loeser() == "beutel":
		_beuteln(dt)
		return
	if welt.schichtwelt.thema.lack:
		_kaemmen(dt)
		return
	if _loeser() == "frost":
		_frieren(dt)
		return
	if _loeser() == "stimmgabel":
		_klingen(dt)
		return
	if _loeser() in Mottenzug.LAMPEN:
		_locken(dt)
		return
	if _loeser() == "gasballon":
		_gasen(dt)
		return
	if _loeser() == "wirbelsturm":
		_stuermen(dt)
		return
	if _loeser() == "laserpointer":
		_leuchten(dt)
		return
	if _loeser() in ["discokugel", "discolaser"]:
		_discoleuchten(dt)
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
	if welt.schichtwelt.wolken:
		var a := welt.schichtwelt.wolken.amboss
		if a.phase == Amboss.P.SAMMELN and Spiel.frei("blitz"):
			_blitzen(dt)
		elif a.phase == Amboss.P.WARTET:
			_sammeln(dt) if welt.ich.tank.anteil(welt.ich.saugen.tankgroesse()) < 0.9 else _leeren(dt)
		elif a.phase == Amboss.P.SPIEGEL and a.uhr > 8.0:
			welt.ich.steuerung.benutzen_neu = true
		return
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
	if welt.schichtwelt.zimmer:
		var a := welt.schichtwelt.zimmer.auszug
		if a.phase == Auszug.P.SCHALTER and _geradeaus(a.schalter_ort() + Vector3.RIGHT * 1.2, dt, 1.4):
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
	if welt.schichtwelt.festplatz:
		var mo := welt.schichtwelt.festplatz.motte
		if mo.phase == GrosseMotte.P.SITZT:
			_schau(mo._bild.position, dt)
			welt.ich.steuerung.benutzen = true
		elif mo.phase == GrosseMotte.P.TANZ and _geradeaus(Vector3.ZERO, dt, 2.0):
			var a := atan2(mo._bild.position.x, mo._bild.position.z) + 0.9
			_schau(Vector3(sin(a) * 10.0, welt.gelaende.hoehe(sin(a) * 10.0, cos(a) * 10.0) + 1.0, cos(a) * 10.0), dt)
			welt.ich.steuerung.benutzen = true
		return
	if welt.schichtwelt.murmel:
		_murmeln(dt)
		return
	if welt.schichtwelt.fest:
		_feiern(dt)
		return
	if welt.schichtwelt.orgel:
		_orgeln(dt)
		return
	if welt.schichtwelt.schnitt:
		_alte_spiegel(dt)
		return
	if welt.schichtwelt.stoepsel:
		if _geradeaus(Vector3(0, 0, 0), dt, 4.5):
			welt.ich.steuerung.benutzen = true
		return
	var kn := welt.schichtwelt.knoten
	if kn == null:
		return
	for k in 3:
		if not kn.geloest[k]:
			if _geradeaus(kn.ende_ort(k), dt, 3.4):
				welt.ich.steuerung.benutzen = true
			return

## Orgelakkord: Korken holen, zwischen zwei Puffs hineinschlagen, mit der Schnur außen herum, zünden
var _orgel_uhr := 0.0
var _orgel_phase := -1
var _orgel_melden := 0.0
var _winkel := 0.0

func _orgeln(dt: float) -> void:
	var o := welt.schichtwelt.orgel
	var s := welt.schichtwelt.schlote
	var sp := welt.ich
	_orgel_uhr -= dt
	_orgel_melden -= dt
	if o.phase != _orgel_phase or _orgel_melden <= 0.0:
		_orgel_phase = o.phase
		_orgel_melden = 15.0
		print("Orgel %s, %.0f s, trägt %d, verkorkt %d, steht %s, Aufforderung '%s'" % [Orgel.P.keys()[o.phase], o.uhr, o.traegt(sp.id), s.korken, sp.ort.snappedf(0.1), o.aufforderung()])
	var e := false
	match o.phase:
		Orgel.P.KORKEN:
			if o.traegt(sp.id) < 0:
				var best := Vector3.INF
				for c in o.korken:
					if c.art == Orgel.K.LIEGT and c.ort.distance_to(sp.ort) < best.distance_to(sp.ort):
						best = c.ort
				e = best.is_finite() and _geradeaus(best, dt, 2.4) or o.aufforderung().begins_with("E: Korken")
			else:
				var ziel := Vector3.INF
				for k in 5:
					if s.korken & (1 << k) == 0 and Vector2(s.muendung[k].x - sp.ort.x, s.muendung[k].z - sp.ort.z).length() < Vector2(ziel.x - sp.ort.x, ziel.z - sp.ort.z).length():
						ziel = s.muendung[k]
				if ziel.is_finite():
					var da := _geradeaus(ziel, dt, 3.2)
					# hinauf auf den Schlot: springen, bis die Aufforderung erscheint
					sp.steuerung.springen = da and o.aufforderung().begins_with("Auf") and fmod(_uhr, 0.5) < dt
					if da:
						sp.steuerung.laufen = Vector2(0, 1) if o.aufforderung().begins_with("Auf") else Vector2.ZERO
					e = o.aufforderung().begins_with("E: Hinein")
		Orgel.P.SCHNUR:
			if o.fertig():
				e = _geradeaus(o.trichter(), dt, 3.4)
			elif o.haelt_ende(sp.id) < 0:
				var p: Vector3 = o.straenge[0].punkte[-1]
				e = _geradeaus(p, dt, 1.8) or o.aufforderung().begins_with("E: Zündschnur")
				_winkel = atan2(p.z, p.x)
			else:
				var hier := atan2(sp.ort.z, sp.ort.x)
				_geradeaus(Vector3(cos(hier + 0.35), 0, sin(hier + 0.35)) * (Pupsschlote.AUSSEN_M + 0.9), dt, 0.2)
	if e and _orgel_uhr <= 0.0:
		_orgel_uhr = 0.8
		sp.steuerung.benutzen_neu = true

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
		if p.zustand == Tauchpumpe.Z.LIEGT and _uhr > 0.3: # trocken gefallen: erst woanders hinschauen, V wirft gleich dorthin
			if not _pumpe_neu_gezielt:
				_pumpe_neu_gezielt = true
				_such_uhr = 0.0
				_pumpenziel(dt)
			if _schau(_ziel, dt) < 0.1:
				_uhr = 0.0
				_pumpe_neu_gezielt = false
				sp.steuerung.pumpe_neu = true
		return true
	_pumpenziel(dt)
	if Vector2(_ziel.x - sp.ort.x, _ziel.z - sp.ort.z).length() > float(Tauchpumpe.zahlen()["wurfweite_m"]) - 1.0:
		_geradeaus(_ziel, dt)
	elif _schau(_ziel, dt) < 0.1 and _uhr > 0.5:
		sp.steuerung.pumpe_neu = true
		_uhr = 0.0
	return true

var _pumpe_neu_gezielt := false

func _pumpenziel(dt: float) -> void:
	var sp := welt.ich
	var sw := welt.schichtwelt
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
		if best < 0: # in Wurfweite ist nur noch Trockenes: hingehen
			for k in 40:
				var o := Vector3(randf_range(-15, 15), sw.see.masse.spiegel, randf_range(-15, 15))
				if sw.see.masse.im_schlamm(o.x, o.z) and (best < 0 or o.distance_to(sp.ort) < _ziel.distance_to(sp.ort)):
					best = 0; _ziel = o

## Für die Meldung, wenn er hängt: Was macht die Pumpe, was liegt um sie herum?
func pumpenlage() -> String:
	var sw := welt.schichtwelt
	if sw == null or sw.see == null:
		return "kein See"
	var p: Tauchpumpe.Pumpe = sw.pumpen.pumpen.get(welt.ich.id)
	var frei := sw.brocken.liste.filter(func(b: Variant) -> bool: return b.frei).size()
	var t := "Brei %d von %d, davon schwimmen %d Teile, %d Inseln ragen heraus, Spiegel %.1f" % [sw.see.masse.brei, sw.see.masse.brei_voll, sw.decke.liegt(), frei, sw.see.masse.spiegel]
	if p == null:
		return t + ", keine Pumpe draußen"
	var sorten := {}
	for i in welt.fusselfeld.im_kegel(sw.pumpen.quelle(welt.ich.id), Vector3.UP, Tauchpumpe.SOG, -1.0):
		var art: int = welt.fusselfeld.teil(i)["art"]
		sorten[art] = int(sorten.get(art, 0)) + 1
	return t + ", Pumpe %s nass %s bereit %s bei %s, in Reichweite %s, Schluckgröße %s, verstopft %s, saugt %s" % [Tauchpumpe.Z.keys()[p.zustand], p.nass, sw.pumpen.bereit(welt.ich.id), p.ort.snappedf(0.1), sorten, Spiel.wert("schluckgroesse"), welt.ich.saugen.stopfen.klemmt(), welt.ich.saugen.an]

func _sammeln(dt: float) -> void:
	var sp := welt.ich
	if sp.im_nabel() and _spiegeln(dt):
		return
	if sp.werkzeug in ["schere", "rasierer", "harke", "hammer", "schaum", "frost", "feder", "angel", "gasballon", "zuender", "laserpointer", "taschenspiegel", "lichtsense", "peitsche", "kamm", "sprayfackel", "discokugel", "discolaser", "wirbelglas", "stimmgabel", "klangprisma", "blitzgabel", "beutel", "zuckerwattenmaschine", "mottenlampe", "mottenschwarm"]:
		sp.steuerung.werkzeug = 1
	if _voll() >= 0.97:
		_wechsel(M.LEEREN); return
	if _luft_anhalten():
		return
	if _pumpen(dt):
		return
	if welt.schichtwelt and welt.schichtwelt.wolken and sp.im_nabel() and not _landen(dt):
		return
	if sp.im_nabel():
		if _schluckt(dt):
			return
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
	if sp.werkzeug in ["schere", "rasierer", "harke", "hammer", "schaum", "frost", "feder", "angel", "gasballon", "zuender", "laserpointer", "taschenspiegel", "lichtsense", "peitsche", "kamm", "sprayfackel", "discokugel", "discolaser", "stimmgabel", "klangprisma", "blitzgabel", "beutel", "zuckerwattenmaschine", "mottenlampe", "mottenschwarm"]:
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
	if _uhr > (30.0 if welt.schichtwelt.licht else 70.0) or k.regel.pause > 0.0 or not sp.im_nabel(): # zwischen den Kristallen kommt er nicht an jede Stelle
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
