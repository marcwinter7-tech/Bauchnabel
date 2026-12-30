class_name BildAndenken
extends Finalebild
## Bild 7: Die Wahl, ohne Zeitdruck. Auf einem Kissen liegen drei Andenken, die Mehrheit entscheidet.
## An der Umbaubank legt jeder sein liebstes Werkzeug hinein und bekommt es golden zurück. Dieses Bild überspringt niemand.

const NAH := 3.2
const BANK_NAH := 4.2

var hemd: Hemd
var klein := KleinerFussel.new()
var kissen: Node3D
var _dinge: Array[Node3D] = []
var _orte: Array[Vector3] = []
var _wahl: Array = []
var _stimmen: Dictionary = {}         # Spieler -> Kennung
var _gold: Dictionary = {}            # Spieler -> fertig
var _entschieden := ""
var _seit := 0.0
var _zettel: Zettel
var _zeigt := -2

func beginnen() -> void:
	_raum()
	_wahl = Andenken.zur_wahl(Spiel.bal, _von())
	_dinge_holen()
	add_child(kissen)
	var ort := _wo()
	var o := Vector3(ort.x, welt.gelaende.hoehe(ort.x, ort.y) + 0.1, ort.y)
	kissen.position = o
	kissen.rotation.y = _vorn()
	for k in 3:
		var platz := kissen.find_child("Platz_%d" % (k + 1), true, false) as Node3D
		_dinge[k].position = platz.position
		_orte.append(kissen.transform * platz.position)
	var licht := OmniLight3D.new()
	licht.light_color = Color("ffd9a0")
	licht.light_energy = 1.8
	licht.omni_range = 7.0
	licht.position = o + Vector3.UP * 2.6
	add_child(licht)
	add_child(klein)
	klein.muetze_auf(true)
	var p := o + kissen.basis.x * 2.9
	klein.position = Vector3(p.x, welt.gelaende.hoehe(p.x, p.z), p.z)
	klein.rotation.y = kissen.rotation.y
	klein.ruhe("sitzen", 0.0)
	var hin := o + kissen.basis.z * (_abstand() + 0.5 * mein_platz()) + kissen.basis.x * (mein_platz() - 0.5)
	hinsetzen(Vector3(hin.x, welt.gelaende.hoehe(hin.x, hin.z), hin.z), o + Vector3.UP)
	_begruessen()

# ---------- Was bei jedem Riesen anders ist ----------

func _von() -> String:
	return "Bruno"

## Wo das Kissen liegt, und wohin seine Vorderseite zeigt
func _wo() -> Vector2:
	return Vector2(-6.4, 35.4)

func _vorn() -> float:
	return atan2(3.4, -5.4)

func _abstand() -> float:
	return 5.2

## Was man ringsum sieht
func _raum() -> void:
	hemd = Hemd.new()
	hemd.welt = welt
	add_child(hemd)
	hemd.dahinter("hochzeit")
	hemd.licht(0.75)

## Das Kissen mit den drei Andenken, in der Reihenfolge der Wahl
func _dinge_holen() -> void:
	kissen = Modelle.laden("andenken_1")
	for n: String in ["Andenken_ring", "Andenken_locke", "Andenken_strauss"]:
		_dinge.append(kissen.find_child(n, true, false) as Node3D)

func _begruessen() -> void:
	f.hinweis("Bruno hat euch etwas dagelassen. Eines davon dürft ihr behalten.")
	f.orchester = 2

# ---------- Ablauf ----------

func schritt(dt: float) -> void:
	var ich := welt.ich
	var k := _nahes()
	for i in 3:
		var d := _dinge[i]
		var hoch := 0.35 if i == k and _entschieden == "" else 0.0
		if _entschieden != "":
			hoch = 0.8 if _wahl[i]["id"] == _entschieden else -0.6
		d.position.y = lerpf(d.position.y, 0.42 + hoch + 0.05 * sin(f.t * 1.6 + i), 1.0 - exp(-dt * 6.0))
		d.rotation.y += dt * (1.6 if hoch > 0.0 else 0.25)
		d.visible = d.position.y > 0.1
	if k != _zeigt and _entschieden == "":
		_zeigt = k
		if k >= 0:
			Klang.spiele("glocke_%d" % (k * 2), _orte[k], 1.0, 0.6)
			welt.einblendung.emit(_wahl[k]["name"], _wahl[k]["text"])
	if _entschieden != "":
		_seit += dt
	if not Spiel.bin_gastgeber():
		return
	var alle := welt.spieler.keys()
	if _entschieden == "" and not _stimmen.is_empty() and alle.all(func(id: int) -> bool: return _stimmen.has(id)):
		f.sagen("entschieden", Andenken.gewinner(_stimmen, randi()))
	elif _entschieden != "" and _seit > 5.0 and alle.all(func(id: int) -> bool: return _gold.get(id, false)):
		f.weiter()

