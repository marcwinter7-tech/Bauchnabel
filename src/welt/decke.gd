class_name Decke
extends Node
## Die sichtbaren Teile auf der Masse einer Schicht. Jeder Platz trägt ein Teil im Fusselfeld. Wird es eingesaugt,
## sinkt die Masse darunter und aus der Tiefe kommt das nächste nach. Rutscht der Hang, rutschen die Teile mit.
## Welches Teil auf einem Platz liegt, folgt aus Platznummer und Zähler: bei allen Mitspielern gleich, ohne Netzverkehr.

const KENNUNG := 1_000_000        # Kennungen der Decke: KENNUNG + Platz * 1000 + Zähler. Gastgeber beginnt bei 10 Mio.
const NACHKOMMEN_S := 0.22
const WACHSEN_S := 0.32
const SCHNEE := 0.72               # so viele Plätze tragen dann einen Klumpen
const HOECHSTENS := 420           # bewegte Teile je Bild

var welt: Welt
var masse: Masse
var thema: Thema
var heim := PackedVector2Array()
var zaehler := PackedInt32Array()
var teil := PackedInt32Array()    # Platz -> Teil im Fusselfeld oder -1

var _feld: Fusselfeld
var _platz_von: Dictionary = {}   # Teil -> Platz
var _bewegt: Dictionary = {}      # Teil -> [Tempo y, Wackeln, Alter]
var _leer: Array = []             # [Platz, Wartezeit]
var _wuerfel := RandomNumberGenerator.new()
var _flocke := 1.0
var _wert := 1.0
var _anteil_mittel := 0.0
var _gold := 0.0
var _kahl := 0.0                  # innerhalb davon wächst nichts mehr nach

func aufbauen(w: Welt, m: Masse, t: Thema) -> void:
	welt = w
	masse = m
	thema = t
	_feld = w.fusselfeld
	_feld.decke = self
	var l := Spiel.bal.schicht(t.nr)
	_flocke = Spiel.bal.flocke(t.nr)
	_wert = float(l["wert"])
	_anteil_mittel = float(l["brocken"][1]["anzahl"]) / (float(l["brocken"][0]["anzahl"]) + float(l["brocken"][1]["anzahl"]))
	_gold_lesen()
	Spiel.werte_geaendert.connect(_gold_lesen)
	# gleichmäßig verteilt, ohne dass man ein Muster sieht
	var schritt := 1.0 / sqrt(t.je_m2)
	_wuerfel.seed = 5000 + t.nr
	var n := int(Masse.rand / schritt)
	for j in range(-n, n + 1):
		for i in range(-n, n + 1):
			var p := Vector2(i + 0.5 * (j & 1), j * 0.92) * schritt + Vector2(_wuerfel.randf_range(-0.38, 0.38), _wuerfel.randf_range(-0.38, 0.38)) * schritt
			if p.length() < Masse.rand - 0.3:
				heim.append(p)
	zaehler.resize(heim.size())
	teil.resize(heim.size())
	teil.fill(-1)

func fuellen() -> void:
	for p in heim.size():
		if not _setzen(p, false):
			_leer.append([p, randf()])

func leeren() -> void:
	for p in teil.size():
		if teil[p] >= 0:
			_feld._entfernen(teil[p])
			teil[p] = -1
	_platz_von.clear(); _bewegt.clear(); _leer.clear()

func _gold_lesen() -> void:
	var g: Dictionary = Spiel.bal.roh["goldfussel"]
	_gold = Spiel.wert("gold_bonus") / (float(g["wert_mal"]) - 1.0) * maxf(1.0, Spiel.wert("gold_haeufig")) if Spiel.frei("goldfussel") else 0.0

## Gold kommt gerade öfter oder wieder normal oft (Goldnase, T-Shirt-Nacht): Die betroffenen Teile tauschen sofort die Farbe.
func gold_neu() -> void:
	var war := _gold
	_gold_lesen()
	for p in teil.size():
		if teil[p] < 0:
			continue
		_wuerfel.seed = p * 7919 + zaehler[p] * 104729 + thema.nr
		_wuerfel.randf()
		var x := _wuerfel.randf()
		if (x < war) != (x < _gold):
			_platz_von.erase(teil[p])
			_bewegt.erase(teil[p])
			_feld._entfernen(teil[p])
			teil[p] = -1
			_setzen(p, true)

