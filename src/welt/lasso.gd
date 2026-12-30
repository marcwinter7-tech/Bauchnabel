class_name Lasso
extends RefCounted
## Schwerkraftlasso, ein altes Haargummi. Linke Taste halten: Es kreist über dem Kopf. Loslassen: Es fliegt und legt sich um einen
## Planeten. Der hängt dann am Seil, auch wenn man zum Sauger wechselt, und die Kraft arbeitet durchgehend in ihm und in allem, was
## er berührt. Noch einmal klicken löst ihn mit seinem Schwung.
##   Umlaufbahn: Bis zu drei kreisen um einen, was nahe kommt, schließt sich von selbst an.
##   Planetenschleuder: Hängt er schon, holt Halten Schwung, Loslassen schleudert ihn mit etwas Zielhilfe.

const TAKT_S := 0.4
const KLICK_S := 0.24                 # kürzer gedrückt heißt: lösen
const DREHT_S := 1.0                  # bis das Lasso voll kreist
const FLUG_M_S := 60.0
const FAENGT_VON_SELBST := 14.0

var sp: Spieler
var an := false                       # kreist oder arbeitet
var schwung := 0.0                    # 0 bis 1: kreist über dem Kopf
var ziel := -1
var gefangen := 0                     # nur zum Messen
var geschleudert := 0
var _haelt_s := 0.0
var _vorher := false
var _puffer := 0.0
var _uhr := 0.0
var _flug := -1.0                     # Restzeit, bis die Schlinge ankommt
var _flug_ziel := -1
var _wirkt := PackedInt32Array()      # geschleudert und noch am Arbeiten
var _pause := 0.0
var _selbst := 0.0
var _kreis := 0.0

func _init(s: Spieler) -> void:
	sp = s

func raum() -> Sternenraum:
	return sp.welt.schichtwelt.sterne if sp.welt.schichtwelt else null

func in_der_hand() -> bool:
	return sp.werkzeug in ["schwerkraftlasso", "urknall"]

func wahl() -> String:
	return Kaeufe.gewaehlt(Spiel.bal, Spiel.stand, Spiel.profil, "lasso")

func kraft() -> float:
	return Blitzgabel.kraft() * (1.4 if Umbau.getragen(Spiel.stand, Spiel.profil) == "urknall" else 1.0)

func am_seil() -> PackedInt32Array:
	var r := raum()
	return r.planeten.gehalten_von(sp.id) if r else PackedInt32Array()

func schritt(dt: float) -> void:
	var r := raum()
	_pause -= dt
	an = false
	if r == null or not Spiel.frei("lasso") or not sp.im_nabel() or not sp.welt.gelaende.im_all(sp.ort) or r.parade.laeuft():
		schwung = 0.0
		_flug = -1.0
		_vorher = sp.steuerung.saugen
		_wirkt.clear()
		if r and r.parade.laeuft():
			_parade(r, dt)
		return
	var p := r.planeten
	var hat := p.gehalten_von(sp.id)
	var umlauf := wahl() == "umlaufbahn"
	var schleuder := wahl() == "planetenschleuder"
	var voll := hat.size() >= Sternstaub.hoechstens(Spiel.bal, umlauf)
	var reicht := float(Sternstaub.zahlen(Spiel.bal)["lasso"]["reichweite_m"])
	ziel = -1
	sp.lasso_zieht = false
	var dreht := false
	if _flug >= 0.0:
		_flug -= dt
		if _flug < 0.0:
			r.fangen(_flug_ziel)
			gefangen += 1
	if in_der_hand():
		ziel = p.im_blick(sp.auge(), sp.blick(), reicht)
		if ziel in hat:
			ziel = -1
		var haelt := sp.steuerung.saugen and _pause <= 0.0
		if haelt:
			_haelt_s += dt
			if not voll:
				schwung = minf(1.0, schwung + dt / DREHT_S)
				dreht = true
			elif schleuder and _haelt_s > KLICK_S:
				schwung = minf(1.0, schwung + dt / Sternstaub.SCHLEUDER_VOLL_S)
				r.wirbeln(hat[0], schwung)
				dreht = true
			elif not umlauf:
				sp.lasso_zieht = _haelt_s > KLICK_S # heranziehen
		elif _vorher:
			_los(r, hat, voll, schleuder)
		else:
			schwung = 0.0
			_haelt_s = 0.0
		_vorher = haelt
	else:
		_vorher = false
		schwung = 0.0
		_haelt_s = 0.0
	_kreisen(dreht, dt)
	if umlauf and not hat.is_empty() and not voll:
		_selbst -= dt
		if _selbst <= 0.0: # was nahe vorbeikommt, schließt sich an
			_selbst = 1.2
			for k in p.liste.size():
				if p.liste[k].frei and k not in hat and p.planet(k).halter.is_empty() and p.abstand(k, sp.auge()) < FAENGT_VON_SELBST:
					r.fangen(k)
					break
	_arbeiten(p, hat, reicht, dreht or schwung > 0.0, dt)