func _nahes() -> int:
	var ich := welt.ich
	var bester := -1
	var gut := 0.90
	for k in 3:
		var hin := _orte[k] + Vector3.UP * 0.5 - ich.auge()
		if hin.length() < NAH + 1.4 and hin.normalized().dot(ich.blick()) > gut:
			gut = hin.normalized().dot(ich.blick())
			bester = k
	return bester

func _an_der_bank() -> bool:
	return Vector2(welt.ich.ort.x, welt.ich.ort.z).distance_to(Umbaubank.ORT) < BANK_NAH

func _werkzeug() -> String:
	return welt.ich.werkzeug

func aufforderung() -> String:
	var ich := welt.ich
	if _entschieden == "":
		if _nahes() >= 0:
			var gewaehlt: String = _stimmen.get(ich.id, "")
			return "Gewählt. Warten auf die anderen" if gewaehlt == _wahl[_nahes()]["id"] else "E: %s mitnehmen" % _wahl[_nahes()]["name"]
		return ""
	if _gold.get(ich.id, false):
		return "Warten auf die anderen" if welt.spieler.size() > 1 else ""
	if _an_der_bank():
		if _werkzeug() in Andenken.VERGOLDBAR and not _werkzeug() in Andenken.meister(Spiel.stand, Spiel.profil):
			return "E: %s golden machen. Mit 1 bis 7 wechselt ihr" % Andenken.VERGOLDBAR[_werkzeug()]
		return "Mit 1 bis 7 ein anderes Werkzeug nehmen"
	return "Zur Umbaubank: Ein Werkzeug wird golden" if _seit > 3.0 else ""

func benutzen() -> bool:
	var k := _nahes()
	if _entschieden == "" and k >= 0:
		f.sagen("stimme", _wahl[k]["id"])
		return true
	if _entschieden != "" and _an_der_bank() and not _gold.get(welt.ich.id, false) and _werkzeug() in Andenken.VERGOLDBAR and not _werkzeug() in Andenken.meister(Spiel.stand, Spiel.profil):
		f.sagen("gold", [Spiel.profil, _werkzeug()])
		return true
	return false

func gesagt(wer: int, was: String, wert: Variant) -> void:
	match was:
		"stimme":
			_stimmen[wer] = str(wert)
			Klang.spiele("kauf", kissen.position, 1.1, 0.6)
		"entschieden":
			if _entschieden != "":
				return
			_entschieden = str(wert)
			if Spiel.bin_gastgeber():
				Spiel.andenken_mitnehmen(_entschieden)
			Klang.spiele_flach("hauptgewinn")
			klein.huepfen()
			klein.quiek(1.4)
			welt.effekte.zeigen("konfetti", kissen.position + Vector3.UP * 1.6)
			var name := str(_wahl.filter(func(a: Dictionary) -> bool: return a["id"] == _entschieden)[0]["name"])
			welt.einblendung.emit(name, "Es kommt mit, für immer.")
		"gold":
			if _gold.get(wer, false):
				return
			_gold[wer] = true
			if Spiel.bin_gastgeber():
				Spiel.vergoldet.rpc(str(wert[0]), str(wert[1]))
			Klang.spiele_flach("umbau_fertig")
			Klang.spiele_flach("ring_antwort_7", 1.0, 0.6)
			var s: Spieler = welt.spieler.get(wer)
			if s:
				welt.effekte.zeigen("funken", s.ort + Vector3.UP * 1.3)
				if s.lokal:
					s.ansicht.vergolden(str(wert[1]))

func packen() -> Dictionary:
	return {"stimmen": _stimmen, "entschieden": _entschieden, "gold": _gold}

func auspacken(d: Dictionary) -> void:
	_stimmen = d["stimmen"]
	_gold = d["gold"]
	_entschieden = d["entschieden"]
