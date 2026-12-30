class_name Zimmerereignisse
extends Node3D
## Was in Brunos Schlafzimmer von selbst passiert: Postkarte, Blume, Telefon, Wecker, Milbenumzug, und das Umdrehen auf Zuruf.
## Nie zwei zugleich, der Gastgeber entscheidet. Was für immer gewesen ist, steht in Spielstand.groesster.

enum E {NICHTS, POSTKARTE, TELEFON, WECKER, UMDREHEN}

const TELEFON := Vector2(0.9, -7.4)
const WECKER := Vector2(-7.9, 6.7)
const KARTE_LIEGT := Vector3(2.2, 0.16, 2.6)
const KARTE_S := 13.0
const KLINGELT_S := 75.0                 # nimmt keiner ab, springt das Band von allein an
const HEBT_S := 1.2
const BAND := [[0.5, "„Hallo, hier ist Bruno, und …“"], [4.0, "„… wie geht das aus?“"], [7.0, "„Lena, wie geht das aus?“"], [10.5, "Danach nur noch Rauschen. Und Meer."]]
const WECKER_WARTET := 60.0              # so früh nach dem letzten Klingeln lässt er sich wieder stellen
const WECKER_BRUCH := 0.22               # so weit reißt ein Klingeln Unberührtes an, kurz vor dem ersten Schub
const RUFEN_S := 0.8
const SCHRUBBI_AB := 0.45
const KARTONS := ["Küche (Socken)", "Zerbrechlich, vermutlich", "Weiß nicht, schwer", "Bad oder Bücher", "NICHT kippen (gekippt)", "Kabel, alle", "Oben ist unten"]
const TRAEGER := 5

var welt: Welt
var art := E.NICHTS
var uhr := 0.0
var wecker_in := 25.0
var dreht_in := 0.0                      # so lange schläft er wieder fest
var seite := Vector3.RIGHT
var _blume: Node3D
var _auf := 0.0
var _telefon: Node3D
var _heben: Dictionary = {}              # Spieler -> Restzeit
var _gehoben := 0.0
var _abgehoben := -1.0
var _klingel := 0.0
var _helfer: Node3D
var _wecker: Node3D
var _karte: Node3D
var _halten := 0.0
var _rutsch := 0.0
var _traeger: Array = []                 # [Milbe, von, nach, Weg 0 bis 1, Animation]
var _seit_wecker := 999.0

func aufbauen(w: Welt, d: Dictionary) -> void:
	welt = w
	name = "Zimmerereignisse"
	wecker_in = float(d.get("wecker", wecker_in))
	dreht_in = float(d.get("dreht", 0.0))
	if not _merkt("blume_gerettet"):
		_blume = Zimmerblume.modell()
		add_child(_blume)
	_auf = 1.0 if _merkt("blume") else 0.0
	_telefon = _telefon_bauen()
	add_child(_telefon)
	_wecker = _wecker_bauen()
	add_child(_wecker)
	if _merkt("postkarte"):
		_karte_bauen()

func packen() -> Dictionary:
	return {"wecker": snappedf(wecker_in, 1.0), "dreht": snappedf(dreht_in, 1.0)}

func auspacken(d: Dictionary) -> void:
	wecker_in = float(d["wecker"])
	dreht_in = float(d["dreht"])

func laeuft() -> bool:
	return art != E.NICHTS

func dreht_sich() -> bool:
	return art == E.UMDREHEN

func _merkt(was: String) -> bool:
	return bool(Spiel.stand.groesster.get(was, false))

func _zahl(was: String) -> float:
	return float(Schlafzimmer.zahlen(Spiel.bal)[was])

func _block(was: String) -> Dictionary:
	return Schlafzimmer.zahlen(Spiel.bal)[was]

func _am_boden(p: Vector2) -> Vector3:
	return Vector3(p.x, -welt.schichtwelt.thema.tiefe, p.y)

func _nah(p: Vector3, r: float) -> bool:
	return welt.ich.ort.distance_to(p) < r

## Kein anderes Ereignis im ganzen Nabel und nicht im Durchbruch
func _frei() -> bool:
	return welt.schichtwelt.ruhig() and not welt.traeume.laeuft() and not welt.kitzel.lacht() and not welt.anfall.laeuft and not Spiel.ist_bereit() and not Spiel.stand.unten_offen()

