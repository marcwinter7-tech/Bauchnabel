class_name Mondgang
extends RefCounted
## Mondsprung: Jeder Planet hat seine eigene Schwerkraft. Ab sechs Metern zieht er einen an, dann läuft man rundherum, auch kopfüber.
## Leertaste springt. Wer beim Springen zu einem anderen Planeten schaut, macht den Satz dorthin.

const LAUF := 7.0
const SPRUNG_V := 6.0
const SATZ_M_S := 17.0
const SATZ_WEIT := 34.0
const SPERRE_S := 1.6
const ROLL_S := 0.55

var sp: Spieler
var auf := -1                         # auf (oder über) diesem Planeten
var satz := -1                        # unterwegs dorthin
var hoch := 0.0                       # über dem Boden
var rollt := 0.0                      # Restneigung der Kamera, läuft auf null
var umrundet := 0.0                   # Bogenmaß, nur zum Messen
var blende := 0.0                     # "Ruhiger Blick": kurz dunkel statt zu drehen
var _tempo := 0.0
var _hin := Vector3.UP                # Richtung vom Mittelpunkt, im Planeten gemessen
var _sperre := 0.0
var _seit := 0.0
var _druck := 9.0
var _schritt := 0.0
var _melden := 0.0

func _init(s: Spieler) -> void:
	sp = s

func planeten() -> Planeten:
	return sp.welt.schichtwelt.sterne.planeten if sp.welt.schichtwelt and sp.welt.schichtwelt.sterne else null

func aktiv() -> bool:
	return auf >= 0 or satz >= 0

## Stellt das eigene Oben um, ohne dass das Bild springt: Der Blick bleibt, die Neigung dreht sich danach sanft aus.
func umrichten(neu: Basis) -> void:
	var bild := sp.oben * Basis.from_euler(Vector3(sp.nick, sp.gier, rollt))
	sp.oben = neu
	var lokal := neu.inverse() * bild
	var e := lokal.orthonormalized().get_euler()
	sp.nick = clampf(e.x, -1.5, 1.5)
	sp.gier = e.y
	rollt = e.z
	if Einstellungen.hole("ruhiger_flug"):
		if absf(rollt) > 0.25:
			blende = 1.0
		rollt = 0.0

static func _aufrichten(alt: Basis, hin: Vector3) -> Basis:
	var d := alt.y.dot(hin)
	if d < -0.9999:
		return Basis(alt.x, PI) * alt
	return (Basis(Quaternion(alt.y, hin)) * alt).orthonormalized()

func _ab(k: int) -> void:
	if auf >= 0 or satz >= 0:
		auf = -1
		satz = -1
	if k < 0:
		umrichten(Basis.IDENTITY)
		_sperre = SPERRE_S

## true = Laufen und Fliegen fallen aus
func schritt(dt: float) -> bool:
	_sperre -= dt
	_druck += dt
	blende = maxf(0.0, blende - dt * 2.2)
	rollt = move_toward(rollt, 0.0, dt * maxf(absf(rollt), 0.4) / ROLL_S * 2.0)
	var p := planeten()
	if p == null or not Spiel.frei("mondsprung") or not sp.welt.gelaende.im_all(sp.ort) or sp.sitzt or sp.gebunden or p.welt.schichtwelt.sterne.parade.laeuft():
		if aktiv() or sp.oben != Basis.IDENTITY:
			_ab(-1)
		return false
	if satz >= 0:
		_springen(p, dt)
		_nach_draussen(dt)
		return true
	if auf < 0:
		_einfangen(p, dt)
		if auf < 0:
			return false
	_laufen(p, dt)
	_nach_draussen(dt)
	return aktiv() or sp.oben != Basis.IDENTITY

func _einfangen(p: Planeten, dt: float) -> void:
	if _sperre > 0.0 or sp.am_boden:
		return
	var k := p.naechster(sp.auge() - Vector3.UP * 0.8)
	var weit := float(Sternstaub.zahlen(Spiel.bal)["mond"]["haftet_m"]) * p.schwer
	if k < 0 or not p.planet(k).halter.is_empty() or p.abstand(k, sp.ort) > weit:
		_seit = 0.0
		return
	var hin := (p.ort(k) - sp.ort).normalized()
	if sp.laufwunsch.length() > 0.2 and sp.laufwunsch.dot(hin) < 0.35 and p.schwer <= 1.0: # wer vorbeifliegen will, fliegt vorbei
		_seit = 0.0
		return
	_seit += dt
	if _seit > 0.2:
		_landen(p, k)

