class_name Haarspraywald
extends Node3D
## Was in Schicht 11 passiert: Schläge auf Reihen, Feuer, Soundcheck, Nachsprühen, das graue Haar und Rockos Finger.
## Alle Netzaufrufe dieser Schicht stehen hier. Der Gastgeber entscheidet. Nur ob ein Schlag im Takt war, sagt der, der schlägt.

const SPRUEH_AB := 2.6                # Sekunden, bis die Dose über dem Nabel steht
const HAND_S := 10.0
const DRUCK_S := 1.34                 # so weit in seiner Bewegung drückt der Finger auf den Sprühkopf
const KLEBT_M := 2.4                  # so weit zieht es zusammen
const KLEBT_HOECHSTENS := 8
const FINGER_S := [3.0, 1.6, 2.4]     # kommt, spielt, geht

enum Grau {NEIN, STEHT, WEG}

var welt: Welt
var wald: Stachelwald
var tolle := Tolle.new()
var stylisten := Stylisten.new()
var grau := Grau.NEIN
var finger_vorbei := false
var _sound := 200.0
var _spray := 330.0
var _hoert := 0.0                     # so lange läuft der Soundcheck noch
var _sprueht := -1.0
var _fingert := -1.0
var _finger_reihen := PackedInt32Array()
var _finger_bild: Hand
var _krumm := Feder.new(170.0, 11.0)   # jedes angeschlagene Haar lässt den Finger federn
var _finger_haar := -1
var _finger_ziel := Vector3.INF
var _hand: Node3D
var _nebel: GPUParticles3D
var _licht_alt := 1.0
var _farben: Array[OmniLight3D] = []

func aufbauen(w: Welt, d: Dictionary) -> void:
	welt = w
	name = "Haarspraywald"
	wald = w.schichtwelt.brocken as Stachelwald
	_sound = float(d.get("sound", _sound))
	_spray = float(d.get("spray", _spray))
	finger_vorbei = d.get("finger", false)
	grau = int(d.get("grau", 0)) as Grau
	if grau == Grau.STEHT:
		wald.ergrauen(int(d.get("grau_nr", -1)))
	Klang.takt.gleich.connect(_gleich)
	Spiel.gekauft.connect(_gekauft)
	tolle.welt = w
	tolle.name = "Tolle"
	add_child(tolle)
	tolle.aufbauen(int(d.get("tolle", 0)))
	stylisten.welt = w
	stylisten.wald = wald
	add_child(stylisten)
	stylisten.aufbauen()
	for k in 2:
		var l := OmniLight3D.new()
		l.light_color = [Color("ff4fa8"), Color("2fd0d8")][k]
		l.omni_range = 26.0
		l.light_energy = 1.4
		l.position = Vector3([-13.0, 13.0][k], -8.0, 2.0)
		add_child(l)
		_farben.append(l)

func packen() -> Dictionary:
	return {"sound": snappedf(_sound, 1.0), "spray": snappedf(_spray, 1.0), "finger": finger_vorbei, "grau": int(grau), "grau_nr": wald.grau, "tolle": tolle.risse}

## Während eines Ereignisses beginnt kein zweites.
func laeuft() -> bool:
	return _hoert > 0.0 or _sprueht >= 0.0 or _fingert >= 0.0 or tolle.laeuft()

## Beim Soundcheck leuchten die Reihen auf jedem Schlag auf, nicht nur auf der Vier.
func jeder_schlag() -> bool:
	return _hoert > 0.0

## Zählt ein Treffer jetzt für die ganze Reihe?
func reihe_offen() -> bool:
	return Klang.takt.treffer() > 0 and jeder_schlag() or Klang.takt.auf_der_vier()

# ---------- Schläge und Feuer ----------

## Ein Schlag mit dem Kamm. reihe: genau auf der Vier, dann bekommt die ganze Reihe etwas ab.
func schlag_melden(k: int, geleistet: float, reihe: bool, wie: int) -> void:
	if Spiel.bin_gastgeber():
		_zuschlagen(k, geleistet, reihe)
	else:
		_schlag_anfragen.rpc_id(1, k, geleistet, reihe)
	if Netz.verbunden:
		_schlag_zeigen.rpc(k, reihe, wie)

@rpc("any_peer", "call_remote", "reliable")
func _schlag_anfragen(k: int, geleistet: float, reihe: bool) -> void:
	if Spiel.bin_gastgeber() and k >= 0 and k < wald.liste.size() and geleistet > 0.0 and is_finite(geleistet):
		_zuschlagen(k, minf(geleistet, _hoechstens(Haarspray.HOECHSTENS)), reihe)

