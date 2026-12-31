class_name Reitmilbe
extends Node3D
## Reitmilben: Jeder Spieler hat seine eigene. N pfeift sie herbei, noch einmal N steigt auf und wieder ab.
## Sie rennt, springt, klettert die Wände des Schachts hinauf bis auf den Bauch und frisst unterwegs Loses in den Tank.
## Jeder rechnet seine eigene und schickt den anderen nur Lage und Tat. Name und Hut stehen im Spielstand.

const NAH := 3.6
const SITZ := 1.19                    # so hoch über ihren Füßen sind die Füße des Reiters
const SITZ_WAND := 1.35               # an der Wand so weit von ihr weg
const SPRUNG := 8.5
const HOLT := 15.0                    # m/s, wenn sie gerufen wird
const RADIUS := 0.75
const GREIFT := 0.35                  # Stufen bis hier nimmt sie im Lauf, darüber wird geklettert
const SENDEN_S := 0.066
const HUETE := ["", "nuss", "erbse", "zylinder", "party"]
const NAMEN := ["Fluse", "Knäuel", "Bommel", "Zausel", "Puschel", "Wuschel", "Filzchen", "Mopsi", "Troll", "Krümel"]

enum Tat {WARTET, KOMMT, LAEUFT, KLETTERT, FLIEGT, FRISST, KUSCHELT}

class Tier:
	var rest := Vector3.ZERO          # so weit hängt das Bild nach einem Satz noch hinterher
	var ort := Vector3.INF
	var vorn := Vector3.BACK          # wohin sie schaut
	var hoch := Vector3.UP
	var tempo := Vector3.ZERO
	var tat := Tat.WARTET
	var bild: Node3D
	var ap: AnimationPlayer
	var hut_ort: Node3D
	var hut := "-"
	var soll_ort := Vector3.INF       # nur bei den anderen: kommt übers Netz
	var soll_vorn := Vector3.BACK
	var soll_hoch := Vector3.UP
	var geritten := false
	var kaut := 0.0

var welt: Welt
var tiere: Dictionary = {}            # Netznummer -> Tier
var reitet := false
var an_wand := false
var name_offen := false               # das Kärtchen mit Namen und Hut ist offen
var geritten_m := 0.0                 # für die Erklärung am Anfang

var _in_luft := false
var _sende := 0.0
var _kuschelt := 0.0
var _winkel := 0.0                    # Lage an der Wand
var _satt := 0.0
var _schritt := 0.0

func zahlen() -> Dictionary:
	return Milben.stadt(Spiel.bal)["reitmilbe"]

func meine() -> Tier:
	return tiere.get(welt.ich.id) if welt.ich else null

func nah(p: Vector3) -> bool:
	var t := meine()
	return t != null and not reitet and t.ort.distance_to(p) < NAH

func frei() -> bool:
	return Spiel.frei("reitmilbe")

func daten(id: int) -> Dictionary:
	var d: Dictionary = Spiel.stand.spieler_daten(Spiel.profil_von(id)).get("milbe", {})
	return d if d.has("name") else {"name": NAMEN[id % NAMEN.size()], "hut": "nuss"}

func aufforderung() -> String:
	if reitet or not nah(welt.ich.ort):
		return ""
	return "N: Auf %s reiten     E: Name und Hut" % daten(welt.ich.id)["name"]

func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	if not frei():
		return
	var ich := welt.ich
	if ich.steuerung.milbe_neu:
		_taste()
	var t := meine()
	if t:
		if reitet and (ich.gebunden or welt.anfall.laeuft or not ich.sitzt):
			absteigen(false)
		if reitet:
			_reiten(t, dt)
		else:
			_allein(t, dt)
		_fressen(t, dt)
		_sende -= dt
		if Netz.verbunden and _sende <= 0.0:
			_sende = SENDEN_S
			_lage.rpc(t.ort, t.vorn, t.hoch, t.tat, reitet)
	for id: int in tiere:
		_zeigen(id, tiere[id], dt)
	_traben(t)

# ---------- Rufen, auf- und absteigen ----------

