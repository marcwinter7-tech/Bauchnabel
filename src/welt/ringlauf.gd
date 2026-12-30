class_name Ringlauf
extends RefCounted
## Magnetschuhe: Die Füße haften am Ring, oben ist immer weg vom Metall. Gerechnet wird in Ringkoordinaten (piercing.gd), nicht mit
## Treffern auf einem Modell, darum gibt es keine Kanten und kein Zittern. Beim Gehen dreht sich die ganze Lage des Körpers mit
## (lage), Blick und Laufrichtung bleiben darin, wie sie sind. gier und nick des Spielers gelten immer in dieser Lage.
##
## Ohne Schuhe ist der Ring ein Hindernis, auf dessen Scheitel man stehen kann.

const FANG_M := 0.8                   # so nah am Metall schnappen die Schuhe zu
const PAUSE_S := 0.6                  # so lange nach dem Lösen nicht
const RUTSCH_BREMSE := 1.6            # m/s², auf blankem Silber innen
const RUTSCH_MAX := 13.0
const SCHUB_RAUS := 0.45

var sp: Spieler
var an := false
var lage := Basis.IDENTITY            # y = oben für diesen Spieler
var fern := Vector2.ZERO              # letzter Ort am Ring, [w, v]: für Netz und Speichern
var rutscht := false
var _pause := 0.0
var _rest := Quaternion.IDENTITY      # Drehung der Kamera, die noch ausklingt
var _rest_ort := Vector3.ZERO
var _uhr := 9.0
var _hoch := 0.0                      # Rost unter den Füßen
var _angeboten := false

func _init(s: Spieler) -> void:
	sp = s

func rostwelt() -> Piercingring:
	return sp.welt.schichtwelt.piercing if sp.welt and sp.welt.schichtwelt else null

func oben() -> Vector3:
	return lage.y

static func dauer() -> float:
	return float(Piercing.zahlen(Spiel.bal)["schuhe"]["dreh_s"])

# ---------- Drehen ----------

## Neue Oben-Richtung auf dem kürzesten Weg. Genau entgegengesetzt: vornüber, wie ein Purzelbaum.
static func gedreht(alt: Basis, neu: Vector3) -> Basis:
	var c := alt.y.dot(neu)
	var q := Quaternion(alt.x, PI) if c < -0.9999 else Quaternion(alt.y, neu)
	var b := Basis(q) * alt
	# genau auf die neue Richtung setzen, damit sich über viele Schritte nichts aufschaukelt
	var x := (b.x - neu * b.x.dot(neu)).normalized()
	return Basis(x, neu, x.cross(neu))

func _umsetzen(neu: Vector3, wo: Vector3, sanft: bool) -> void:
	var alt := lage
	lage = gedreht(lage, neu)
	if sanft: # die Kamera kommt in 0,35 s nach
		_rest = ((_rest_jetzt() * alt.get_rotation_quaternion()) * lage.get_rotation_quaternion().inverse()).normalized()
		_rest_ort = _rest_ort_jetzt() + sp.ort + alt.y * Spieler.AUGE - wo - neu * Spieler.AUGE
		_uhr = 0.0
	sp.ort = wo

func _rest_jetzt() -> Quaternion:
	return _rest.slerp(Quaternion.IDENTITY, _fertig())

func _rest_ort_jetzt() -> Vector3:
	return _rest_ort * (1.0 - _fertig())

func _fertig() -> float:
	return smoothstep(0.0, 1.0, clampf(_uhr / dauer(), 0.0, 1.0))

func dreht_noch() -> bool:
	return _uhr < dauer()

# ---------- Haften ----------

func _kann() -> bool:
	var r := rostwelt()
	return r != null and Spiel.frei("magnetschuhe") and not sp.gebunden and not sp.sitzt

## Jeden Schritt vor allem anderen. true = der Ring führt die Füße
func schritt(dt: float) -> bool:
	_uhr += dt
	_pause = maxf(0.0, _pause - dt)
	var r := rostwelt()
	if an and (r == null or not Spiel.frei("magnetschuhe") or r.ohne_halt()):
		loesen(Vector3.ZERO)
	if not an:
		if _pause > 0.0 or not _kann() or r.ohne_halt() or not _greift():
			return false
	_laufen(dt)
	return true

