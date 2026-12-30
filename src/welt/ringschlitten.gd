class_name Ringschlitten
extends RefCounted
## Umschalt am Boden des Nests: Ein Kissen aus Goldfusseln klappt auf und es geht im Kreis durch den Kessel.
## Jede Runde macht schneller. Man lenkt mit dem Blick, an der Wand legt man sich in die Kurve, saugen geht dabei.

const WAND_AB := 13.2                 # ab hier geht es die Kesselwand hinauf
const WAND_HOCH := 3.4
const RAND := 1.1
const LENKT := 2.3                    # so schnell folgt die Fahrt dem Blick, Bogenmaß je Sekunde
const ZUG_M := 4.5                    # so nah hinter einem anderen hängt man sich an
const LEHNT := 0.34
const PRALLT := 0.55

var sp: Spieler
var an := false
var tempo := 0.0
var richtung := Vector3.FORWARD
var hoch := 0.0                       # so hoch an der Wand
var runden := 0.0
var neigung := 0.0                    # legt die Kamera in die Kurve
var im_zug := false
var _bild: Node3D
var _winkel := 0.0
var _boden := 0.0

func _init(s: Spieler) -> void:
	sp = s

func _zahlen() -> Dictionary:
	return Urnest.zahlen(Spiel.bal)["ringschlitten"]

func darf() -> bool:
	var sw := sp.welt.schichtwelt
	return Spiel.frei("ringschlitten") and sw != null and sw.thema.nr >= 10 and sw.schlote == null and sp.im_nabel()

## Jedes Bild vor dem Laufen. true = der Schlitten bestimmt, wo man ist.
func schritt(dt: float) -> bool:
	if not an:
		if sp.steuerung.rutschen and sp.am_boden and not sp.gebunden and not sp.sitzt and darf():
			_auf()
		else:
			_zeigen(dt)
			return false
	if not sp.steuerung.rutschen or sp.gebunden or sp.sitzt or not darf():
		_ab(false)
		return false
	if sp.steuerung.springen:
		_ab(true)
		return false
	_fahren(dt)
	_zeigen(dt)
	return true

func _auf() -> void:
	an = true
	runden = 0.0
	tempo = maxf(float(_zahlen()["start_m_s"]), Vector2(sp.tempo.x, sp.tempo.z).length())
	richtung = Vector3(-sin(sp.gier), 0, -cos(sp.gier))
	_winkel = atan2(sp.ort.x, sp.ort.z)
	hoch = 0.0
	_boden = sp.ort.y
	if _bild == null:
		_bild = Modelle.laden("goldkissen")
		sp.welt.add_child(_bild)
	(_bild.find_child("AnimationPlayer", true, false) as AnimationPlayer).play("aufklappen")
	Klang.spiele_flach("roellchen", 0.8)
	sp.kopfstoss(Vector3(0, -1.2, 0))

func _ab(hopst: bool) -> void:
	an = false
	sp.rutscht = false
	var v := richtung * tempo
	if hopst or hoch > 0.5:
		sp.schleudern(Vector3(v.x, 6.4, v.z) if hopst else Vector3(v.x * 0.7, 1.5, v.z * 0.7))
		Klang.spiele_flach("federsprung")
	else:
		sp.tempo = v * 0.6