func _taste() -> void:
	var ich := welt.ich
	if reitet:
		absteigen(true)
	elif ich.gebunden or ich.sitzt or welt.anfall.laeuft:
		return
	elif nah(ich.ort) and meine().tat != Tat.KOMMT:
		aufsteigen()
	else:
		rufen()

func rufen() -> void:
	var ich := welt.ich
	var t := _tier(ich.id)
	Klang.spiele_flach("pfiff_kurz" if Klang.kennt("pfiff_kurz") else "reitmilbe_kommt")
	if t.ort == Vector3.INF or t.ort.distance_to(ich.ort) > 26.0 or an_wand:
		var p := ich.ort - Vector3(ich.blick().x, 0, ich.blick().z).normalized() * 11.0
		p = _im_feld(p)
		p.y = welt.standhoehe(p.x, p.z)
		if absf(p.y - ich.ort.y) > 9.0: # hinter einem ist gerade nur Tiefe
			p = ich.ort + Vector3(ich.blick().x, 0, ich.blick().z).normalized() * 2.0
			p.y = welt.standhoehe(p.x, p.z)
		t.ort = p
		welt.effekte.zeigen("staub", p + Vector3.UP * 0.5)
	an_wand = false
	_in_luft = false
	t.hoch = Vector3.UP
	t.tempo = Vector3.ZERO
	t.tat = Tat.KOMMT
	Nachlauf.spiele(t.ap, "kommen", 0.1)
	Klang.spiele("reitmilbe_kommt", t.ort)

func aufsteigen() -> void:
	var ich := welt.ich
	var t := meine()
	reitet = true
	ich.sitzt = true
	ich.am_boden = true
	an_wand = false
	_in_luft = false
	t.tempo = Vector3.ZERO
	ich.kopfstoss(Vector3(0, -1.6, 0))
	Klang.spiele("reitmilbe_schnurrt", t.ort)
	if geritten_m < 1.0:
		welt.hinweis.emit("%s trägt dich: WASD reiten, Leertaste springen. Gegen die Wand reiten, dann klettert ihr hoch. N steigt ab." % daten(ich.id)["name"])

func absteigen(mit_schwung: bool) -> void:
	var ich := welt.ich
	var t := meine()
	reitet = false
	if not ich.gebunden:
		ich.sitzt = false
	t.geritten = false
	if mit_schwung:
		var seite := t.vorn.cross(t.hoch)
		if an_wand: # beide lassen los
			ich.schleudern(t.hoch * 5.0 + Vector3.UP * 3.0)
		else:
			ich.schleudern(seite * 3.2 + Vector3.UP * 4.5 + t.tempo * 0.5)
	if an_wand:
		an_wand = false
		_in_luft = true
		t.tempo = t.hoch * 3.0
	_kuschelt = 1.5 if mit_schwung and not _in_luft else 0.0

func springen(t: Tier) -> void:
	if an_wand: # sie stößt sich ab
		an_wand = false
		t.tempo = t.hoch * 7.0 + Vector3.UP * 5.0
	else:
		t.tempo.y = SPRUNG
	_in_luft = true
	Nachlauf.spiele(t.ap, "springen", 0.08)
	Klang.spiele("federsprung", t.ort, 0.75, 0.6)
	welt.effekte.zeigen("staub", t.ort)

# ---------- Bewegung ----------

func _reiten(t: Tier, dt: float) -> void:
	var ich := welt.ich
	var st := ich.steuerung
	var vorn := Vector3(-sin(ich.gier), 0, -cos(ich.gier))
	var wunsch := (Vector3(-vorn.z, 0, vorn.x) * st.laufen.x + vorn * st.laufen.y).limit_length(1.0)
	ich.laufwunsch = wunsch
	if st.springen and not _in_luft:
		springen(t)
	var vorher := t.ort
	if an_wand:
		_an_der_wand(t, wunsch, dt)
	else:
		_am_boden(t, wunsch * float(zahlen()["tempo_m_s"]), dt)
	geritten_m += vorher.distance_to(t.ort)
	# Über die Kante oder an die Wand geht es mit einem Satz. Zu sehen ist davon ein weicher Schwung, kein Sprung von einem Bild aufs nächste
	var satz := t.ort - vorher - t.tempo * dt
	if satz.length() > 0.3 and satz.length() < 6.0:
		t.rest -= satz
	t.rest *= exp(-dt * 7.0)
	# Der Reiter sitzt oben auf dem Rücken und wippt im Takt der Schritte
	_schritt += vorher.distance_to(t.ort)
	var wippt := absf(sin(_schritt * 0.9)) * 0.09 * clampf(t.tempo.length() / 8.0, 0.0, 1.0)
	var oben := clampf(t.hoch.y, 0.0, 1.0)
	ich.ort = t.ort + t.rest + t.hoch * lerpf(SITZ_WAND, SITZ, oben) - Vector3.UP * (1.0 - oben) * 0.9 + Vector3.UP * wippt
	ich.tempo = Vector3.ZERO
	ich.am_boden = true