## Mehr als so viele Sekunden Arbeit glaubt der Gastgeber keiner Meldung.
func _hoechstens(sekunden: float) -> float:
	return sekunden * Spiel.wert("loesekraft") * float(Spiel.bal.roh["rechenmodell"]["loese_je_kraft"])

func _zuschlagen(k: int, geleistet: float, reihe: bool) -> void:
	if reihe:
		wald.reihe_arbeiten(k, geleistet)
	else:
		wald.arbeiten(k, geleistet, 0.0, Vector3.ZERO)

@rpc("any_peer", "call_remote", "unreliable")
func _schlag_zeigen(k: int, reihe: bool, wie: int) -> void:
	if k >= 0 and k < wald.liste.size():
		getroffen_zeigen(k, reihe, wie, 0.7)

## Stahl auf Lack: Funken am Haar, auf der Vier läuft der Riss sichtbar durch die ganze Reihe.
func getroffen_zeigen(k: int, reihe: bool, wie: int, laut := 1.0) -> void:
	var o := wald.ort(k)
	Klang.spiele("kamm_schlag", o, 1.0, laut)
	if wie == 2:
		Klang.spiele("kamm_genau", o, 1.0, laut)
	welt.effekte.zeigen("eisstaub", o, wald.spitzenfarbe(k))
	if reihe:
		welt.effekte.zeigen("funken", o)
		Klang.spiele("stachel_riss", o, 1.0, laut)
		for q in wald.reihe_von(k):
			wald.aufblitzen(q, 0.8)

## Der Haarhurrikan streift ein Haar: Es brennt bei allen, die Arbeit bucht der Sturm selbst.
func feuer_springt(k: int) -> void:
	_feuer_zeigen.rpc(k)

## Die Flamme brennt an einem Haar und springt auf die Nachbarn über.
func feuer_melden(k: int, geleistet: float) -> void:
	if Spiel.bin_gastgeber():
		_brennen(k, geleistet)
	else:
		_feuer_anfragen.rpc_id(1, k, geleistet)
	_feuer_zeigen.rpc(k)

@rpc("any_peer", "call_remote", "reliable")
func _feuer_anfragen(k: int, geleistet: float) -> void:
	if Spiel.bin_gastgeber() and k >= 0 and k < wald.liste.size() and geleistet > 0.0 and is_finite(geleistet):
		_brennen(k, minf(geleistet, _hoechstens(6.0)))

func _brennen(k: int, geleistet: float) -> void:
	var z: Dictionary = Haarspray.zahlen(Spiel.bal)["fackel"]
	var neben := wald.nachbarn(k, float(z["nachbarn_m"]))
	var am_ziel := float(z["anteil_ziel"]) if not neben.is_empty() else 1.0
	wald.arbeiten(k, geleistet * am_ziel, 0.0, Vector3.ZERO)
	for q in neben:
		wald.arbeiten(q, geleistet * (1.0 - am_ziel) / neben.size(), 0.0, Vector3.ZERO)

@rpc("any_peer", "call_local", "unreliable")
func _feuer_zeigen(k: int) -> void:
	if k >= 0 and k < wald.liste.size():
		wald.brennen(k, 1.0)
		for q in wald.nachbarn(k, float(Haarspray.zahlen(Spiel.bal)["fackel"]["nachbarn_m"])):
			wald.brennen(q, 0.55)

@rpc("authority", "call_local", "reliable")
func haare_brechen(ks: PackedInt32Array, stufen: PackedInt32Array, basis: int, teile: int) -> void:
	wald.brechen(ks, stufen, basis, teile)

func _gekauft(id: String, _stufe: int) -> void:
	if id == "stylisten_milben" and Spiel.bin_gastgeber():
		_umkaemmen.rpc()

@rpc("authority", "call_local", "reliable")
func _umkaemmen() -> void:
	wald.umkaemmen()
	stylisten.kommen()
	Klang.spiele_flach("milben_tragen", 1.2, 0.8)
	welt.hinweis.emit("Die Stylisten haben umgekämmt: Jetzt stehen acht Haare in jeder Reihe.")

# ---------- Ereignisse ----------