## Nah genug am Metall, und man will auch dorthin (oder fällt darauf)?
func _greift() -> bool:
	for hoch: float in [0.0, 0.9]:
		var l := Piercing.lage(Spiel.bal, sp.ort + Vector3.UP * hoch)
		if l[2] > FANG_M:
			continue
		var n := Piercing.normale(l[0], l[1])
		var p := Piercing.punkt(Spiel.bal, l[0], l[1])
		if p.y < sp.welt.gelaende.hoehe(p.x, p.z) + 0.25:
			continue
		if (sp.tempo + sp.laufwunsch * 3.0).dot(n) < -0.5:
			haften(l[0], l[1], true)
			return true
	return false

func haften(w: float, v: float, sanft: bool) -> void:
	an = true
	fern = Vector2(w, v)
	_hoch = rostwelt().rost.rost_hoehe(w, v)
	_umsetzen(Piercing.normale(w, v), Piercing.punkt(Spiel.bal, w, v, _hoch), sanft)
	sp.am_boden = true
	sp.geschleudert = false
	sp.tempo -= lage.y * sp.tempo.dot(lage.y)
	if sanft and sp.lokal:
		rostwelt().klack(sp.ort, w, v, 1.0)
		sp.kopfstoss(Vector3(0, -0.9, 0))
		if not _angeboten and not Spiel.stand.rocko.has("kopfueber_erklaert") and lage.y.y < 0.3:
			_angeboten = true
			Spiel.stand.rocko["kopfueber_erklaert"] = true
			sp.welt.hinweis.emit("Leertaste löst die Schuhe. Wird dir schwindelig? In den Einstellungen gibt es „Ruhiger Horizont“.")

func loesen(stoss: Vector3) -> void:
	if not an:
		return
	an = false
	rutscht = false
	sp.rutscht = false
	_pause = PAUSE_S
	_umsetzen(Vector3.UP, sp.ort + lage.y * 0.05, true)
	sp.gier = wrapf(sp.gier + atan2(lage.z.x, lage.z.z), -PI, PI) # aufrecht gilt wieder die Blickrichtung der Welt
	lage = Basis.IDENTITY
	sp.tritt._alt = INF
	sp.tempo += stoss
	sp.am_boden = false
	sp._luftzeit = 1.0

func _laufen(dt: float) -> void:
	var r := rostwelt()
	var st := sp.steuerung
	if st.springen:
		var weg := lage.y
		if sp.lokal:
			Klang.spiele("schuh_loest", sp.ort)
			sp.gesprungen.emit()
		loesen(weg * (4.6 if weg.y > -0.3 else 1.6))
		return
	var vorn := lage * Vector3(-sin(sp.gier), 0, -cos(sp.gier))
	var rechts := vorn.cross(lage.y)
	var wunsch := (rechts * st.laufen.x + vorn * st.laufen.y).limit_length(1.0)
	sp.laufwunsch = wunsch
	var v0 := sp.tempo - lage.y * sp.tempo.dot(lage.y)
	rutscht = st.rutschen and wunsch.length_squared() > 0.1 and r.blank(fern.x, fern.y) and cos(fern.y) < 0.2
	if rutscht: # innen herum wie in einer Röhre: abwärts wird man schneller
		var hin := wunsch.normalized()
		var tempo := clampf(maxf(v0.length(), 4.5) + (-hin.y * 9.0 - RUTSCH_BREMSE) * dt, 0.0, RUTSCH_MAX)
		v0 = hin * tempo
	else:
		var soll := wunsch * Spiel.wert("lauftempo") * float(Piercing.zahlen(Spiel.bal)["schuhe"]["lauf_mal"]) * sp.welt.takt.lauf_mal()
		v0 = v0.lerp(soll, 1.0 - exp(-dt * 13.0))
	var l := Piercing.lage(Spiel.bal, sp.ort + v0 * dt)
	var ziel_hoch := r.rost.rost_hoehe(l[0], l[1])
	_hoch = lerpf(_hoch, ziel_hoch, 1.0 - exp(-dt * 12.0))
	var n := Piercing.normale(l[0], l[1])
	var neu := Piercing.punkt(Spiel.bal, l[0], l[1], _hoch)
	var boden := sp.welt.gelaende.hoehe(neu.x, neu.z)
	if neu.y < boden + 0.15 and n.y < 0.95: # hier steckt der Ring im Staub: absteigen
		if v0.y < 0.0:
			neu.y = boden
			loesen(Vector3.ZERO)
			sp.ort = neu + Vector3(n.x, 0, n.z) * SCHUB_RAUS + Vector3.UP * 0.05
			sp.tempo = Vector3(v0.x, 0, v0.z)
			return
	var weg := sp.ort.distance_to(neu)
	sp.tempo = v0
	fern = Vector2(l[0], l[1])
	_umsetzen(n, neu, false)
	sp.tempo = gedreht_tempo(v0, n)
	sp.am_boden = true
	sp._luftzeit = 0.0
	sp.rutscht = rutscht
	if weg > 0.001 and not rutscht:
		sp._schrittweg += weg
		if sp._schrittweg > 2.1:
			sp._schrittweg = 0.0
			if sp.lokal:
				r.klack(neu, l[0], l[1], 0.6)

