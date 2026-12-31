class_name Finger
extends Node3D
## Einmal je Schicht kratzt sich Bruno: Es wird dunkel, seine Hand kommt über den Nabelrand, der Zeigefinger tastet,
## holt aus und zieht drei Furchen durchs Tal. Wie die Hand gebaut ist und sich beugt, steht in hand.gd.
## In der Kaugummihöhle kommt er durchs Abflussloch, bleibt kleben, zieht einen langen Strang nach oben und schüttelt ihn ab.
## Im Schlammsee rührt er stattdessen um wie in einer Tasse Kakao: Alles dreht sich mit, drei Inseln brechen auf.

const KOMMT_S := 6.0
const KRATZT_S := 4.5
const GEHT_S := 3.0
const DICK := 3.0
const TASTET_AB := 3.5            # schwebt über dem Tal und sucht die Stelle
const HOLT_AUS := 4.9
const SCHLAEGT := 5.55
const ZUEGE := 3                  # so oft zieht er den Finger durch
const ZIEHT := 0.62               # Anteil eines Zuges, in dem er drückt, danach holt er neu aus
const ARM := Vector2(-0.8776, -0.4794)  # waagerecht zur rechten Schulter, dorthin zieht er
const QUER := Vector2(-0.4794, 0.8776)
const SCHWEBT := 15.0
const RUEHRT_S := 9.0             # im See
const RUNDEN := 2.5
const AUFBRECHEN := 3
const KLEBT_S := 7.0              # in der Höhle: kleben, ziehen, schütteln
const FALLEN := 3                 # so viele Klumpen reißt er dabei los
const HAELT_S := 7.5              # bei den Schloten: einen zuhalten, zurückzucken, Luft zufächeln
const TIPPT_S := 15.0             # Salzkristalle: Er tippt die größte Säule an, noch einmal, und spielt dann drei Töne
const TIPPER := [[1.6, 0], [4.6, 0], [8.4, 1], [10.6, 2], [12.8, 0]]
const LOSE := 90                  # so viele Ballen wirft er beim Kratzen auf
const SCHRITTE := 150             # so fein ist das Kratzen geteilt, bei jeder Bildrate und bei allen Mitspielern gleich
const HAUFEN_HOCH := 2.6          # höher als das über dem Boden ringsum türmt er nichts auf
const FURCHE_TIEF := 3.0
const HAUFEN_ALLE := 5            # nach so vielen Schritten beginnt der nächste Haufen

var welt: Welt
var vorbei := false
var zweimal := false
var _t := -1.0
var _bild: Hand
var _krumm := Feder.new(150.0, 13.0)   # die Gelenke federn nach
var _stoss := Feder.new(260.0, 11.0)   # x: Hub der Hand, y: Druck der Kuppe, z: seitliches Zittern
var _boden := INF
var _drin := false                     # die Kuppe steckt gerade im Boden
var _licht_alt := 1.0
var _schritt := 0                      # so weit ist das Kratzen gerechnet
var _basis := -1                       # Kennungen der Ballen, der Gastgeber schickt sie beim Ausholen
var _geworfen := 0

func laeuft() -> bool:
	return _t >= 0.0

func starten() -> void:
	if vorbei and not Nachwirkung.hat(Spiel.stand, "kribbeln"): # beim Mitspieler steht vorbei noch vom ersten Mal
		return
	vorbei = true
	_t = 0.0
	_drin = false
	_schritt = 0
	_basis = -1
	_geworfen = 0
	_boden = INF
	if _bild == null:
		_bild = Hand.new()
		add_child(_bild)
	_krumm = Feder.new(150.0, 13.0)
	_stoss = Feder.new(260.0, 11.0)
	_bild.visible = true
	_licht_alt = welt.kulisse.sonne().light_energy
	Klang.spiele_flach("finger_kommt")
	_nr = 3 if _schlote() else 0
	_pfiff = 0
	if _salz():
		_saeulen = _groesste()
		_getippt = 0
	var schmal := 0.5 if _salz() else 0.62 if _hoehle() else 1.0 # er muss durchs Abflussloch
	_bild.rotation = Vector3.ZERO
	_bild.scale = Vector3.ONE * 0.7 if _schlote() else Vector3(schmal, 1.0, schmal)
	_klammer_zeigen()
	welt.hinweis.emit("Ganz langsam kommt etwas von oben …" if _salz() else "Bruno sucht etwas in der Hosentasche … und im Nabel." if welt.schichtwelt.thema.fundgrube else "Bruno rührt um. Festhalten!" if _see() else "Etwas kommt durch die Luke …" if _schlote() else "Etwas kommt durch das Abflussloch …" if _hoehle() else "Achtung, Bruno kratzt sich!")

