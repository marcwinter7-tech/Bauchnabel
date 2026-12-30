class_name Auszug
extends Node3D
## Das Ende von Schicht 17: Das Zimmer ist leer, eine Milbe trägt die Blume hinaus, alle legen die Hand auf den Lichtschalter.
## Klick, ein letztes Schnarchen, dann faltet sich das ganze Haus zusammen, und auf einem Stück Rasen segelt man in die Tiefe.

enum P {WARTET, LEER, SCHALTER, DUNKEL, FALTET, RASEN, WEG}

const LEER_S := 14.0                     # so lange gehört das leere Zimmer einem allein
const DUNKEL_S := 6.5
const FALTET_S := 4.2
const STEHT_S := 3.0
const SEGELT_S := 7.5
const TIEF := 34.0
const NAH := 2.8
const RASEN := 11.0                      # halbe Seite
const LATERNEN := 6                      # Reihen

var welt: Welt
var phase := P.WARTET
var uhr := 0.0
var _haende: Dictionary = {}             # Spieler, die schon drücken
var _milbe: Node3D
var _blume: Node3D
var _rasen: Node3D
var _lichter: Array = []                 # [Licht, Kugel, Reihe]
var _sonne := 1.0
var _schnell := false                    # spätere Runde: ohne Feier
var _tuer := Vector3.ZERO

func aufbauen(w: Welt) -> void:
	welt = w
	name = "Auszug"
	if Spiel.stand.unten_offen():
		phase = P.WEG
		_haus().raum.visible = false

func _haus() -> Zimmer:
	return get_parent() as Zimmer

func laeuft() -> bool:
	return phase != P.WARTET and phase != P.WEG

## So weit ist die Blume aufgeblüht
func bluete() -> float:
	return smoothstep(0.0, 4.0, uhr) if phase == P.LEER else float(phase > P.LEER)

## So laut darf das Klavier noch sein
func musik() -> float:
	return 1.0 if phase == P.WARTET else maxf(0.0, 1.0 - uhr / 3.0) if phase == P.LEER else 0.0

func _boden() -> float:
	return -welt.schichtwelt.thema.tiefe

func _process(dt: float) -> void:
	uhr += dt
	match phase:
		P.WARTET:
			if Spiel.bin_gastgeber() and Spiel.laeuft and Spiel.ist_bereit() and not Nieser.ist_alt(Spiel.stand, 17) and not welt.kitzel.lacht() and not welt.traeume.laeuft() and not _haus().ereignisse.laeuft():
				_beginnt.rpc()
		P.LEER: _hinaustragen()
		P.SCHALTER: _warten()
		P.DUNKEL: _dunkel()
		P.FALTET: _falten()
		P.RASEN: _segeln(dt)

func _weiter(p: P) -> void:
	phase = p
	uhr = 0.0

# ---------- 1 und 2: leer, und die Blume geht ----------

@rpc("authority", "call_local", "reliable")
func _beginnt() -> void:
	if phase != P.WARTET:
		return
	_weiter(P.LEER)
	var sw := welt.schichtwelt
	_haus().moebel().alles_weg()
	sw.decke.leeren()
	sw.masse.mulde(17.5, 0.0)
	sw.bild.alles_neu()
	_blume = _haus().ereignisse.blume_nehmen()
	_milbe = Moorereignisse.tanzmilbe(false)
	var ap: AnimationPlayer = _milbe.find_child("AnimationPlayer", true, false)
	ap.get_animation("tragen").loop_mode = Animation.LOOP_LINEAR
	ap.play("tragen")
	_milbe.scale = Vector3.ONE * 1.4
	add_child(_milbe)
	_tuer = Vector3(Hausplan.TUER.x, _boden(), Hausplan.TUER.y)
	welt.einblendung.emit("Das Zimmer ist leer.", "Nur die Lampe hängt noch. Schaut euch ruhig noch einmal um.")