## Der Traum vom Winter beginnt: Jeder zweite Platz bekommt sofort sein neues Teil.
func klumpen() -> void:
	for p in range(0, teil.size(), 2):
		if teil[p] < 0:
			continue
		_platz_von.erase(teil[p])
		_bewegt.erase(teil[p])
		_feld._entfernen(teil[p])
		teil[p] = -1
		if not _setzen(p, true):
			_leer.append([p, 0.5])

## Unter einem Kristall liegt kein Korn.
func _im_kristall(o: Vector2) -> bool:
	return (welt.schichtwelt.brocken as Kristalle).im_weg(Vector3(o.x, masse.hoehe(o.x, o.y), o.y), 0.0)

static func gehoert(kennung: int) -> bool:
	return kennung >= KENNUNG and kennung < 10_000_000

## Legt das nächste Teil auf einen Platz. false = hier ist nichts mehr.
func _setzen(p: int, wachsen: bool) -> bool:
	var o := heim[p]
	var dick := masse.dicke(o.x, o.y)
	if dick < (0.02 if thema.salz else 0.35) or thema.boxen and absf(o.x) > Boxengraben.RAND or o.length() < _kahl or thema.salz and _im_kristall(o):
		return false
	_wuerfel.seed = p * 7919 + zaehler[p] * 104729 + thema.nr
	var klumpt := Nachwirkung.hat(Spiel.stand, "zuckerguss")
	var schnee := welt.traeume.ist("schnee") or welt.traeume.ist("watteschnee") # im Traum vom Winter fällt fast alles in großen Klumpen an
	var mittel := _wuerfel.randf() < (SCHNEE if schnee else Nachwirkung.KLUMPT if klumpt else _anteil_mittel) and (dick > 1.4 or thema.salz)
	var gold := _wuerfel.randf() < _gold
	var g := _wuerfel.randf_range(thema.groesse_mittel.x, thema.groesse_mittel.y) if mittel else _wuerfel.randf_range(thema.groesse.x, thema.groesse.y)
	var menge := _flocke * (float(Spiel.bal.schicht(thema.nr)["brocken"][1]["flocken"]) if mittel else 1.0)
	if klumpt and mittel:
		menge *= Nachwirkung.KLUMPT_MAL
		g *= 1.26
	var wert := menge * _wert * (float(Spiel.bal.roh["goldfussel"]["wert_mal"]) if gold else 1.0)
	var farbe := Color(1.0, 0.62, 0.1) if gold else thema.farbe(_wuerfel)
	if welt.traeume.art in Wolken.WETTER and welt.traeume.ist(welt.traeume.art): # das gewählte Wetter: alle drei bringen im Schnitt gleich viel
		var mal := Wolken.wetter_mal(welt.traeume.art, p + zaehler[p])
		wert *= mal
		if mal > 1.5:
			farbe = Color(1.0, 0.62, 0.1)
	var i := _feld.decke_anlegen(Vector3(o.x, masse.hoehe(o.x, o.y) + g * _hub(), o.y), g, menge, wert, farbe, Tank.art_fuer(4 if gold else (5 if mittel else 0), thema.nr), KENNUNG + p * 1000 + zaehler[p] % 1000)
	if i < 0:
		return false
	if thema.schlamm or thema.moor or thema.milben and mittel: # Batzen schwimmen flach, Pailletten liegen flach, Müllbündel stehen mit der Schleife nach oben
		_feld._dreh[i] = Basis(Vector3.UP, _wuerfel.randf() * TAU) * Basis(Vector3.RIGHT, _wuerfel.randf_range(-0.12, 0.12))
		_feld._zeigen(i, _feld._dreh[i].scaled(Vector3.ONE * g))
	teil[p] = i
	_platz_von[i] = p
	if wachsen:
		_bewegt[i] = [0.0, 0.0, 0.0]
		_feld._zeigen(i, _feld._dreh[i].scaled(Vector3.ONE * 0.02))
	return true

## Das Fusselfeld meldet: dieses Teil wird gerade eingesaugt.
func genommen(i: int) -> void:
	var p: int = _platz_von.get(i, -1)
	if p < 0:
		return
	_platz_von.erase(i)
	_bewegt.erase(i)
	teil[p] = -1
	zaehler[p] += 1
	var ort := _feld._ort[i]
	var flocken := _feld._menge[i] / _flocke
	welt.beifussel.dazu(ort, _feld._farbe[i], _feld._wer_saugt, Beifussel.je_teil(thema.nr, flocken), _feld._groesse[i] * 0.4)
	masse.nehmen(ort.x, ort.z, flocken, 2.0 if flocken < 2.0 else 3.0) # breit und flach, sonst gräbt man sich ein Loch
	_leer.append([p, NACHKOMMEN_S])