func _im_feld(p: Vector3) -> Vector3:
	return welt.gelaende.begrenzen(p, 0.9)

func _am_boden(t: Tier, soll: Vector3, dt: float) -> void:
	var flach := Vector3(t.tempo.x, 0, t.tempo.z).lerp(soll, 1.0 - exp(-dt * (1.6 if _in_luft else 7.0)))
	t.tempo = Vector3(flach.x, t.tempo.y, flach.z)
	var neu := t.ort + flach * dt
	var frei := _im_feld(neu)
	# Gegen die Schachtwand: hinauf
	if reitet and soll.length() > 1.0 and Vector2(frei.x - neu.x, frei.z - neu.z).length() > 0.0005 and welt.gelaende.tief and t.ort.y < Gelaende.LIPPE:
		var hinaus := Vector3(t.ort.x, 0, t.ort.z).normalized()
		if soll.normalized().dot(hinaus) > 0.35:
			_anhaften(t)
			return
	frei = welt.hindernisse_weg(frei, RADIUS, false, t.ort, Spieler.SCHUB_GEHT * dt if soll.length() > 1.0 else Spieler.SCHUB * dt)
	neu = Vector3(frei.x, t.ort.y, frei.z)
	var boden := welt.standhoehe(neu.x, neu.z)
	if _in_luft:
		t.tempo.y = maxf(t.tempo.y - Spieler.FALL * dt, -30.0)
		neu.y = t.ort.y + t.tempo.y * dt
		if neu.y <= boden:
			if boden - neu.y > 1.2 and boden - t.ort.y > 1.2: # vor einer Stufe: daran hoch
				neu = Vector3(t.ort.x, maxf(t.ort.y, welt.standhoehe(t.ort.x, t.ort.z)), t.ort.z)
			else:
				neu.y = boden
			_aufkommen(t, -t.tempo.y)
	else:
		var hebt := boden - t.ort.y
		var steigt := float(zahlen()["klettert_m_s"]) * dt
		if hebt > GREIFT * 0.5 and hebt > steigt: # steile Flanke: So viel vom Weg, wie die Beine schaffen
			var teil := clampf(steigt / hebt, 0.0, 1.0)
			neu = Vector3(lerpf(t.ort.x, neu.x, teil), 0, lerpf(t.ort.z, neu.z, teil))
			boden = welt.standhoehe(neu.x, neu.z)
			neu.y = move_toward(t.ort.y, boden, steigt)
		elif hebt < -2.2:
			if reitet and _am_nabelrand(neu):
				_anhaften(t)
				return
			_in_luft = true
			t.tempo.y = 0.0
			neu.y = t.ort.y
		else:
			neu.y = lerpf(t.ort.y, boden, 1.0 - exp(-dt * 18.0))
			t.tempo.y = 0.0
	t.ort = neu
	var n := Vector3.UP if _in_luft else _normale(neu)
	t.hoch = t.hoch.slerp(n, 1.0 - exp(-dt * 7.0)).normalized()
	if flach.length() > 0.6:
		_drehen(t, flach.normalized(), dt)
	t.tat = Tat.FLIEGT if _in_luft else Tat.KLETTERT if t.hoch.y < 0.72 and flach.length() > 0.6 else Tat.LAEUFT if flach.length() > 0.6 else Tat.WARTET