## Beim Mitspieler: Lage und Ort kommen vom Netz, siehe mitspieler.gd.
func setzen(da: bool, neu: Basis) -> void:
	an = da
	lage = neu if da else Basis.IDENTITY

## Tempo in die neue Tangentialebene kippen, ohne langsamer zu werden
static func gedreht_tempo(v: Vector3, n: Vector3) -> Vector3:
	var t := v - n * v.dot(n)
	return t.normalized() * v.length() if t.length_squared() > 0.000001 else Vector3.ZERO

## Das Riesenrad dreht sich um d weiter, wer haftet, fährt mit.
func mitfahren(d: float) -> void:
	if not an:
		return
	var q := Basis(Vector3.FORWARD, d)
	var m := Piercing.mitte(Spiel.bal)
	sp.ort = m + q * (sp.ort - m)
	sp.tempo = q * sp.tempo
	lage = (q * lage).orthonormalized()
	fern.x = wrapf(fern.x + d, -PI, PI)
	var boden := sp.welt.gelaende.hoehe(sp.ort.x, sp.ort.z)
	if sp.ort.y < boden + 0.2 and absf(Vector2(sp.ort.x, sp.ort.z).length()) < Masse.rand: # man würde in den Staub gedreht
		var n := lage.y
		loesen(Vector3.ZERO)
		sp.ort = Vector3(sp.ort.x + n.x * 0.6, boden + 0.1, sp.ort.z + n.z * 0.6)

# ---------- Ohne Schuhe ----------

## Der Ring als Hindernis für einen aufrechten Körper
static func hindernis_weg(p: Vector3, r: float) -> Vector3:
	for hoch: float in [0.3, 1.2, 1.8]:
		var l := Piercing.lage(Spiel.bal, p + Vector3.UP * hoch)
		var fehlt: float = r - l[2]
		if fehlt <= 0.0 or l[2] < -3.0:
			continue
		var n := Piercing.normale(l[0], l[1])
		if n.y > 0.75: # auf dem Scheitel steht man, da schiebt nichts
			continue
		var flach := Vector3(n.x, 0, n.z)
		if n.y < -0.75 or flach.length_squared() < 0.02:
			p.y -= fehlt
		else:
			p += flach.normalized() * minf(fehlt / flach.length(), fehlt * 2.0)
	return p

## Oberseite des Rings an dieser Stelle, wenn die Füße hoch genug sind. -INF = keine
static func standhoehe(x: float, z: float, fuss: float) -> float:
	var rr := Piercing.rohr(Spiel.bal)
	if absf(z) >= rr:
		return -INF
	var weit := Piercing.gross(Spiel.bal) + sqrt(rr * rr - z * z)
	if absf(x) >= weit:
		return -INF
	var h := Piercing.mitte(Spiel.bal).y + sqrt(weit * weit - x * x)
	return h if fuss > h - 0.7 else -INF

# ---------- Kamera ----------

## Lage der Kamera im Raum des Spielers (der selbst in lage gedreht ist), auf alles andere obendrauf
func kamera(k: Camera3D) -> void:
	if not an and not dreht_noch():
		return
	var ein := lage.inverse()
	k.position += ein * _rest_ort_jetzt()
	if Einstellungen.hole("ruhiger_horizont"):
		var b := sp.blick()
		var oben_ := Vector3.UP if absf(b.y) < 0.98 else (lage * Vector3.FORWARD if b.y > 0.0 else lage * Vector3.BACK)
		k.basis = ein * Basis.looking_at(b, oben_)
	else:
		k.basis = ein * Basis(_rest_jetzt()) * lage * k.basis
