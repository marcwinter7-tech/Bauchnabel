class_name Trichterband
extends Node3D
## Am ersten Fangtrichter, in jeder Schicht: drei Trommlermilben auf Fingerhut, Dose und Kronkorken, und der Backgroundchor, eine
## winzige zweite Mühle mit Fliege. Sie singt eine Terz höher mit und frisst, was ihr daneben schießt.

const TROMMLER := Vector2(-2.7, -2.6)
const CHOR := Vector2(-3.4, 0.9)
const CHOR_GROSS := 1.9
const FRISST_M := 5.0
const WURF_S := 0.55

var welt: Welt
var gefressen := 0                    # nur zum Messen
var _band: Node3D
var _leute: Array[AnimationPlayer] = []
var _trommeln: Array[Node3D] = []
var _dreht := 0.0
var _chor: Node3D
var _mund: Node3D
var _kurbel: Node3D
var _kaut := 0.0
var _satt := 0.0

func _ready() -> void:
	Spiel.werte_geaendert.connect(_aufstellen)
	Klang.takt.geschlagen.connect(_schlag)
	welt.fusselfeld.danebengefallen.connect(_daneben)
	_aufstellen()

func _aufstellen() -> void:
	if welt.schichtwelt == null or welt.schichtwelt.trichter.liste.is_empty():
		return
	if Spiel.frei("trommler") and _band == null:
		_band = Node3D.new()
		add_child(_band)
		var satz := RockoPlatzhalter.modell("trommelsatz")
		satz.scale = Vector3.ONE * 1.7
		_band.add_child(satz)
		for n: String in ["Dose", "Fingerhut", "Becken"]:
			_trommeln.append(satz.find_child(n, true, false))
		for k in 3:
			var m := Moorereignisse.tanzmilbe(k == 0)
			m.scale = Vector3.ONE * 1.35
			m.position = _trommeln[k].position * 1.7 + Vector3(0, 0, -0.85)
			_band.add_child(m)
			var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
			ap.play("klopfen")
			ap.pause()
			_leute.append(ap)
	if Spiel.frei("backgroundchor") and _chor == null:
		_chor = RockoPlatzhalter.modell("chormuehle")
		_chor.scale = Vector3.ONE * CHOR_GROSS
		add_child(_chor)
		_mund = _chor.find_child("Mund", true, false)
		_kurbel = _chor.find_child("Kurbel", true, false)

func _ort(neben: Vector2) -> Vector3:
	var t := welt.schichtwelt.trichter.liste[0]
	var o := (Vector2(t.x, t.z) + neben).limit_length(Gelaende.WAND - 1.6)
	return Vector3(o.x, welt.gelaende.hoehe(o.x, o.y), o.y)

func hindernis_weg(p: Vector3, r: float) -> Vector3:
	for a: Array in [[_band, 1.1], [_chor, 0.65]]:
		if a[0]:
			var o := (a[0] as Node3D).position
			if absf(p.y - o.y) < 1.6:
				p = welt._raus(p, o.x, o.z, float(a[1]) + r)
	return p

func _process(dt: float) -> void:
	if welt.schichtwelt == null or welt.schichtwelt.trichter.liste.is_empty():
		return
	var t := welt.schichtwelt.trichter.liste[0]
	var takt := Klang.takt.laeuft()
	var phase := Klang.takt.phase() if takt else fposmod(Time.get_ticks_msec() / 468.75, 1.0)
	if _band:
		var o := _ort(TROMMLER)
		_band.position = o + Vector3.UP * welt.gelaende.versatz(o.x, o.z)
		_band.rotation.y = atan2(o.x - t.x, o.z - t.z)
		for k in 3: # der Hammer kommt genau auf dem Schlag unten an
			var ap := _leute[k]
			var lang := ap.current_animation_length if ap.current_animation != "" else 1.0
			ap.seek(fposmod(phase + (0.5 if k == 2 else 0.0), 1.0) * lang, true)
			_trommeln[k].scale = Vector3(1, 1.0 - 0.14 * exp(-phase * 9.0), 1)
	if _chor:
		_satt -= dt
		_kaut = maxf(0.0, _kaut - dt)
		var o := _ort(CHOR)
		var schwung := Spiel.muehlenwerk.schwung
		var singt := schwung > 0.12 and _kaut <= 0.0
		_chor.position = o + Vector3.UP * (welt.gelaende.versatz(o.x, o.z) + (0.07 * absf(sin(phase * PI)) if singt else 0.0))
		_chor.rotation = Vector3(0, atan2(o.x - t.x, o.z - t.z), 0.09 * sin(Time.get_ticks_msec() * 0.004) if singt else 0.0)
		_dreht += dt * (1.0 + 9.0 * schwung)
		_kurbel.rotation.x = _dreht
		var auf := 0.35 + (0.75 * absf(sin(phase * TAU)) if singt else 0.0) + (1.3 * absf(sin(_kaut * 22.0)) if _kaut > 0.0 else 0.0)
		_mund.scale.y = auf
		var nah := clampf(1.0 - welt.ich.ort.distance_to(o) / 22.0, 0.0, 1.0)
		Klang.schleife("chor_terz", nah * smoothstep(0.1, 0.5, schwung) * 0.7, 1.0, Klang.takt.seit_s() if takt else 0.0)

func _schlag(nr: int) -> void:
	if _band and welt.ich.im_nabel():
		Klang.spiele("trommel_fell_%d" % (nr % 3), _band.position, 1.35 if nr % 4 < 3 else 1.0, 0.35)

# ---------- Was danebenfällt ----------

## Der Schütze merkt, dass sein Teil neben dem Trichter liegt, und bekommt es trotzdem gutgeschrieben.
func _daneben(kennung: int, wer: int, teil: Dictionary, ort: Vector3) -> void:
	if _chor == null or wer != welt.ich.id or Vector2(ort.x - _chor.position.x, ort.z - _chor.position.z).length() > FRISST_M or absf(ort.y - _chor.position.y) > 5.0:
		return
	_happen.rpc(kennung)
	get_tree().create_timer(WURF_S, false).timeout.connect(func() -> void:
		Spiel.treffer_melden(teil["menge"], teil["wert"], Tank.schicht_von(teil["art"])))

@rpc("any_peer", "call_local", "reliable")
func _happen(kennung: int) -> void:
	if _chor == null:
		return
	var ff := welt.fusselfeld
	ff.werfen(kennung, _chor.position + Vector3.UP * 0.8 * CHOR_GROSS * 0.5, 1.6, WURF_S)
	gefressen += 1
	get_tree().create_timer(WURF_S + 0.02, false).timeout.connect(func() -> void:
		ff.wegnehmen(kennung)
		_kaut = 0.5
		if _satt <= 0.0 and _chor:
			_satt = 0.12
			Klang.spiele("plopp_klein", _chor.position, 1.3, 0.6))
