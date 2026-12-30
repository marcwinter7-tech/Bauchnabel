class_name Salzmuehlen
extends Node3D
## Was die Mühle aus der Salzkathedrale mitbekommt, alles steht am ersten Fangtrichter:
## Lichtmühle (ein Strahl darauf hält den Schwung), Kristallspieluhr (spielt eure acht Töne) und nach dem vierten Nieser die Niesklappe.

const DATEI := {"lichtmuehle": "lichtmuehle", "kristallspieluhr": "kristallspieluhr", "niesmuehle": "niesklappe"}
const NEBEN := {"lichtmuehle": Vector2(3.0, 1.2), "kristallspieluhr": Vector2(2.9, -1.9), "niesmuehle": Vector2(-0.6, 3.5)}
const GROSS := {"lichtmuehle": 1.5, "kristallspieluhr": 1.25, "niesmuehle": 1.35}
const NAH := 1.9
const TON_S := 0.42
const LIED_PAUSE_S := 14.0
const ERSTES_LIED := [0, 2, 4, 3, 5, 4, 2, 0]

var welt: Welt
var nimmt_auf := -1                   # so viele Töne sind schon drauf, -1 = nimmt nicht auf
var klappe_offen := 0.0
var _teile: Dictionary = {}           # Knopf -> Node3D
var _dreht := 0.0
var _winkel := 0.0
var _lied := -1.0
var _pause := 0.0
var _neu: Array = []
var _uhr := 0.0
var _schnief := false
var _gefangen := -99.0

func _ready() -> void:
	Spiel.werte_geaendert.connect(func() -> void: _aufstellen(true)) # auch nach dem Rückkauf und beim Mitspieler
	_aufstellen(false)

func trichter() -> Variant:
	var l := welt.schichtwelt.trichter.liste
	return l[0] if not l.is_empty() else null

func _aufstellen(neu: bool) -> void:
	for id: String in DATEI:
		if not Spiel.stand.stufen.has(id) or _teile.has(id) or trichter() == null:
			continue
		var m := Modelle.laden(DATEI[id])
		m.scale = Vector3.ONE * float(GROSS[id])
		add_child(m)
		_teile[id] = m
		if id == "kristallspieluhr" and (Spiel.stand.salz.get("lied", []) as Array).is_empty():
			Spiel.stand.salz["lied"] = ERSTES_LIED.duplicate()
		if neu:
			_stellen()
			welt.effekte.zeigen("funken", m.position + Vector3.UP)
			Klang.spiele("spiegel_setzt", m.position, 0.7)

func _stellen() -> void:
	var t: Variant = trichter()
	if t == null:
		return
	for id: String in _teile:
		var o: Vector2 = Vector2(t.x, t.z) + NEBEN[id]
		o = o.limit_length(Gelaende.WAND - 1.6)
		var m: Node3D = _teile[id]
		m.position = Vector3(o.x, welt.gelaende.hoehe(o.x, o.y), o.y)
		var weg := Vector2(o.x - t.x, o.y - t.z)
		m.rotation.y = atan2(weg.x, weg.y)

## Mühle und Trichter schlucken den Strahl. So sehen ihn die Strahlen.
func spiegel() -> Array[Salzkristalle.Spiegel]:
	var l: Array[Salzkristalle.Spiegel] = []
	if not Spiel.frei("lichtmuehle"):
		return l
	for t in welt.schichtwelt.trichter.liste:
		var s := Salzkristalle.Spiegel.new()
		s.id = -1000 - l.size()
		s.muehle = true
		s.mitte = Vector3(t.x, t.y - 1.3, t.z)
		s.radius = 1.7
		l.append(s)
	if _teile.has("lichtmuehle"):
		var s := Salzkristalle.Spiegel.new()
		s.id = -1100
		s.muehle = true
		s.mitte = (_teile["lichtmuehle"] as Node3D).position + Vector3.UP * 1.1
		s.radius = 0.75
		l.append(s)
	return l

func hindernis_weg(p: Vector3, r: float) -> Vector3:
	for id: String in _teile:
		var o: Vector3 = (_teile[id] as Node3D).position
		if absf(p.y - o.y) < 1.4:
			p = welt._raus(p, o.x, o.z, 0.45 + r)
	return p

# ---------- E ----------

func _bei(id: String, p: Vector3) -> bool:
	return _teile.has(id) and (_teile[id] as Node3D).position.distance_to(p) < NAH + 0.6

func nah(p: Vector3) -> bool:
	return _bei("kristallspieluhr", p) or _bei("niesmuehle", p)

func aufforderung(p: Vector3) -> String:
	if _bei("niesmuehle", p):
		return "Klappe auf, genau wenn Bruno schnieft"
	if _bei("kristallspieluhr", p) and nimmt_auf < 0 and welt.schichtwelt.thema.salz:
		return "Neues Lied aufnehmen: Bringt acht Kristalle zum Klingen"
	return ""

func benutzen() -> bool:
	var p := welt.ich.ort
	if _bei("niesmuehle", p):
		_klappe.rpc(Salzkristalle.niesen_gefangen(Salzkristalle.zahlen(Spiel.bal), Spiel.stand.spielzeit))
		return true
	if _bei("kristallspieluhr", p) and welt.schichtwelt.thema.salz:
		_aufnehmen.rpc()
		return true
	return false

