class_name Kleben
extends RefCounted
## Bewegung am Kaugummi: festhalten und klettern (Umschalt), auf Fäden stehen, federn (Trampolin), an der Blase schweben.

const REICHWEITE := 1.35              # so nah muss ein Faden oder Klumpen sein, um sich festzuhalten
const ARM := 0.95                     # so weit hängt man davon weg
const DEHNEN_S := 0.16                # so lange zieht der Faden sich lang, bevor er einen hochwirft
const DEHNT := 0.9
const BRUST := Vector3(0, 1.15, 0)
const BLASE_AB := 0.3                 # so lange muss man schon in der Luft sein

var sp: Spieler
var haelt := false                    # klebt gerade fest
var blase := 0.0                      # Restzeit der Kaugummiblase
var _blase_voll := 0.0                # 0 bis 1, erholt sich am Boden
var _faden: Faeden.Faden              # worauf man steht
var _stelle := 0.5
var _dehnt := -1.0                    # Sekunden seit dem Aufkommen, solange der Faden nachgibt
var _hoch := 0.0
var _druck_uhr := 9.0                 # seit dem letzten Druck auf Springen
var _weg := 0.0
var luft_s := 0.0                     # Zeit in der Luft, für die Auswertung

func _init(s: Spieler) -> void:
	sp = s
	_blase_voll = 1.0

func hoehle() -> Hoehle:
	return sp.welt.schichtwelt.hoehle if sp.welt.schichtwelt else null

func _kl() -> Klumpen:
	return sp.welt.schichtwelt.brocken as Klumpen

func faeden() -> Faeden:
	return _kl().faeden

func _zahlen() -> Dictionary:
	return Kaugummi.zahlen(Spiel.bal)

## Übernimmt die Bewegung, solange man klebt oder der Faden sich dehnt. true = Laufen fällt aus
func schritt(dt: float) -> bool:
	_druck_uhr = 0.0 if sp.steuerung.springen else _druck_uhr + dt
	_schweben(dt)
	if hoehle() == null or not sp.im_nabel() or sp.ort.y > Hoehle.DECKE - 1.0:
		haelt = false
		_dehnt = -1.0
		_faden = null
		return false
	if not sp.am_boden:
		luft_s += dt
	if _dehnt >= 0.0:
		_dehnen(dt)
		return true
	return _festhalten(dt)

# ---------- Festhalten und Klettern ----------

func _naechstes(p: Vector3, weite: float) -> Array: # [Ort auf der Oberfläche, Abstand] oder leer
	var aus := []
	var f := faeden().naechster(p, weite)
	if not f.is_empty():
		aus = [f[2], f[3]]
	var k := _kl().naechster(p, weite if aus.is_empty() else aus[1])
	if k[0] >= 0:
		var o := _kl().ort(k[0])
		aus = [o + (p - o).normalized() * _kl().groesse(_kl().liste[k[0]]), maxf(0.0, k[1])]
	return aus

func _festhalten(dt: float) -> bool:
	var st := sp.steuerung
	if haelt and (st.springen or not st.rutschen):
		haelt = false
		Klang.spiele_flach("kau_loest")
		if st.springen: # abspringen, dorthin wo man schaut
			var b := sp.blick()
			sp.tempo = Vector3(b.x, 0, b.z) * 4.5 + Vector3.UP * (Spieler.SPRUNG + 2.0 * maxf(0.0, b.y))
			sp._sprungwunsch = 0.0
			sp._luftzeit = 1.0
			sp.gesprungen.emit()
		return false
	if not st.rutschen or st.springen:
		return false
	if not haelt and sp.am_boden and not (sp.nick > 0.3 and st.laufen.y > 0.0):
		return false
	var da := _naechstes(sp.ort + BRUST, REICHWEITE * (1.25 if haelt else 1.0))
	if da.is_empty():
		haelt = false
		return false
	if not haelt:
		haelt = true
		Klang.spiele_flach("kau_klebt")
		sp.kopfstoss(sp.tempo.limit_length(6.0) * 0.1)
	var v := (sp.blick() * st.laufen.y + sp.blick().cross(Vector3.UP).normalized() * st.laufen.x).limit_length(1.0) * float(_zahlen()["kleben"]["klettern_m_je_s"])
	var neu := sp.ort + v * dt
	da = _naechstes(neu + BRUST, REICHWEITE * 1.6)
	if da.is_empty():
		neu = sp.ort
	elif da[1] > ARM:
		neu += ((da[0] as Vector3) - neu - BRUST).normalized() * (float(da[1]) - ARM) * minf(1.0, dt * 12.0)
	neu = hoehle().schranke(sp.welt.gelaende.begrenzen(neu, 0.7), sp.ort)
	neu.y = maxf(neu.y, sp.welt.standhoehe(neu.x, neu.z))
	_weg += neu.distance_to(sp.ort)
	if _weg > 1.1:
		_weg = 0.0
		Klang.spiele_flach("kau_schritt", 1.0, 0.7)
	sp.ort = neu
	sp.tempo = Vector3.ZERO
	sp.am_boden = false
	sp._luftzeit = 1.0
	sp._sprung_frei = true
	return true

# ---------- Fäden unter den Füßen ----------

## Höhe, auf der man steht, wenn ein Faden unter einem ist. h = Boden darunter
func boden(p: Vector3, h: float) -> float:
	_faden = null
	if hoehle() == null or sp.tempo.y > 0.5 or p.y > Hoehle.DECKE:
		return h
	var u := faeden().unter(p, maxf(0.5, -sp.tempo.y * 0.06))
	if u.is_empty() or u[2] <= h:
		return h
	_faden = u[0]
	_stelle = u[1]
	return u[2]