func _process(dt: float) -> void:
	uhr += dt
	_seit_wecker += dt
	dreht_in = maxf(0.0, dreht_in - dt)
	_blume_zeigen(dt)
	_wecker_zeigen()
	_umzug(dt)
	_rufen(dt)
	if Spiel.bin_gastgeber() and Spiel.laeuft and not Spiel.stand.unten_offen():
		if Spiel.frei("wecker"):
			wecker_in -= dt
		if art == E.NICHTS and _frei():
			_auswaehlen()
	match art:
		E.POSTKARTE: _segeln()
		E.TELEFON: _klingeln(dt)
		E.WECKER: _rasseln()
		E.UMDREHEN: _kippen(dt)

func _auswaehlen() -> void:
	var da := Spiel.stand.anteil(Spiel.bal) * float(Spiel.bal.schicht(17)["durchbruch_anteil"]) # die Vorlage zählt in Anteilen der ganzen Schicht
	if not _merkt("postkarte") and da >= _zahl("postkarte_ab"):
		_starten.rpc(E.POSTKARTE, Vector3.ZERO)
	elif not _merkt("telefon") and da >= _zahl("anruf_ab"):
		_starten.rpc(E.TELEFON, Vector3.ZERO)
	elif not _merkt("blume") and da >= SCHRUBBI_AB:
		_gegossen.rpc(true)
	elif wecker_in <= 0.0 and Spiel.frei("wecker"):
		_starten.rpc(E.WECKER, Vector3.ZERO)

@rpc("authority", "call_local", "reliable")
func _starten(was: E, wohin: Vector3) -> void:
	art = was
	uhr = 0.0
	match was:
		E.POSTKARTE:
			_karte_bauen()
			Klang.spiele_flach("postkarte_segelt", 1.0, 0.8)
			welt.hinweis.emit("Da segelt etwas durch die Lücke im Himmel …")
		E.TELEFON:
			_klingel = 0.0
			_gehoben = 0.0
			_abgehoben = -1.0
			welt.hinweis.emit("Das Telefon klingelt. In einem leeren Haus.")
		E.WECKER:
			wecker_in = float(_block("wecker")["alle_s"])
			_seit_wecker = 0.0
			Klang.spiele("wecker_brunos", _am_boden(WECKER) + Vector3.UP)
			(welt.schichtwelt.brocken as Moebel).huepfen(float(_block("wecker")["dauer_s"]))
		E.UMDREHEN:
			seite = wohin
			dreht_in = float(_block("umdrehen")["pause_s"])
			Klang.spiele_flach("riese3_grunzt_%d" % (randi() % 3))
			Klang.spiele_flach("riese3_dreht", 1.0, 0.9)
			welt.einblendung.emit("Umdrehen!", "Er grunzt und dreht sich ein Stück. Alles rutscht mit.")

func _vorbei() -> void:
	art = E.NICHTS
	uhr = 0.0

# ---------- Tasten ----------

func aufforderung() -> String:
	if art == E.TELEFON and _abgehoben < 0.0 and _nah(_am_boden(TELEFON), 3.4):
		return "E halten: Abheben  %d %%" % int(100.0 * _gehoben / HEBT_S) if _heben.size() >= _noetig() else "E halten: Der Hörer ist schwer. Zu zweit geht es."
	if _giessbar():
		return "E: Die Blume gießen"
	if art == E.NICHTS and _wecker_stellbar():
		return "E: Brunos Wecker stellen"
	return ""

func benutzen(neu: bool) -> bool:
	if art == E.TELEFON and _abgehoben < 0.0 and _nah(_am_boden(TELEFON), 3.4):
		_hebt.rpc()
		return true
	if neu and _giessbar():
		_giessen.rpc_id(1)
		return true
	if neu and art == E.NICHTS and _wecker_stellbar():
		_wecker_stellen.rpc_id(1)
		return true
	return false

# ---------- Postkarte ----------