func _see() -> Schlammsee:
	return welt.schichtwelt.see

func _schlote() -> Schlote:
	return welt.schichtwelt.schlote

func _salz() -> Kristalle:
	return welt.schichtwelt.brocken as Kristalle

## Durch Loch oder Luke passt nur der gestreckte Finger
func _eng() -> bool:
	return _hoehle() != null or _schlote() != null or _salz() != null

func _hoehle() -> Hoehle:
	return welt.schichtwelt.hoehle

func _dauer() -> float:
	return TIPPT_S if _salz() else HAELT_S if _schlote() else RUEHRT_S if _see() else KLEBT_S if _hoehle() else KRATZT_S

## Wo die Kuppe beim Kratzen ist: drei Züge zur Schulter hin, dazwischen hebt er ab und setzt daneben neu an
func _bahn(f: float) -> Vector2:
	if _salz():
		return Vector2(sin(0.5 + f), cos(0.5 + f)) * 4.0
	if _schlote():
		var m := _schlote().muendung[_nr]
		return Vector2(m.x, m.z)
	if _hoehle():
		return Vector2.ZERO
	if _see():
		return Vector2(8.0, 0).rotated(0.5 + f * RUNDEN * TAU)
	var zug := minf(f * ZUEGE, ZUEGE - 0.0001)
	var nr := int(zug)
	var g := zug - nr
	var lage := Vector2(_strich(nr, minf(1.0, g / ZIEHT)), _spur(nr))
	if g > ZIEHT and nr < ZUEGE - 1:
		var u := (g - ZIEHT) / (1.0 - ZIEHT) # er schwingt erst noch über das Ende hinaus, dann holt er zum nächsten Zug aus
		var zurueck := smoothstep(0.0, 1.0, u)
		lage = lage.lerp(Vector2(_strich(nr + 1, 0.0), _spur(nr + 1)), zurueck)
		lage.x += _schwung() * (1.0 - ZIEHT) / ZUEGE * u * (1.0 - u) * (1.0 - u)
	return ARM * lage.x + QUER * lage.y

func _strich(nr: int, g: float) -> float:
	return lerpf(-11.0 + nr * 0.9, 8.0 + nr * 0.7, g * g * (2.2 - 1.2 * g)) # erst gegen den Widerstand, dann rutscht er durch

## Wie schnell die Kuppe am Ende eines Zuges noch ist, in Metern je Kratzdauer
func _schwung() -> float:
	return 18.8 * 0.8 / ZIEHT * ZUEGE

func _spur(nr: int) -> float:
	return [-9.5, -6.6, -8.6][nr]

## Wie hoch die Kuppe beim Kratzen über dem Boden ist, 0 = sie drückt
func _abstand(f: float) -> float:
	var zug := f * ZUEGE
	var g := zug - floorf(zug)
	if int(zug) >= ZUEGE - 1 or g < ZIEHT:
		return 0.0
	return 8.0 * sin(pow((g - ZIEHT) / (1.0 - ZIEHT), 1.45) * PI) # löst sich weich, setzt hart auf

## In der Fundgrube findet er die Magnete spannend. Seitdem klebt ihm eine Büroklammer am Nagel, für immer.
func _klammer_zeigen() -> void:
	if not Spiel.stand.klammer or _bild == null or _bild.nagel().has_node("Klammer"):
		return
	var k := Fundstuecke.modell("bueroklammer")
	k.name = "Klammer"
	k.scale = Vector3.ONE * 3.4
	k.position = Vector3(0.3, 3.4, -3.5)
	k.rotation = Vector3(0.12, 0.0, 0.5)
	_bild.nagel().add_child(k)

