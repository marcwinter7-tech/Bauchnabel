class_name Gasblasen
extends Node3D
## Zwölf Seifenblasen voller Gas aus der Blubberbombe: Sie treiben sechs Sekunden und platzen dann reihenweise, jede ein Ton tiefer.

const PLATZT_M := 3.2

var welt: Welt
var _liste: Array = []                # [Ort, Tempo, Zeit bis zum Platzen, Bild, Arbeit, Nummer, Größe, Alter]

func zahlen() -> Dictionary:
	return Pupsschlote.zahlen(Spiel.bal)["umbau"]

func blubbern(o: Vector3, hin: Vector3, arbeit: float) -> void:
	_los.rpc(o, hin, arbeit, randi())

@rpc("any_peer", "call_local", "reliable")
func _los(o: Vector3, hin: Vector3, arbeit: float, saat: int) -> void:
	if not Umbau.hat(Spiel.stand, "blubberbombe") or not o.is_finite() or not hin.is_finite() or not is_finite(arbeit) or _liste.size() > 60:
		return
	var u := zahlen()
	arbeit = clampf(arbeit, 0.0, Spiel.wert("loesekraft") * float(Spiel.bal.roh["rechenmodell"]["loese_je_kraft"]) * float(u["kraft_mal"]) * float(u["laden_s"]) * 2.1)
	var z := RandomNumberGenerator.new()
	z.seed = saat
	var n := int(u["blasen"])
	for k in n:
		var bild := Modelle.laden("gasblase")
		var ap := bild.find_child("AnimationPlayer", true, false) as AnimationPlayer
		ap.get_animation("wabbeln").loop_mode = Animation.LOOP_LINEAR
		ap.play("wabbeln")
		ap.seek(z.randf(), true)
		add_child(bild)
		var v := (hin + Vector3(z.randf_range(-0.45, 0.45), z.randf_range(0.0, 0.35), z.randf_range(-0.45, 0.45))).normalized() * z.randf_range(3.0, 7.5)
		_liste.append([o, v, float(u["treibt_s"]) + k * 0.13, bild, arbeit / n, k, z.randf_range(0.9, 1.5), 0.0])

func _wind(o: Vector3) -> Vector3:
	return welt.schichtwelt.schlote.wind(o) * 1.1 if welt.schichtwelt.schlote else Vector3(0.4, 0, 0.2)

func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	var i := 0
	while i < _liste.size():
		var q: Array = _liste[i]
		q[2] -= dt
		q[7] += dt
		q[1] = (q[1] as Vector3).lerp(_wind(q[0]), 1.0 - exp(-dt * 0.9))
		var o: Vector3 = q[0] + q[1] * dt
		o = welt.gelaende.wand_weg(o, 0.8)
		o.y = lerpf(o.y, welt.gelaende.hoehe(o.x, o.z) + 1.1 + 0.3 * sin(q[7] * 1.3 + q[5]), 1.0 - exp(-dt * 0.8))
		q[0] = o
		var g: float = q[6] * (0.3 + 0.7 * (1.0 - exp(-q[7] * 4.0)))
		(q[3] as Node3D).transform = Transform3D(Basis().scaled(Vector3.ONE * g * (1.0 + 0.12 * smoothstep(0.35, 0.0, q[2]))), o + Vector3.UP * welt.gelaende.versatz(o.x, o.z))
		if q[2] > 0.0:
			i += 1
			continue
		(q[3] as Node3D).queue_free()
		_liste.remove_at(i)
		_platzen(o, q[4], q[5])

func _platzen(o: Vector3, arbeit: float, nr: int) -> void:
	var sw := welt.schichtwelt
	Klang.spiele("knall_%d" % (nr * 5 / 12), o, 1.7 * pow(0.94, nr), 0.6)
	welt.effekte.zeigen("seife", o)
	welt.fusselfeld.stossen(o, PLATZT_M, Vector3.UP * 6.0)
	if sw.schlote:
		sw.schlote.aufblitzen(o, 1.5)
		(sw.brocken as Platten).hochwerfen(o, 2.6, 0.6)
	var ich := welt.ich
	if ich.ort.distance_to(o) < 2.4 and not ich.sitzt and not ich.gebunden:
		ich.schleudern(((ich.ort - o) * Vector3(1, 0, 1)).normalized() * 3.0 + Vector3.UP * 5.0)
	if not Spiel.bin_gastgeber():
		return
	if sw.gas:
		sw.gas.anwenden(arbeit, o, PLATZT_M)
		return
	# in den anderen Schichten: was in der Nähe liegt, sonst das Nächste
	var ziele := PackedInt32Array()
	var naechster := -1
	for k in sw.brocken.liste.size():
		if not sw.brocken.liste[k].frei:
			continue
		var d := sw.brocken.ort(k).distance_to(o) - sw.brocken.groesse(sw.brocken.liste[k])
		if d < PLATZT_M:
			ziele.append(k)
		if d < 8.0 and (naechster < 0 or sw.brocken.ort(k).distance_to(o) < sw.brocken.ort(naechster).distance_to(o)):
			naechster = k
	if ziele.is_empty() and naechster >= 0:
		ziele.append(naechster)
	if ziele.is_empty():
		return
	if sw.hoehle:
		(sw.brocken as Klumpen).frieren(ziele, arbeit, arbeit)
		for k in ziele:
			if (sw.brocken as Klumpen).gefroren(k):
				sw.schlag_melden(k)
	else:
		for k in ziele:
			sw.brocken.arbeiten(k, arbeit / ziele.size(), arbeit / ziele.size(), o)