func _karte_bauen() -> void:
	if _karte:
		return
	var P := RockoPlatzhalter
	_karte = Node3D.new()
	add_child(_karte)
	P.teil(_karte, P.kasten(5.0, 0.05, 3.5), "Papier")
	P.teil(_karte, P.kasten(4.6, 0.02, 1.35), "Himmel", Vector3(0, -0.03, -0.85))   # vorne: Himmel, Meer, Strand, Palme
	P.teil(_karte, P.kasten(4.6, 0.02, 0.9), "Petrol", Vector3(0, -0.03, 0.27))
	P.teil(_karte, P.kasten(4.6, 0.02, 0.9), "Senf", Vector3(0, -0.03, 1.15))
	P.teil(_karte, P.kasten(0.16, 0.02, 1.6), "HolzDunkel", Vector3(1.2, -0.045, 0.3), Vector3(0, 0.12, 0))
	for k in 5:
		P.teil(_karte, P.kugel(0.5), "Blatt", Vector3(1.1, -0.045, -0.55) + Vector3(cos(k * 1.25), 0, sin(k * 1.25)) * 0.42, Vector3(0, -k * 1.25, 0), Vector3(0.95, 0.03, 0.22))
	P.teil(_karte, P.kasten(0.03, 0.01, 2.9), "Staub", Vector3(0.45, 0.03, 0))
	P.teil(_karte, P.kasten(0.75, 0.01, 0.9), "Koralle", Vector3(1.85, 0.03, -1.1))
	var l := Zimmer.schrift("Wetter schön. Lena hat Sonnenbrand.\nHabt ihr die Blume gegossen?\n\nB.", 2.6, 40, Color("26364f"))
	l.rotation.x = -PI * 0.5
	l.position = Vector3(-1.05, 0.04, 0)
	_karte.add_child(l)
	_karte_legen(1.0)

func _karte_legen(t: float) -> void:
	var o := Vector3(KARTE_LIEGT.x, -welt.schichtwelt.thema.tiefe + KARTE_LIEGT.y, KARTE_LIEGT.z)
	var hoch := 46.0 * pow(1.0 - t, 1.25)
	var weit := 5.0 * (1.0 - t)
	_karte.position = o + Vector3(sin(t * 17.0) * weit, hoch, cos(t * 11.0) * weit * 0.6)
	_karte.rotation = Vector3(0.55 * sin(t * 22.0) * (1.0 - t), 0.25 + (1.0 - t) * 4.0, 0.6 * cos(t * 17.0) * (1.0 - t))

func _segeln() -> void:
	_karte_legen(clampf(uhr / KARTE_S, 0.0, 1.0))
	if uhr >= KARTE_S:
		welt.effekte.zeigen("staub", _karte.position)
		Klang.spiele("falten_0", _karte.position, 1.5, 0.5)
		welt.einblendung.emit("Eine Postkarte von Bruno", "„Wetter schön. Lena hat Sonnenbrand. Habt ihr die Blume gegossen? B.“")
		_vorbei()
		if Spiel.bin_gastgeber():
			Spiel.groesster_merken("postkarte", true)

# ---------- Blume ----------

func _blumenort() -> Vector3:
	return Schlafraum.FENSTERBANK + Vector3.DOWN * welt.schichtwelt.thema.tiefe

func _giessbar() -> bool:
	return _blume != null and _blume.visible and not _merkt("blume") and _merkt("postkarte") and Vector2(welt.ich.ort.x - _blumenort().x, welt.ich.ort.z - _blumenort().z).length() < 3.6 and welt.ich.im_nabel()

@rpc("any_peer", "call_local", "reliable")
func _giessen() -> void:
	if Spiel.bin_gastgeber() and not _merkt("blume"):
		_gegossen.rpc(false)

@rpc("authority", "call_local", "reliable")
func _gegossen(schrubbi: bool) -> void:
	Spiel.stand.groesster["blume"] = true
	Klang.spiele("schlamm_schritt", _blumenort(), 1.7, 0.6)
	welt.effekte.zeigen("schweiss", _blumenort() + Vector3.UP * 1.4)
	welt.effekte.zeigen("bluete", _blumenort() + Vector3.UP * 1.6)
	welt.hinweis.emit("Schrubbi hat die Blume gegossen. Einer muss ja dran denken." if schrubbi else "Gluck, gluck. Die Blume richtet sich auf. Da ist ja eine Knospe!")

func _blume_zeigen(dt: float) -> void:
	if _blume == null:
		return
	_auf = move_toward(_auf, 1.0 if _merkt("blume") else 0.0, dt * 0.35)
	_blume.position = _blumenort()
	Zimmerblume.stellen(_blume, smoothstep(0.0, 1.0, _auf), welt.schichtwelt.zimmer.auszug.bluete(), uhr)

## Der Auszug trägt sie hinaus.
func blume_nehmen() -> Node3D:
	var b := _blume
	_blume = null
	return b

# ---------- Telefon ----------