func _process(dt: float) -> void:
	if _t < 0.0:
		return
	if welt.schichtwelt.thema.fundgrube and not Spiel.stand.klammer and _t > KOMMT_S + KRATZT_S * 0.75:
		Spiel.stand.klammer = true
		_klammer_zeigen()
		Klang.spiele_flach("schwarm_pling", 0.8)
		Klang.spiele_flach("haken_trifft", 0.8)
		welt.hinweis.emit("Klack. Jetzt klebt ihm eine Büroklammer am Nagel.")
	_t += dt
	var m := welt.schichtwelt.masse
	var dunkel := smoothstep(0.0, 3.0, _t) * (1.0 - smoothstep(KOMMT_S + _dauer(), KOMMT_S + _dauer() + GEHT_S, _t))
	welt.kulisse.sonne().light_energy = _licht_alt * (1.0 - 0.6 * dunkel)
	var f := clampf((_t - KOMMT_S) / _dauer(), 0.0, 1.0)
	var p := _bahn(f)
	var h := welt.gelaende.hoehe(p.x, p.y) - 1.6
	if not _see() and not _eng(): # die eigene Furche zählt nicht mit, sonst gräbt er sich immer tiefer ein
		var rund := 0.0
		for k in 6:
			var q := (p + Vector2.from_angle(k * TAU / 6.0) * 5.5).limit_length(17.0)
			rund += welt.gelaende.hoehe(q.x, q.y) / 6.0
		_boden = rund if _boden == INF else lerpf(_boden, rund, 1.0 - exp(-dt * 6.0))
		h = _boden - 2.4
	var hoch := _hoehe(f)
	var richtung := (_bahn(minf(1.0, f + 0.02)) - _bahn(maxf(0.0, f - 0.02))).normalized()
	_haltung(f, dt)
	var st := _stoss.schritt(dt)
	var ort := Vector3(p.x, h + hoch + st.x, p.y)
	if _t < KOMMT_S and not _eng(): # tastet und zielt
		var such := smoothstep(TASTET_AB - 0.6, TASTET_AB, _t) * (1.0 - smoothstep(HOLT_AUS - 0.2, SCHLAEGT, _t))
		var q := ARM * sin(_t * 3.4) * 2.6 + QUER * cos(_t * 2.3) * 2.2
		var aus := ARM * -2.5 * smoothstep(HOLT_AUS, SCHLAEGT, _t) * (1.0 - smoothstep(SCHLAEGT, KOMMT_S, _t))
		ort += Vector3(q.x * such + aus.x, 0, q.y * such + aus.y)
	elif f >= 1.0 and not _eng() and not _see(): # auch der letzte Zug läuft aus, statt stehen zu bleiben
		var nach := _schwung() / KRATZT_S * 0.13 * (1.0 - exp(-(_t - KOMMT_S - KRATZT_S) / 0.13))
		ort += Vector3(ARM.x * nach, 0.0, ARM.y * nach)
	if not _salz() and not _schlote(): # dort stellen _tippen und _zuhalten die Hand selbst
		_stellen(ort)
		_bild.arm_zur(Vector3(ARM.x * 75.0, 42.0, ARM.y * 75.0), dt)
	if _salz():
		_tippen(f, hoch)
	elif _schlote():
		_zuhalten(f, hoch)
	elif _hoehle():
		_kleben(f, h)
	elif _see():
		_ruehren(f, p, dt)
	elif f > 0.0 and f < 1.0:
		_kratzen(f, p, h, richtung, m)
	if _t >= KOMMT_S and _t - dt < KOMMT_S:
		if not _salz():
			Klang.spiele_flach("finger_kratzt", 3.4 / KRATZT_S if _dauer() == KRATZT_S else 1.0)
	if _t >= KOMMT_S + _dauer() and _t - dt < KOMMT_S + _dauer() and Spiel.bin_gastgeber():
		if _see():
			_aufbrechen()
		elif _schlote() or _salz():
			pass
		elif _hoehle():
			pass # die Klumpen fallen schon beim Schütteln
	if _t >= SCHLAEGT and _t - dt < SCHLAEGT and Spiel.bin_gastgeber() and not _see() and not _eng():
		_furche_fuellen()
	if _t > KOMMT_S + _dauer():
		_werfen(1.0) # kamen die Kennungen zu spät, fliegt der Rest jetzt
	if _t > KOMMT_S + _dauer() + GEHT_S:
		_t = -1.0
		_bild.visible = false
		welt.kulisse.sonne().light_energy = _licht_alt