func _landen(p: Planeten, k: int) -> void:
	auf = k
	satz = -1
	var weg := sp.ort - p.ort(k)
	var n := weg.normalized()
	hoch = maxf(0.0, weg.length() - p.groesse(p.liste[k]))
	_tempo = minf(0.0, sp.tempo.dot(n))
	_hin = p.liste[k].bild.basis.orthonormalized().inverse() * n
	umrichten(_aufrichten(sp.oben, n))
	Klang.spiele_flach("planet_klingt_%d" % p.planet(k).sorte_nr, 1.0, 0.7)

func _laufen(p: Planeten, dt: float) -> void:
	var b := p.planet(auf)
	if not b.frei:
		_ab(-1)
		sp.tempo = Vector3.ZERO
		return
	var st := sp.steuerung
	var g := p.groesse(b)
	var dreh := b.bild.basis.orthonormalized()
	var n := (dreh * _hin).normalized()
	sp.oben = _aufrichten(sp.oben, n)
	var geh := sp.oben * Basis(Vector3.UP, sp.gier)
	var wunsch := (geh.x * st.laufen.x - geh.z * st.laufen.y).limit_length(1.0)
	sp.laufwunsch = wunsch
	var schnell := LAUF * (1.7 if st.rutschen else 1.0)
	var weg := wunsch * schnell * dt
	if weg.length() > 0.0001:
		var neu := n.rotated(n.cross(weg).normalized(), weg.length() / (g + hoch))
		sp.oben = _aufrichten(sp.oben, neu)
		umrundet += weg.length() / g
		n = neu
		_schritt += weg.length()
		if hoch <= 0.02 and _schritt > 2.1:
			_schritt = 0.0
			Klang.spiele_flach("planet_klingt_%d" % b.sorte_nr, randf_range(0.9, 1.1), 0.28)
			if st.rutschen and p.welt.schichtwelt.sterne:
				p.welt.schichtwelt.sterne.stampfen(auf) # rennt man im Kreis, dreht er sich schneller
	_hin = dreh.inverse() * n
	var zieht := Spieler.FALL * float(Sternstaub.zahlen(Spiel.bal)["mond"]["schwerkraft"]) * p.schwer
	if hoch > 0.0 or _tempo > 0.0:
		_tempo -= zieht * dt
		hoch += _tempo * dt
		if hoch <= 0.0:
			sp.kopfstoss(Vector3(0, clampf(_tempo * 0.2, -1.6, -0.2), 0))
			if _tempo < -2.0:
				sp.welt.effekte.zeigen("staub", sp.ort)
				Klang.spiele_flach("landen", 0.8, 0.4)
			hoch = 0.0
			_tempo = 0.0
	if st.springen:
		if hoch > 0.05 and _druck < 0.4: # zweimal: abheben und fliegen
			_abfliegen(n)
			return
		if hoch <= 0.05:
			var k := p.im_blick(sp.auge(), sp.blick(), SATZ_WEIT)
			if k >= 0 and k != auf and p.planet(k).halter.is_empty() and sp.nick > -0.9:
				satz = k
				auf = -1
				_seit = 0.0
				Klang.spiele_flach("springen", 0.7)
				sp.kopfstoss(Vector3(0, -1.4, 0))
				return
			_tempo = SPRUNG_V
			hoch = 0.06
			Klang.spiele_flach("springen", 0.8)
		_druck = 0.0
	if hoch > 11.0:
		_abfliegen(n)
		return
	var ort := p.ort(auf) + n * (g + hoch)
	sp.tempo = (ort - sp.ort) / maxf(dt, 0.001)
	sp.ort = ort
	sp.am_boden = hoch <= 0.0
	sp.tritt._alt = INF
	sp.flug.an = false

func _abfliegen(n: Vector3) -> void:
	sp.tempo = n * 5.0
	sp.am_boden = false
	_ab(-1)

## Ein Satz zum nächsten: in weichem Bogen, unterwegs dreht sich das Oben mit.
func _springen(p: Planeten, dt: float) -> void:
	_seit += dt
	if not p.liste[satz].frei or _seit > 5.0:
		_ab(-1)
		return
	var hin := p.ort(satz) - sp.ort
	var l := hin.length() - p.groesse(p.liste[satz])
	sp.tempo = sp.tempo.lerp(hin.normalized() * SATZ_M_S, 1.0 - exp(-dt * 3.5))
	sp.ort += sp.tempo * dt
	sp.am_boden = false
	sp.tritt._alt = INF
	sp.laufwunsch = Vector3.ZERO
	Klang.schleife("wind_flug", 0.35)
	if l < 3.5:
		_landen(p, satz)

## Die anderen sollen einen richtig herum stehen sehen.
func _nach_draussen(dt: float) -> void:
	_melden += dt
	if Netz.verbunden and _melden > 0.1:
		_melden = 0.0
		sp.welt.schichtwelt.sterne.oben_melden(sp.oben)
