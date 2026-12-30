class_name Graben
extends Node3D
## Schicht 14: der Boxengraben. Alles Lose hüpft auf jeden Schlag, die befreiten Boxen schieben es zum Trichter, und mit jeder Stufe
## kommt ein Instrument dazu. Türme: boxentuerme.gd, Bühne und Licht: grabenbuehne.gd, Ereignisse und Ende in den Teilen darunter.

const NR := 14
const KNABBERN := 0.4                 # so viel von dem, was Helfer schaffen, holen sie von den Türmen statt vom Boden
const DECKE_HOECHSTENS := 260         # so viele Teile der Oberfläche rückt ein Schlag weiter
const FELD_ALLE_S := 1.0
const ANKUNFT_S := 5.0
const HUEPFT := [1.0, 1.15, 0.85, 0.42, 0.5] # Kabelsalat hüpft wie ein müder Tintenfisch

var welt: Welt
var tuerme: Boxentuerme
var buehne := Grabenbuehne.new()
var ereignisse := Grabenereignisse.new()
var aufelf := AufElf.new()
var feld := PackedVector2Array()
var stufe := 1
var bewegt := 0                       # so viele lose Teile hat der letzte Schlag geschoben, nur zum Messen
var _feld_uhr := 0.0
var _feld_von := ""                   # wofür das Feld gerechnet ist
var _knabber := 0.0
var _knabbert := -1
var _dran := 0                        # reihum, falls mehr herumliegt, als ein Schlag bewegt
var _schub: Array = []                # [Teil, Kennung, Weg je Schritt x, z]
var _schritte := 0
var _landet := -1
var _ankunft := 0.0                   # so lange zieht es einen beim ersten Fall noch an den schönsten Platz
var _selbst := false

func aufbauen(w: Welt, d: Dictionary) -> void:
	welt = w
	name = "Graben"
	tuerme = w.schichtwelt.brocken as Boxentuerme
	add_child(buehne)
	buehne.aufbauen(w, self)
	add_child(ereignisse)
	ereignisse.aufbauen(w, self, d.get("ereignisse", {}))
	add_child(aufelf)
	aufelf.aufbauen(w, self, d.get("aufelf", {}))
	Klang.takt.geschlagen.connect(_schlag)

## Alle fallen durch das Loch von Schicht 13. Ein sanfter Zug bringt jeden dorthin, wo er als Erstes in die Schlucht schaut.
func ankommen() -> void:
	if welt.ich.im_nabel() and not welt.ich.sitzt and welt.ich.ort.y > Boxengraben.BUEHNE:
		_ankunft = ANKUNFT_S

func kommt_an() -> bool:
	return _ankunft > 0.0

func _einschweben(dt: float) -> void:
	var ich := welt.ich
	_ankunft -= dt
	if not ich.im_nabel() or ich.am_boden or ich.sitzt or ich.gebunden:
		_ankunft = 0.0
		return
	var zug := 1.0 - exp(-dt * 3.0)
	var neben := Boxengraben.LANDUNG + Vector2(1.1 * (welt.spieler.keys().find(ich.id) % 4), 0.0) # zu viert nebeneinander
	ich.ort.x = lerpf(ich.ort.x, neben.x, zug)
	ich.ort.z = lerpf(ich.ort.z, neben.y, zug)
	ich.tempo.x *= 1.0 - zug
	ich.tempo.z *= 1.0 - zug
	if ich.steuerung.dreh.length() > 0.002: # wer selbst schauen will, darf
		_selbst = true
	if not _selbst:
		ich.gier = lerp_angle(ich.gier, 0.0, zug)
		ich.nick = lerpf(ich.nick, -0.12, zug)

func packen() -> Dictionary:
	return {"ereignisse": ereignisse.packen(), "aufelf": aufelf.packen()}

## Für einen Mitspieler, der gerade dazukommt: Wo jeder Turm steht und wie weit sein Mantel ist
func welt_packen() -> Dictionary:
	return {"tuerme": tuerme.packen(), "ereignisse": ereignisse.packen(), "aufelf": aufelf.welt_packen()}