## Höhe der Kuppe über ihrem tiefsten Punkt: herunter, schweben, ausholen, zuschlagen, wieder weg
func _hoehe(f: float) -> float:
	if _eng():
		return 70.0 * pow(1.0 - clampf(_t / KOMMT_S, 0.0, 1.0), 2.0) + 120.0 * pow(maxf(0.0, _t - KOMMT_S - _dauer()) / GEHT_S, 2.0)
	if _t < KOMMT_S:
		var von := 150.0 * pow(1.0 - clampf(_t / TASTET_AB, 0.0, 1.0), 2.0) + SCHWEBT
		von += 5.5 * smoothstep(HOLT_AUS, SCHLAEGT, _t) + sin(_t * 2.6) * 0.8
		return von * (1.0 - pow(clampf((_t - SCHLAEGT) / (KOMMT_S - SCHLAEGT), 0.0, 1.0), 2.2))
	if f < 1.0:
		return 0.0 if _see() else _abstand(f)
	var g := (_t - KOMMT_S - _dauer()) / GEHT_S # hebt ab, schüttelt die Krümel ab und zieht sich zurück
	return 9.0 * smoothstep(0.02, 0.2, g) + 165.0 * pow(maxf(0.0, g - 0.34) / 0.66, 2.0)

## Winkel der Gelenke. Vor dem Schlag streckt sich der Finger, beim Ziehen krallt er sich ein, danach schnippt er.
func _haltung(f: float, dt: float) -> void:
	var soll := Vector3(0.16, 0.42, 0.16)
	var faust := 0.0
	if _eng():
		soll = Vector3(0.0, 0.05, 0.03)
		if _schlote() and f > 0.7 and f < 1.0: # wedelt sich Luft zu
			soll += Vector3(0.05, 0.22, 0.12) * (1.0 + sin(_t * 17.0))
	elif _t < KOMMT_S:
		var such := smoothstep(TASTET_AB - 0.8, TASTET_AB, _t)
		soll += Vector3(0.10, 0.22, 0.12) * sin(_t * 6.5) * such
		faust = -0.12 * such * sin(_t * 6.5 - 0.7)
		var aus := smoothstep(HOLT_AUS, SCHLAEGT - 0.1, _t)
		soll = soll.lerp(Vector3(-0.28, 0.10, -0.04), aus)
		if _t > SCHLAEGT:
			soll = Vector3(0.12, 0.34, 0.14)
	elif f < 1.0 and _see():
		soll = Vector3(0.10, 0.34 + 0.12 * sin(f * RUNDEN * TAU), 0.12)
	elif f < 1.0:
		var zug := f * ZUEGE
		var g := zug - floorf(zug)
		var krallt := smoothstep(0.0, ZIEHT, g)
		if g > ZIEHT and int(zug) < ZUEGE - 1:
			krallt = 1.0 - 1.35 * smoothstep(ZIEHT, 0.9, g)
		soll = Vector3(0.05, 0.28, 0.10).lerp(Vector3(0.38, 0.92, 0.42), krallt)
		faust = 0.10 * krallt
	else:
		var g := _t - KOMMT_S - _dauer()
		soll = Vector3(0.1, 0.25, 0.1)
		if g > 0.35 and g < 1.05: # zweimal kräftig abschütteln
			soll += Vector3(0.22, 0.5, 0.25) * sin((g - 0.35) / 0.7 * TAU * 2.0)
	_krumm.ziel = soll
	_bild.beuge = _krumm.schritt(dt)
	_bild.faust = lerpf(_bild.faust, faust + (_bild.beuge.y - 0.4) * 0.10, 1.0 - exp(-dt * 9.0))
	_bild.daumen = lerpf(_bild.daumen, -(_bild.beuge.y - 0.4) * 0.16, 1.0 - exp(-dt * 6.0))

func _stellen(ort: Vector3) -> void:
	# die Hand bleibt über der Mitte des Nabels, der Finger schwingt darunter wie ein Pendel; über dem Rand weicht sie zur Schulter
	var k := Vector2(ort.x, ort.z)
	var laengs := k.dot(ARM) * 0.25 + maxf(0.0, ort.y + 4.0) * 0.45
	var gelenk := ARM * laengs + QUER * k.dot(QUER) * 0.3
	if _hoehle():
		gelenk = k + QUER * Hand.HANDGELENK.x * _bild.scale.x
	_bild.druck = maxf(0.0, _stoss.x.y)
	_bild.greifen(ort, gelenk, ARM)

