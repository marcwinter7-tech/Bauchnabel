class_name Flug
extends RefCounted
## Fliegen, frei und ohne Zeitlimit: zweimal Leertaste. Es geht dorthin, wohin man schaut, Umschalt ist schnell, Loslassen heißt schweben.
## Leertaste steigt. Aufsetzen oder noch einmal zweimal Leertaste beendet den Flug. Gilt in allen Schichten.

const DOPPELT_S := 0.35
const LUFT_S := 0.12
const HOCH := 42.0                    # über dem Bauch
const VON_OBEN := 6.0                 # wie beim Freiflug: ab hier läuft der Haarwald am Rand weich aus
const ERSTES_S := 20.0
const FEST_S := 0.35                  # nach dem Abheben landet man nicht sofort wieder

var sp: Spieler
var an := false
var schraeg := 0.0                    # Neigung des Bildes in Kurven
var geflogen_m := 0.0                 # nur zum Messen
var _druck := 9.0
var _seit := 0.0
var _erst := 0.0                      # Restzeit des ersten Mals
var _gier := 0.0

func _init(s: Spieler) -> void:
	sp = s

func erstes_mal() -> bool:
	return _erst > 0.0

func _eng() -> bool:
	var sw := sp.welt.schichtwelt
	if sw == null or not sp.im_nabel():
		return false
	var t := sw.thema
	return (t.kaugummi or t.schlote or t.milben or t.lack or t.salz) and sp.ort.y < -t.tiefe + 16.0

## Wer gerade etwas anderes tut, fliegt nicht: Seil, Klebeschuhe, Welle, Fahrzeuge gehen vor.
func _darf() -> bool:
	return (Spiel.frei("fliegen") or im_all()) and not sp.sitzt and not sp.gebunden and not sp.welt.haken.aktiv() and not sp.kleben.haelt and not (sp.welt.schichtwelt and sp.welt.schichtwelt.schlote and sp.welt.schichtwelt.schlote.surft)

func im_all() -> bool:
	return sp.welt.gelaende.im_all(sp.ort)

## true = Laufen fällt aus
func schritt(dt: float) -> bool:
	_druck += dt
	_erst = maxf(0.0, _erst - dt)
	var st := sp.steuerung
	if not _darf():
		_aus()
		return false
	if st.springen:
		if not an and not sp.am_boden and _druck < 1.2 and _druck > 0.05: # der Sprung war der erste Druck
			_abheben()
		elif an and _druck < DOPPELT_S:
			_aus()
			sp.tempo.y = minf(sp.tempo.y, 0.0)
		_druck = 0.0
	if not an and im_all() and not sp.am_boden and sp._luftzeit > LUFT_S: # hier draußen fällt nichts, man treibt
		an = true
		_seit = 0.0
		_gier = sp.gier
	if not an:
		schraeg = move_toward(schraeg, 0.0, dt)
		return false
	_seit += dt
	_fliegen(dt)
	return true

func _abheben() -> void:
	an = true
	_seit = 0.0
	_gier = sp.gier
	sp.am_boden = false
	sp.rutscht = false
	sp.geschleudert = false
	sp.tempo.y = maxf(sp.tempo.y, 3.0)
	if not bool(Spiel.stand.himmel.get("geflogen", false)):
		_erst = ERSTES_S
		Spiel.himmel_wunsch("geflogen", true)
		Klang.spiele_flach("fliegen_erstes_mal")
		if sp.welt.schichtwelt and sp.welt.schichtwelt.wolken:
			sp.welt.schichtwelt.wolken.ereignisse.alle_schauen()

func _aus() -> void:
	if an:
		an = false
		sp.welt.kulisse.von_oben(false)
		Klang.schleife("wind_flug", 0.0)

func _fliegen(dt: float) -> void:
	var st := sp.steuerung
	var w := sp.welt
	var g := w.gelaende
	var rechts := Vector3(cos(sp.gier), 0, -sin(sp.gier))
	var hoch := 0.0 if sp.windhose.dreht() else float(st.springen_halten and _seit > 0.25)
	var wunsch := (sp.blick() * st.laufen.y + rechts * st.laufen.x + Vector3.UP * hoch * 0.7).limit_length(1.0)
	sp.laufwunsch = wunsch
	sp.tempo = Wolken.flugschritt(sp.tempo, wunsch * Wolken.flugtempo(Spiel.bal, st.rutschen, _eng()), dt)
	var war := sp.ort
	var neu := g.begrenzen(sp._in_den_schlund(war + sp.tempo * dt), 0.7)
	if sp.kleben.hoehle():
		neu = sp.kleben.hoehle().schranke(neu, war)
	elif w.schichtwelt and w.schichtwelt.schlote and sp.im_nabel():
		neu = w.schichtwelt.schlote.schranke(neu, war)
	if not Wolkenwolle.im_himmel(neu) or not (w.schichtwelt and w.schichtwelt.wolken): # Wolken sind weich, durch sie fliegt man hindurch
		neu = w.hindernisse_weg(neu, 0.4, false, war, 14.0 * dt)
	if not sp.im_nabel():
		neu.y = minf(neu.y, HOCH)
	var boden := w.standhoehe(neu.x, neu.z)
	var tuch := w.lager.zuwachs.tuch(neu)
	if war.y > tuch - 0.5:
		boden = maxf(boden, tuch)
	if boden > neu.y + 1.6 and boden > war.y + 1.6: # eine Wand, kein Hang: daran hinauf
		neu = Vector3(war.x, war.y + 6.0 * dt, war.z)
	elif neu.y <= boden + 0.02:
		neu.y = move_toward(war.y, boden, 14.0 * dt) if boden > war.y else boden
		if _seit > FEST_S and wunsch.y < 0.25 and not st.rutschen and hoch == 0.0:
			sp.ort = neu
			var wucht := maxf(0.0, -sp.tempo.y) * 0.5
			_aus()
			sp.am_boden = true
			sp._luftzeit = 0.0
			sp.tempo.y = 0.0
			sp.gelandet.emit(maxf(wucht, 2.0))
			return
		sp.tempo.y = maxf(sp.tempo.y, 0.0)
	if dt > 0.0: # wer hängen bleibt, wird nicht weiter dagegen gedrückt
		sp.tempo = sp.tempo.lerp((neu - war) / dt, 0.5)
	geflogen_m += neu.distance_to(war)
	sp.ort = neu
	sp.am_boden = false
	sp._luftzeit = 1.0
	sp.tritt._alt = INF
	w.kulisse.von_oben(not sp.im_nabel() and neu.y - g.haut(neu.x, neu.z) > VON_OBEN)
	var ruhig: bool = Einstellungen.hole("ruhiger_flug")
	var dreh := wrapf(sp.gier - _gier, -PI, PI) / maxf(dt, 0.001)
	_gier = sp.gier
	var v := sp.tempo.length()
	schraeg = lerpf(schraeg, 0.0 if ruhig else clampf(dreh * 0.10 - st.laufen.x * 0.10, -0.32, 0.32) * smoothstep(3.0, 16.0, v), 1.0 - exp(-dt * 3.5))
	Klang.schleife("wind_flug", smoothstep(3.0, 28.0, v) * 0.9, 0.8 + 0.012 * v)
	if v > 6.0:
		w.fusselfeld.stossen(neu + Vector3.UP * 0.4, 2.2, sp.tempo * 0.35) # eine Furche in allem, was lose darunter liegt