## Eine Druckwelle hebt es ab: Aus dem Teil wird ein loses, sein Staub ist damit aus dem Boden heraus.
func hergeben(i: int, tempo: Vector3) -> bool:
	var p: int = _platz_von.get(i, -1)
	if p < 0:
		return false
	_platz_von.erase(i)
	_bewegt.erase(i)
	teil[p] = -1
	zaehler[p] += 1
	masse.nehmen(_feld._ort[i].x, _feld._ort[i].z, _feld._menge[i] / _flocke, 2.0)
	_leer.append([p, NACHKOMMEN_S])
	_feld.losmachen(i, tempo)
	return true

## Der Grund rutscht weg: Was innerhalb von r liegt, kullert als loses Teil nach außen und kommt nicht wieder.
func ausduennen(r: float) -> void:
	_kahl = r
	for p in teil.size():
		if teil[p] < 0 or heim[p].length() > r:
			continue
		var i := teil[p]
		var weg := heim[p].normalized() if heim[p].length() > 0.1 else Vector2.RIGHT
		teil[p] = -1
		_platz_von.erase(i)
		_bewegt.erase(i)
		_feld.losmachen(i, Vector3(weg.x, 0.25, weg.y) * randf_range(4.0, 9.0))

## Ein Bass rückt es ein Stück weiter. Wer zu weit von seinem Platz weg ist, verschwindet und taucht dort wieder auf.
func schieben(i: int, weg: Vector2) -> void:
	var o := _feld._ort[i]
	if _platz_von.has(i) and Masse.liegt_drin(o.x + weg.x, o.z + weg.y):
		_feld._ort[i] = o + Vector3(weg.x, 0, weg.y)
		if not _bewegt.has(i):
			_bewegt[i] = [0.0, 0.0, WACHSEN_S]

func zupfen(i: int, staerke: float) -> void:
	if not _bewegt.has(i):
		_bewegt[i] = [0.0, 0.0, 9.0]
	_bewegt[i][1] = minf(1.0, _bewegt[i][1] + staerke)

func alle_wecken() -> void:
	for i: int in _platz_von:
		wecken(i)

func wecken(i: int) -> void:
	if not _bewegt.has(i):
		_bewegt[i] = [0.0, 0.0, 9.0]

func _process(dt: float) -> void:
	if masse == null:
		return
	dt = minf(dt, 0.05)
	masse.schritt(dt)
	_nachziehen()
	_nachkommen(dt)
	_bewegen(dt)

## Wo sich die Masse bewegt hat, bewegen sich auch die Teile darauf.
func _nachziehen() -> void:
	var zellen: Dictionary = {}
	for k: int in masse.geaendert:
		var x := (k % Masse.N) * Masse.M - Masse.HALB
		var z := (k / Masse.N) * Masse.M - Masse.HALB
		zellen[_feld._zelle_von(Vector3(x, 0, z))] = true
	welt.schichtwelt.bild.nachziehen(masse.geaendert)
	masse.geaendert.clear()
	for c: int in zellen:
		var i := _feld._kopf[c]
		while i >= 0:
			if _feld._z[i] == Fusselfeld.Z.DECKE:
				wecken(i)
			elif _feld._z[i] == Fusselfeld.Z.LIEGT:
				_feld.zupfen(i, Vector3.ZERO)
			i = _feld._naechst[i]

func _nachkommen(dt: float) -> void:
	var k := 0
	var n := mini(_leer.size(), 60)
	for q in n:
		var e: Array = _leer.pop_front()
		e[1] -= dt * maxf(1.0, _leer.size() / 60.0)
		if e[1] <= 0.0:
			if _setzen(e[0], true):
				k += 1
				continue
			e[1] = 1.0 + randf() # Boden erreicht: später noch einmal nachsehen, ob etwas nachgerutscht ist
		_leer.append(e)

## So hoch sitzt die Mitte eines Teils über dem Boden, je Meter Größe
func _hub() -> float:
	return 0.18 if thema.schlamm else 0.3 if thema.milben or thema.salz else 0.04 if thema.moor else 0.12