func _los(r: Sternenraum, hat: PackedInt32Array, voll: bool, schleuder: bool) -> void:
	var p := r.planeten
	var kurz := _haelt_s < KLICK_S
	var freund := _freund_im_blick() if not kurz and (ziel < 0 or not voll) else -1
	if freund >= 0:
		r.freund_fangen(freund)
		_pause = 0.5
		Klang.spiele_flach("lasso_wirft")
		sp.ansicht.schuss()
	elif not voll:
		if ziel >= 0:
			_flug_ziel = ziel
			_flug = 0.18 + p.abstand(ziel, sp.auge()) / FLUG_M_S
			_pause = _flug + 0.25
			r.wurf_zeigen(ziel, _flug)
			Klang.spiele_flach("lasso_wirft")
			sp.ansicht.schuss()
			sp.ansicht.rueckstoss(Vector3(0, 0.1, -0.8), Vector3(-0.6, 0, 0))
		elif kurz and not hat.is_empty():
			_loesen(r, hat[0])
		elif not kurz:
			Klang.spiele_flach("lasso_loest", 1.2, 0.5)
			sp.welt.hinweis.emit("Zu weit weg. Das Haargummi reicht 25 Meter.")
			_pause = 0.4
	elif schleuder and not kurz:
		_schleudern(r, hat[0])
	elif kurz:
		_loesen(r, hat[0])
	schwung = 0.0
	_haelt_s = 0.0

## Ein Mitspieler, der genau in der Mitte des Bildes schwebt und näher ist als der Planet dahinter
func _freund_im_blick() -> int:
	var p := raum().planeten
	for id: int in sp.welt.spieler:
		var s: Spieler = sp.welt.spieler[id]
		if s == sp or not s.visible:
			continue
		var d := s.ort + s.oben.y - sp.auge()
		if d.length() < 25.0 and d.angle_to(sp.blick()) < 0.5 / d.length() + 0.05 and (ziel < 0 or d.length() < p.abstand(ziel, sp.auge())):
			return id
	return -1

func _loesen(r: Sternenraum, k: int) -> void:
	r.loslassen(k, Vector3.ZERO)
	_pause = 0.35
	Klang.spiele_flach("lasso_loest")

func _schleudern(r: Sternenraum, k: int) -> void:
	var p := r.planeten
	var o := p.ort(k)
	var j := Sternstaub.schleuderziel(Spiel.bal, o, (sp.auge() + sp.blick() * 45.0 - o).normalized(), p.alle_orte(), k)
	var hin := (p.ort(j) - o).normalized() if j >= 0 else sp.blick()
	r.loslassen(k, hin * lerpf(8.0, Planeten.SCHNELL, schwung))
	_wirkt = PackedInt32Array([k])
	geschleudert += 1
	_pause = 0.3
	Klang.spiele_flach("lasso_wirft", 0.8)
	sp.ansicht.rueckstoss(Vector3(0, 0.2, -1.4), Vector3(-1.2, 0, 0))
	sp.wackeln(0.25)

func _kreisen(dreht: bool, dt: float) -> void:
	_kreis += dt * lerpf(4.0, 13.0, schwung) if dreht else 0.0
	Klang.schleife("lasso_kreist", 0.35 + 0.65 * schwung if dreht else 0.0, 0.8 + 0.5 * schwung)

func kreiswinkel() -> float:
	return _kreis

func _arbeiten(p: Planeten, hat: PackedInt32Array, reicht: float, haelt: bool, dt: float) -> void:
	_wirkt = PackedInt32Array(Array(_wirkt).filter(func(k: int) -> bool: return p.liste[k].frei and (p.planet(k).fliegt > 0.0 or not p.planet(k).beruehrt.is_empty() or p.planet(k).tempo.length() > 1.0)))
	var halt := hat.duplicate()
	for k in _wirkt:
		if k not in halt:
			halt.append(k)
	var nah := -1
	if halt.is_empty():
		if not haelt: # ohne Planet arbeitet es, solange es kreist
			_puffer = 0.0
			return
		nah = ziel if ziel >= 0 else p.naechster(sp.auge())
		if nah < 0 or p.abstand(nah, sp.auge()) > reicht:
			_puffer = 0.0
			return
	an = true
	_puffer += kraft() * dt
	_uhr += dt
	if _uhr < TAKT_S:
		return
	_uhr = 0.0
	var dran := PackedInt32Array()
	for k in halt:
		dran.append_array(p.beruehrte(k))
	if nah < 0:
		nah = p.naechster(p.ort(halt[0]), halt[0])
	var fehlt := {}
	for k in halt + dran + PackedInt32Array([nah]):
		if k >= 0:
			fehlt[k] = p.fehlt(k)
	var teile := Sternstaub.verteilen(_puffer, halt, dran, nah, fehlt)
	_puffer = 0.0
	for k: int in teile:
		if teile[k] > 0.0:
			sp.welt.schichtwelt.arbeit_melden(k, teile[k], kraft())
			p.zieht_an(k, sp.ort)

## Während der Planetenparade zieht dasselbe Lasso die sieben auf ihre Linie.
func _parade(r: Sternenraum, dt: float) -> void:
	if not in_der_hand():
		return
	ziel = r.parade.im_blick(sp)
	an = sp.steuerung.saugen and ziel >= 0
	_kreisen(an, dt)
	if an:
		r.parade.ziehen(ziel)

func aufforderung() -> String:
	var r := raum()
	if r == null or not in_der_hand() or r.parade.laeuft():
		return ""
	var hat := am_seil()
	if hat.is_empty():
		return "Linke Taste halten und loslassen: %s einfangen" % Sternstaub.NAMEN[r.planeten.planet(ziel).sorte_nr] if ziel >= 0 else ""
	if hat.size() >= Sternstaub.hoechstens(Spiel.bal, wahl() == "umlaufbahn") and gefangen < 4:
		return "Halten: Schwung holen. Loslassen: schleudern. Kurz klicken: lösen" if wahl() == "planetenschleuder" else "Zieht ihn gegen andere Planeten! Kurz klicken: lösen"
	return ""