func _process(dt: float) -> void:
	_hoert = maxf(0.0, _hoert - dt)
	if _sprueht >= 0.0:
		_spruehen(dt)
	if _fingert >= 0.0:
		_finger_spielt(dt)
	_licht(dt)
	if not Spiel.bin_gastgeber() or Spiel.stand.unten_offen() or not Klang.takt.laeuft():
		return
	var frei := welt.schichtwelt.ruhig() and not welt.kitzel.lacht()
	if frei and Spiel.ist_bereit():
		_tolle_beginnt.rpc()
		return
	for n: String in ["_sound", "_spray"]:
		set(n, float(get(n)) - dt)
	if not frei:
		return
	var z := Haarspray.zahlen(Spiel.bal)
	var da := Spiel.stand.anteil(Spiel.bal)
	if grau == Grau.NEIN and da >= float(z["graues_haar_ab"]):
		var k := _graues_suchen()
		if k >= 0:
			_ergraut.rpc(k)
	elif not finger_vorbei and da >= float(z["finger_ab"]):
		_finger.rpc(_reihen_suchen(int(z["finger_reihen"])))
	elif _spray <= 0.0:
		_spray = float(z["haarspray"]["alle_s"])
		_nachspruehen.rpc()
	elif _sound <= 0.0:
		_sound = float(z["soundcheck"]["alle_s"])
		_soundcheck.rpc()

## Der Milbenchor und die drei leisen Töne, die mit dem Glanz bis zur Vier ansteigen
func _gleich(nr: int) -> void:
	tolle.zaehlt(nr)
	if welt.ich.im_nabel() and not tolle.laeuft():
		Klang.spiele_flach("glanz_%d" % (posmod(nr, 4) + 1), 1.0, 0.5 if posmod(nr, 4) == 3 else 0.3)

@rpc("authority", "call_local", "reliable")
func _soundcheck() -> void:
	_hoert = float(Haarspray.zahlen(Spiel.bal)["soundcheck"]["dauer_s"])
	Klang.spiele_flach("soundcheck")
	welt.hinweis.emit("Soundcheck! Jetzt leuchten die Reihen auf jedem Schlag auf.")

@rpc("authority", "call_local", "reliable")
func _nachspruehen() -> void:
	_sprueht = 0.0
	Klang.spiele_flach("spray_schuettelt", 0.45)
	welt.hinweis.emit("Rocko sprüht im Schlaf nach. Luft anhalten!")
	if _hand == null:
		_hand = Modelle.laden("rocko_hand")
		add_child(_hand)
		var licht := OmniLight3D.new() # Bühnenlicht von unten, sonst ist sie vor dem dunklen Raum kaum zu sehen
		licht.light_color = Color("ffc9a0")
		licht.light_energy = 5.0
		licht.omni_range = 34.0
		licht.position = Vector3(6.0, 10.0, 13.0)
		_hand.add_child(licht)
		_nebel = Effekte.saeule(Vector3.ZERO, Color(0.95, 0.9, 1.0, 0.35), Color(0.9, 0.7, 1.0, 0.0), 3.0, 9.0)
		add_child(_nebel)
	_hand.visible = true

func _spruehen(dt: float) -> void:
	var vorher := _sprueht
	_sprueht += dt
	var da := smoothstep(0.0, SPRUEH_AB, _sprueht) * (1.0 - smoothstep(HAND_S - 2.4, HAND_S, _sprueht))
	var weg := sin(_sprueht * 0.9) * 7.0
	# Die Dose lehnt sich vom Bauch her über den Nabelrand und sprüht schräg hinunter
	_hand.transform = Transform3D(Basis(Vector3.RIGHT, 0.95), Vector3(weg * 0.6, 8.0 + 34.0 * (1.0 - da), -19.0 - 24.0 * (1.0 - da)))
	var duese := (_hand.find_child("Duese", true, false) as Node3D).global_transform
	_nebel.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, duese.basis.z.normalized())), duese.origin)
	if vorher < SPRUEH_AB - DRUCK_S and _sprueht >= SPRUEH_AB - DRUCK_S:
		(_hand.find_child("AnimationPlayer", true, false) as AnimationPlayer).play("spruehen")
	_nebel.emitting = _sprueht > SPRUEH_AB and _sprueht < HAND_S - 3.0
	if vorher < SPRUEH_AB and _sprueht >= SPRUEH_AB:
		Klang.spiele_flach("spray_riese")
	if vorher < SPRUEH_AB + 1.6 and _sprueht >= SPRUEH_AB + 1.6 and Spiel.bin_gastgeber():
		_verkleben()
	if vorher < SPRUEH_AB + 2.4 and _sprueht >= SPRUEH_AB + 2.4:
		Klang.spiele_flach("milben_husten")
	if _sprueht >= HAND_S:
		_sprueht = -1.0
		_hand.visible = false
		_nebel.emitting = false

