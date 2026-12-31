class_name Schlammsee
extends Node3D
## Der See von Schicht 4: Spiegel, der mit dem Fortschritt sinkt, Brei darauf, Laternen, Dampf, die Ente und der nasse Rand.
## Die Regeln stehen in src/logik/schlamm.gd, der Grund in see_masse.gd.

const SINKT := 0.4                    # höchstens so viele Meter je Sekunde
const ENTE_TIEF := 0.55
const BREI_ABGLEICH_S := 2.0
const TROCKNET_S := 12.0
const RING_S := 0.45                  # so lange braucht loser Schlamm, bis er im See ist

var welt: Welt
var masse: SeeMasse
var baeche := Baeche.new()
var flecken := Schaumflecken.new()
var strahl := Schaumstrahl.new()
var blasen := Seifenblasen.new()
var bild: MeshInstance3D
var ente: Badeente
var strudel := 0.0                    # 0 bis 1, am Ende der Schicht
var beben := 0.0                      # 0 bis 1, Kitzelrausch
var abfluss := 0.0                    # so viele Meter tiefer steht der Spiegel, wenn der Stöpsel gezogen ist

var _start := -38.0
var _laternen: Array = []
var _stoff: ShaderMaterial
var _boden: ShaderMaterial
var _dampf_bei := INF
var _rand_bei := INF
var _deck_bei := INF
var _meter := 0
var _nass := -38.0
var _abgleich := 0.0
var _blub := 2.0
var _schwappt := Feder.new(3.2, 0.5)
var _auftauch_uhr := 0.0
var _strahlen: Dictionary = {}        # Mitspieler -> Schaumstrahl

func aufbauen(w: Welt, m: SeeMasse, gesichert: Dictionary) -> void:
	welt = w
	masse = m
	name = "Schlammsee"
	_start = float(Schlamm.zahlen(Spiel.bal)["spiegel_start_m"])
	if gesichert.has("brei"):
		masse.brei = float(gesichert["brei"])
	masse.spiegel = _soll()
	_nass = masse.spiegel + 0.4
	_meter = floori(masse.spiegel)
	bild = Look.see_bauen(self, masse.spiegel)
	_stoff = bild.material_override
	_stoff.set_shader_parameter("strudel", 0.0)
	_stoff.set_shader_parameter("beben", 0.0)
	_boden = Look.material("schlamm_boden")
	_laternen = Look.korklaternen(self, masse.spiegel)
	for n: Node in [baeche, flecken, blasen, strahl]:
		if n != strahl: n.set("see", self)
		add_child(n)
	ente = Badeente.new()
	ente.see = self
	ente.geleert = bool(gesichert.get("ente", false))
	ente.gesehen = bool(gesichert.get("gesehen", false))
	add_child(ente)
	var latte := Modelle.laden("pegellatte")
	var a := 1.15
	latte.position = Vector3(sin(a) * 16.2, -51.0, cos(a) * 16.2)
	latte.rotation.z = 0.05
	add_child(latte)
	_spiegel_zeigen(0.0)

func _soll() -> float:
	return Schlamm.spiegel(Spiel.bal, Spiel.stand.anteil(Spiel.bal) if not Spiel.stand.unten_offen() else 1.0) - abfluss

func packen() -> Dictionary:
	return {"brei": snappedf(masse.brei + blasen.unterwegs(), 0.1), "ente": ente.geleert, "gesehen": ente.gesehen}

func im_weg(p: Vector3) -> bool:
	for s in welt.schichtwelt.trichter.liste:
		if Vector2(p.x - s.x, p.z - s.z).length() < 1.5:
			return true
	return ente.im_weg(p)

func trichter_nah(p: Vector3) -> int:
	var weit := float(Schlamm.zahlen(Spiel.bal)["rinne"]["direkt_nur_naehe_trichter_m"])
	var l := welt.schichtwelt.trichter.liste
	for k in l.size():
		if Vector2(p.x - l[k].x, p.z - l[k].z).length() < weit:
			return k
	return -1

## Eine Insel gibt Flocken her: auf dem Trockenen als Bach, im See als Ringe.
func fliessen(ort: Vector3, flocken: float) -> void:
	if Spiel.frei("seifenblasen"):
		flocken = blasen.los(ort, flocken)
	if not masse.im_schlamm(ort.x, ort.z):
		baeche.los(ort, flocken)
		return
	get_tree().create_timer(RING_S, false).timeout.connect(func() -> void: muenden(ort, flocken, trichter_nah(ort)))

## Hier kommt der Schlamm an: ein Teil vielleicht gleich im Trichter, der Rest wird Brei.
func muenden(ort: Vector3, flocken: float, trichter: int) -> void:
	var t := Schlamm.aufteilen(Spiel.bal, flocken, trichter >= 0)
	masse.brei += t.y
	if t.x > 0.0:
		var fussel := t.x * Spiel.bal.flocke(4)
		welt.schichtwelt.trichter.getroffen(trichter, t.x)
		if Spiel.bin_gastgeber():
			Spiel.treffer_melden(fussel, fussel * float(Spiel.bal.schicht(4)["wert"]), 4)
	var o := Vector3(ort.x, masse.hoehe(ort.x, ort.z), ort.z)
	welt.effekte.zeigen("schlammspritzer", o)
	Klang.spiele("schlamm_eintauchen", o, randf_range(0.8, 1.1), clampf(0.3 + flocken * 0.02, 0.3, 1.0))