func welt_auspacken(d: Dictionary) -> void:
	ereignisse.auspacken(d["ereignisse"])
	aufelf.auspacken(d["aufelf"])

func laeuft() -> bool:
	return ereignisse.laeuft() or aufelf.laeuft()

## Kein Ton, kein Hüpfen: Stromausfall und die Stille vor dem großen Schlag
func still() -> bool:
	return ereignisse.dunkel() or aufelf.still()

static func zahlen() -> Dictionary:
	return Boxengraben.zahlen(Spiel.bal)

func anteil() -> float:
	return clampf(Spiel.stand.anteil(Spiel.bal), 0.0, 1.0)

func aufforderung(ich: Spieler) -> String:
	var t := aufelf.aufforderung(ich)
	return t if t != "" else ereignisse.aufforderung(ich)

func benutzen(st: Steuerung) -> bool:
	return aufelf.benutzen(st) or ereignisse.benutzen(st)

# ---------- Wo man stehen kann ----------

## Bühne, Tribüne und Rampe haben scharfe Kanten, dafür ist das Raster der Masse zu grob.
func standhoehe(x: float, z: float) -> float:
	if x * x + z * z > 310.0 or aufelf.offen() and absf(x) < Boxengraben.HALB:
		return -INF
	return Boxengraben.grund(x, z) if not Boxengraben.in_schlucht(x, z) or Boxengraben.auf_rampe(x, z) else -INF

## Unterhalb der Kante hält einen die Bühnenwand auf, gegenüber das Gitter, bis man darüberspringt.
func hindernis_weg(p: Vector3, r: float) -> Vector3:
	if absf(p.z) > 17.5 or p.y < -80.0 or p.y > Boxengraben.BUEHNE + 6.0:
		return p
	if p.y < Boxengraben.BUEHNE - 0.45 and p.x < -Boxengraben.HALB + r and p.x > -Boxengraben.HALB - 1.5:
		p.x = -Boxengraben.HALB + r
	if p.y < Boxengraben.TRIBUENE - 0.45 and p.x > Boxengraben.HALB - r:
		p.x = Boxengraben.HALB - r
	var g := Grabenbau.GITTER_X
	if p.y < Boxengraben.TRIBUENE + 0.85 and p.x > g.x - r and p.x < g.y + r:
		p.x = g.x - r if p.x < (g.x + g.y) * 0.5 else g.y + r
	return aufelf.hindernis_weg(ereignisse.hindernis_weg(p, r), r)

# ---------- Musik ----------

## Zehn Spuren, je Stufe eine dazu. stark = wie nah man dran ist
func spuren(stark: float) -> Array:
	var l := []
	for k in 10:
		l.append(stark if k < stufe and not still() else 0.0)
	return l

# ---------- Türme ----------

@rpc("authority", "call_local", "reliable")
func turm_frei(k: int, platz: int) -> void:
	if k >= 0 and k < tuerme.tuerme.size():
		tuerme.umziehen(k, platz)

@rpc("authority", "call_remote", "unreliable")
func mantel_stand(ks: PackedInt32Array, werte: PackedFloat32Array) -> void:
	tuerme.stand_setzen(ks, werte)

## Was Roboter und Milben schaffen, bürsten sie zum Teil von den Türmen. Gibt zurück, wie viele Flocken deshalb nicht vom Boden kommen.
func helfer_trug(stuecke: float) -> float:
	if aufelf.laeuft():
		return 0.0
	if _knabbert < 0 or not tuerme.liste[_knabbert].frei:
		_knabbert = -1
		for k in tuerme.liste.size():
			if tuerme.liste[k].frei and (_knabbert < 0 or tuerme.liste[k].arbeit > tuerme.liste[_knabbert].arbeit):
				_knabbert = k
	if _knabbert < 0:
		return 0.0
	var teil := stuecke * KNABBERN
	# der Mantel wird dünner, ohne dass etwas herunterfällt: Die Milben tragen es gleich weg
	var b := tuerme.liste[_knabbert]
	_knabber += teil
	var je := tuerme.voll / Boxengraben.SCHUEBE
	if _knabber >= je:
		_knabber -= je
		b.arbeit = minf(1.0, b.arbeit + 1.0 / Boxengraben.SCHUEBE)
		_abgebuerstet.rpc(_knabbert, b.arbeit)
	return teil