func _hinaustragen() -> void:
	var bank := Schlafraum.FENSTERBANK + Vector3.UP * _boden()
	var unten := Vector3(bank.x, _boden(), bank.z + 1.4)
	var weg := [unten, Vector3(-4.0, _boden(), 0.0), _tuer + Vector3(1.5, 0, 0), _tuer + Vector3(-4.0, 0, 0.4)]
	var t := clampf((uhr - 4.0) / (LEER_S - 4.0), 0.0, 1.0) * 3.0
	var k := mini(2, int(t))
	var o: Vector3 = (weg[k] as Vector3).lerp(weg[k + 1], t - k)
	var hin: Vector3 = weg[k + 1] - weg[k]
	_milbe.position = o + Vector3.UP * (welt.gelaende.versatz(o.x, o.z) + 0.1)
	_milbe.rotation.y = lerp_angle(_milbe.rotation.y, atan2(hin.x, hin.z), 0.1)
	if _blume:
		_blume.position = bank.lerp(_milbe.position + Vector3.UP * 1.35, smoothstep(3.0, 4.4, uhr))
		Zimmerblume.stellen(_blume, 1.0, bluete(), uhr)
	if uhr >= LEER_S:
		_weiter(P.SCHALTER)
		_milbe.visible = false
		if _blume:
			_blume.visible = false
		if Spiel.bin_gastgeber():
			Spiel.groesster_merken("blume_gerettet", true)
		welt.hinweis.emit("Neben der Tür ist ein Lichtschalter.")

# ---------- 3: der Schalter ----------

func schalter_ort() -> Vector3:
	return Schlafraum.SCHALTER + Vector3.UP * _boden()

func _am_schalter() -> bool:
	return phase == P.SCHALTER and welt.ich.ort.distance_to(schalter_ort() - Vector3.UP * 1.4) < NAH

func aufforderung() -> String:
	if not _am_schalter():
		return ""
	if _haende.has(welt.ich.id):
		return "Es fehlen noch Hände:  %d von %d" % [_haende.size(), welt.spieler.size()]
	return "E: Das Licht ausmachen" if welt.spieler.size() < 2 else "E: Die Hand auf den Schalter legen  %d von %d" % [_haende.size(), welt.spieler.size()]

func benutzen() -> bool:
	if not _am_schalter():
		return false
	if not _haende.has(welt.ich.id):
		_hand.rpc()
	return true

@rpc("any_peer", "call_local", "reliable")
func _hand() -> void:
	_haende[welt._absender()] = true

func _warten() -> void:
	for wer: int in _haende.keys():
		if not welt.spieler.has(wer):
			_haende.erase(wer)
	var z: Dictionary = Schlafzimmer.zahlen(Spiel.bal)["auszug"]
	var hilfe := float(z["schalter_hilfe_nach_s"])
	if uhr > hilfe and not _milbe.visible: # eine Milbe streckt sich
		_milbe.visible = true
		_milbe.position = Vector3(schalter_ort().x + 0.9, _boden() + 0.1, schalter_ort().z)
		_milbe.rotation.y = -PI * 0.5
		(_milbe.find_child("AnimationPlayer", true, false) as AnimationPlayer).play("winken")
		welt.hinweis.emit("Eine Milbe streckt sich nach dem Schalter. Sie kommt nicht ganz hin.")
	if Spiel.bin_gastgeber() and (_haende.size() >= welt.spieler.size() or uhr > hilfe and not _haende.is_empty() or uhr > float(z["hoechstens_s"])):
		_klick.rpc()

@rpc("authority", "call_local", "reliable")
func _klick() -> void:
	if phase != P.SCHALTER:
		return
	_weiter(P.DUNKEL)
	_milbe.visible = false
	_haus().raum.an = false
	Klang.spiele("schalter_klick", schalter_ort())
	_sonne = welt.kulisse.sonne().light_energy

# ---------- 4 und 5: dunkel, dann faltet es sich ----------

func _dunkel() -> void:
	welt.kulisse.sonne().light_energy = _sonne * lerpf(1.0, 0.12, smoothstep(0.0, 0.25, uhr))
	if uhr > 2.2 and uhr - get_process_delta_time() <= 2.2:
		Klang.spiele("letztes_schnarchen", Vector3(-14, _boden() + 3.0, -6))
	if uhr >= DUNKEL_S:
		_weiter(P.FALTET)
		Klang.spiele_flach("falten_haus")
		_rasen_bauen()

