class_name Riesenankunft
extends Node
## Ankunft beim dritten Riesen, einmal je Spielstand: Der Boden hebt sich neun Sekunden und senkt sich neun Sekunden. Im Flaum
## liegt etwas Hartes: eine Türklingel. Jeder Rechner spielt es selbst ab. Wer nichts anfasst, dem hilft nach einer Weile eine Milbe.

signal fertig

const ATEM_S := 9.0
const HEBT_M := 1.5
const FREI_AB := 2.0 * ATEM_S           # vorher passiert nichts außer dem Atmen
const HILFE := 46.0
const WISCHT_S := 1.4

var welt: Welt
var t := 0.0
var _wisch := 0.0
var _frei := -1.0                       # Zeit seit dem Klingeln
var _milbe: Node3D
var _schluessel: Node3D

func aufbauen() -> void:
	name = "Riesenankunft"
	welt.gelaende.atem_phase = -PI * 0.5 # der erste Atemzug beginnt ganz unten
	if welt.lager.nachttisch:
		welt.lager.nachttisch.flusen.visible = true

func _process(dt: float) -> void:
	var vor := t
	t += dt
	welt.gelaende.luft = HEBT_M * (0.5 - 0.5 * cos(minf(t, FREI_AB) / ATEM_S * PI)) if not welt.anfall.laeuft else welt.gelaende.luft
	if _jetzt(vor, 1.5):
		Klang.spiele_flach("landen", 0.6, 0.7)
		welt.ich.wackeln(0.5)
	if _frei < 0.0:
		_suchen(vor, dt)
	else:
		_klingeln(dt)

func _jetzt(vor: float, wann: float) -> bool:
	return vor < wann and t >= wann

func _ort() -> Vector3:
	return Vector3(Nachttisch.KLINGEL.x, welt.gelaende.hoehe(Nachttisch.KLINGEL.x, Nachttisch.KLINGEL.y), Nachttisch.KLINGEL.y)

func _suchen(vor: float, dt: float) -> void:
	if _jetzt(vor, FREI_AB + 1.0):
		welt.hinweis.emit("Am Nabelrand glänzt etwas im Flaum.")
	var nah := t > FREI_AB * 0.5 and welt.ich.ort.distance_to(_ort()) < 3.2
	if nah and (welt.ich.steuerung.benutzen or welt.ich.steuerung.saugen):
		if _wisch == 0.0:
			Klang.spiele("landen", _ort(), 1.6, 0.4)
		_wisch += dt / WISCHT_S
	elif nah and fmod(t, 5.0) < dt:
		welt.hinweis.emit("E halten: freiwischen")
	if t > HILFE:
		_wisch += dt / WISCHT_S
	welt.lager.nachttisch.flusen.scale = Vector3.ONE * maxf(0.01, 1.0 - _wisch)
	if _wisch >= 1.0:
		_frei = 0.0
		welt.lager.nachttisch.flusen.visible = false
		welt.effekte.zeigen("staub", _ort() + Vector3.UP * 0.5)
		Klang.spiele("tuerklingel", _ort())
		welt.einblendung.emit("B. und L.", "Darunter hängt ein Zettel.")

func _klingeln(dt: float) -> void:
	var vor := _frei
	_frei += dt
	if vor < 3.2 and _frei >= 3.2:
		welt.hinweis.emit("„Bitte einmal durchputzen. Schlüssel unter der Matte.“")
		_milbe_kommt()
	var hebt := smoothstep(4.4, 5.6, _frei) * (1.0 - smoothstep(7.6, 8.4, _frei))
	welt.lager.nachttisch.matte.rotation.x = -0.75 * hebt
	welt.lager.nachttisch.matte.position.y = 0.06 + 0.55 * hebt
	if _milbe:
		_milbe.position.x = lerpf(3.4, 0.2, smoothstep(3.2, 4.4, _frei))
		_milbe.position.y = 0.55 + 0.07 * absf(sin(_frei * 9.0)) * (1.0 - smoothstep(4.0, 4.4, _frei))
		_schluessel.visible = _frei > 5.4
		_schluessel.position = Vector3(_milbe.position.x, lerpf(0.3, 1.75, smoothstep(5.4, 6.4, _frei)), 1.75)
		_schluessel.rotation.z = 0.25 * sin(_frei * 5.0)
	if vor < 5.6 and _frei >= 5.6:
		Klang.spiele("fund", _ort())
		welt.hinweis.emit("Der Schlüssel ist größer als die Milbe.")
	if _frei >= 9.0:
		if Spiel.bin_gastgeber():
			Spiel.groesster_merken("angekommen", true)
		fertig.emit()
		if _milbe:
			_milbe.queue_free()
			_schluessel.queue_free()
		queue_free()

func _milbe_kommt() -> void:
	var k := welt.lager.nachttisch.klingel
	_milbe = Modelle.laden("milbe")
	if _milbe == null:
		_milbe = Node3D.new()
	for n: String in ["Hut_*", "Koffer", "Klammer", "Zunge"]:
		for h: Node3D in _milbe.find_children(n, "Node3D", true, false):
			h.visible = false
	_milbe.position = Vector3(3.4, 0.55, 1.6)
	k.add_child(_milbe)
	_schluessel = Node3D.new()
	RockoPlatzhalter.teil(_schluessel, RockoPlatzhalter.reif(0.34, 0.09), "Altgold", Vector3(-0.8, 0, 0), Vector3(PI * 0.5, 0, 0))
	RockoPlatzhalter.teil(_schluessel, RockoPlatzhalter.rolle(0.08, 0.08, 1.5), "Altgold", Vector3(0.2, 0, 0), Vector3(0, 0, PI * 0.5))
	for q in 2:
		RockoPlatzhalter.teil(_schluessel, RockoPlatzhalter.kasten(0.13, 0.32, 0.08), "Altgold", Vector3(0.6 + 0.24 * q, -0.18, 0))
	_schluessel.visible = false
	k.add_child(_schluessel)