func _kratzen(f: float, p: Vector2, h: float, richtung: Vector2, m: Masse) -> void:
	var zug := f * ZUEGE
	var drueckt := zug - floorf(zug) < ZIEHT
	_stoss.ziel = Vector3(0, 0.9 if drueckt else 0.0, 0)
	while _schritt < int(f * SCHRITTE):
		_schritt += 1
		_wuehlen(_schritt, m)
	_werfen(f)
	if drueckt and not _drin: # Aufschlag: Die Kuppe sackt ein und federt
		_stoss.stoss(Vector3(-16.0, 9.0, 0))
		welt.ich.wackeln(1.0)
		for k in 6:
			var q := p + Vector2.from_angle(k * TAU / 6.0) * 4.5
			_stieben(Vector3(q.x, h + 2.4, q.y))
	_drin = drueckt
	if not drueckt:
		return
	welt.ich.wackeln(0.5)
	if randf() < 0.3:
		_stieben(Vector3(p.x + richtung.x * 2.0, h + 2.4, p.y + richtung.y * 2.0))
	var d := Vector2(welt.ich.ort.x, welt.ich.ort.z) - p
	if d.length() < DICK + 1.2 and welt.ich.am_boden: # sanft zur Seite, ohne Schaden
		welt.ich.schleudern(Vector3(d.normalized().x * 7.0, 4.0, d.normalized().y * 7.0))

func _stieben(o: Vector3) -> void:
	welt.effekte.zeigen("flusen" if welt.schichtwelt.thema.nr == 2 else "staub", o)

## Ein Schritt durchs Tal: Die Kuppe nimmt weg, was im Weg liegt, und häuft es neben der Furche in runden Hügeln auf.
func _wuehlen(nr: int, m: Masse) -> void:
	var f := float(nr) / SCHRITTE
	var zug := f * ZUEGE
	if zug - floorf(zug) >= ZIEHT or f >= 1.0:
		return
	var p := _bahn(f)
	var eben := _ringsum(m, p)
	var weg := m.nehmen(p.x, p.y, 15.0 * clampf((m.hoehe(p.x, p.y) - eben + FURCHE_TIEF) / 1.5, 0.0, 1.0), 2.7)
	# die Haufen stehen still, während der Finger weiterzieht: jeder an seinem Platz, mal links, mal rechts, mal größer
	var nummer := nr / HAUFEN_ALLE
	var g := (nummer + 0.5) * HAUFEN_ALLE / SCHRITTE
	var wo := _bahn(g)
	var hin := (_bahn(minf(1.0, g + 0.01)) - _bahn(g)).normalized()
	var z := RandomNumberGenerator.new()
	z.seed = nummer * 7919 + 13
	var teil := z.randf_range(0.3, 0.7)
	for s: float in [-1.0, 1.0]:
		var q := wo + hin.orthogonal() * s * z.randf_range(4.0, 6.0) + hin * z.randf_range(0.5, 2.5)
		var breit := z.randf_range(2.6, 3.8)
		if not Masse.liegt_drin(q.x * 1.1, q.y * 1.1):
			q = wo + hin * 4.0
		breit *= 1.0 + 1.2 * smoothstep(HAUFEN_HOCH - 1.2, HAUFEN_HOCH, m.hoehe(q.x, q.y) - eben) # hoch genug: Es kullert breiter
		m.schuetten(q.x, q.y, weg * (teil if s < 0.0 else 1.0 - teil), breit)
		m.runden(q.x, q.y, breit + 1.0, 0.7)
	m.runden(p.x, p.y, 3.4, 0.4)

## Mittlere Höhe in weitem Umkreis
func _ringsum(m: Masse, p: Vector2) -> float:
	var h := 0.0
	for k in 8:
		var q := (p + Vector2.from_angle(k * TAU / 8.0) * 7.5).limit_length(Masse.rand - 1.0)
		h += m.hoehe(q.x, q.y) / 8.0
	return h

## Wann der k-te Ballen losfliegt: immer, während die Kuppe gerade zieht
func _wurfzeit(k: int) -> float:
	var zug := float(k) * ZUEGE / LOSE
	return (floorf(zug) + (zug - floorf(zug)) * ZIEHT * 0.95 + 0.02) / ZUEGE

func _werfen(f: float) -> void:
	while _basis >= 0 and _geworfen < LOSE and _wurfzeit(_geworfen) <= f:
		_ballen(_geworfen, true)
		_geworfen += 1

## Er stupst die größte Säule an. "Diiing." Er mag es. Noch einmal, dann ein kleines Lied aus drei Tönen, und er geht zufrieden.
var _saeulen: Array[int] = []
var _getippt := 0