## Wand, Wand, Dach, Giebel: wie ein Aufklappbuch, das man zumacht. Am Ende ist es so groß wie eine Postkarte.
func _falten() -> void:
	var r := _haus().raum
	var t := uhr / FALTET_S
	welt.kulisse.sonne().light_energy = _sonne * lerpf(0.12, 1.0, smoothstep(0.0, 0.8, t))
	var klapp := func(ab: float) -> float: return smoothstep(ab, ab + 0.20, t) * PI * 0.5
	r.waende[1].rotation = Vector3(klapp.call(0.05), PI * 0.5, 0)
	r.waende[2].rotation = Vector3(klapp.call(0.20), -PI * 0.5, 0)
	r.waende[0].rotation = Vector3(klapp.call(0.38), 0, 0)
	r.lampe.scale = Vector3.ONE * maxf(0.01, 1.0 - smoothstep(0.0, 0.15, t))
	var klein := lerpf(1.0, 0.03, smoothstep(0.60, 0.97, t))
	var mitte := Vector3(0, _boden(), 0)
	r.scale = Vector3.ONE * klein
	r.position = mitte * (1.0 - klein) + Vector3.UP * 1.2 * smoothstep(0.6, 1.0, t)
	r.rotation.y = 3.0 * smoothstep(0.6, 1.0, t)
	if uhr >= FALTET_S:
		_zuklappen()

func _zuklappen() -> void:
	_weiter(P.RASEN)
	_haus().raum.visible = false
	var o := Vector3(0, _boden() + 1.2, 0)
	welt.effekte.zeigen("staub", o)
	Klang.spiele("loch_schluckt_0", o, 0.8, 0.8) # vorsichtig. Er rülpst nicht.
	if not _schnell:
		welt.hinweis.emit("Der Beutel nimmt das Haus ganz vorsichtig. Er rülpst nicht.")

# ---------- 6: Der Rasen ----------

func _rasen_bauen() -> void:
	var P_ := RockoPlatzhalter
	_rasen = Node3D.new()
	add_child(_rasen)
	_rasen.position.y = _boden()
	P_.teil(_rasen, P_.kasten(RASEN * 2.0, 0.5, RASEN * 2.0), "Erde", Vector3(0, -0.36, 0))
	P_.teil(_rasen, P_.kasten(RASEN * 2.0, 0.14, RASEN * 2.0), "Blatt", Vector3(0, -0.05, 0))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = P_.rolle(0.05, 0.0, 0.5, 4)
	mm.instance_count = 1400
	var z := RandomNumberGenerator.new()
	z.seed = 17
	for k in mm.instance_count:
		var g := z.randf_range(0.6, 1.3)
		mm.set_instance_transform(k, Transform3D(Basis.from_euler(Vector3(z.randf_range(-0.3, 0.3), z.randf() * TAU, z.randf_range(-0.3, 0.3))).scaled(Vector3(1, g, 1)), Vector3(z.randf_range(-1, 1) * RASEN, 0.2 * g, z.randf_range(-1, 1) * RASEN)))
	var halme := MultiMeshInstance3D.new()
	halme.multimesh = mm
	halme.material_override = Look.stoff("BlattHell")
	_rasen.add_child(halme)
	P_.teil(_rasen, P_.kasten(0.2, 2.2, 0.2), "HolzHell", Vector3(3.2, 1.1, 4.5))
	P_.teil(_rasen, P_.kasten(1.5, 1.0, 0.12), "Petrol", Vector3(3.2, 2.1, 4.65), Vector3(0, 0, 0.05))
	var l := Zimmer.schrift("17", 1.4, 170, Color("fff4dc"))
	l.position = Vector3(3.2, 2.1, 4.73)
	_rasen.add_child(l)
	for reihe in LATERNEN: # eine kleine Straße ganz unten
		for s: float in [-1.0, 1.0]:
			var n := Node3D.new()
			add_child(n)
			n.position = Vector3(3.2 * s, _boden() - TIEF, 11.0 - 4.4 * reihe)
			P_.teil(n, P_.rolle(0.09, 0.07, 3.4, 10), "Kohle", Vector3(0, 1.7, 0))
			P_.teil(n, P_.kasten(0.5, 0.08, 0.5), "Kohle", Vector3(0, 3.95, 0))
			var birne := P_.eigen(n, P_.kugel(0.24), Look.stoff("Lampe"), Vector3(0, 3.62, 0))
			birne.visible = false
			var licht: OmniLight3D = null
			if s > 0.0: # ein Licht je Reihe genügt
				licht = OmniLight3D.new()
				licht.light_color = Color("ffcf87")
				licht.omni_range = 9.0
				licht.light_energy = 0.0
				licht.position = Vector3(-3.2, 3.6, 0)
				n.add_child(licht)
			_lichter.append([licht, birne, reihe])