@rpc("authority", "call_local", "reliable")
func _abgebuerstet(k: int, arbeit: float) -> void:
	if k < 0 or k >= tuerme.liste.size():
		return
	var b := tuerme.liste[k]
	b.arbeit = arbeit
	b.rest = tuerme.voll * (1.0 - Boxengraben.geloest(arbeit))
	b.schuebe = int(Boxengraben.geloest(arbeit) * Boxengraben.SCHUEBE)
	tuerme.tuerme[k].beult = 0.6
	welt.effekte.zeigen("staub", tuerme.ort(k))
	if Spiel.bin_gastgeber() and arbeit >= 1.0 and tuerme.tuerme[k].wo == Boxentuerme.W.GRABEN:
		b.rest = 0.0
		turm_frei.rpc(k, tuerme._platz_fuer(k))

## Basssprung: Die Box unter den Füßen schlägt durch, das sehen und hören alle.
func abheben_melden(o: Vector3) -> void:
	_abgehoben.rpc(o)

@rpc("any_peer", "call_local", "unreliable")
func _abgehoben(o: Vector3) -> void:
	var k := tuerme.box_unter(o) if o.is_finite() else -1
	if k >= 0:
		tuerme.tuerme[k].wackelt = 1.0
		Klang.spiele("box_sprung", o)
		welt.effekte.zeigen("staubrolle", o)

# ---------- Jeder Schlag ----------

func trichter_orte() -> Array[Vector2]:
	var l: Array[Vector2] = []
	for k in range(1, welt.fusselfeld.trichter.size()):
		var t := welt.fusselfeld.trichter[k]
		l.append(Vector2(t.x, t.z))
	return l

func _feld_pruefen(dt: float) -> void:
	_feld_uhr -= dt
	if _feld_uhr > 0.0:
		return
	_feld_uhr = FELD_ALLE_S
	var t := trichter_orte()
	var wofuer := "%d %s" % [tuerme.spielend(), t]
	if wofuer != _feld_von:
		_feld_von = wofuer
		feld = Boxengraben.schubfeld(Spiel.bal, tuerme.spielende_orte(), t, welt.fusselfeld.trichter_radius)

func _schlag(nr: int) -> void:
	if still():
		return
	tuerme.geschlagen()
	buehne.geschlagen(nr)
	var nah := clampf(1.0 - absf(welt.ich.ort.y - welt.gelaende.hoehe(welt.ich.ort.x, welt.ich.ort.z)) / 8.0, 0.0, 1.0) if welt.ich.im_nabel() else 0.0
	if nah > 0.0:
		_landet = nr
	_schieben(nr)

## Sucht die Teile aus, die dieser Bass weiterrückt. Bewegt werden sie in drei Schritten, solange sie in der Luft sind.
func _schieben(nr: int) -> void:
	_schub.clear()
	bewegt = 0
	if tuerme.spielend() == 0 or feld.is_empty():
		return
	var ff := welt.fusselfeld
	for q in Fusselfeld.MAX:
		if _schub.size() >= Boxengraben.RUTSCHT_HOECHSTENS:
			_dran = (_dran + q) % Fusselfeld.MAX
			break
		var i := (_dran + q) % Fusselfeld.MAX
		if ff._z[i] != Fusselfeld.Z.LIEGT:
			continue
		var o := ff._ort[i]
		if o.y > Boxengraben.BUEHNE + 3.0 or not Boxengraben.in_schlucht(o.x, o.z):
			continue
		var weg := Boxengraben.feld_bei(feld, o.x, o.z)
		if weg != Vector2.ZERO:
			_schub.append([i, ff._schl[i], weg / 3.0])
	bewegt = _schub.size()
	_schritte = 3
	_decke_rueckt(nr)