## Was nah beieinander liegt, klebt zu einem Klumpen. Er muss noch bequem in jeden Tank passen.
func _verkleben() -> void:
	var feld := welt.fusselfeld
	var platz := Spiel.wert("tank") * 0.2
	var gruppen: Dictionary = {}
	for i in Fusselfeld.MAX:
		if feld._z[i] in [Fusselfeld.Z.LIEGT, Fusselfeld.Z.ROLLT] and Tank.schicht_von(feld._art[i]) == 11 and Tank.stufe_von(feld._art[i]) == 0:
			var o := feld._ort[i]
			var c := Vector2i(floori(o.x / KLEBT_M), floori(o.z / KLEBT_M))
			if not gruppen.has(c):
				gruppen[c] = []
			(gruppen[c] as Array).append(i)
	var weg := PackedInt64Array()
	var neu := []
	for c: Vector2i in gruppen:
		var haufen := {"n": 0, "menge": 0.0, "wert": 0.0, "ort": Vector3.ZERO, "wer": PackedInt64Array(), "farbe": Color.WHITE}
		for i: int in gruppen[c]:
			if haufen["n"] >= KLEBT_HOECHSTENS or haufen["menge"] + feld._menge[i] > platz:
				break
			haufen["n"] += 1
			haufen["menge"] += feld._menge[i]
			haufen["wert"] += feld._wert[i]
			haufen["ort"] += feld._ort[i]
			haufen["farbe"] = feld._farbe[i]
			(haufen["wer"] as PackedInt64Array).append(feld.kennung(i))
		if haufen["n"] >= 2:
			weg.append_array(haufen["wer"])
			neu.append([haufen["ort"] / float(haufen["n"]), haufen["menge"], haufen["wert"], haufen["farbe"]])
	if not neu.is_empty():
		_klumpt.rpc(weg, neu, feld.kennungen_holen(neu.size()))

@rpc("authority", "call_local", "reliable")
func _klumpt(weg: PackedInt64Array, neu: Array, basis: int) -> void:
	var feld := welt.fusselfeld
	for nr in weg:
		feld.wegnehmen(nr)
	for k in neu.size():
		var o: Vector3 = neu[k][0]
		feld.anlegen(o + Vector3.UP * 0.4, Vector3.UP * 2.5, neu[k][1], neu[k][2], neu[k][3], Tank.art_fuer(0, 11), basis + k)
	Klang.spiele("splitter_rollen", Vector3(0, welt.gelaende.hoehe(0, 6), 6), 0.8, 0.8)

# ---------- Das graue Haar ----------

func _graues_suchen() -> int:
	var gut: Array[int] = []
	for k in wald.liste.size():
		if wald.steht(k) and wald.liste[k].schuebe == 0 and Vector2(wald.liste[k].x, wald.liste[k].z).length() < 12.0:
			gut.append(k)
	return gut.pick_random() if not gut.is_empty() else -1

@rpc("authority", "call_local", "reliable")
func _ergraut(k: int) -> void:
	grau = Grau.STEHT
	wald.ergrauen(k)
	Klang.spiele("rocko_nein", wald.ort(k))
	welt.hinweis.emit("Mitten in Schwarz steht ein einziges graues Haar. Rocko flüstert: \"... nein ...\"")

## Es ist weg, und alle versprechen, nichts zu sagen.
func graues_haar_weg() -> void:
	if grau != Grau.STEHT:
		return
	grau = Grau.WEG
	Spiel.stand.rocko["grau_weg"] = true
	welt.effekte.zeigen("funken", wald.ort(wald.grau))
	Klang.spiele("fund_nehmen", wald.ort(wald.grau))
	welt.einblendung.emit("Das graue Haar ist weg", "Alle versprechen, nichts zu sagen.")
	if Spiel.bin_gastgeber():
		welt.schichtwelt.funde.ueberspringen()
		Spiel.bonus_geben(Fundstuecke.wert(10.0), "graues_haar")

# ---------- Rockos Finger spielt Luftgitarre ----------

func _reihen_suchen(n: int) -> PackedInt32Array:
	var voll: Dictionary = {}
	for k in wald.liste.size():
		if wald.steht(k) and wald.reihen[k] >= 0 and wald.liste[k].arbeit < 0.5:
			voll[wald.reihen[k]] = int(voll.get(wald.reihen[k], 0)) + 1
	var reihen: Array = voll.keys()
	reihen.sort_custom(func(a: int, b: int) -> bool: return voll[a] > voll[b] or voll[a] == voll[b] and a > b)
	return PackedInt32Array(reihen.slice(0, n))