func _groesste() -> Array[int]:
	var ks := _salz()
	var l: Array[int] = []
	for k in ks.liste.size():
		if ks.raum.hoch[k] > 2.0:
			l.append(k)
	l.sort_custom(func(a: int, b: int) -> bool: return ks.raum.hoch[a] > ks.raum.hoch[b])
	var aus: Array[int] = []
	for k in l: # drei verschiedene Farben, damit es ein Lied wird
		if aus.size() < 3 and aus.all(func(q: int) -> bool: return ks.farbe_nr(q) != ks.farbe_nr(k)):
			aus.append(k)
	return aus

## Hier steht die Fingerkuppe, bevor sie die Säule berührt
func _neben(k: int) -> Vector3:
	var ks := _salz()
	var m := ks.raum.mitte[k]
	var innen := Vector3(-m.x, 0, -m.z)
	innen = innen.normalized() if innen.length() > 1.0 else Vector3.RIGHT
	return m + innen * (ks.raum.dick[k] + DICK * 0.5 + 0.15) + Vector3.UP * maxf(2.0, ks.raum.hoch[k] * 0.55)

func _tippen(f: float, hoch: float) -> void:
	if _saeulen.is_empty():
		return
	var t := f * TIPPT_S
	var i := 0
	while i < TIPPER.size() - 1 and t > float(TIPPER[i][0]) + 0.9:
		i += 1
	var nah: int = _saeulen[mini(int(TIPPER[i][1]), _saeulen.size() - 1)]
	var o := _neben(nah)
	var dahin := _salz().raum.mitte[nah] - o
	var blick := atan2(dahin.x, dahin.z)
	if i > 0: # zur nächsten Säule in einem ruhigen Bogen obenherum
		var alt := _neben(_saeulen[mini(int(TIPPER[i - 1][1]), _saeulen.size() - 1)])
		var weg := smoothstep(float(TIPPER[i - 1][0]) + 0.9, float(TIPPER[i][0]) - 0.45, t)
		var dort := _salz().raum.mitte[_saeulen[mini(int(TIPPER[i - 1][1]), _saeulen.size() - 1)]] - alt
		blick = lerp_angle(atan2(dort.x, dort.z), blick, weg) # dreht sich unterwegs mit
		o = alt.lerp(o, weg) + Vector3.UP * sin(weg * PI) * clampf(alt.distance_to(o) * 0.6, 0.0, 9.0)
	# Der Stupser: ausholen, antippen, zurückfedern
	var zu := t - float(TIPPER[i][0])
	var hin := _salz().raum.mitte[nah] - o
	hin.y = 0.0
	hin = hin.normalized()
	o -= hin * (0.7 * smoothstep(-0.9, -0.3, zu) * (1.0 - smoothstep(-0.16, 0.0, zu)) + 0.5 * smoothstep(0.02, 0.5, zu) * (1.0 - smoothstep(0.5, 0.9, zu)) * float(f < 1.0))
	if f > 0.0 and _getippt <= i and zu >= 0.0:
		_getippt = i + 1
		var ks := _salz()
		ks.klingen(nah, 1.0)
		if i == 0: # Diiing
			Klang.spiele("salz_ton_%d" % ks.farbe_nr(nah), ks.ort_oben(nah), 0.5, 1.0)
		welt.ich.wackeln(0.25)
		welt.effekte.zeigen("eisstaub", o + hin * DICK * 0.5)
	_bild.position = o + Vector3.UP * hoch
	_bild.rotation = Vector3(0, blick, 0)
	_bild.rotate_object_local(Vector3.RIGHT, 0.12 * sin(t * 1.3))
	_bild.setzen()

## Er drückt einen Schlot zu. Die anderen vier pfeifen doppelt so hoch, dann rutscht er ab, zuckt zurück und wedelt sich Luft zu.
var _nr := 0
var _pfiff := 0

