class_name Tauchpumpe
extends Node3D
## Tauchpumpe: V wirft sie in den See, V holt sie zurück. Solange sie im Schlamm liegt, saugt die linke Taste
## rund um die Pumpe, ohne zu zielen. Jeder im Trupp hat eine eigene.

const FLUG_S := 0.75
const ZURUECK_S := 0.45
const TREIBT := 1.3                   # m/s zum nächsten Brei
const SICHT := 9.0                    # so weit wittert sie Brei
const SOG := 4.6                      # Umkreis, aus dem sie zieht
const REISST := 1.5                   # ab Schlauchlänge mal so viel kommt sie von selbst zurück
const SENDEN_S := 0.4
const HUSTEN_S := 2.6

enum Z { FLIEGT, LIEGT, KOMMT }

class Pumpe:
	var wer := 0
	var zustand := Z.FLIEGT
	var uhr := 0.0
	var von := Vector3.ZERO
	var ort := Vector3.ZERO           # Ruhehöhe, Boden der Glocke
	var ziel := Vector3.ZERO
	var nass := false
	var zug := 0.0                    # 0 bis 1, wie kräftig sie gerade pumpt
	var hin := Vector3.ZERO
	var such := 0.0
	var husten := 0.0
	var bild: Node3D
	var ap: AnimationPlayer
	var marke: Node3D
	var licht: OmniLight3D
	var schlauch := Schlauch.new()
	var ruck := Feder.new(90.0, 7.0)

var welt: Welt
var pumpen: Dictionary = {}           # Spieler -> Pumpe
var _senden := 0.0
var _gleich_wieder := false
var _erklaert := false

static func zahlen() -> Dictionary:
	return Schlamm.zahlen(Spiel.bal)["pumpe"]

## Liegt die eigene Pumpe im Schlamm und reicht der Schlauch?
func bereit(wer: int) -> bool:
	var p: Pumpe = pumpen.get(wer)
	var s: Spieler = welt.spieler.get(wer)
	return p != null and s != null and p.zustand == Z.LIEGT and p.nass and p.ort.distance_to(s.ort) <= float(zahlen()["schlauch_m"])

## Von hier aus wird gesaugt, wenn sie bereit ist.
func quelle(wer: int) -> Vector3:
	return (pumpen[wer] as Pumpe).ort + Vector3.UP * 0.45

func _process(dt: float) -> void:
	var ich := welt.ich
	if Spiel.frei("pumpe"):
		if ich.steuerung.pumpe_neu and not ich.gebunden:
			_taste()
		elif _gleich_wieder and not pumpen.has(ich.id):
			_gleich_wieder = false
			_werfen()
	for wer: int in pumpen.keys():
		var p: Pumpe = pumpen[wer]
		var s: Spieler = welt.spieler.get(wer)
		if s == null:
			_weg(p)
			continue
		_bewegen(p, s, dt)
		if pumpen.has(wer):
			_zeigen(p, s, dt)
	var eigene: Pumpe = pumpen.get(ich.id)
	Klang.schleife("pumpe_lauf", eigene.zug if eigene else 0.0, 0.92 + 0.16 * ich.saugen.fuellung())
	if eigene and eigene.zustand == Z.LIEGT:
		var weit := eigene.ort.distance_to(ich.ort)
		if not ich.im_nabel() or weit > float(zahlen()["schlauch_m"]) * REISST:
			_holen.rpc()
		_senden -= dt
		if Netz.verbunden and _senden <= 0.0:
			_senden = SENDEN_S
			_lage.rpc(eigene.ort)

func _taste() -> void:
	var p: Pumpe = pumpen.get(welt.ich.id)
	if p == null:
		_werfen()
	elif p.zustand == Z.LIEGT:
		_gleich_wieder = not p.nass
		_holen.rpc()

func _werfen() -> void:
	var s := welt.ich
	if not s.im_nabel():
		welt.hinweis.emit("Die Tauchpumpe gehört in den Schlamm unten im Nabel.")
		return
	_wurf.rpc((s.muendung()["ort"] as Vector3), _zielpunkt(s))
	s.ansicht.rueckstoss(Vector3(0, 0.6, -1.2), Vector3(-1.4, 0, 0))

## Wo der Blick die Oberfläche trifft, höchstens so weit, wie man werfen kann.
func _zielpunkt(s: Spieler) -> Vector3:
	var weite := float(zahlen()["wurfweite_m"])
	var b := s.blick()
	var flach := Vector3(b.x, 0, b.z).normalized()
	var o := s.auge()
	for k in 40:
		o += b * 0.5
		if o.y <= welt.gelaende.hoehe(o.x, o.z):
			break
	var weg := clampf(Vector2(o.x - s.ort.x, o.z - s.ort.z).length(), 3.0, weite)
	var z := s.ort + flach * weg
	if Vector2(z.x, z.z).length() > Masse.rand - 1.4:
		var r := Vector2(z.x, z.z).normalized() * (Masse.rand - 1.4)
		z = Vector3(r.x, 0, r.y)
	z = welt.schichtwelt.hindernis_weg(Vector3(z.x, welt.gelaende.hoehe(z.x, z.z), z.z), 0.8)
	return Vector3(z.x, welt.gelaende.hoehe(z.x, z.z), z.z)