func _process(dt: float) -> void:
	var g := welt.gelaende
	var vorher := masse.spiegel
	var soll := _soll()
	if masse.spiegel > soll:
		masse.spiegel = maxf(soll, masse.spiegel - SINKT * (1.0 if abfluss == 0.0 else 7.0) * dt)
	if floori(masse.spiegel) < _meter:
		_meter = floori(masse.spiegel)
		Klang.spiele("spiegel_sinkt", Vector3(0, masse.spiegel, 0), randf_range(0.92, 1.05))
		_schwappt.stoss(Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)))
	_nass = maxf(masse.spiegel + 0.15, _nass - dt * maxf(0.03, (_nass - masse.spiegel) / TROCKNET_S))
	_schwappt.schritt(dt)
	_spiegel_zeigen(dt)
	if absf(vorher - masse.spiegel) > 0.0 and absf(_deck_bei - masse.spiegel) > 0.05: # alles, was schwimmt, sinkt mit
		_deck_bei = masse.spiegel
		welt.schichtwelt.decke.alle_wecken()
	_mitspieler_strahlen()
	if Spiel.bin_gastgeber():
		_abgleich += dt
		if Netz.verbunden and _abgleich > BREI_ABGLEICH_S:
			_abgleich = 0.0
			welt.schichtwelt.brei_setzen.rpc(masse.brei)
		_nachschub(dt)
	_blub -= dt
	if _blub <= 0.0:
		_blub = randf_range(0.5, 2.2) / (0.6 + beben * 4.0)
		var a := randf() * TAU
		var r := 15.0 * sqrt(randf())
		var o := Vector3(sin(a) * r, masse.spiegel, cos(a) * r)
		if masse.im_schlamm(o.x, o.z):
			Klang.spiele("schlamm_blase", o, 1.0, randf_range(0.4, 0.9))

func _spiegel_zeigen(dt: float) -> void:
	var g := welt.gelaende
	var y := masse.spiegel
	bild.position.y = y + g.versatz(0, 0) - g.luft
	_stoff.set_shader_parameter("brei", clampf(masse.brei / masse.brei_voll, 0.0, 1.0))
	_stoff.set_shader_parameter("schwappen", Vector2(_schwappt.x.x, _schwappt.x.z))
	_stoff.set_shader_parameter("strudel", strudel)
	_stoff.set_shader_parameter("beben", beben)
	_boden.set_shader_parameter("spiegel", y)
	_boden.set_shader_parameter("nass_bis", _nass)
	if absf(_rand_bei - y) > 0.04:
		_rand_bei = y
		Look.schlammrand(_start, y)
	if absf(_dampf_bei - y) > 0.6:
		_dampf_bei = y
		Look.dampf_legen(bild.find_child("Dampf", false, false), y, masse.grund)
	_uhr += dt
	var orte := []
	for i in _laternen.size():
		var l: Node3D = _laternen[i]
		_laterne_weicht(i, dt)
		var h := masse.grund(l.position.x, l.position.z) + 0.28
		var schwimmt := y > h
		l.position.y = maxf(y, h) + g.versatz(l.position.x, l.position.z) - g.luft + (0.06 * sin(_uhr * 1.3 + i * 2.0) if schwimmt else 0.0)
		var w := (0.06 if schwimmt else 0.03) * (1.0 + 4.0 * beben)
		l.rotation = Vector3(w * sin(_uhr * 1.1 + i * 2.1) + _schwappt.x.z * 0.05, i * 1.7 + strudel * _uhr, w * cos(_uhr * 0.9 + i * 1.3) - _schwappt.x.x * 0.05)
		orte.append(l.position + Vector3.UP * 0.9)
	if absf(_lampen_bei - y) > 0.1:
		_lampen_bei = y
		Look.dampf_lampen(orte)

## Laternen treiben weg, wenn jemand nah kommt oder hinschaut, und kehren danach langsam heim. Nur Anzeige, jeder rechnet selbst.
const LATERNE_NAH := 5.0
const LATERNE_BLICK := 9.0            # so weit räumen sie die Blickrichtung
var _heimat: Array[Vector2] = []
var _treibt: Array[Vector2] = []

