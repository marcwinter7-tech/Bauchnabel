class_name Laserpointer
extends RefCounted
## Laserpointer: linke Taste halten. Der Strahl folgt der Hand etwas träge, wie ein Pinsel. E stellt ihn auf den Ständer.

const ABSTELLEN_S := 0.45             # in der Animation lässt die Hand los

var sp: Spieler
var an := false
var hin := Vector3.FORWARD
var geleuchtet_s := 0.0               # für die ersten Hinweise
var abgestellt := 0
var _stellt := -1.0
var _gesagt := 0.0

func _init(s: Spieler) -> void:
	sp = s

func licht() -> Lichtwerk:
	return sp.welt.schichtwelt.licht if sp.welt.schichtwelt else null

func wahl() -> String:
	return Kaeufe.gewaehlt(Spiel.bal, Spiel.stand, Spiel.profil, "laser")

func schritt(dt: float) -> void:
	var l := licht()
	_gesagt = maxf(0.0, _gesagt - dt)
	if l == null: # in Schicht 10 schaltet ihn krustenwerk.gd
		an = an and sp.werkzeug == "laserpointer"
		return
	var dran := sp.werkzeug == "laserpointer" and sp.im_nabel() and l.mein_staender() == null
	if _stellt >= 0.0:
		_stellt += dt
		if _stellt >= ABSTELLEN_S:
			_stellt = -1.0
			if dran:
				_hinstellen(l)
		return
	var war := an
	an = dran and sp.steuerung.saugen and not l.dunkel
	if an != war:
		Klang.spiele_flach("laser_an" if an else "laser_aus")
	if not dran:
		l.halten(false, sp.auge(), hin)
		if sp.werkzeug == "laserpointer" and sp.steuerung.saugen and l.mein_staender() and _gesagt <= 0.0:
			_gesagt = 6.0
			sp.welt.hinweis.emit("Dein Laserpointer steht auf dem Ständer. Geh hin und nimm ihn mit E.")
		return
	var m: Vector3 = sp.muendung()["ort"]
	var soll := _soll(l, m)
	hin = soll if not war else hin.slerp(soll, 1.0 - exp(-dt / (float(Salzkristalle.zahlen(Spiel.bal)["laser"]["traegheit_s"]) * 0.4))).normalized()
	l.halten(an, m, hin)
	if an:
		geleuchtet_s += dt

## Vom Pointer aus genau auf den Punkt, den man ansieht
func _soll(l: Lichtwerk, m: Vector3) -> Vector3:
	var a := sp.auge()
	var b := sp.blick()
	var t := Salzkristalle.trifft(l.kristalle().raum, a, b, Salzkristalle.ende(a, b, 45.0))
	return (a + b * maxf(float(t[0]), 2.5) - m).normalized()

func abstellen() -> bool:
	if sp.werkzeug != "laserpointer" or licht() == null or licht().dunkel or _stellt >= 0.0 or not sp.am_boden:
		return false
	if an:
		Klang.spiele_flach("laser_aus")
	else:
		hin = sp.blick()
	an = false
	_stellt = 0.0
	sp.ansicht.anim("abstellen")
	return true

func _hinstellen(l: Lichtwerk) -> void:
	var vorn := Vector3(sp.blick().x, 0, sp.blick().z).normalized()
	var p := sp.ort + vorn * 0.9
	if l.kristalle().im_weg(p, 0.35): # mitten im Kristall steht er nicht
		p = sp.ort
	p.y = sp.welt.gelaende.hoehe(p.x, p.z)
	var m := p + Vector3.UP * Lichtwerk.MUENDUNG.y
	l.abstellen(p, _soll(l, m))
	abgestellt += 1
	sp.werkzeug_waehlen(1)