func _fahren(dt: float) -> void:
	var z := _zahlen()
	var g := sp.welt.gelaende
	var soll := atan2(-sp.blick().x, -sp.blick().z)
	var ist := atan2(-richtung.x, -richtung.z)
	ist = rotate_toward(ist, soll, dt * LENKT)
	richtung = Vector3(-sin(ist), 0, -cos(ist))
	var neu := sp.ort + richtung * tempo * dt
	var r := Vector2(neu.x, neu.z).length()
	var innen := Gelaende.WAND - RAND
	if r > innen: # die Wand trägt einen herum statt zu bremsen
		var aussen := Vector3(neu.x / r, 0, neu.z / r)
		var ran := richtung.dot(aussen)
		if ran > 0.0:
			richtung = (richtung - aussen * ran).normalized() if absf(ran) < 0.98 else Vector3(-aussen.z, 0, aussen.x)
		neu.x = aussen.x * innen
		neu.z = aussen.z * innen
		r = innen
	neu.y = sp.ort.y
	var frei := sp.welt.hindernisse_weg(neu, 0.5, false, sp.ort)
	var schub := Vector3(frei.x - neu.x, 0, frei.z - neu.z)
	if schub.length() > 0.02 and hoch < 1.2: # am Fell prallt man weich ab
		var n := schub.normalized()
		var hinein := -richtung.dot(n)
		if hinein > 0.0:
			richtung = (richtung + n * hinein * (1.0 + PRALLT)).normalized()
			tempo = maxf(float(z["start_m_s"]) * 0.7, tempo * (1.0 - 0.35 * hinein))
			if hinein > 0.5:
				sp.wackeln(0.35)
				Klang.spiele("fussel_faellt", sp.ort)
				sp.welt.effekte.zeigen("flusen", sp.ort + Vector3.UP * 0.5)
		neu.x = frei.x
		neu.z = frei.z
		r = Vector2(neu.x, neu.z).length()
	# Im Kreis wird man schneller, am meisten außen
	var w := atan2(neu.x, neu.z)
	var gedreht := absf(wrapf(w - _winkel, -PI, PI)) if r > 6.0 else 0.0
	_winkel = w
	runden += gedreht / TAU
	tempo = minf(float(z["hoechstens_m_s"]), tempo + gedreht / TAU * float(z["je_runde_m_s"]))
	tempo = maxf(float(z["start_m_s"]) * 0.7, tempo - (0.0 if gedreht > 0.0 else 1.5) * dt)
	_anhaengen(dt)
	var hinauf := smoothstep(WAND_AB, innen, r) * WAND_HOCH * clampf(tempo / float(z["hoechstens_m_s"]), 0.2, 1.0)
	hoch = lerpf(hoch, hinauf, 1.0 - exp(-dt * 5.0))
	# Über die Büschel im Nestwall geht es drüber wie über Buckel
	var boden := sp.welt.standhoehe(neu.x, neu.z) * (1.0 - hoch / WAND_HOCH) + g.hoehe(neu.x, neu.z) * (hoch / WAND_HOCH)
	_boden = lerpf(boden, _boden, exp(-dt * (16.0 if boden > _boden else 6.0)))
	neu.y = maxf(_boden, g.hoehe(neu.x, neu.z)) + hoch
	sp.tempo = richtung * tempo
	sp.ort = neu
	sp.am_boden = true
	sp.geschleudert = false
	sp.rutscht = true
	sp.tritt.kamera(neu.y, dt)
	var seite := richtung.cross(Vector3.UP).dot(Vector3(neu.x, 0, neu.z).normalized())
	neigung = lerpf(neigung, seite * LEHNT * hoch / WAND_HOCH, 1.0 - exp(-dt * 6.0))
	if randf() < dt * tempo:
		sp.welt.effekte.zeigen("flusen", neu)
	sp.welt.fusselfeld.stossen(neu + Vector3.UP * 0.25, 1.1, sp.tempo * 0.6)

## Dicht hinter einem anderen Schlitten nimmt einen dessen Sog mit: Vier hintereinander sind ein Zug.
func _anhaengen(dt: float) -> void:
	im_zug = false
	for s: Spieler in sp.welt.spieler.values():
		if s == sp or not s.schlitten.an:
			continue
		var d := s.ort - sp.ort
		if d.length() < ZUG_M and richtung.dot(d.normalized()) > 0.5:
			im_zug = true
			var luecke := d.length() - 2.0
			tempo = minf(float(_zahlen()["hoechstens_m_s"]) + 2.0, lerpf(tempo, maxf(tempo, s.schlitten.tempo + luecke * 1.5), 1.0 - exp(-dt * 3.0)))

## Bei Mitspielern sagt das Netz, ob sie rodeln. Tempo und Kissen ergeben sich aus ihrem Weg.
func fremd(faehrt: bool, v: Vector3, dt: float) -> void:
	if faehrt and not an and _bild == null:
		_bild = Modelle.laden("goldkissen")
		sp.welt.add_child(_bild)
	if faehrt and not an:
		(_bild.find_child("AnimationPlayer", true, false) as AnimationPlayer).play("aufklappen")
	an = faehrt
	tempo = lerpf(tempo, Vector2(v.x, v.z).length(), 1.0 - exp(-dt * 6.0))
	if v.length() > 0.5:
		richtung = Vector3(v.x, 0, v.z).normalized()
	_zeigen(dt)

func _zeigen(dt: float) -> void:
	if not an:
		neigung = lerpf(neigung, 0.0, 1.0 - exp(-dt * 8.0))
	if _bild == null:
		return
	_bild.visible = an
	if not an:
		return
	var auf := Vector3.UP
	var mitte := Vector3(-sp.ort.x, 0, -sp.ort.z).normalized()
	auf = (auf + mitte * smoothstep(WAND_AB, Gelaende.WAND - RAND, Vector2(sp.ort.x, sp.ort.z).length()) * 0.9).normalized()
	var b := Basis.looking_at(richtung.slide(auf).normalized(), auf) * Basis(Vector3.UP, PI) # das Modell fährt nach +Z
	_bild.transform = Transform3D(b.scaled_local(Vector3.ONE * 1.25), sp.ort + Vector3.UP * (sp.welt.gelaende.versatz(sp.ort.x, sp.ort.z) + 0.22))

func weg() -> void:
	if is_instance_valid(_bild):
		_bild.queue_free()