func _bewegen(dt: float) -> void:
	var n := 0
	var ich := welt.ich.ort
	var auge := welt.ich.auge()
	if welt.ich.im_nabel():
		for i in _feld.im_kegel(auge, Vector3.UP, 3.0, -1.0):
			if _feld._z[i] == Fusselfeld.Z.DECKE:
				wecken(i)
	for i: int in _bewegt.keys():
		n += 1
		if n > HOECHSTENS:
			break
		if not _platz_von.has(i): # inzwischen eingesaugt oder davongerollt
			_bewegt.erase(i)
			continue
		var b: Array = _bewegt[i]
		var o := _feld._ort[i]
		var g := _feld._groesse[i]
		b[2] += dt
		var gr := g
		if b[2] < 0.0: # schrumpft weg, um an seinem Platz wieder zu erscheinen
			gr = g * clampf(-b[2] / WACHSEN_S, 0.02, 1.0)
			if b[2] + dt >= 0.0:
				var h := heim[_platz_von[i]]
				o = Vector3(h.x, masse.hoehe(h.x, h.y) + g * _hub(), h.y)
				b[0] = 0.0
		elif b[2] < WACHSEN_S:
			var t: float = b[2] / WACHSEN_S
			gr = g * (1.0 - pow(1.0 - t, 3.0)) * (1.0 + 0.18 * sin(t * PI))
		var soll := masse.hoehe(o.x, o.z) + g * _hub()
		var fuss := Vector2(o.x - ich.x, o.z - ich.z).length()
		if fuss < g * 0.5 + 0.9: # unter den Füßen wird es eingedrückt und bleibt aus dem Gesicht
			soll = minf(soll, lerpf(ich.y + 0.75, soll, smoothstep(g * 0.5 + 0.2, g * 0.5 + 0.9, fuss)) - g * 0.42)
		var liegt := true
		if o.y > soll + 0.01:
			b[0] = maxf(b[0] - 13.0 * dt, -9.0)
			o.y = maxf(soll, o.y + b[0] * dt)
			liegt = o.y <= soll + 0.01
		else:
			o.y = lerpf(o.y, soll, minf(1.0, dt * 12.0))
			b[0] = 0.0
			liegt = soll - o.y < 0.02
		if not liegt or masse._locker[masse._punkt(o.x, o.z)] > 0.0:
			var nx := masse.hoehe(o.x - 0.4, o.z) - masse.hoehe(o.x + 0.4, o.z)
			var nz := masse.hoehe(o.x, o.z - 0.4) - masse.hoehe(o.x, o.z + 0.4)
			var steil := sqrt(nx * nx + nz * nz) / 0.8
			if steil > 0.35:
				var lauf := Vector3(nx, 0, nz) / 0.8 * dt * 4.2
				if Masse.liegt_drin(o.x + lauf.x, o.z + lauf.z):
					o += lauf
					if not thema.schlamm: # Batzen gleiten auf dem Bauch
						_feld._dreh[i] = _feld._dreh[i].rotated(Vector3(lauf.z, 0, -lauf.x).normalized(), lauf.length() / g * 1.7)
					liegt = false
		var versatz := Vector3.ZERO
		if b[1] > 0.01:
			versatz = Vector3(sin(b[2] * 47.0 + i), absf(sin(b[2] * 39.0 + i * 2.0)) * 1.6, sin(b[2] * 53.0 + i * 3.0)) * 0.09 * b[1]
			b[1] = maxf(0.0, b[1] - dt * 3.0)
			liegt = false
		var heimweg := Vector2(o.x, o.z).distance_to(heim[_platz_von[i]])
		if heimweg > 1.3 and b[2] >= WACHSEN_S: # zu weit gerutscht: hier verschwinden, oben am Hang neu auftauchen
			b[2] = -WACHSEN_S
			liegt = false
		gr = clampf(1.5 * (o.distance_to(auge) - 0.8), minf(0.12, gr), gr) # nichts füllt die Sicht
		_feld._ort[i] = o + versatz
		_feld._zeigen(i, _feld._dreh[i].scaled(Vector3.ONE * gr))
		_feld._ort[i] = o
		_feld._einsortieren(i)
		_bewegt.erase(i) # wieder hinten anstellen, damit bei vielen jeder drankommt
		if not liegt or b[2] < WACHSEN_S:
			_bewegt[i] = b

# ---------- Beitritt eines Mitspielers ----------

func packen() -> PackedInt32Array:
	return zaehler

func auspacken(z: PackedInt32Array) -> void:
	leeren()
	if z.size() == zaehler.size():
		zaehler = z
	fuellen()
