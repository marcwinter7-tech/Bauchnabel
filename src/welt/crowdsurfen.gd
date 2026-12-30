class_name Crowdsurfen
extends Node3D
## Crowdsurfen: Umschalt im Laufen, und hinter einem steht die Menge auf. La Ola hebt einen hoch und trägt einen, wohin man schaut,
## samt allem Losen auf dem Weg. Gilt in jeder Schicht. Jeder Rechner bewegt seinen eigenen Spieler, die Welle sehen alle.

const HOCH_M := 1.6
const HAENDE := 90
const SCHIEBT_S := 0.12
const KLEMMT_S := 0.35
const TRICHTER_M := 1.0               # so weit vor einem Trichter endet die Welle

var welt: Welt
var an := false
var uhr := 0.0
var pause := 0.0
var reiter: Dictionary = {}           # Spieler -> Richtung, bei allen
var geritten := 0                     # nur zum Messen
var _tempo := Vector3.ZERO
var _klemmt := 0.0
var _drueckte := false
var _bilder: Dictionary = {}          # Spieler -> [MultiMesh-Bild, wie weit da, letzte Richtung, letzter Ort]
var _schiebt := 0.0
var _zeit := 0.0

static func zahlen() -> Dictionary:
	return Festival.zahlen(Spiel.bal)["welle"]

## Vor dem Laufen gerufen. true = die Welle bewegt den Spieler gerade.
func schritt(sp: Spieler, dt: float) -> bool:
	pause = maxf(0.0, pause - dt)
	var neu := sp.steuerung.rutschen and not _drueckte
	_drueckte = sp.steuerung.rutschen
	if not an:
		if not neu or pause > 0.0 or not Spiel.frei("crowdsurfen") or not sp.im_nabel() or not sp.am_boden or sp.steuerung.laufen.y < 0.3 or welt.schichtwelt.trichter.faehrt(sp.id):
			return false
		an = true
		uhr = 0.0
		_klemmt = 0.0
		_tempo = sp.tempo
		geritten += 1
		sp.kopfstoss(Vector3(0, -1.2, 0))
		Klang.spiele("menge_laola", sp.ort)
		if not Spiel.stand.rocko.get("welle_erklaert", false):
			Spiel.stand.rocko["welle_erklaert"] = true
			welt.hinweis.emit("La Ola! Sie trägt dich, wohin du schaust, und schiebt alles Lose mit. Leertaste: abspringen")
		_reitet.rpc(true)
	uhr += dt
	if uhr >= float(zahlen()["dauer_s"]) or sp.steuerung.springen or _klemmt > KLEMMT_S or not sp.im_nabel() or _vor_trichter(sp):
		_absteigen(sp)
		return false
	var hin := Vector3(-sin(sp.gier), 0, -cos(sp.gier))
	_tempo = _tempo.lerp(hin * float(zahlen()["tempo_m_s"]), 1.0 - exp(-dt * 3.2))
	var alt := sp.ort
	var p := welt.hindernisse_weg(alt + _tempo * dt, 0.5, false, alt, 4.0 * dt)
	p = welt.gelaende.begrenzen(p, 0.9)
	var weg := Vector2(p.x - alt.x, p.z - alt.z).length()
	_klemmt = _klemmt + dt if weg < _tempo.length() * dt * 0.3 else 0.0
	var soll := welt.standhoehe(p.x, p.z) + HOCH_M * smoothstep(0.0, 0.35, uhr) + 0.12 * sin(uhr * 5.0)
	p.y = lerpf(alt.y, soll, 1.0 - exp(-dt * 11.0))
	sp.ort = p
	sp.tempo = Vector3(_tempo.x, 0, _tempo.z)
	sp.am_boden = false
	Klang.schleife("welle_traegt", 0.9)
	return true

func _vor_trichter(sp: Spieler) -> bool:
	if uhr < 0.5:
		return false
	for t in welt.fusselfeld.trichter:
		var d := t - sp.ort
		if absf(d.y) < 8.0 and Vector2(d.x, d.z).length() < welt.fusselfeld.trichter_radius + TRICHTER_M + 1.2 and Vector2(d.x, d.z).dot(Vector2(_tempo.x, _tempo.z)) > 0.0:
			return true
	return false

func _absteigen(sp: Spieler) -> void:
	an = false
	pause = float(zahlen()["pause_s"])
	sp.tempo = _tempo * 0.45 + Vector3.UP * (Spieler.SPRUNG if sp.steuerung.springen else 1.4)
	sp.am_boden = false
	sp.steuerung.springen = false
	Klang.schleife("welle_traegt", 0.0)
	_reitet.rpc(false)

