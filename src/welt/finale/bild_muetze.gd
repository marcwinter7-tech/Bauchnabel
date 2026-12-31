class_name BildMuetze
extends Finalebild
## Bild 2: Das Mützchen. Zu groß, rutscht über die Augen, er schiebt es hoch. Die Jungen kuscheln sich an ihn.
## Dann schiebt er euch den Ring zu, einen Zentimeter. Vier Haken, und es geht nach oben.

const GRUND := Urfusselnest.GRUND
const AUFSETZEN_S := 0.7
const HAKEN_AB := 15.0
const HAKEN_NAH := 2.8
const VON_SELBST_AB := 42.0           # danach hängt Schrubbi die übrigen Haken ein
const SCHUB_M := 0.35

var klein := KleinerFussel.new()
var ring: Node3D
var haken := 0                        # Bitmaske
var _fertig_seit := -1.0
var _junge: Array[Node3D] = []
var _junge_von: Array[Vector3] = []
var _seile: Array[Seil] = []
var _schub := 0.0
var _hin := Vector3.BACK
var _wurf: Node3D
var _wurf_von := Vector3.ZERO

func beginnen() -> void:
	var nest := welt.schichtwelt.nest
	nest.figur.visible = false
	nest.ring.visible = false
	nest.fell.visible = false
	nest.junge.visible = false
	nest.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(klein)
	klein.position = Vector3(0, GRUND, 0)
	klein.rotation.y = nest.figur.gier
	ring = Modelle.laden("ehering")
	(ring.find_child("Kollision", true, false) as Node3D).visible = false
	add_child(ring)
	ring.position = Vector3(0, GRUND + 0.62, 0)
	var licht := OmniLight3D.new()
	licht.light_color = Color("ffc877")
	licht.light_energy = 3.2
	licht.omni_range = 18.0
	licht.position = Vector3(0, GRUND + 2.6, 0)
	add_child(licht)
	if welt.ich.ort.distance_to(klein.position) > 9.0 or welt.ich.ort.y > GRUND + 6.0:
		var w := mein_platz() * 0.7
		hinsetzen(Vector3(sin(w) * 5.6, welt.gelaende.hoehe(sin(w) * 5.6, cos(w) * 5.6), cos(w) * 5.6), klein.position + Vector3.UP * 0.5)
	_hin = ((welt.ich.ort - klein.position) * Vector3(1, 0, 1)).normalized()
	_wurf = Modelle.laden("muetzchen")
	add_child(_wurf)
	_wurf_von = welt.ich.kamera.global_position + welt.ich.blick() * 0.8 + Vector3.DOWN * 0.3
	for k in 4:
		var s := Seil.new()
		s.visible = false
		add_child(s)
		_seile.append(s)
	for k in clampi(nest.junge.alle_mit(), 4, 8):
		var j := Modelle.laden("fusseljunges")
		add_child(j)
		var ap := j.find_child("AnimationPlayer", true, false) as AnimationPlayer
		for a in ["laufen", "kuscheln"]:
			ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
		j.visible = false
		_junge.append(j)
		var hinter := klein.position + _hin * 6.4 + _hin.cross(Vector3.UP) * (k - 2) * 0.7
		hinter.y = welt.gelaende.hoehe(hinter.x, hinter.z)
		_junge_von.append(hinter)
	f.orchester = 1

func schritt(dt: float) -> void:
	if alle(0.5) and welt.ich.ort.distance_to(klein.position) < 16.0:
		welt.volk.gasse(welt.ich.ort, klein.position)
	var t := f.t
	if t < AUFSETZEN_S:
		var u := smoothstep(0.0, 1.0, t / AUFSETZEN_S)
		_wurf.global_position = _wurf_von.lerp(klein.kopf(), u) + Vector3.UP * sin(u * PI) * 0.5
		_wurf.rotation.y = u * 4.0
	if jetzt(AUFSETZEN_S):
		_wurf.queue_free()
		klein.muetze_auf()
		klein.ruhe("sitzen")
		klein.huepfen(0.5)
		Klang.spiele("junges_plopp", klein.kopf(), 1.1)
		welt.effekte.zeigen("flusen", klein.kopf())
	if jetzt(1.9):
		klein.quiek(1.2)
	if jetzt(2.6):
		klein.muetze_richten()
	if jetzt(4.2):
		klein.quiek(1.35)
		klein.huepfen()
	_junge_kommen(dt)
	if jetzt(8.6):
		klein.tut("schauen", 0.4)
	if jetzt(11.0):
		klein.tut("ring_schieben", 0.4, "sitzen")
		Klang.spiele("ur_stemmt", klein.position, 1.4, 0.6)
	_schub = smoothstep(11.4, 13.2, t) * SCHUB_M
	ring.position = Vector3(0, GRUND + 0.62, 0) + _hin * _schub
	if jetzt(13.4):
		Klang.schleife("ur_stemmt", 0.0)
		Klang.spiele("ur_seufzt", klein.position, 1.3)
		welt.hinweis.emit("Er schiebt euch den Ring zu. Nur ein kleines Stück, mehr schafft er nicht.")
	if jetzt(HAKEN_AB + 1.0):
		welt.hinweis.emit("Vier Haken an den Ring, dann geht es nach oben.")
	_seile_stellen(dt)
	if Spiel.bin_gastgeber():
		if t > VON_SELBST_AB and haken != 15 and int(t / 2.0) != int(f.vorher / 2.0):
			for k in 4:
				if not haken & (1 << k):
					f.sagen("haken", k)
					break
		if _fertig_seit >= 0.0 and t > _fertig_seit + 2.6:
			f.weiter()