func _normale(p: Vector3) -> Vector3:
	var e := 0.7
	var n := Vector3(welt.standhoehe(p.x - e, p.z) - welt.standhoehe(p.x + e, p.z), 2.0 * e, welt.standhoehe(p.x, p.z - e) - welt.standhoehe(p.x, p.z + e)).normalized()
	return Vector3.UP.slerp(n, minf(1.0, 1.15 / maxf(n.angle_to(Vector3.UP), 0.01))) if n.is_finite() else Vector3.UP

func _drehen(t: Tier, hin: Vector3, dt: float) -> void:
	var v := (t.vorn - t.hoch * t.vorn.dot(t.hoch))
	var w := (hin - t.hoch * hin.dot(t.hoch))
	if v.length() < 0.01 or w.length() < 0.01:
		return
	v = v.normalized()
	w = w.normalized()
	var a := v.signed_angle_to(w, t.hoch)
	t.vorn = v.rotated(t.hoch.normalized(), a * (1.0 - exp(-dt * 9.0)))

func _aufkommen(t: Tier, wucht: float) -> void:
	_in_luft = false
	t.tempo.y = 0.0
	Klang.spiele("landen", t.ort, 0.7, clampf(wucht * 0.06, 0.1, 1.0))
	if wucht > 5.0:
		welt.effekte.zeigen("staub", t.ort)
		welt.fusselfeld.stossen(t.ort + Vector3.UP * 0.3, minf(3.0, wucht * 0.16), Vector3.UP * 3.0)
		if reitet:
			welt.ich.kopfstoss(Vector3(0, -clampf(wucht * 0.2, 0.6, 3.2), 0))

# ---------- An der Wand ----------

func _am_nabelrand(p: Vector3) -> bool:
	var r := Vector2(p.x, p.z).length()
	return welt.gelaende.tief and r < Gelaende.NABEL_RADIUS + 0.6 and t_hoch(p) > -14.0

func t_hoch(p: Vector3) -> float:
	return meine().ort.y if meine() else p.y

func _anhaften(t: Tier) -> void:
	an_wand = true
	_in_luft = false
	_winkel = atan2(t.ort.x, t.ort.z)
	t.tempo = Vector3.ZERO
	Klang.spiele("landen", t.ort, 1.2, 0.4)
	welt.effekte.zeigen("staub", t.ort)

## Abstand der Wand von der Mitte in dieser Höhe. Oben geht sie in die Haut des Nabelrands über.
func wand_bei(winkel: float, y: float) -> float:
	var g := welt.gelaende
	var unten := g.wand(y) - 0.05
	if y < Gelaende.LIPPE - 5.0:
		return unten
	var a := Vector2(sin(winkel), cos(winkel))
	var von := unten
	var bis := Gelaende.NABEL_RADIUS + 3.0
	if g.haut(a.x * von, a.y * von) >= y:
		return unten
	for k in 10:
		var m := (von + bis) * 0.5
		if g.haut(a.x * m, a.y * m) < y: von = m
		else: bis = m
	return lerpf(unten, von, smoothstep(Gelaende.LIPPE - 5.0, Gelaende.LIPPE - 1.0, y))