@rpc("any_peer", "call_local", "reliable")
func _reitet(ja: bool) -> void:
	var wer := welt._absender()
	if ja and Spiel.frei("crowdsurfen"):
		reiter[wer] = Vector3.ZERO
	else:
		reiter.erase(wer)

## Wie hoch an dieser Stelle gerade die Hände sind, 0 bis 1. Damit steht auch die Menge des Festivals auf.
func hoch(x: float, z: float) -> float:
	var h := 0.0
	for wer: int in _bilder:
		var b: Array = _bilder[wer]
		var hin: Vector3 = b[2]
		var d := Vector3(x - (b[3] as Vector3).x, 0, z - (b[3] as Vector3).z)
		h = maxf(h, float(b[1]) * Festival.welle(Spiel.bal, d.dot(hin), d.dot(Vector3(-hin.z, 0, hin.x))))
	return h

func _process(dt: float) -> void:
	_zeit += dt
	_schiebt -= dt
	var schieben := _schiebt <= 0.0
	if schieben:
		_schiebt = SCHIEBT_S
	for wer: int in reiter:
		if not _bilder.has(wer) and welt.spieler.has(wer):
			var s: Spieler = welt.spieler[wer]
			_bilder[wer] = [_haende(), 0.0, Vector3(-sin(s.gier), 0, -cos(s.gier)), s.ort]
	for wer: int in _bilder.keys():
		var b: Array = _bilder[wer]
		var s: Spieler = welt.spieler.get(wer)
		b[1] = move_toward(b[1], 1.0 if reiter.has(wer) else 0.0, dt * 3.0)
		if s == null or b[1] <= 0.0:
			(b[0] as Node).queue_free()
			_bilder.erase(wer)
			reiter.erase(wer)
			continue
		if reiter.has(wer):
			b[2] = (b[2] as Vector3).slerp(Vector3(-sin(s.gier), 0, -cos(s.gier)), minf(1.0, dt * 4.0)).normalized()
			b[3] = s.ort
			if schieben and zahlen()["schiebt_loses"]: # Loses rutscht vor der Welle her
				var v: Vector3 = b[2] * float(zahlen()["tempo_m_s"]) * 1.02 + Vector3.UP * 1.6
				var quer := Vector3(-(b[2] as Vector3).z, 0, (b[2] as Vector3).x)
				for q in range(-1, 2):
					var o: Vector3 = s.ort + b[2] * 1.2 + quer * q * 2.6
					o.y = welt.gelaende.hoehe(o.x, o.z) + 0.4
					welt.fusselfeld.stossen(o, 1.7, v)
		_stellen(b)

func _haende() -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = Look.netz("milbe_fern", "Fern_nuss")
	mm.instance_count = HAENDE if welt.schichtwelt and welt.schichtwelt.festplatz else HAENDE / 2 # in alten Schichten sind es weniger, dafür mit mehr Einsatz
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = Look.material("milbe")
	mi.custom_aabb = AABB(Vector3(-20, -130, -20), Vector3(40, 140, 40))
	add_child(mi)
	for k in mm.instance_count:
		mm.set_instance_color(k, Color.WHITE)
		mm.set_instance_custom_data(k, Color(3.0, 0.001, fmod(k * 0.618034, 1.0), fmod(k * 0.381966, 1.0)))
	return mi

## Eine breite Reihe jubelnder Milben, die unter dem Reiter aufsteht und hinter ihm wieder versinkt
func _stellen(b: Array) -> void:
	var mm := (b[0] as MultiMeshInstance3D).multimesh
	var hin: Vector3 = b[2]
	var quer := Vector3(-hin.z, 0, hin.x)
	var breit := float(zahlen()["breite_m"])
	for k in mm.instance_count:
		var q := (fmod(k * 0.618034, 1.0) - 0.5) * breit
		var l := lerpf(-4.6, 2.6, fmod(k * 0.7548777, 1.0))
		var o: Vector3 = b[3] + hin * l + quer * q
		var auf := Festival.welle(Spiel.bal, l, q) * float(b[1])
		if Vector2(o.x, o.z).length() > Masse.rand:
			auf = 0.0
		var h := welt.gelaende.hoehe(o.x, o.z) + welt.gelaende.versatz(o.x, o.z)
		mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, atan2(-hin.x, -hin.z) + 0.5 * sin(k)).scaled(Vector3.ONE * maxf(0.001, 0.85 * auf + 0.05)), Vector3(o.x, h - 0.7 * (1.0 - auf) + 0.12 * absf(sin(_zeit * 8.0 + k)), o.z)))
