class_name Stagedive
extends Node3D
## Stagedive: Wer mindestens fünf Meter tief fällt, den fangen die Milben auf und tragen ihn, wohin er schaut. Leertaste steigt ab.
## Gilt in jeder Schicht. Jeder Rechner bewegt seinen eigenen Spieler, die anderen sehen nur die Milben darunter.

const TRAGEN_M := 1.35                # so hoch über dem Boden liegt man auf den Händen
const JE_SPIELER := 26
const KLEMMT_S := 0.7                 # so lange an einem Hindernis, dann setzen sie einen ab

var welt: Welt
var an := false
var getragen: Dictionary = {}         # Spieler -> true, bei allen
var _hoch := -INF                     # höchster Punkt seit dem letzten Bodenkontakt
var _klemmt := 0.0
var _hop := 0.0
var _tempo := Vector3.ZERO
var _bilder: Dictionary = {}          # Spieler -> [MultiMeshInstance3D, wie weit aufgetaucht]
var _uhr := 0.0

func _zahlen() -> Dictionary:
	return Haarspray.zahlen(Spiel.bal)["stagedive"]

## Vor dem Laufen gerufen. true = die Milben bewegen den Spieler gerade.
func schritt(sp: Spieler, dt: float) -> bool:
	if not Spiel.frei("stagedive") or welt.schichtwelt and welt.schichtwelt.graben and welt.schichtwelt.graben.kommt_an(): # beim ersten Fall in den Boxengraben steht man erst einmal still und schaut
		return false
	var boden := welt.standhoehe(sp.ort.x, sp.ort.z)
	if not an:
		if sp.am_boden or not sp.im_nabel():
			_hoch = sp.ort.y if sp.am_boden else maxf(_hoch, sp.ort.y)
			return false
		_hoch = maxf(_hoch, sp.ort.y)
		var ueber := sp.ort.y - boden
		if sp.tempo.y > -4.0 or _hoch - boden < float(_zahlen()["ab_fall_m"]) or ueber > TRAGEN_M + 0.4 - sp.tempo.y * dt or welt.schichtwelt.trichter.faehrt(sp.id):
			return false
		_fangen(sp)
	if sp.steuerung.springen or sp.steuerung.laufen.y < -0.5 or not sp.im_nabel() or _klemmt > KLEMMT_S:
		_absetzen(sp, sp.steuerung.springen)
		return false
	_tragen(sp, boden, dt)
	return true

func _fangen(sp: Spieler) -> void:
	an = true
	_klemmt = 0.0
	_hop = 0.0
	_tempo = Vector3(sp.tempo.x, 0, sp.tempo.z)
	sp.kopfstoss(Vector3(0, -2.4, 0))
	Klang.spiele_flach("dive_faengt")
	Klang.spiele("milben_hey", sp.ort)
	if not Spiel.stand.rocko.get("getragen_erklaert", false):
		Spiel.stand.rocko["getragen_erklaert"] = true
		welt.hinweis.emit("Sie tragen euch, wohin ihr schaut. Leertaste: absteigen")
	_melden(true)

func _absetzen(sp: Spieler, gesprungen: bool) -> void:
	an = false
	_hoch = sp.ort.y
	sp.tempo = _tempo * 0.6 + Vector3.UP * (Spieler.SPRUNG if gesprungen else 1.0)
	sp.am_boden = false
	sp.steuerung.springen = false
	Klang.schleife("milben_tragen", 0.0)
	_melden(false)

func _tragen(sp: Spieler, boden: float, dt: float) -> void:
	var hin := Vector3(-sin(sp.gier), 0, -cos(sp.gier))
	_tempo = _tempo.lerp(hin * float(_zahlen()["tempo_m_s"]), 1.0 - exp(-dt * 4.0))
	var alt := sp.ort
	var neu := welt.hindernisse_weg(alt + _tempo * dt, 0.5, false, alt, 3.0 * dt)
	neu = welt.gelaende.begrenzen(neu, 0.9)
	var weg := Vector2(neu.x - alt.x, neu.z - alt.z).length()
	_klemmt = _klemmt + dt if weg < _tempo.length() * dt * 0.25 else 0.0
	_hop += dt * 9.0
	var soll := maxf(boden, welt.standhoehe(neu.x, neu.z)) + TRAGEN_M + 0.07 * absf(sin(_hop))
	neu.y = lerpf(alt.y, soll, 1.0 - exp(-dt * 12.0))
	sp.ort = neu
	sp.tempo = Vector3(_tempo.x, 0, _tempo.z)
	sp.am_boden = false
	Klang.schleife("milben_tragen", 0.8)

# ---------- Was alle sehen ----------

func _melden(ja: bool) -> void:
	_getragen.rpc(ja)

@rpc("any_peer", "call_local", "reliable")
func _getragen(ja: bool) -> void:
	var wer := welt._absender()
	if ja:
		getragen[wer] = true
	else:
		getragen.erase(wer)

func _process(dt: float) -> void:
	_uhr += dt
	for id: int in getragen:
		if not _bilder.has(id):
			_bilder[id] = [_haende(), 0.0]
	for id: int in _bilder.keys():
		var da: float = move_toward(_bilder[id][1], 1.0 if getragen.has(id) else 0.0, dt * 4.0)
		_bilder[id][1] = da
		var sp: Spieler = welt.spieler.get(id)
		if sp == null or da <= 0.0:
			(_bilder[id][0] as Node).queue_free()
			_bilder.erase(id)
			getragen.erase(id)
			continue
		_stellen(_bilder[id][0], sp, da)

func _haende() -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = Look.netz("milbe_fern", "Fern_nuss")
	mm.instance_count = JE_SPIELER
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = Look.material("milbe")
	mi.custom_aabb = AABB(Vector3(-4, -3, -4), Vector3(8, 6, 8))
	add_child(mi)
	for k in JE_SPIELER:
		mm.set_instance_color(k, Color.WHITE)
		mm.set_instance_custom_data(k, Color(3.0, 0.001, fmod(k * 0.618034, 1.0), fmod(k * 0.381966, 1.0)))
	return mi

## Ein dichtes Oval hüpfender Milben, das unter dem Getragenen mitläuft.
func _stellen(mi: MultiMeshInstance3D, sp: Spieler, da: float) -> void:
	mi.position = Vector3(sp.ort.x, 0, sp.ort.z)
	for k in JE_SPIELER:
		var a := k * 2.399
		var r := 0.32 * sqrt(k + 0.6)
		var o := Vector3(cos(a) * r, 0, sin(a) * r * 1.25).rotated(Vector3.UP, sp.gier)
		var h := welt.standhoehe(sp.ort.x + o.x, sp.ort.z + o.z) + welt.gelaende.versatz(sp.ort.x, sp.ort.z)
		var huepft := absf(sin(_uhr * 9.0 + k * 1.3)) * 0.16
		mi.multimesh.set_instance_transform(k, Transform3D(Basis(Vector3.UP, sp.gier + 0.3 * sin(k)).scaled(Vector3.ONE * (0.75 + 0.2 * fmod(k * 0.37, 1.0))), Vector3(o.x, h - 1.2 * (1.0 - da) + huepft, o.z)))