@rpc("any_peer", "call_local", "reliable")
func _wurf(von: Vector3, ziel: Vector3) -> void:
	var wer := welt._absender()
	if not von.is_finite() or not ziel.is_finite() or not welt.spieler.has(wer) or pumpen.has(wer):
		return
	var p := Pumpe.new()
	p.wer = wer
	p.von = von
	p.ort = von
	p.ziel = ziel
	p.bild = Modelle.laden("tauchpumpe")
	add_child(p.bild)
	p.ap = p.bild.find_child("AnimationPlayer", true, false)
	for a: String in ["ruhe", "pumpen"]:
		p.ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	p.ap.play("ruhe")
	p.marke = p.bild.find_child("Schlauch", true, false)
	p.licht = OmniLight3D.new()
	p.licht.light_color = Color("ffc27a")
	p.licht.omni_range = 5.0
	p.licht.position = Vector3(0, 0.5, -0.7)
	p.bild.add_child(p.licht)
	add_child(p.schlauch)
	p.schlauch.legen(von, von)
	pumpen[wer] = p
	Klang.spiele("federsprung", von, 0.7)

@rpc("any_peer", "call_local", "reliable")
func _holen() -> void:
	var p: Pumpe = pumpen.get(welt._absender())
	if p and p.zustand != Z.KOMMT:
		if p.nass:
			welt.effekte.zeigen("schlammspritzer", p.ort)
			Klang.spiele("schlamm_eintauchen", p.ort, 1.4, 0.5)
		p.zustand = Z.KOMMT
		p.uhr = 0.0
		p.von = p.ort

@rpc("any_peer", "call_remote", "unreliable_ordered")
func _lage(o: Vector3) -> void:
	var p: Pumpe = pumpen.get(welt._absender())
	if p and p.zustand == Z.LIEGT and o.is_finite():
		p.hin = (o - p.ort) / SENDEN_S

func _weg(p: Pumpe) -> void:
	p.bild.queue_free()
	p.schlauch.queue_free()
	pumpen.erase(p.wer)

func _hand(s: Spieler) -> Vector3:
	return s.muendung()["ort"]

func _bewegen(p: Pumpe, s: Spieler, dt: float) -> void:
	p.uhr += dt
	var g := welt.gelaende
	match p.zustand:
		Z.FLIEGT:
			var t := minf(1.0, p.uhr / FLUG_S)
			p.ort = p.von.lerp(p.ziel, t) + Vector3.UP * sin(t * PI) * (1.2 + p.von.distance_to(p.ziel) * 0.1)
			if t >= 1.0:
				_landen(p)
		Z.LIEGT:
			var see := welt.schichtwelt.see
			p.nass = see != null and see.masse.im_schlamm(p.ort.x, p.ort.z)
			var saugt := p.nass and bereit(p.wer) and s.werkzeug == "sauger" and (s.saugen.an if s.lokal else s.figur.arbeitet)
			var schafft := saugt and (not s.lokal or s.saugen._platz())
			p.zug = move_toward(p.zug, 1.0 if schafft else (0.35 if saugt else 0.0), dt * 3.0)
			if s.lokal:
				_wittern(p, dt)
			p.ort += _im_brei(p, p.hin * dt) if p.nass else p.hin * dt
			# Der Schlauch ist nicht endlos: Wer weiterläuft, zieht sie hinter sich her
			var lang := float(zahlen()["schlauch_m"])
			var d := Vector3(p.ort.x - s.ort.x, 0, p.ort.z - s.ort.z)
			if d.length() > lang - 0.5 and d.length() < lang * REISST:
				var soll := s.ort + d.normalized() * (lang - 0.5)
				p.ort = p.ort.move_toward(Vector3(soll.x, p.ort.y, soll.z), dt * 7.0)
			p.ort = g.begrenzen(p.ort, 1.0)
			var frei := welt.schichtwelt.hindernis_weg(p.ort, 0.7)
			if p.nass and see.masse.im_schlamm(p.ort.x, p.ort.z) and not see.masse.im_schlamm(frei.x, frei.z):
				frei = p.ort # lieber dicht an der Insel als von ihr aufs Ufer geschoben, dort hustet sie nur
			p.ort = Vector3(frei.x, 0, frei.z)
			p.ort.y = g.hoehe(p.ort.x, p.ort.z) - (0.22 if p.nass else 0.0)
			if not p.nass and s.lokal:
				p.husten -= dt
				if p.husten <= 0.0:
					p.husten = HUSTEN_S
					p.ruck.stoss(Vector3(randf_range(-2, 2), 3.5, 0))
					Klang.spiele("pumpe_hustet", p.ort)
					welt.effekte.zeigen("staub", p.ort + Vector3.UP * 0.4)
		Z.KOMMT:
			var t := minf(1.0, p.uhr / ZURUECK_S)
			p.ort = p.von.lerp(_hand(s), t * t) + Vector3.UP * sin(t * PI) * 1.4
			p.zug = 0.0
			if t >= 1.0:
				_weg(p)
				Klang.spiele("aufheben", s.ort)

