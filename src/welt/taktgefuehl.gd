class_name Taktgefuehl
extends Node3D
## Rockos Takt zum Mitmachen, gilt überall bei ihm: Der Boden hüpft, ein Ring läuft vom eigenen Fuß los, im Takt springt man höher.
## Wer trifft, bekommt mehr. Wer danebenliegt, bekommt genau so viel wie immer. Die Uhr selbst ist Klang.takt (taktuhr.gd).

signal getroffen(wie: int)            # 1 im Takt, 2 genau. Daneben meldet nichts
signal im_takt_bewegt(wer: int, gelandet: bool) # bei allen: dieser Spieler ist im Takt aufgekommen (true) oder abgesprungen (false)
signal bassdrop_naht(auf: int)        # bei allen, acht Schläge vorher. auf = Nummer des Schlags, auf dem er sitzt
signal bassdrop                       # bei allen genau auf dem Schlag

const RINGE := 6
const RING_M := 7.0                   # so weit läuft er, bevor er verblasst
const RING_S := 0.85
const WELLE_S := 2.5                  # so lange sieht man ihn im Lackboden
const ECKEN := 40
const BEBEN_M := 0.09
const LAGER_KLAR := 0.62              # oben im Lager klingt die Musik wie durch die Wand
const KLATSCHEN_S := 9.0
const SPRINGEN := 400                 # so viele Teile hüpfen beim Bassdrop höchstens wirklich

var welt: Welt
var an := false                       # nur bei Rocko
var serie := 0                        # Treffer hintereinander, wird nie angezeigt
var leer := 0.0                       # 1 = nur noch Bass und Klatschen (die Tolle)
var stumm := false                    # vier Schläge Stille, bevor sie fällt
var _dauer := 0.0                     # so lange zählt Dauerarbeit noch im Takt
var _tempo_bis := -1.0                # bis zu diesem Schlag läuft man schneller
var _drueckte := false
var _klatscht := 0.0
var _waerme := 0.0
var _ringe: Array = []                # [Mitte, Alter, Bild]
var _naechster := 0
var _uhr := 0.0
var _drop := -99                      # auf diesem Schlag sitzt der nächste Bassdrop
var _drop_in := 45.0

func aufbauen() -> void:
	an = Riese.von_schicht(Spiel.bal, Spiel.stand.schicht_nr) == Riese.ROCKO
	if not an:
		return
	for k in RINGE:
		var mi := MeshInstance3D.new()
		mi.mesh = ImmediateMesh.new()
		mi.material_override = _ringstoff()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_ringe.append([Vector3.ZERO, 9.0, mi])
	Klang.takt.geschlagen.connect(_schlag)
	Klang.takt.gleich.connect(_gleich)
	welt.ich_da.connect(func(s: Spieler) -> void: s.gelandet.connect(func(_w: float) -> void: _bewegt(true)))
	beginnen(Spiel.stand.schicht_nr)

static var _stoff: StandardMaterial3D

static func _ringstoff() -> StandardMaterial3D:
	if _stoff == null:
		_stoff = StandardMaterial3D.new()
		_stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_stoff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_stoff.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_stoff.vertex_color_use_as_albedo = true
		_stoff.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _stoff

## Der Gastgeber beginnt die Musik, die anderen fragen, wie lange sie schon läuft.
func beginnen(schicht: int) -> void:
	if not an:
		return
	_drop = -99 # die Schläge zählen wieder ab null, sonst gälte der alte Bassdrop noch viele Minuten als angesagt
	_tempo_bis = -1.0
	if Netz.verbunden and not Spiel.bin_gastgeber():
		_wie_weit.rpc_id(1, schicht)
	else:
		Klang.takt.starte(schicht)
		if Netz.verbunden:
			_laeuft_seit.rpc(schicht, 0.0)

@rpc("any_peer", "call_remote", "reliable")
func _wie_weit(schicht: int) -> void:
	if Spiel.bin_gastgeber() and Klang.takt.laeuft():
		_laeuft_seit.rpc_id(multiplayer.get_remote_sender_id(), schicht, Klang.takt.seit_s())

@rpc("authority", "call_remote", "reliable")
func _laeuft_seit(schicht: int, seit: float) -> void:
	Klang.takt.starte(schicht, seit + _weg_s())

## So lange war die Nachricht unterwegs.
func _weg_s() -> float:
	var netz := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	var gast := netz.get_peer(1) if netz and not multiplayer.is_server() else null
	return gast.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME) / 2000.0 if gast else 0.0

func _exit_tree() -> void:
	if an:
		Klang.takt.stopp()

# ---------- Was der Takt bringt ----------

func schicht() -> int:
	return Spiel.stand.schicht_nr

## Werkzeuge mit Dauerwirkung: Wer im Takt drückt, bekommt den Zuschlag für die nächsten zwei Sekunden.
func arbeit_mal() -> float:
	return Haarspray.treffer_mal(Spiel.bal, schicht(), 1) if an and _dauer > 0.0 else 1.0