func _an_der_wand(t: Tier, wunsch: Vector3, dt: float) -> void:
	var hinaus := Vector3(sin(_winkel), 0, cos(_winkel))
	var quer := Vector3(cos(_winkel), 0, -sin(_winkel))
	var v := float(zahlen()["klettert_m_s"])
	var auf := wunsch.dot(hinaus) * v
	var seit := wunsch.dot(quer) * v
	if auf < 0.0:
		auf *= 1.6 # hinunter geht es schneller
	t.tempo = t.tempo.lerp(Vector3.UP * auf + quer * seit, 1.0 - exp(-dt * 8.0))
	var y := t.ort.y + t.tempo.y * dt
	var r := wand_bei(_winkel, y)
	_winkel = wrapf(_winkel + t.tempo.dot(quer) * dt / maxf(r, 1.0), -PI, PI)
	hinaus = Vector3(sin(_winkel), 0, cos(_winkel))
	r = wand_bei(_winkel, y)
	var r2 := wand_bei(_winkel, y + 0.8)
	var hang := (Vector3.UP * 0.8 + hinaus * (r2 - r)).normalized()  # die Wand hinauf
	var n := quer.cross(hang)
	n = (n if n.dot(hinaus) < 0.0 else -n).normalized()
	t.ort = hinaus * r + Vector3.UP * y
	t.hoch = t.hoch.slerp(n, 1.0 - exp(-dt * 9.0)).normalized()
	if t.tempo.length() > 0.5:
		_drehen(t, (hang * t.tempo.y + quer * t.tempo.dot(quer)).normalized(), dt)
	else:
		_drehen(t, hang, dt * 0.3)
	t.tat = Tat.KLETTERT if t.tempo.length() > 0.4 else Tat.WARTET
	# Oben angekommen oder unten auf dem Boden
	if r > Gelaende.NABEL_RADIUS + 0.4 and y > Gelaende.LIPPE:
		an_wand = false
		t.ort = hinaus * (Gelaende.NABEL_RADIUS + 1.0)
		t.ort.y = welt.standhoehe(t.ort.x, t.ort.z)
		t.tempo = hinaus * v
		return
	var fuss := hinaus * minf(r - 0.9, Masse.rand - 0.3)
	var boden := welt.standhoehe(fuss.x, fuss.z)
	if y <= boden + 0.1 and (auf < 0.0 or y < boden - 0.6):
		an_wand = false
		t.ort = Vector3(fuss.x, boden, fuss.z)
		t.tempo = -hinaus * 3.0

# ---------- Wenn niemand reitet ----------

func _allein(t: Tier, dt: float) -> void:
	var ich := welt.ich
	var hin := ich.ort - t.ort
	hin.y = 0.0
	if t.tat == Tat.KOMMT:
		var weit := hin.length()
		if weit < 2.3 or ich.ort.distance_to(t.ort) > 60.0:
			t.tat = Tat.KUSCHELT
			_kuschelt = 1.5
			Klang.spiele("reitmilbe_schnurrt", t.ort)
			return
		_am_boden(t, hin / weit * minf(HOLT, weit * 3.0 + 2.0), dt)
		t.tat = Tat.KOMMT
		_stockt = _stockt + dt if t.tempo.length() < 2.0 else 0.0
		if _stockt > 1.2: # ein Haus steht im Weg: Sie springt daneben
			_stockt = 0.0
			var p := _im_feld(ich.ort - hin / weit * 2.6)
			t.ort = Vector3(p.x, welt.standhoehe(p.x, p.z), p.z)
			welt.effekte.zeigen("staub", t.ort)
		return
	_am_boden(t, Vector3.ZERO, dt)
	_kuschelt = maxf(0.0, _kuschelt - dt)
	if hin.length() > 0.8 and hin.length() < 30.0: # sie schaut einem nach
		_drehen(t, hin.normalized(), dt * 0.35)
	if _kuschelt > 0.0 and not _in_luft:
		t.tat = Tat.KUSCHELT

var _stockt := 0.0

## Unterwegs verschwindet alles Lose in ihrem Umkreis und landet im Tank des Reiters.
func _fressen(t: Tier, dt: float) -> void:
	_satt = maxf(0.0, _satt - dt)
	t.kaut = maxf(0.0, t.kaut - dt)
	if not reitet or not Spiel.frei("handsauger"):
		return
	var z := zahlen()
	var n := welt.ich.saugen.einholen(t.ort + t.vorn * 0.6 + t.hoch * 0.5, float(z["frisst_radius_m"]), float(z["frisst_anteil"]), dt)
	if n > 0 and _satt <= 0.0:
		_satt = 0.32
		t.kaut = 0.4
		Klang.spiele("reitmilbe_frisst", t.ort, randf_range(0.94, 1.06), 0.8)

# ---------- Bild und Klang ----------

func _tier(id: int) -> Tier:
	if tiere.has(id):
		return tiere[id]
	var t := Tier.new()
	t.bild = Modelle.laden("reitmilbe")
	add_child(t.bild)
	t.ap = t.bild.find_child("AnimationPlayer", true, false)
	for a: String in ["ruhe", "laufen", "klettern"]:
		t.ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	t.hut_ort = t.bild.find_child("Hut", true, false)
	tiere[id] = t
	return t