func _landen(p: Pumpe) -> void:
	p.zustand = Z.LIEGT
	p.ort = p.ziel
	p.nass = welt.schichtwelt.see != null and welt.schichtwelt.see.masse.im_schlamm(p.ort.x, p.ort.z)
	p.ruck.stoss(Vector3(0, -5.0, 0))
	p.husten = 0.8
	if p.nass:
		Klang.spiele("pumpe_wurf", p.ort)
		welt.effekte.zeigen("schlammspritzer", p.ort)
		welt.schichtwelt.see.anstossen(Vector3(p.ziel.x - p.von.x, 0, p.ziel.z - p.von.z).normalized() * 1.5)
		if p.wer == welt.ich.id and not _erklaert:
			_erklaert = true
			welt.hinweis.emit("Linke Maustaste halten: Die Pumpe saugt, egal wohin du schaust. V holt sie zurück.")
	else:
		Klang.spiele("landen", p.ort)
		if p.wer == welt.ich.id:
			welt.hinweis.emit("Auf dem Trockenen hustet sie nur. Näher an den Schlamm gehen, hineinschauen, V drücken")

## Sie paddelt gemächlich dorthin, wo noch Brei schwimmt.
func _wittern(p: Pumpe, dt: float) -> void:
	p.such -= dt
	if p.such > 0.0:
		return
	p.such = 0.35
	var feld := welt.fusselfeld
	if feld.im_kegel(p.ort + Vector3.UP * 0.45, Vector3.UP, SOG * 0.7, -1.0).size() > 5:
		p.hin = Vector3.ZERO
		return
	var m := Vector3.ZERO
	var n := 0
	for i in feld.im_kegel(p.ort + Vector3.UP * 0.45, Vector3.UP, SICHT, -1.0):
		m += feld.ort_von(i)
		n += 1
		if n >= 8:
			break
	var d := (m / n - p.ort) if n > 0 else Vector3(-p.ort.x, 0, -p.ort.z)
	d.y = 0.0
	p.hin = d.normalized() * TREIBT * clampf(d.length(), 0.0, 1.0)

## Solange sie schwimmt, paddelt sie nicht von selbst aufs Trockene, sondern am Ufer entlang.
func _im_brei(p: Pumpe, weg: Vector3) -> Vector3:
	var see := welt.schichtwelt.see
	for w: Vector3 in [weg, Vector3(weg.x, 0, 0), Vector3(0, 0, weg.z)]:
		if see.masse.im_schlamm(p.ort.x + w.x, p.ort.z + w.z):
			return w
	return Vector3.ZERO

func _zeigen(p: Pumpe, s: Spieler, dt: float) -> void:
	var v := Vector3.UP * welt.gelaende.versatz(p.ort.x, p.ort.z)
	var f := p.ruck.schritt(dt)
	var u := Time.get_ticks_msec() * 0.001 + p.wer
	var schaukelt := 1.0 if p.zustand == Z.LIEGT and p.nass else 0.0
	p.bild.position = p.ort + v + Vector3.UP * (f.y * 0.12 + 0.05 * sin(u * 1.7) * schaukelt)
	if p.zustand == Z.LIEGT:
		if p.hin.length() > 0.1:
			p.bild.rotation.y = lerp_angle(p.bild.rotation.y, atan2(-p.hin.x, -p.hin.z), minf(1.0, dt * 1.5))
		p.bild.rotation.x = 0.07 * sin(u * 1.3) * schaukelt + f.y * 0.03
		p.bild.rotation.z = 0.07 * cos(u * 1.1) * schaukelt + f.x * 0.05
	else:
		p.bild.rotation = Vector3(p.uhr * 5.0, p.bild.rotation.y, 0.4) * (1.0 if p.zustand == Z.FLIEGT else 0.4)
	var soll := "pumpen" if p.zug > 0.1 else "ruhe"
	if p.ap.current_animation != soll:
		Nachlauf.spiele(p.ap, soll, 0.25)
	p.licht.light_energy = 0.8 + 1.6 * p.zug * (0.6 + 0.4 * sin(p.uhr * TAU / 0.8))
	# Der Schlauch: von der Hüfte über den Schlamm bis zur Pumpe
	var rechts := Vector3(cos(s.gier), 0, -sin(s.gier))
	var vorn := Vector3(-sin(s.gier), 0, -cos(s.gier))
	var huefte := s.ort + Vector3.UP * (1.02 + welt.gelaende.versatz(s.ort.x, s.ort.z)) + rechts * 0.42 + vorn * 0.35
	p.schlauch.schritt(huefte, p.marke.global_position, welt.gelaende, p.zug, dt)