func _junge_kommen(dt: float) -> void:
	for k in _junge.size():
		var j := _junge[k]
		var ab := 4.8 + k * 0.45
		if f.t < ab:
			continue
		var w := k * TAU / _junge.size() + 0.4
		var ziel := klein.position + Vector3(sin(w), 0, cos(w)) * 0.52
		var u := clampf((f.t - ab) / 1.9, 0.0, 1.0)
		var vorn := ziel - _junge_von[k]
		var ap := j.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if not j.visible:
			j.visible = true
			ap.play("laufen")
			Klang.spiele("junges", _junge_von[k], randf_range(0.95, 1.25), 0.7)
		var p := _junge_von[k].lerp(ziel, u)
		p.y = maxf(GRUND, welt.gelaende.hoehe(p.x, p.z)) if u < 0.6 else lerpf(p.y, GRUND, smoothstep(0.6, 1.0, u))
		j.position = p + Vector3.UP * absf(sin(u * PI * 4.0)) * 0.16 * (1.0 - u)
		if u < 1.0:
			j.rotation.y = atan2(vorn.x, vorn.z)
		else:
			j.rotation.y = lerp_angle(j.rotation.y, atan2(-sin(w), -cos(w)), 1.0 - exp(-dt * 6.0))
			if ap.current_animation != "kuscheln":
				Nachlauf.spiele(ap, "kuscheln", 0.3)
				Klang.spiele("junges_kuschelt", ziel, 1.0 + k * 0.05, 0.6)

# ---------- Haken ----------

func _marke(k: int) -> Vector3:
	return (ring.find_child("Seil_%d" % (k + 1), true, false) as Node3D).global_position

func _seile_stellen(dt: float) -> void:
	for k in 4:
		var s := _seile[k]
		s.visible = f.t > HAKEN_AB
		if not s.visible:
			continue
		var fest := bool(haken & (1 << k))
		var o := _marke(k)
		var unten := o if fest else o + Vector3(0, 1.9 + 0.12 * sin(f.t * 1.3 + k), 0)
		var fall := smoothstep(HAKEN_AB, HAKEN_AB + 1.6, f.t)
		var oben := Vector3(o.x * 0.12, GRUND + 34.0, o.z * 0.12)
		s.spannen(oben, oben.lerp(unten, fall), 0.05 if fest else 0.5, dt)

func _naechster() -> int:
	if f.t < HAKEN_AB + 1.2:
		return -1
	var bester := -1
	var weit := HAKEN_NAH
	for k in 4:
		var d := (_marke(k) - welt.ich.ort) * Vector3(1, 0, 1)
		if not haken & (1 << k) and d.length() < weit:
			weit = d.length()
			bester = k
	return bester

func aufforderung() -> String:
	return "E: Haken einhängen" if _naechster() >= 0 else ""

func ziel() -> String:
	return "Hängt die Haken ein: %d von 4" % _zahl() if f.t > HAKEN_AB + 1.2 and haken != 15 else ""

func wohin() -> Variant:
	var best: Variant = null
	for k in 4:
		if not haken & (1 << k) and (best == null or welt.ich.ort.distance_squared_to(_marke(k)) < welt.ich.ort.distance_squared_to(best)):
			best = _marke(k)
	return best

func _zahl() -> int:
	return (haken & 1) + (haken >> 1 & 1) + (haken >> 2 & 1) + (haken >> 3 & 1)

func benutzen() -> bool:
	var k := _naechster()
	if k >= 0:
		f.sagen("haken", k)
	return k >= 0

func gesagt(_wer: int, was: String, wert: Variant) -> void:
	if was == "haken" and not haken & (1 << int(wert)):
		haken |= 1 << int(wert)
		Klang.spiele("harke_haken", _marke(int(wert)), 1.0 + 0.1 * _zahl())
		Klang.spiele("glocke_%d" % _zahl(), _marke(int(wert)), 1.0, 0.5)
		welt.effekte.zeigen("funken", _marke(int(wert)))
		if haken == 15:
			_fertig_seit = f.t
			klein.tut("winken")
			klein.quiek(1.4)

func packen() -> Dictionary:
	return {"haken": haken}

func auspacken(d: Dictionary) -> void:
	haken = int(d.get("haken", 0))
