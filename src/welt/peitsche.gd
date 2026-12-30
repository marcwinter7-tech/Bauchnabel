class_name Peitsche
extends RefCounted
## Nasenhaar-Peitsche: Linke Taste holt aus und knallt. Alles auf einer langen, schmalen Linie bekommt die Arbeit des Ausholens.
## Rechte Taste: Das Haar wickelt sich um das, was man ansieht, und zieht einen hin.

const HOLT_S := 0.5
const KNALL_S := 0.17                 # nach dem Ausholen
const SCHLAG_S := 0.45

var sp: Spieler
var geknallt := 0
var _t := -1.0
var _zieht := false
var _ziel := Vector3.ZERO
var _rechts := false

func _init(s: Spieler) -> void:
	sp = s

func zahlen() -> Dictionary:
	return Salzkristalle.zahlen(Spiel.bal)["nasenhaar"]

func an() -> bool:
	return _t >= 0.0

func schritt(dt: float) -> void:
	var dran := sp.werkzeug == "peitsche"
	var rechts_neu := sp.steuerung.schiessen and not _rechts
	_rechts = sp.steuerung.schiessen
	if _t >= 0.0:
		var war := _t
		_t += dt
		if war < HOLT_S and _t >= HOLT_S:
			sp.ansicht.anim("schlag")
		if war < HOLT_S + KNALL_S and _t >= HOLT_S + KNALL_S:
			_knallen()
		if _t > HOLT_S + SCHLAG_S:
			_t = -1.0
	elif dran and (sp.steuerung.saugen or rechts_neu):
		_zieht = rechts_neu and not sp.steuerung.saugen
		if _zieht and not _halt():
			Klang.spiele_flach("ui_nein")
			return
		_t = 0.0
		sp.ansicht.anim("ausholen")

func _knallen() -> void:
	geknallt += 1
	var o := sp.auge() + sp.blick() * 4.0
	sp.ansicht.rueckstoss(Vector3(0, 0.3, -1.4), Vector3(-1.0, 0, 0))
	sp.wackeln(0.18)
	var sw := sp.welt.schichtwelt
	if sw == null or not sp.im_nabel():
		Klang.spiele("peitsche_knall", o)
		return
	if _zieht:
		var d := _ziel - sp.auge()
		sp.tempo = d.normalized() * clampf(d.length() * 1.5, 9.0, 21.0) + Vector3.UP * 5.0
		sp.am_boden = false
		sp.geschleudert = true
		sp._luftzeit = 1.0
		sw.knallen.rpc(sp.ort, _ziel)
		return
	var lang := float(zahlen()["reichweite_m"])
	var hin := Vector3(-sin(sp.gier), 0, -cos(sp.gier))
	sw.knallen.rpc(sp.ort, sp.ort + hin * lang + Vector3.UP)
	var ziele := []
	for k in sw.brocken.liste.size():
		var b := sw.brocken.liste[k]
		if b.frei and b.rest > 0.0 and Salzkristalle.im_streifen(sw.brocken.ort(k), sp.ort, hin, lang, float(zahlen()["breite_m"]), sw.brocken.groesse(b) * 0.7):
			ziele.append(k)
	sw.auf_alle(ziele, Lichtwerk.kraft_von(Spiel.profil) * (HOLT_S + SCHLAG_S), 0.0)

## Woran sich das Haar wickeln kann: Kristall, Brocken, Boden oder Wand
func _halt() -> bool:
	var a := sp.auge()
	var b := sp.blick()
	var lang := float(zahlen()["reichweite_m"])
	var sw := sp.welt.schichtwelt
	if sw == null or not sp.im_nabel():
		return false
	if sw.thema.salz:
		var t := Salzkristalle.trifft((sw.brocken as Kristalle).raum, a, b, lang)
		if int(t[1]) >= 0:
			_ziel = a + b * float(t[0])
			return true
	var weit := 1.0
	while weit < lang:
		weit += 0.5
		var p := a + b * weit
		if Vector2(p.x, p.z).length() > Gelaende.INNEN or p.y < sp.welt.standhoehe(p.x, p.z):
			_ziel = p
			return weit > 3.0
	return false