func _telefon_bauen() -> Node3D:
	var P := RockoPlatzhalter
	var n := Node3D.new()
	P.teil(n, P.kasten(2.2, 0.35, 1.8), "Petrol", Vector3(0, 0.18, 0))
	P.teil(n, P.kasten(1.7, 0.75, 1.3), "Petrol", Vector3(0, 0.6, -0.12), Vector3(0.22, 0, 0))
	P.teil(n, P.rolle(0.58, 0.58, 0.1, 28), "Creme", Vector3(0, 0.82, 0.42), Vector3(1.05, 0, 0))
	for k in 10:
		var a := k * TAU / 12.0 + 0.4
		P.teil(n, P.rolle(0.085, 0.085, 0.04, 12), "Kohle", Vector3(0, 0.82, 0.42) + Basis(Vector3.RIGHT, 1.05) * Vector3(cos(a) * 0.4, 0.06, sin(a) * 0.4), Vector3(1.05, 0, 0))
	var h := Node3D.new()
	h.name = "Hoerer"
	h.position = Vector3(0, 1.22, -0.2)
	n.add_child(h)
	P.teil(h, P.rolle(0.15, 0.15, 1.7, 16), "Petrol", Vector3(0, 0.1, 0), Vector3(0, 0, PI * 0.5))
	for s: float in [-1.0, 1.0]:
		P.teil(h, P.rolle(0.34, 0.24, 0.34, 20), "Petrol", Vector3(0.9 * s, -0.04, 0))
	return n

func _noetig() -> int:
	return 2 if welt.spieler.size() >= 2 else 1

@rpc("any_peer", "call_local", "unreliable_ordered")
func _hebt() -> void:
	_heben[welt._absender()] = 0.4

func _klingeln(dt: float) -> void:
	var o := _am_boden(TELEFON)
	var h := _telefon.get_node("Hoerer") as Node3D
	if _abgehoben >= 0.0:
		var vor := _abgehoben
		_abgehoben += dt
		h.position = Vector3(0, 1.22 + 0.7 * smoothstep(0.0, 0.5, _abgehoben) + 0.04 * sin(_abgehoben * 2.0), 0.25 * smoothstep(0.0, 0.5, _abgehoben))
		for b: Array in BAND:
			if vor < b[0] and _abgehoben >= b[0]:
				welt.hinweis.emit(b[1])
		if _abgehoben > 15.0:
			h.position = Vector3(0, 1.22, -0.2)
			Klang.spiele("telefon_tutet", o, 1.0, 0.5)
			if _helfer:
				_helfer.queue_free()
				_helfer = null
			_vorbei()
			if Spiel.bin_gastgeber():
				Spiel.groesster_merken("telefon", true)
		return
	_klingel -= dt
	if _klingel <= 0.0:
		_klingel = 4.0
		Klang.spiele("telefon_klingelt", o + Vector3.UP, 1.0, 1.0)
	var schuettelt := _klingel > 2.2
	h.rotation.z = 0.05 * sin(uhr * 60.0) if schuettelt else 0.0
	if _noetig() == 1 and _helfer == null and _nah(o, 6.0): # allein hilft eine Milbe
		_helfer = Moorereignisse.tanzmilbe(false)
		_helfer.scale = Vector3.ONE * 1.3
		add_child(_helfer)
		_helfer.position = o + Vector3(1.7, 0, 0.3)
		Klang.spiele("milben_hey", o, 1.2, 0.5)
	for wer: int in _heben.keys():
		_heben[wer] -= dt
		if _heben[wer] <= 0.0:
			_heben.erase(wer)
	_gehoben = maxf(0.0, _gehoben + (dt if _heben.size() >= _noetig() else -dt))
	h.position.y = 1.22 + 0.25 * _gehoben
	if Spiel.bin_gastgeber() and (_gehoben >= HEBT_S or uhr > KLINGELT_S):
		_abheben.rpc()

@rpc("authority", "call_local", "reliable")
func _abheben() -> void:
	if _abgehoben < 0.0:
		_abgehoben = 0.0
		Klang.spiele("bruno_anrufbeantworter", _am_boden(TELEFON) + Vector3.UP, 1.0, 1.3)

# ---------- Wecker ----------