# ---------- Niesklappe ----------

@rpc("any_peer", "call_local", "reliable")
func _klappe(sitzt: bool) -> void:
	if not _teile.has("niesmuehle"):
		return
	var o: Vector3 = (_teile["niesmuehle"] as Node3D).position
	klappe_offen = 1.4 if sitzt else 0.5
	_spiele("niesmuehle", "auf")
	Klang.spiele("ui_knopf", o, 0.7)
	if sitzt and Spiel.stand.spielzeit - _gefangen > 4.0:
		_gefangen = Spiel.stand.spielzeit
		Spiel.muehlenwerk.schwung = 1.0
		Spiel.muehlenwerk.seit_treffer = 0.0
		Klang.spiele("flattern", o, 1.0)
		welt.effekte.zeigen("flusen", o + Vector3.UP)
		if o.distance_to(welt.ich.ort) < 6.0:
			welt.hinweis.emit("Getroffen! Brunos Atem dreht die Mühle ganz allein.")

func _spiele(id: String, anim: String) -> void:
	var ap := (_teile[id] as Node3D).find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap and ap.has_animation(anim):
		ap.play(anim)

# ---------- Spieluhr ----------

@rpc("any_peer", "call_local", "reliable")
func _aufnehmen() -> void:
	if not _teile.has("kristallspieluhr"):
		return
	nimmt_auf = 0
	_neu = []
	_spiele("kristallspieluhr", "aufnehmen")
	Klang.spiele("spiegel_rastet", (_teile["kristallspieluhr"] as Node3D).position, 0.7)
	welt.hinweis.emit("Die Walze ist leer. Die nächsten acht Töne merkt sie sich.")

func gehoert(farbe: int) -> void:
	if nimmt_auf < 0:
		return
	_neu.append(farbe)
	nimmt_auf = _neu.size()
	if nimmt_auf >= int(Salzkristalle.zahlen(Spiel.bal)["spieluhr"]["toene"]):
		nimmt_auf = -1
		if Spiel.bin_gastgeber():
			_lied_setzen.rpc(_neu)

@rpc("authority", "call_local", "reliable")
func _lied_setzen(l: Array) -> void:
	Spiel.stand.salz["lied"] = l.duplicate()
	nimmt_auf = -1
	_lied = 0.0
	welt.hinweis.emit("Euer Lied ist auf der Walze. Bei vollem Schwung spielt es jetzt immer.")

func _vorspielen(dt: float) -> void:
	var m: Node3D = _teile["kristallspieluhr"]
	_pause = maxf(0.0, _pause - dt)
	if _lied < 0.0:
		if Spiel.muehlenwerk.schwung >= 0.97 and _pause <= 0.0 and nimmt_auf < 0:
			_lied = 0.0
			_pause = LIED_PAUSE_S
			_spiele("kristallspieluhr", "spielen")
		return
	var l: Array = Spiel.stand.salz.get("lied", ERSTES_LIED)
	var vor := _lied
	_lied += dt
	for i in l.size():
		if vor <= i * TON_S and _lied > i * TON_S:
			Klang.spiele("salz_ton_%d" % clampi(int(l[i]), 0, 6), m.position + Vector3.UP, 2.0, 0.55)
			welt.effekte.zeigen("bluete", m.position + Vector3.UP * 1.2)
	if _lied > l.size() * TON_S + 0.6:
		_lied = -1.0
		var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if ap:
			ap.pause()

# ---------- Jeder Frame ----------

func _process(dt: float) -> void:
	if _teile.is_empty() or welt.schichtwelt == null:
		return
	_uhr -= dt
	if _uhr <= 0.0:
		_uhr = 0.4
		_stellen()
	if _teile.has("lichtmuehle"):
		_dreht = move_toward(_dreht, 9.0 if Spiel.muehlenwerk.licht_s > 0.0 else 0.6, dt * 5.0)
		_winkel += _dreht * dt
		((_teile["lichtmuehle"] as Node3D).find_child("Rad", true, false) as Node3D).rotation.y = _winkel
	if _teile.has("kristallspieluhr"):
		_vorspielen(dt)
	if _teile.has("niesmuehle"):
		var z := Salzkristalle.zahlen(Spiel.bal)
		var bis := Salzkristalle.bis_schniefen(z, Spiel.stand.spielzeit)
		if klappe_offen > 0.0:
			klappe_offen -= dt
			if klappe_offen <= 0.0:
				_spiele("niesmuehle", "zu")
		if bis > 0.5 and bis < 4.0:
			_schnief = false
		elif bis > 0.0 and bis < 0.45 and not _schnief: # man hört ihn Luft holen, dann streicht es herein
			_schnief = true
			if welt.ich.im_nabel():
				Klang.spiele("bruno_schnieft", (_teile["niesmuehle"] as Node3D).position + Vector3.UP * 6.0, 1.0, 0.6)
				welt.effekte.zeigen("staub", (_teile["niesmuehle"] as Node3D).position + Vector3(0, 1.5, 0))