func _zuhalten(f: float, hoch: float) -> void:
	var s := _schlote()
	var m := s.muendung[_nr]
	var t := f * HAELT_S
	var haelt := t > 0.0 and t < 4.6
	s.haelt_zu = _nr if haelt else -1
	# gestreckt durch die Luke herunter, erst unter der Decke biegt er sich hinüber zum Schlot
	var schraeg := smoothstep(0.0, 6.0, hoch)
	var o := Vector3(m.x * (1.0 - schraeg), m.y - 0.35 + hoch, m.z * (1.0 - schraeg))
	if haelt:
		var druck := smoothstep(0.0, 4.4, t)
		o += Vector3(sin(t * 47.0), 0.0, cos(t * 53.0)) * 0.07 * druck + Vector3.UP * (0.12 * druck * absf(sin(t * 9.0)) - 0.25 * smoothstep(0.0, 0.2, t))
		if _pfiff < 5 and t > 0.5 + _pfiff * 0.82:
			if _pfiff != _nr:
				s.pfeifen(_pfiff)
			_pfiff += 1
	elif t > 0.0:
		if _pfiff < 9: # plopp
			_pfiff = 9
			Klang.spiele("schlot_puff_%d" % _nr, m, 0.8)
			welt.effekte.zeigen("russ", m + Vector3.UP)
			welt.effekte.zeigen("staub", m + Vector3.UP)
			if welt.ich.ort.distance_to(m) < 9.0:
				welt.ich.wackeln(0.8)
		var u := t - 4.6
		o.y += 4.6 * (1.0 - exp(-u * 9.0)) + 0.4 * sin(u * 4.0)
		var faechelt := smoothstep(0.35, 0.7, u) * (1.0 - smoothstep(2.4, 2.9, u))
		o += Vector3(m.z, 0, -m.x).normalized() * 1.7 * sin(u * 17.0) * faechelt
		if faechelt > 0.4 and Engine.get_process_frames() % 6 == 0:
			welt.effekte.zeigen("gaswoelkchen", m + Vector3.UP * 1.5)
			if welt.ich.am_boden and welt.ich.ort.distance_to(m) < 8.0:
				welt.fusselfeld.stossen(welt.ich.ort, 4.0, Vector3(3.0 * sin(u * 17.0), 1.0, 0))
	# Das Mittelgelenk bleibt genau unter der Luke, so geht der Rest der Hand immer durch das Loch
	var weit := Vector2(o.x, o.z)
	if weit.length() > 0.05:
		_bild.rotation = Vector3(0, atan2(o.x, o.z), 0)
	var glied := Hand.MITTE.y * _bild.scale.y
	_bild.beuge = Vector3(0, asin(clampf(weit.length() / glied, 0.0, 0.97)) - 0.05, 0.05 + 0.04 * sin(_t * 17.0))
	_bild.position = o - _bild.basis * (_bild.glied(2) * Vector3.ZERO)
	_bild.setzen()

## Er tippt auf, klebt fest, zieht und wackelt. Der Strang wird länger und dünner, bis er reißt.
var _strang: MeshInstance3D
var _geschuettelt := false

func _kleben(f: float, unten: float) -> void:
	if f <= 0.0:
		_geschuettelt = false
		return
	var zieht := smoothstep(0.18, 0.62, f)
	var ruettelt := smoothstep(0.62, 0.7, f) * (1.0 - smoothstep(0.95, 1.0, f))
	var hoch := 7.5 * zieht + sin(f * 130.0) * 0.35 * ruettelt
	var quer := 0.0
	if f < 1.0:
		quer = sin(f * 97.0) * 0.5 * ruettelt
		_stellen(Vector3(quer, unten + hoch, 0))
	if _strang == null:
		_strang = MeshInstance3D.new()
		_strang.material_override = Look.material("kaugummi_faden")
		add_child(_strang)
	_strang.visible = f < 0.94 and zieht > 0.02
	if _strang.visible and Engine.get_process_frames() % 2 == 0:
		_strang.mesh = Look.faden_netz(Vector3(0, unten + 0.6, 0), Vector3(quer, unten + hoch + 0.9, 0), lerpf(2.6, 1.1, zieht), 0.0, lerpf(0.8, 0.22, zieht), 7)
		_strang.set_instance_shader_parameter("schwingen", ruettelt)
	welt.ich.wackeln(0.25 + 0.45 * ruettelt)
	var weg := Vector2(welt.ich.ort.x, welt.ich.ort.z)
	if f < 0.3 and weg.length() < 3.4 and welt.ich.am_boden:
		welt.ich.schleudern(Vector3(weg.normalized().x * 7.0, 5.0, weg.normalized().y * 7.0))
	if f > 0.68 and not _geschuettelt:
		_geschuettelt = true
		Klang.spiele("faden_dehnt", Vector3(0, unten + 5.0, 0), 0.5)
		if Spiel.bin_gastgeber():
			welt.schichtwelt.klumpen_fallen.rpc(_wackelige())
	if f >= 0.94 and f < 0.96:
		Klang.spiele("faden_reisst", Vector3(0, unten + 5.0, 0), 0.7)
		welt.effekte.zeigen("kaugummi", Vector3(0, unten + 4.0, 0))