func _hut_zeigen(id: int, t: Tier) -> void:
	var hut := str(daten(id)["hut"])
	if hut == t.hut:
		return
	t.hut = hut
	for n in t.hut_ort.get_children():
		n.queue_free()
	if hut == "":
		return
	var alle := Modelle.laden("milbe")
	for n: Node3D in alle.find_children("Hut_*", "Node3D", true, false):
		if n.name == "Hut_" + hut:
			n.get_parent().remove_child(n)
			n.owner = null
			n.transform = Transform3D.IDENTITY
			n.visible = true
			t.hut_ort.add_child(n)
			break
	alle.queue_free()

func _zeigen(id: int, t: Tier, dt: float) -> void:
	if id != welt.ich.id:
		if t.soll_ort == Vector3.INF:
			return
		var f := 1.0 - exp(-dt * 14.0)
		t.ort = t.ort.lerp(t.soll_ort, f) if t.ort != Vector3.INF and t.ort.distance_to(t.soll_ort) < 12.0 else t.soll_ort
		t.vorn = t.vorn.lerp(t.soll_vorn, f)
		t.hoch = t.hoch.lerp(t.soll_hoch, f).normalized()
	t.bild.visible = t.ort != Vector3.INF
	if not t.bild.visible:
		return
	_hut_zeigen(id, t)
	var y := t.hoch
	var z := (t.vorn - y * t.vorn.dot(y))
	z = z.normalized() if z.length() > 0.01 else Vector3.BACK
	t.bild.transform = Transform3D(Basis(y.cross(z), y, z), t.ort + t.rest + Vector3.UP * welt.gelaende.versatz(t.ort.x, t.ort.z))
	var a := "ruhe"
	match t.tat:
		Tat.LAEUFT: a = "laufen"
		Tat.KOMMT: a = "laufen" if t.ap.current_animation != "kommen" else "kommen"
		Tat.KLETTERT: a = "klettern"
		Tat.FLIEGT: a = "springen"
		Tat.KUSCHELT: a = "kuscheln"
	if t.kaut > 0.0 and a in ["ruhe", "laufen"]:
		a = "fressen" if a == "ruhe" else a
	if t.ap.current_animation != a and not (a in ["springen", "kuscheln"] and t.ap.assigned_animation == a):
		Nachlauf.spiele(t.ap, a, 0.15)
	var v := t.tempo.length() if id == welt.ich.id else float(zahlen()["tempo_m_s"])
	t.ap.speed_scale = clampf(v / 9.0, 0.5, 1.6) if a in ["laufen", "klettern"] else 1.0

func _traben(t: Tier) -> void:
	var laut := 0.0
	var hoch := 1.0
	if t and t.tat in [Tat.LAEUFT, Tat.KOMMT, Tat.KLETTERT] and not _in_luft:
		laut = clampf(t.tempo.length() / 9.0, 0.0, 1.0) * clampf(1.0 - t.ort.distance_to(welt.ich.ort) / 24.0, 0.0, 1.0)
		hoch = clampf(t.tempo.length() / 9.0, 0.5, 1.6)
	Klang.schleife("reitmilbe_trab", laut, hoch)

func _exit_tree() -> void:
	Klang.schleife("reitmilbe_trab", 0.0)

# ---------- Netz ----------

@rpc("any_peer", "call_remote", "unreliable_ordered")
func _lage(o: Vector3, v: Vector3, h: Vector3, tat: int, geritten: bool) -> void:
	if not (o.is_finite() and v.is_finite() and h.is_finite()) or not frei():
		return
	var t := _tier(multiplayer.get_remote_sender_id())
	t.soll_ort = o
	t.soll_vorn = v
	t.soll_hoch = h
	t.tat = clampi(tat, 0, Tat.size() - 1) as Tat
	t.geritten = geritten

func vergessen(id: int) -> void:
	if tiere.has(id):
		(tiere[id] as Tier).bild.queue_free()
		tiere.erase(id)