## So viel mal zählt ein einzelner Schlag, der so gut saß (siehe schlagen()). Genau auf dem Bassdrop zählt er doppelt.
func schlag_mal(wie: int) -> float:
	if wie > 0 and roundi(Klang.takt.schlag()) == _drop:
		return float(_drop_zahlen()["treffer_mal"])
	return Haarspray.treffer_mal(Spiel.bal, schicht(), wie)

## Ein einzelner Schlag genau jetzt. Gibt zurück, wie gut er saß.
func schlagen() -> int:
	if not an:
		return 0
	_einmal_erklaeren()
	var wie := Klang.takt.treffer()
	_zaehlen(wie)
	return wie

func _zaehlen(wie: int) -> void:
	if wie <= 0:
		serie = 0
		return
	serie += 1
	getroffen.emit(wie)
	if serie == int(Spiel.bal.roh["takt"]["serie_ab"]):
		_klatscht = KLATSCHEN_S
		Klang.spiele_flach("milben_hey", 1.0, 0.7)
	elif serie > int(Spiel.bal.roh["takt"]["serie_ab"]):
		_klatscht = KLATSCHEN_S

func _einmal_erklaeren() -> void:
	if not Spiel.stand.rocko.has("takt_erklaert"):
		Spiel.stand.rocko["takt_erklaert"] = true
		welt.hinweis.emit("Bei Rocko bebt der Boden. Triff auf den Schlag.")

## Im Takt abgesprungen springt man höher und läuft vier Schläge lang schneller.
func sprung_mal() -> float:
	if not an or Klang.takt.treffer() == 0:
		return 1.0
	var g := welt.schichtwelt.graben if welt.schichtwelt else null
	if g and Spiel.frei("basssprung") and g.tuerme.box_unter(welt.ich.ort) >= 0: # die Box wirft einen hoch
		_bewegt(false)
		g.abheben_melden(welt.ich.ort)
		return sqrt(float(Boxengraben.zahlen(Spiel.bal)["basssprung"]["hoehe_mal"]))
	_bewegt(false)
	_tempo_bis = Klang.takt.schlag() + float(Spiel.bal.roh["takt"]["schritt_dauer_schlaege"])
	return sqrt(float(Spiel.bal.roh["takt"]["sprung_hoehe_mal"]))

## Aufgekommen oder abgesprungen, und zwar im Takt: Das erfahren alle.
func _bewegt(gelandet: bool) -> void:
	if an and Klang.takt.treffer() > 0:
		_bewegt_melden.rpc(gelandet)

@rpc("any_peer", "call_local", "unreliable")
func _bewegt_melden(gelandet: bool) -> void:
	im_takt_bewegt.emit(welt._absender(), gelandet)

func lauf_mal() -> float:
	return float(Spiel.bal.roh["takt"]["schritt_tempo_mal"]) if an and Klang.takt.schlag() < _tempo_bis else 1.0

## 0 bis 1: das Licht wird wärmer, wenn es läuft.
func waerme() -> float:
	return _waerme

# ---------- Zu sehen ----------

func beben() -> float:
	if not an or not Klang.takt.laeuft() or not Einstellungen.hole("atmen") or not Einstellungen.hole("wackeln"):
		return 0.0
	return BEBEN_M * exp(-Klang.takt.phase() * 5.0) * (0.35 if leer > 0.5 else 1.0)

# ---------- Bassdrop: bei Rocko überall, jede Minute ----------

func _drop_zahlen() -> Dictionary:
	return Haarspray.zahlen(Spiel.bal)["bassdrop"]

func _ansage() -> int:
	return int(_drop_zahlen()["ansage_schlaege"])

func droppt() -> bool:
	return an and _drop > Klang.takt.schlag() - 2.0

func _drop_planen(dt: float) -> void:
	if not Spiel.bin_gastgeber() or welt.schichtwelt == null or Spiel.stand.unten_offen():
		return
	_drop_in -= dt
	if _drop_in <= 0.0 and welt.schichtwelt.ruhig() and not welt.kitzel.lacht() and not welt.anfall.laeuft:
		_drop_in = float(_drop_zahlen()["alle_s"])
		_droppt.rpc(ceili((Klang.takt.klingt() + _ansage() + 0.5 - 3.0) / 4.0) * 4 + 3) # immer auf der Vier

@rpc("authority", "call_local", "reliable")
func _droppt(auf: int) -> void:
	_drop = auf
	bassdrop_naht.emit(auf)

func _gleich(nr: int) -> void:
	if nr == _drop - _ansage():
		Klang.spiele_flach("bassdrop_steigt")
	elif nr == _drop:
		Klang.spiele_flach("bassdrop")

## Alles Lose springt hoch und kommt etwas näher beieinander herunter.
func _springen() -> void:
	bassdrop.emit()
	var feld := welt.fusselfeld
	var ich := welt.ich
	var hoch := sqrt(2.0 * Fusselfeld.SCHWERKRAFT * float(_drop_zahlen()["hoehe_m"]))
	for i in feld.im_kegel(Vector3(ich.ort.x, welt.gelaende.hoehe(ich.ort.x, ich.ort.z), ich.ort.z), Vector3.UP, 16.0, -1.0).slice(0, SPRINGEN):
		var o := feld.ort_von(i)
		var mitte := Vector3(snappedf(o.x, 4.0), 0, snappedf(o.z, 4.0))
		feld.zupfen(i, Vector3.UP * hoch * randf_range(0.85, 1.05) + (mitte - o) * Vector3(1, 0, 1) * 0.35)
	if ich.am_boden and ich.im_nabel():
		ich.wackeln(0.7)
		ich.kopfstoss(Vector3(0, 1.4, 0))