@rpc("authority", "call_local", "reliable")
func _finger(reihen: PackedInt32Array) -> void:
	finger_vorbei = true
	_finger_reihen = reihen
	_fingert = 0.0
	if _finger_bild == null:
		_finger_bild = Hand.new(true)
		add_child(_finger_bild)
		_finger_bild.position = Vector3(0, 80, 0)
	_finger_haar = -1
	_finger_ziel = Vector3.INF
	_finger_bild.visible = true
	Klang.spiele_flach("finger_kommt")
	welt.hinweis.emit("Rocko spielt im Schlaf Luftgitarre!")

func _finger_haare() -> PackedInt32Array:
	var l := PackedInt32Array()
	for k in wald.liste.size():
		if wald.reihen[k] in _finger_reihen and wald.steht(k):
			l.append(k)
	return l

func _finger_spielt(dt: float) -> void:
	var vorher := _fingert
	_fingert += dt
	var kommt: float = FINGER_S[0]
	var spielt: float = FINGER_S[1]
	var ks := _finger_haare()
	if ks.is_empty():
		ks = PackedInt32Array([0])
	var t := clampf((_fingert - kommt) / spielt, 0.0, 0.999)
	var k := ks[int(t * ks.size())]
	var o := Vector3(wald.liste[k].x, wald.liste[k].y0 + maxf(3.0, wald.spitze_hoehe(k)) - 0.6, wald.liste[k].z)
	var hoch := 60.0 * pow(1.0 - clampf(_fingert / kommt, 0.0, 1.0), 2.0) + 70.0 * pow(clampf((_fingert - kommt - spielt) / float(FINGER_S[2]), 0.0, 1.0), 2.0)
	_finger_ziel = o if _finger_ziel == Vector3.INF else _finger_ziel.lerp(o, 1.0 - exp(-dt * 11.0))
	# Vor dem Akkord holt er aus, dann schlägt er Haar für Haar an wie Saiten, am Ende schwingt die Hand locker aus
	var spielend := _fingert >= kommt and _fingert < kommt + spielt
	var aus := smoothstep(kommt - 0.9, kommt - 0.25, _fingert) * float(_fingert < kommt)
	_krumm.ziel = Vector3(-0.22, 0.12, 0.0) if aus > 0.0 else Vector3(0.20, 0.55, 0.22) if spielend else Vector3(0.12, 0.40, 0.16)
	if spielend and k != _finger_haar:
		_finger_haar = k
		_krumm.stoss(Vector3(2.6, 5.5, 3.0))
	_finger_bild.beuge = _krumm.schritt(dt)
	_finger_bild.faust = 0.10 * (_finger_bild.beuge.y - 0.4)
	_finger_bild.daumen = -0.15 * (_finger_bild.beuge.y - 0.4)
	var spitze := _finger_ziel + Vector3.UP * (hoch + 5.0 * aus + 1.6 * absf(sin(_fingert * 9.0)) * float(_fingert > kommt + spielt))
	var q := Vector2(spitze.x, spitze.z)
	_finger_bild.greifen(spitze, q * 0.35 + Finger.ARM * (maxf(0.0, spitze.y + welt.schichtwelt.thema.tiefe - 6.0) * 0.4 - 3.0 * aus), Finger.ARM)
	_finger_bild.arm_zur(Vector3(Finger.ARM.x * 75.0, 42.0, Finger.ARM.y * 75.0), dt)
	if vorher < kommt and _fingert >= kommt:
		Klang.spiele("finger_akkord", o)
		welt.ich.wackeln(0.9)
		if Spiel.bin_gastgeber():
			wald.anbrechen(_finger_haare(), float(Haarspray.zahlen(Spiel.bal)["finger_anteil"]))
	if _fingert > kommt + spielt + float(FINGER_S[2]):
		_fingert = -1.0
		_finger_bild.visible = false

# ---------- Die Tolle ----------

@rpc("authority", "call_local", "reliable")
func _tolle_beginnt() -> void:
	tolle.beginnen()

## Die zwei Farblichter atmen mit dem Takt, sie blitzen nie. Fällt die Tolle, gehen sie aus.
func _licht(dt: float) -> void:
	var puls := 0.25 * exp(-Klang.takt.phase() * 3.0) if Klang.takt.laeuft() else 0.0
	for k in _farben.size():
		var soll := (1.15 + puls + 0.5 * welt.takt.waerme()) * (0.06 if tolle.laeuft() else 1.0)
		_farben[k].light_energy = lerpf(_farben[k].light_energy, soll, 1.0 - exp(-dt * 7.0))