## Man ist gerade aufgekommen. true = es geht gleich wieder hoch, also kein Stehen
func aufgekommen(wucht: float) -> bool:
	if hoehle() == null:
		return false
	if _faden == null:
		return _auf_klumpen(wucht)
	var f := _faden
	if f.frost > 0.8:
		if wucht > 2.0 and faeden().gefroren(f):
			sp.welt.schichtwelt.schlag_melden(f.a)
		return false
	faeden().zupfen(f, clampf(wucht / 9.0, 0.25, 1.0))
	var t: Dictionary = _zahlen()["trampolin"]
	if Spiel.frei("trampolin") and (wucht > 1.5 or _druck_uhr < float(t["perfekt_s"])) and not sp.steuerung.rutschen:
		var g := _druck_uhr < float(t["perfekt_s"])
		_hoch = float(t["hoehe_perfekt_m"] if g else t["hoehe_m"])
	elif wucht > 5.0: # auch ohne Knopf federt es ein wenig: So lernt man es beim Hereinfallen
		_hoch = minf(3.2, pow(wucht * 0.42, 2.0) / (2.0 * Spieler.FALL))
	else:
		if wucht > 1.0:
			Klang.spiele("faden_boing", sp.ort, 1.3, 0.35)
		return false
	_dehnt = 0.0
	Klang.spiele("faden_dehnt", sp.ort)
	return true

func _auf_klumpen(wucht: float) -> bool:
	var k := _kl().naechster(sp.ort, 0.5)
	if k[0] >= 0 and _kl().gefroren(k[0]) and wucht > 2.0:
		sp.welt.schichtwelt.schlag_melden(k[0])
	return false

## Flummischuhe: Beim Aufkommen klirrt alles Gefrorene ringsum.
func trampeln(weit: float) -> void:
	if hoehle() == null:
		return
	for k in _kl().liste.size():
		if _kl().gefroren(k) and _kl().ort(k).distance_to(sp.ort) - _kl().groesse(_kl().liste[k]) < weit:
			sp.welt.schichtwelt.schlag_melden(k)

func _dehnen(dt: float) -> void:
	var t: Dictionary = _zahlen()["trampolin"]
	_dehnt += dt
	if _faden == null or not _faden.da:
		_dehnt = -1.0
		return
	if sp.steuerung.springen and Spiel.frei("trampolin"): # auch kurz nach dem Aufkommen zählt noch als genau richtig
		_hoch = float(t["hoehe_perfekt_m"])
	var x := clampf(_dehnt / DEHNEN_S, 0.0, 1.0)
	var tief := DEHNT * clampf(_hoch / 8.0, 0.35, 1.2) * sin(x * PI * 0.5)
	var breit := 4.0 * _stelle * (1.0 - _stelle)
	_faden.druck = tief * maxf(breit, 0.3)
	faeden()._zeichnen(_faden)
	sp.ort.y = faeden().punkt(_faden, _stelle).y + faeden().dicke(_faden, _stelle)
	sp.tempo = Vector3(sp.tempo.x, 0, sp.tempo.z)
	if x < 1.0:
		return
	_faden.druck = 0.0
	faeden()._zeichnen(_faden)
	faeden().zupfen(_faden, 1.0)
	_dehnt = -1.0
	var gross := _hoch >= float(t["hoehe_perfekt_m"]) - 0.1
	sp.tempo.y = sqrt(2.0 * Spieler.FALL * _hoch)
	sp.am_boden = false
	sp._luftzeit = 1.0
	sp._sprung_frei = true
	sp._sprungwunsch = 0.0
	sp.kopfstoss(Vector3(0, -2.4 if gross else -1.5, 0))
	Klang.spiele("faden_boing", sp.ort, (1.35 if gross else 1.0) * randf_range(0.96, 1.04))
	sp.welt.effekte.zeigen("kaugummi", sp.ort)

func steht_auf_faden() -> bool:
	return _faden != null

func tempo_mal() -> float:
	return float(_zahlen()["kleben"]["tempo_mal"]) if hoehle() and (_faden != null and _faden.frost < 0.8) else 1.0

# ---------- Blasenflug ----------

func _schweben(dt: float) -> void:
	if not Spiel.frei("blasenflug"):
		return
	var z: Dictionary = _zahlen()["blasenflug"]
	if sp.am_boden or haelt:
		_blase_voll = minf(1.0, _blase_voll + dt / float(z["erholt_am_boden_s"]))
	var will := sp.steuerung.springen_halten and not sp.am_boden and not haelt and not sp.gebunden and not sp.sitzt
	if blase > 0.0:
		blase -= dt
		if blase <= 0.0 or not will:
			blase = 0.0
			Klang.spiele_flach("blase_plopp", 1.0, 0.7)
			sp.welt.effekte.zeigen("kaugummi", sp.ort + Vector3.UP * 2.6)
			return
		sp.tempo.y = move_toward(sp.tempo.y, float(z["steigt_m_s"]), dt * 22.0)
	elif will and _blase_voll >= 1.0 and sp._luftzeit > BLASE_AB and sp.tempo.y < 1.0 and _druck_uhr > 0.12:
		blase = float(z["dauer_s"])
		_blase_voll = 0.0
		Klang.spiele_flach("blase_pustet")