## Die hängenden Klumpen, die dem Loch am nächsten sind.
func _wackelige() -> PackedInt32Array:
	var kl := welt.schichtwelt.brocken as Klumpen
	var reihe: Array[int] = []
	for k in kl.liste.size():
		if kl.liste[k].rest > 0.0 and kl.liste[k].wo == Klumpen.HAENGT:
			reihe.append(k)
	reihe.sort_custom(func(a: int, b: int) -> bool: return Vector2(kl.liste[a].x, kl.liste[a].z).length() < Vector2(kl.liste[b].x, kl.liste[b].z).length())
	return PackedInt32Array(reihe.slice(0, FALLEN))

## Der ganze See dreht sich, und wer drin steht, dreht sich mit.
var _spritzt := 0.0

func _ruehren(f: float, p: Vector2, dt: float) -> void:
	var see := _see()
	var kraft := 0.0 if f <= 0.0 else (smoothstep(0.0, 0.25, f) if f < 1.0 else 1.0 - smoothstep(0.0, 1.0, (_t - KOMMT_S - _dauer()) / GEHT_S))
	see.strudel = 0.42 * kraft
	if kraft <= 0.0:
		return
	var ich := welt.ich
	ich.wackeln(0.4 * kraft)
	if ich.im_nabel() and not ich.gebunden and not ich.sitzt:
		var o := Vector2(ich.ort.x, ich.ort.z).rotated(dt * 0.55 * kraft)
		ich.ort.x = o.x
		ich.ort.z = o.y
		ich.gier -= dt * 0.55 * kraft
	if f < 1.0:
		_spritzt -= dt
		if _spritzt <= 0.0:
			_spritzt = 0.14
			welt.effekte.zeigen("schlammspritzer", Vector3(p.x, see.masse.spiegel + 0.3, p.y))
			see.anstossen(Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6)))
		var d := Vector2(ich.ort.x, ich.ort.z) - p
		if d.length() < DICK + 1.0 and ich.am_boden:
			ich.schleudern(Vector3(d.normalized().x * 7.0, 4.0, d.normalized().y * 7.0))

func _aufbrechen() -> void:
	var b := welt.schichtwelt.brocken
	var n := 0
	for k in b.liste.size():
		if b.liste[k].frei and b.liste[k].rest > 0.0 and n < AUFBRECHEN:
			n += 1
			var fels := b.voll * Spiel.bal.flocke(4) * b._haerte(b.liste[k])
			b.arbeiten(k, fels, fels, b.ort(k) + Vector3.FORWARD)

func _furche_fuellen() -> void:
	welt.schichtwelt.furche.rpc(welt.fusselfeld.kennungen_holen(LOSE))

## Die Kennungen sind da. Beim Kratzen fliegt damit ein Ballen nach dem anderen aus der Furche.
func furche(basis: int) -> void:
	_basis = basis
	if not laeuft(): # wer gerade erst dazukommt, findet sie schon liegend
		for k in LOSE:
			_ballen(k, false)

func _ballen(k: int, fliegt: bool) -> void:
	var z := RandomNumberGenerator.new()
	z.seed = 99 + k * 131
	var t := welt.schichtwelt.thema
	var f := _wurfzeit(k)
	var hin := (_bahn(minf(1.0, f + 0.01)) - _bahn(f)).normalized()
	var seite := hin.orthogonal() * (1.0 if k % 2 == 0 else -1.0)
	var p := _bahn(f) + seite * z.randf_range(1.6, 3.0) + hin * z.randf_range(0.0, 2.0)
	var menge := Spiel.bal.flocke(t.nr) * 8.0
	var o := Vector3(p.x, welt.gelaende.hoehe(p.x, p.y) + 1.0 + z.randf(), p.y)
	var tempo := Vector3.ZERO
	if fliegt:
		var w := seite * z.randf_range(1.0, 4.5) + hin * z.randf_range(-1.0, 4.0)
		tempo = Vector3(w.x, z.randf_range(8.0, 15.0), w.y)
	welt.fusselfeld.anlegen(o, tempo, menge, menge * float(Spiel.bal.schicht(t.nr)["wert"]), t.farbe(z), Tank.art_fuer(0, t.nr), _basis + k)