func _schub_schritt() -> void:
	var ff := welt.fusselfeld
	var t := trichter_orte()
	for a: Array in _schub:
		var i: int = a[0]
		if ff._schl[i] != a[1] or ff._z[i] != Fusselfeld.Z.LIEGT:
			continue
		var o := ff._ort[i]
		var p := Boxengraben.ruecken(Vector2(o.x, o.z), a[2], t, ff.trichter_radius)
		var neu := Vector3(p.x, 0, p.y)
		if tuerme.im_weg(Vector3(p.x, o.y, p.y), 0.1):
			continue
		neu.y = welt.gelaende.ablage(neu) + ff._groesse[i] * 0.42
		if neu.y < o.y - 0.3: # über eine Kante fällt es lieber selbst
			neu.y = o.y
		ff.versetzen(i, neu)

## Auch was auf dem Staub liegt, wandert mit, und der Staub darunter ein wenig.
func _decke_rueckt(nr: int) -> void:
	var sw := welt.schichtwelt
	var d := sw.decke
	var n := d.heim.size()
	var geschoben := 0
	for q in mini(n, DECKE_HOECHSTENS * 3):
		var p := (nr * 389 + q) % n
		var i := d.teil[p]
		if i < 0 or geschoben >= DECKE_HOECHSTENS:
			continue
		var weg := Boxengraben.feld_bei(feld, d.heim[p].x, d.heim[p].y)
		if weg != Vector2.ZERO:
			d.schieben(i, weg)
			geschoben += 1
	var z := RandomNumberGenerator.new()
	z.seed = nr # bei allen gleich
	for q in 5:
		var p := Vector2(z.randf_range(-6.0, 6.0), z.randf_range(-14.0, 14.0))
		var weg := Boxengraben.feld_bei(feld, p.x, p.y)
		if weg != Vector2.ZERO:
			sw.masse.schuetten(p.x + weg.x * 4.0, p.y + weg.y * 4.0, sw.masse.nehmen(p.x, p.y, 1.2, 1.2), 1.2)

func _process(dt: float) -> void:
	var neu := Boxengraben.stufe(anteil())
	if neu != stufe:
		stufe = neu
		buehne.stufe_zeigen(stufe)
	_feld_pruefen(dt)
	_huepfen()
	if _ankunft > 0.0:
		_einschweben(dt)

func _huepfen() -> void:
	if welt.kitzel.schweben > 0.0: # im Kitzelrausch schwebt ohnehin alles
		return
	var t := Klang.takt
	var hoch := float(zahlen()["huepfen"]["hoehe_m"]) if t.laeuft() and not still() else 0.0
	var h := PackedFloat32Array()
	for f in Fusselfeld.FORMEN:
		h.append(hoch * HUEPFT[f] * Boxengraben.huepfer(Spiel.bal, t.phase(), t.schlag_s(), fmod(f * 0.618, 1.0)))
	welt.fusselfeld.huepfen(NR, h)
	if _schritte > 0 and t.phase() * t.schlag_s() > (4 - _schritte) * 0.09:
		_schritte -= 1
		_schub_schritt()
	if _landet >= 0 and t.phase() * t.schlag_s() > float(zahlen()["huepfen"]["dauer_s"]) * 0.8:
		Klang.spiele("kram_huepft_%d" % (_landet % 4), welt.ich.ort, 1.0, 0.45)
		if _landet % 4 == 2:
			Klang.spiele("kabel_schlabbert_%d" % (_landet % 3), welt.ich.ort, 1.0, 0.3)
		_landet = -1

func _exit_tree() -> void:
	welt.fusselfeld.huepfen(NR, PackedFloat32Array([0, 0, 0, 0, 0]))