## Der Rasen kippt an einer Ecke, löst sich und segelt wie ein Blatt hinunter. Unter einem gehen die Laternen an.
func _segeln(_dt: float) -> void:
	var los := uhr - (0.4 if _schnell else STEHT_S)
	if los < 0.0:
		_rasen.rotation = Vector3(0.012 * sin(uhr * 7.0), 0, 0.02 * smoothstep(1.0, STEHT_S, uhr))
		return
	var sw := welt.schichtwelt
	if los - get_process_delta_time() < 0.0:
		sw.masse.mulde(17.5, _boden() - TIEF)
		sw.raum.tiefer(_boden() - TIEF - 6.0)
		sw.bild.alles_neu()
		Klang.spiele_flach("postkarte_segelt", 0.6)
		welt.ich.wackeln(0.6)
	var t := clampf(los / SEGELT_S, 0.0, 1.0)
	var ruhig := 1.0 - t
	var o := Vector3(2.6 * sin(t * 9.0) * ruhig, _boden() - TIEF * smoothstep(0.0, 1.0, t), 1.8 * sin(t * 6.0) * ruhig)
	_rasen.position = o
	_rasen.rotation = Vector3(0.13 * sin(t * 12.0) * ruhig, 0.5 * t, -0.16 * cos(t * 9.0) * ruhig * smoothstep(0.0, 0.08, t))
	var ich := welt.ich # wer daraufsteht, wird getragen
	if ich.im_nabel() and ich.ort.y < o.y + 3.0 and t < 1.0:
		ich.ort.y = maxf(ich.ort.y, o.y + 0.05)
		ich.tempo.y = maxf(ich.tempo.y, -TIEF / SEGELT_S * 1.6)
	for a: Array in _lichter:
		var an := t > 0.25 + 0.11 * float(a[2])
		if an and not (a[1] as Node3D).visible:
			(a[1] as Node3D).visible = true
			Klang.spiele("schalter_klick", (a[1] as Node3D).global_position, 0.8, 0.5)
		if a[0]:
			(a[0] as OmniLight3D).light_energy = move_toward((a[0] as OmniLight3D).light_energy, 3.2 if an else 0.0, get_process_delta_time() * 9.0)
	if t >= 1.0:
		_durch()

func _durch() -> void:
	_weiter(P.WEG)
	if Spiel.bin_gastgeber():
		welt.durchbruch()
	if not Riese.geht_tiefer(Spiel.bal, 17): # die Kleinstadt gibt es noch nicht
		welt.einblendung.emit("Straßenlaternen?", "Hier unten beginnt bald die Kleinstadt.")
		get_tree().create_timer(5.0, false).timeout.connect(_hinaus)

func _hinaus() -> void:
	if welt.ich.im_nabel() and welt.ich.ort.y < _boden():
		Klang.spiele_flach("riese3_grunzt_0")
		welt.hinweis.emit("Der Riese atmet tief aus. Alle fliegen wieder nach oben.")
		welt.ich.ort = Vector3(Gelaende.START.x, 0, Gelaende.START.y)
		welt.ich.ort.y = welt.gelaende.hoehe(welt.ich.ort.x, welt.ich.ort.z) + 7.0
		welt.ich.schleudern(Vector3(0, 2, 0))

## In einer späteren Runde ist es ein dünnes Papiermodell: Es klappt gleich zusammen.
func von_selbst() -> void:
	if phase != P.WARTET:
		return
	_schnell = true
	_sonne = welt.kulisse.sonne().light_energy
	_haus().moebel().alles_weg()
	welt.schichtwelt.decke.leeren()
	_rasen_bauen()
	Klang.spiele_flach("falten_haus", 1.2)
	_weiter(P.FALTET)

func _exit_tree() -> void:
	if phase in [P.DUNKEL, P.FALTET] and welt.kulisse and welt.kulisse.sonne():
		welt.kulisse.sonne().light_energy = _sonne