func _wecker_bauen() -> Node3D:
	var P := RockoPlatzhalter
	var n := Node3D.new()
	P.teil(n, P.rolle(0.95, 0.95, 0.6, 32), "Koralle", Vector3(0, 1.12, 0), Vector3(PI * 0.5, 0, 0))
	P.teil(n, P.rolle(0.82, 0.82, 0.05, 32), "Weiss", Vector3(0, 1.12, 0.30), Vector3(PI * 0.5, 0, 0))
	P.teil(n, P.reif(0.86, 0.06), "Messing", Vector3(0, 1.12, 0.32), Vector3(PI * 0.5, 0, 0))
	for k in 12:
		var a := k * TAU / 12.0
		P.teil(n, P.kasten(0.05, 0.14 if k % 3 == 0 else 0.07, 0.03), "Kohle", Vector3(sin(a) * 0.68, 1.12 + cos(a) * 0.68, 0.34), Vector3(0, 0, -a))
	P.teil(n, P.kasten(0.07, 0.40, 0.03), "Kohle", Vector3(-0.13, 1.25, 0.36), Vector3(0, 0, 0.8), Vector3.ONE, "Stunde")
	P.teil(n, P.kasten(0.05, 0.58, 0.03), "Kohle", Vector3(0.02, 1.40, 0.38), Vector3(0, 0, -0.05), Vector3.ONE, "Minute")
	for s: float in [-1.0, 1.0]:
		P.teil(n, P.kugel(0.36), "Messing", Vector3(0.52 * s, 1.98, 0), Vector3(0, 0, -0.5 * s), Vector3(1, 0.62, 1))
		P.teil(n, P.rolle(0.05, 0.08, 0.5, 10), "Messing", Vector3(0.55 * s, 0.24, 0), Vector3(0, 0, 0.45 * s))
	P.teil(n, P.kasten(0.10, 0.34, 0.10), "Stahl", Vector3(0, 2.18, 0), Vector3.ZERO, Vector3.ONE, "Hammer")
	return n

func _wecker_stellbar() -> bool:
	return Spiel.frei("wecker") and _wecker.visible and _seit_wecker > WECKER_WARTET and _nah(_am_boden(WECKER), 3.0)

@rpc("any_peer", "call_local", "reliable")
func _wecker_stellen() -> void:
	if Spiel.bin_gastgeber() and Spiel.frei("wecker") and _seit_wecker > WECKER_WARTET and _frei():
		_starten.rpc(E.WECKER, Vector3.ZERO)

func _wecker_zeigen() -> void:
	var raum := welt.schichtwelt.zimmer.raum
	_telefon.visible = raum.visible
	_wecker.visible = raum.visible
	_telefon.position = _am_boden(TELEFON)
	var h := absf(sin(uhr * 15.0)) * 0.35 if art == E.WECKER else 0.0
	_wecker.position = _am_boden(WECKER) + Vector3.UP * h
	_wecker.rotation = Vector3(0, 2.3 + (0.12 * sin(uhr * 31.0) if h > 0.0 else 0.0), 0)
	(_wecker.get_node("Hammer") as Node3D).rotation.z = 0.6 * sin(uhr * 50.0) if art == E.WECKER else 0.0

func _rasseln() -> void:
	var lang := float(_block("wecker")["dauer_s"])
	if fmod(uhr, 0.5) < get_process_delta_time():
		var l := (welt.schichtwelt.brocken as Moebel).liste
		var b := l[randi() % l.size()]
		if b.frei:
			welt.effekte.zeigen("staub", Vector3(b.x, b.y + 0.2, b.z))
			Klang.spiele("moebel_knarrt_%d" % (randi() % 4), Vector3(b.x, b.y, b.z), 1.2, 0.5)
	if Spiel.bin_gastgeber():
		(welt.schichtwelt.brocken as Moebel).anreissen(WECKER_BRUCH * clampf(uhr / lang, 0.0, 1.0))
	if uhr >= lang:
		_vorbei()

# ---------- Umdrehen ----------

## C lange halten
func _rufen(dt: float) -> void:
	var ich := welt.ich
	_halten = _halten + dt if ich.steuerung.blasen and rufbar() else 0.0
	if _halten >= RUFEN_S:
		_halten = 0.0
		var b := ich.blick()
		_gerufen.rpc_id(1, Vector3(b.x, 0, b.z).normalized())

func rufbar() -> bool:
	return Spiel.frei("schlafwandler") and dreht_in <= 0.0 and art == E.NICHTS and welt.ich.im_nabel() and not Spiel.ist_bereit() and not Spiel.stand.unten_offen()

@rpc("any_peer", "call_local", "reliable")
func _gerufen(wohin: Vector3) -> void:
	if Spiel.bin_gastgeber() and dreht_in <= 0.0 and wohin.is_finite() and wohin.length() > 0.5 and _frei():
		_starten.rpc(E.UMDREHEN, wohin.normalized())