func _laterne_weicht(i: int, dt: float) -> void:
	var l: Node3D = _laternen[i]
	var p := Vector2(l.position.x, l.position.z)
	if _heimat.size() <= i:
		_heimat.append(p)
		_treibt.append(Vector2.ZERO)
	var schub := (_heimat[i] - p).limit_length(1.0) * 0.5
	for sp: Spieler in welt.spieler.values():
		var d := p - Vector2(sp.ort.x, sp.ort.z)
		var weit := maxf(d.length(), 0.01)
		if absf(sp.ort.y - l.position.y) > 6.0:
			continue
		if weit < LATERNE_NAH:
			schub += d / weit * (LATERNE_NAH - weit) * 1.6
		var vorn := Vector2(sp.blick().x, sp.blick().z).normalized()
		var laengs := d.dot(vorn)
		if sp.lokal and laengs > 0.0 and laengs < LATERNE_BLICK: # zur Seite, aus dem Bild
			var quer := d - vorn * laengs
			var seite := quer.normalized() if quer.length() > 0.05 else vorn.orthogonal()
			schub += seite * maxf(0.0, laengs * 0.55 + 0.8 - quer.length()) * (1.0 - laengs / LATERNE_BLICK) * 1.8
	_treibt[i] = _treibt[i].lerp(schub.limit_length(3.2), 1.0 - exp(-dt * 1.8))
	var neu := (p + _treibt[i] * dt).limit_length(Gelaende.WAND - 1.6)
	# auf dem Trockenen steht sie fest, und den Hang hinauf treibt nichts
	if masse.im_schlamm(p.x, p.y) and not masse.im_schlamm(neu.x, neu.y):
		_treibt[i] = Vector2.ZERO
		return
	if not masse.im_schlamm(p.x, p.y):
		neu = p.lerp(neu, 0.35) # rutscht nur langsam
	l.position.x = neu.x
	l.position.z = neu.y

var _uhr := 0.0
var _lampen_bei := INF

## Flutschaum: Eine Welle rollt los, legt Schaum hinter sich und bedeckt alles, was sie trifft.
func flutwelle(ort: Vector3, hin: Vector3, inseln: PackedInt32Array) -> void:
	var w: Dictionary = Schlamm.zahlen(Spiel.bal)["schaum"]
	var quer := hin.cross(Vector3.UP)
	Klang.spiele("flutwelle", ort)
	for q in 9:
		get_tree().create_timer(q * 0.1, false).timeout.connect(func() -> void:
			for s in 4:
				var o := ort + hin * (1.5 + q * float(w["flut_laenge_m"]) / 9.0) + quer * (s - 1.5) * float(w["flut_breite_m"]) / 4.0
				if Masse.liegt_drin(o.x, o.z):
					flecken.dazu(o + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4)), 4.0)
					if s % 2 == 0:
						welt.effekte.zeigen("schaumwolke", Vector3(o.x, masse.hoehe(o.x, o.z) + 0.6, o.z)))
	for k in inseln:
		if k >= 0 and k < welt.schichtwelt.brocken.liste.size():
			for n in 8:
				welt.schichtwelt.brocken.einschaeumen(k)

## Schwappen: Magenknurren und Rammstöße bringen den See zum Schaukeln.
func anstossen(staerke: Vector3) -> void:
	_schwappt.stoss(staerke)

## Nichts Schwimmendes und keine Insel zu sehen, aber noch nicht fertig: Die nächste Insel taucht auf.
## Die Menge an Brei allein sagt es nicht: In den letzten Pfützen zeigen auch 300 Flocken kein einziges Teil.
func _nachschub(dt: float) -> void:
	if masse.brei > 12.0 and welt.schichtwelt.decke.liegt() > 0 or baeche.laeuft() or Spiel.stand.anteil(Spiel.bal) >= 1.0:
		_auftauch_uhr = 0.0
		return
	var b := welt.schichtwelt.brocken
	for k in b.liste.size():
		if b.liste[k].frei:
			_auftauch_uhr = 0.0
			return
	_auftauch_uhr += dt
	if _auftauch_uhr > 1.5:
		_auftauch_uhr = 0.0
		for k in b.liste.size():
			if b.liste[k].rest > 0.0:
				welt.schichtwelt.insel_taucht_auf.rpc(k)
				return

## Wer sonst noch schäumt, dessen Strahl sieht man auch.
func _mitspieler_strahlen() -> void:
	var s := welt.ich
	var m := s.muendung()
	strahl.zeigen(s.werkzeug == "schaum" and (s.schaum.an or s.schaum.ladung > 0.05), m["ort"] + Vector3.UP * welt.gelaende.versatz(s.ort.x, s.ort.z) if not s.lokal else s.ansicht.muendung_welt(), s.blick())
	strahl.amount_ratio = 0.25 if s.schaum.ladung > 0.05 else 1.0
	for id: int in welt.spieler:
		var p: Spieler = welt.spieler[id]
		if p.lokal:
			continue
		if not _strahlen.has(id):
			_strahlen[id] = Schaumstrahl.new()
			add_child(_strahlen[id])
		var spritzt := p.werkzeug == "schaum" and p.figur.arbeitet
		(_strahlen[id] as Schaumstrahl).zeigen(spritzt, (p.muendung()["ort"] as Vector3) + Vector3.UP * welt.gelaende.versatz(p.ort.x, p.ort.z), p.blick())
