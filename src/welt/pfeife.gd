class_name Pfeife
extends RefCounted
## Mit der Milbenarmee schwenkt die rechte Taste die Fahne: Tausende stürmen dorthin, wohin man zeigt.
## Milbenpfeife. Links tippen: Alle laufen, wohin man zeigt. Links halten: Mir nach! Rechts: Triller, alle werfen die Hüte hoch.
## Mit dem Stagehand-Sprung ruft der kurze Pfiff nach oben einen Scheinwerfer (scheinwerfer.gd).
## Mit den Roadies ruft die rechte Taste im Nabel stattdessen den Fangtrichter dorthin, wohin man zeigt.

const LANG_AB := 0.3
const SCHWENK_S := 0.7                # so lange schwenken, bis sie losrennen

var sp: Spieler
var an := false                       # der lange Pfiff
var haus := -1                        # auf dieses verschüttete Haus zeigt man gerade
var ziel := Vector3.INF
var benutzt := false
var schwenkt := false                 # die Fahne ist draußen
var _geschwenkt := 0.0
var _haelt := 0.0
var _pause := 0.0
var _vorher := false

func _init(s: Spieler) -> void:
	sp = s

func schritt(dt: float) -> void:
	_pause -= dt
	if sp.werkzeug != "pfeife":
		if an:
			_lang_ende()
		schwenkt = false
		_haelt = 0.0
		_vorher = true
		return
	_zielen()
	var druck := sp.steuerung.saugen
	if druck and not _vorher:
		_haelt = 0.0001
	elif druck and _haelt > 0.0:
		_haelt += dt
		if _haelt > LANG_AB and not an:
			an = true
			benutzt = true
			_melden(1)
	elif not druck and _vorher:
		if an:
			_lang_ende()
		elif _haelt > 0.0 and _pause <= 0.0:
			_pause = 0.25
			benutzt = true
			sp.ansicht.anim("kurz")
			if not sp.welt.strahler.pfeifen(sp):
				_melden(0)
				sp.welt.effekte.zeigen("funken", ziel + Vector3.UP * 0.3)
		_haelt = 0.0
	_vorher = druck
	var fahne := Spiel.frei("milbenarmee") and sp.steuerung.schiessen and not an and sp.im_nabel()
	if fahne != schwenkt:
		schwenkt = fahne
		sp.ansicht.wechseln("fahne" if schwenkt else "pfeife")
		_geschwenkt = 0.0
	if schwenkt:
		benutzt = true
		_geschwenkt += dt
		if _geschwenkt > SCHWENK_S and sp.welt.schichtwelt.armee and sp.welt.schichtwelt.armee.bereit():
			sp.welt.schichtwelt.armee.stuermen.rpc(sp.ort, ziel if ziel != Vector3.INF else sp.ort)
		return
	if sp.steuerung.schiessen and _pause <= 0.0 and not an:
		_pause = 1.1
		sp.ansicht.anim("triller")
		if sp.welt.schichtwelt and sp.welt.schichtwelt.roadies.rufen(ziel):
			Klang.spiele_flach("pfiff_triller")
		else:
			_melden(2)

func _lang_ende() -> void:
	an = false
	_melden(3)

func _melden(art: int) -> void:
	sp.welt.volk.pfiff.rpc(sp.id, art, ziel if ziel != Vector3.INF else sp.ort, haus)

## Wohin man zeigt: ein verschüttetes Haus oder die Stelle am Boden, höchstens 30 m weit.
func _zielen() -> void:
	var z: Dictionary = Milben.stadt(Spiel.bal)["pfeife"]
	var weite := float(z["kurz_reichweite_m"])
	var kr := sp.welt.volk.kruste()
	haus = kr.im_blick(sp.auge(), sp.blick(), weite) if kr else -1
	if haus >= 0:
		ziel = kr.ort(haus)
		return
	var p := sp.auge()
	for k in 60:
		p += sp.blick() * (weite / 60.0)
		if p.y <= sp.welt.gelaende.hoehe(p.x, p.z):
			break
	var v := Vector2(p.x, p.z).limit_length(Masse.rand - 1.0) if sp.im_nabel() else Vector2(p.x, p.z)
	ziel = Vector3(v.x, sp.welt.gelaende.hoehe(v.x, v.y), v.y)