func _kippen(dt: float) -> void:
	var grad := Schlafzimmer.neigung(Spiel.bal, uhr, not Einstellungen.hole("wackeln"))
	var ich := welt.ich
	var rechts := Vector3(cos(ich.gier), 0, -sin(ich.gier))
	var vorn := Vector3(-sin(ich.gier), 0, -cos(ich.gier))
	var drin := float(ich.im_nabel())
	ich.schunkeln = deg_to_rad(grad) * rechts.dot(seite) * drin
	ich.kippen = deg_to_rad(grad) * vorn.dot(seite) * drin
	var stark := Schlafzimmer.neigung(Spiel.bal, uhr, false) / float(_block("umdrehen")["grad"])
	_rutsch -= dt
	if _rutsch <= 0.0:
		_rutsch = 0.2
		var feld := welt.fusselfeld
		for i: int in feld.im_kegel(Vector3(0, -welt.schichtwelt.thema.tiefe, 0), Vector3.UP, 18.0, -1.0).slice(0, 260):
			feld.zupfen(i, seite * maxf(0.0, 5.5 * stark - feld.tempo_von(i).dot(seite)))
		for b in (welt.schichtwelt.brocken as Moebel).liste:
			if b.frei:
				b.neig.stoss(seite * (1.6 if b.arbeit > 0.0 else 0.5) * stark)
	if uhr >= float(_block("umdrehen")["dauer_s"]):
		ich.schunkeln = 0.0
		ich.kippen = 0.0
		_vorbei()

# ---------- Milbenumzug ----------

func _umzug(dt: float) -> void:
	var an := Spiel.frei("milbenumzug") and not Spiel.stand.unten_offen()
	if an and _traeger.is_empty():
		for k in TRAEGER:
			_traeger.append([_traeger_bauen(k), Vector3.ZERO, Vector3.ZERO, 1.0 + k * 0.2, k])
	for a: Array in _traeger:
		var m: Node3D = a[0]
		m.visible = an
		if not an:
			continue
		if a[3] >= 1.0: # neue Tour: ein Karton von einem Möbel zum Eingang
			var l := (welt.schichtwelt.brocken as Moebel).liste
			var b := l[randi() % l.size()]
			var w := randf_range(-0.5, 0.5)
			a[1] = Vector3(b.x, 0, b.z)
			a[2] = Vector3(sin(w) * 14.5, 0, cos(w) * 14.5)
			a[3] = 0.0
		var hin: Vector3 = a[2] - a[1]
		a[3] += dt * 2.3 / maxf(hin.length(), 1.0)
		var o: Vector3 = a[1] + hin * a[3]
		o = welt.schichtwelt.zimmer.raum.hindernis_weg(o + Vector3.UP * -welt.schichtwelt.thema.tiefe, 0.5)
		o.y = welt.gelaende.hoehe(o.x, o.z) + welt.gelaende.versatz(o.x, o.z)
		m.position = o
		m.rotation.y = atan2(hin.x, hin.z)

func _traeger_bauen(k: int) -> Node3D:
	var P := RockoPlatzhalter
	var m := Modelle.laden("milbe_mittel")
	for n: String in ["Hut_*", "Koffer", "Klammer", "Zunge", "Traegt"]:
		for h: Node3D in m.find_children(n, "Node3D", true, false):
			h.visible = false
	var ap: AnimationPlayer = m.find_child("AnimationPlayer", true, false)
	ap.get_animation("tragen").loop_mode = Animation.LOOP_LINEAR
	ap.play("tragen")
	ap.advance(k * 0.17)
	var halter := Node3D.new()
	halter.add_child(m)
	m.scale = Vector3.ONE * 1.2
	var g := 0.85 + 0.2 * (k % 3)
	P.teil(halter, P.kasten(g, g * 0.75, g * 0.8), "Pappe", Vector3(0, 1.25 + g * 0.37, 0.1))
	P.teil(halter, P.kasten(0.12, g * 0.76, g * 0.81), "Klebeband", Vector3(0, 1.26 + g * 0.37, 0.1))
	for s: float in [-1.0, 1.0]:
		var l := Zimmer.schrift(KARTONS[k % KARTONS.size()], g * 0.9, 24)
		l.position = Vector3((g * 0.5 + 0.01) * s, 1.27 + g * 0.37, 0.1)
		l.rotation.y = PI * 0.5 * s
		halter.add_child(l)
	add_child(halter)
	return halter

func _exit_tree() -> void:
	if welt and welt.ich:
		welt.ich.kippen = 0.0
		welt.ich.schunkeln = 0.0
