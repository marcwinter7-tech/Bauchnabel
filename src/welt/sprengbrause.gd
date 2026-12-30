class_name Sprengbrause
extends Node3D
## Tütchen Knisterpulver: G wirft eins, es knistert zwei Sekunden, dann BUMM. Trifft alle Felsen und Risse im Umkreis,
## und Tütchen im Umkreis zünden mit. Alle Mitspieler rechnen den Flug selbst, den Schaden bucht der Gastgeber.

const VORRAT := 3
const NACHSCHUB_S := 8.0
const KNISTERN_S := 2.0
const RADIUS := 5.0
const HAEMMERN_S := 6.0           # Schaden wie so viele Sekunden Hämmern

class Tuete:
	var ort := Vector3.ZERO
	var tempo := Vector3.ZERO
	var uhr := KNISTERN_S
	var bild: Node3D
	var spieler: AnimationPlayer
	var licht: OmniLight3D
	var weg := -1.0               # Zeit nach dem Knall
	var ton := 0.0

var welt: Welt
var vorrat := VORRAT              # eigener Vorrat dieses Spielers
var _lader := 0.0
var _liste: Array[Tuete] = []

func eigene_werfen() -> void:
	if not Spiel.frei("sprengbrause"):
		return
	if vorrat <= 0:
		Klang.spiele_flach("ui_nein")
		return
	vorrat -= 1
	var ich := welt.ich
	ich.ansicht.rueckstoss(Vector3(0, -0.5, -0.9), Vector3(-0.5, 0, 0))
	welt.schichtwelt.brause_werfen(ich.auge() + ich.blick() * 0.6, ich.blick() * 13.0 + Vector3.UP * 3.0 + ich.tempo * 0.5)

func werfen(ort: Vector3, tempo: Vector3) -> void:
	var t := Tuete.new()
	t.ort = ort
	t.tempo = tempo
	t.bild = Modelle.laden("sprengbrause")
	t.spieler = t.bild.find_child("AnimationPlayer", true, false)
	t.licht = OmniLight3D.new()
	t.licht.light_color = Color("ff8fd0")
	t.licht.omni_range = 5.0
	t.licht.light_energy = 0.0
	t.licht.position.y = 0.4
	t.bild.add_child(t.licht)
	add_child(t.bild)
	if t.spieler:
		t.spieler.play("knistern")
	_liste.append(t)
	Klang.spiele("werfen", ort, 1.2)
	Klang.spiele("brause_knistert", ort)

func _process(dt: float) -> void:
	if Spiel.frei("sprengbrause") and vorrat < VORRAT:
		_lader += dt
		if _lader >= NACHSCHUB_S:
			_lader = 0.0
			vorrat += 1
			Klang.spiele_flach("aufheben", 1.3, 0.6)
	for t: Tuete in _liste.duplicate():
		if t.weg >= 0.0:
			t.weg += dt
			t.licht.light_energy = maxf(0.0, 14.0 - t.weg * 45.0)
			if t.weg > 0.9:
				t.bild.queue_free()
				_liste.erase(t)
			continue
		t.uhr -= dt
		_fliegen(t, dt)
		t.licht.light_energy = (1.5 + 2.5 * randf()) * (1.0 - t.uhr / KNISTERN_S)
		if t.uhr <= 0.0:
			_bumm(t)

func _fliegen(t: Tuete, dt: float) -> void:
	t.tempo.y -= 16.0 * dt
	var p := welt.gelaende.wand_weg(t.ort + t.tempo * dt, 0.3)
	p = welt.schichtwelt.hindernis_weg(p, 0.2)
	var boden := welt.standhoehe(p.x, p.z)
	if p.y < boden:
		p.y = boden
		t.tempo = Vector3(t.tempo.x * 0.55, absf(t.tempo.y) * 0.38 if t.tempo.y < -2.0 else 0.0, t.tempo.z * 0.55)
	t.ort = p
	t.bild.position = p + Vector3.UP * welt.gelaende.versatz(p.x, p.z)

func _bumm(t: Tuete) -> void:
	t.weg = 0.0
	if t.spieler:
		t.spieler.play("bumm")
	var o := t.ort
	Klang.spiele("brause_bumm", o)
	for k in 3:
		welt.effekte.zeigen("staub", o + Vector3(randf_range(-1.5, 1.5), 0.6, randf_range(-1.5, 1.5)))
	welt.effekte.zeigen("funken", o + Vector3.UP * 0.5)
	welt.fusselfeld.stossen(o, RADIUS, Vector3.UP * 14.0)
	for a in _liste: # Kettenreaktion
		if a != t and a.weg < 0.0 and a.ort.distance_to(o) < RADIUS:
			a.uhr = minf(a.uhr, 0.12)
	var ich := welt.ich
	var d := ich.ort + Vector3.UP - o
	ich.wackeln(1.5 * clampf(1.0 - d.length() / 22.0, 0.0, 1.0))
	if d.length() < RADIUS and not ich.gebunden: # lustig, aber ungefährlich
		ich.schleudern((d * Vector3(1, 0, 1)).normalized() * 6.0 + Vector3.UP * lerpf(9.0, 5.0, d.length() / RADIUS))
	if not ich.im_nabel() and Vector2(o.x, o.z).length() > Gelaende.INNEN + 2.0:
		return
	var sw := welt.schichtwelt
	if not Spiel.bin_gastgeber() or sw == null:
		return
	var kraft := Spiel.wert("loesekraft") * float(Spiel.bal.roh["rechenmodell"]["loese_je_kraft"])
	for k in sw.brocken.liste.size():
		if sw.brocken.liste[k].frei and sw.brocken.ort(k).distance_to(o) < RADIUS + sw.brocken.groesse(sw.brocken.liste[k]) * 0.5:
			sw.brocken.arbeiten(k, kraft * HAEMMERN_S, kraft, o)
	if sw.chip:
		for k in 5:
			if sw.chip.offen(k) and sw.chip.riss_ort(k).distance_to(o) < RADIUS:
				sw.chip_hauen(k, Chipboden.RISS_S)