## Vorher zittert alles, was lose herumliegt.
func _zittern() -> void:
	var feld := welt.fusselfeld
	for i in feld.im_kegel(welt.ich.ort, Vector3.UP, 9.0, -1.0).slice(0, 80):
		if feld._z[i] == Fusselfeld.Z.LIEGT:
			feld.zupfen(i, Vector3.UP * randf_range(0.6, 1.6))

func _schlag(nr: int) -> void:
	if nr == _drop:
		_springen()
	elif nr > _drop - _ansage() and nr < _drop:
		_zittern()
	if not Einstellungen.hole("taktring") or welt.ich == null or welt.ich.sitzt:
		return
	var r: Array = _ringe[_naechster]
	_naechster = (_naechster + 1) % RINGE
	r[0] = welt.ich.ort
	r[1] = 0.0

func _process(dt: float) -> void:
	if not an or welt.ich == null:
		return
	_uhr += dt
	_drop_planen(dt)
	_dauer = maxf(0.0, _dauer - dt)
	_klatscht = maxf(0.0, _klatscht - dt)
	_waerme = move_toward(_waerme, 1.0 if _klatscht > 0.0 else 0.0, dt * 0.6)
	var drueckt := welt.ich.steuerung.saugen and not welt.ich.werkzeug in ["hand", "sauger", "kamm", "feder", "angel", "pfeife", "basskanone", "donnerwolke"] and not welt.ich.gebunden
	if drueckt and not _drueckte:
		var wie := schlagen()
		if wie > 0:
			_dauer = float(Spiel.bal.roh["takt"]["dauer_zaehlt_s"])
	_drueckte = drueckt
	var schwung := smoothstep(0.1, 0.6, Spiel.muehlenwerk.schwung)
	var unten := 1.0 if welt.ich.im_nabel() else 0.45
	if stumm:
		Klang.takt.spuren([0.0, 0.0, 0.0, 0.0])
	elif welt.schichtwelt and welt.schichtwelt.graben:
		Klang.takt.spuren(welt.schichtwelt.graben.spuren(1.0 if welt.ich.im_nabel() else 0.45))
	else:
		Klang.takt.spuren([1.0, (0.25 + 0.75 * schwung) * unten * (1.0 - leer), smoothstep(2.0, 6.0, serie) * (1.0 - leer), maxf(leer, 1.0 if _klatscht > 0.0 else 0.0)])
	Klang.takt.klar(LAGER_KLAR if not welt.ich.im_nabel() else welt.schichtwelt.moor.klar() if welt.schichtwelt.moor else 1.0)
	var im_lack := welt.schichtwelt != null and welt.schichtwelt.thema.lack and welt.ich.im_nabel()
	for r: Array in _ringe:
		_ring_zeigen(r, dt)
		if im_lack: # dort läuft er im Lackboden selbst und spiegelt sich
			(r[2] as Node3D).visible = false
	if im_lack:
		var wellen := PackedVector4Array()
		for r: Array in _ringe:
			wellen.append(Vector4(r[0].x, r[0].y, r[0].z, r[1] if r[1] < WELLE_S else -1.0))
		(Look.material("lack_boden") as ShaderMaterial).set_shader_parameter("welle", wellen)

## Der Ring schmiegt sich an den Boden, deshalb wird er bei jedem Bild neu gelegt.
func _ring_zeigen(r: Array, dt: float) -> void:
	r[1] += dt
	var mi: MeshInstance3D = r[2]
	mi.visible = r[1] < RING_S
	if not mi.visible:
		return
	var t: float = r[1] / RING_S
	var weit := 0.5 + RING_M * (1.0 - pow(1.0 - t, 1.6))
	var breit := lerpf(0.34, 0.12, t)
	var farbe := Color(1.0, 0.35, 0.72).lerp(Color(1.0, 0.72, 0.3), _waerme) * (0.9 * pow(1.0 - t, 1.4))
	var m := mi.mesh as ImmediateMesh
	m.clear_surfaces()
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for k in ECKEN + 1:
		var a := k * TAU / ECKEN
		for s in 2:
			var w := weit - (breit if s == 0 else 0.0)
			var x: float = r[0].x + cos(a) * w
			var z: float = r[0].z + sin(a) * w
			var y := welt.gelaende.hoehe(x, z)
			var da := 1.0 - smoothstep(1.2, 2.6, absf(y - (r[0] as Vector3).y)) # nicht über Kanten und Wände klettern
			m.surface_set_color(Color(farbe.r * da * s, farbe.g * da * s, farbe.b * da * s, da * s))
			m.surface_add_vertex(Vector3(x, y + 0.07 + welt.gelaende.versatz(x, z), z))
	m.surface_end()
