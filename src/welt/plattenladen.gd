class_name Plattenladen
extends Node3D
## Goldene Schallplatte: eine Bude aus einer Singlehülle im Lager. Solange die Platte läuft, gibt es mehr Geld (Regeln in schallplatte.gd).
## E dreht sie um. Läuft sie, sucht E in den Kisten eine andere: Jede geschaffte Schicht ist eine Platte.
## Nach Rockos Finale wohnt der Ohrwurm hier im Einmachglas. Wer dreimal ans Glas klopft, hört das Schlaflied.

const ORT := Vector2(0.4, 38.6)
const NAH := 3.4
const LEISE_AB := 26.0                # so weit hört man den Plattenspieler
const KLOPFEN := 3
const KLOPF_S := 2.5                  # so schnell hintereinander
const SCHLAEGE := 2                   # alle so viele Schläge ein Ton der Mühlenmelodie

var welt: Welt
var _teller: Node3D
var _arm: Node3D
var _hoch := Feder.new(60.0, 9.0)     # der Tonarm: 0 liegt auf, 1 daneben
var _glas: Node3D
var _wurm: Wurmfigur
var _ton := 0
var _klopft := 0
var _klopf_uhr := 0.0
var _musik := AudioStreamPlayer3D.new()

func aufbauen() -> void:
	name = "Plattenladen"
	var haus := WurmPlatzhalter.holen("plattenladen")
	add_child(haus)
	_teller = haus.find_child("Teller", true, false)
	_arm = haus.find_child("Arm", true, false)
	_musik.bus = &"Musik"
	_musik.unit_size = 7.0
	_musik.max_distance = LEISE_AB
	_musik.position = Vector3(0, 1.4, 0)
	add_child(_musik)
	_hoch.x.x = 0.0 if Schallplatte.laeuft(Spiel.stand) else 1.0
	Spiel.platte_gewendet.connect(_gewendet)
	Klang.takt.geschlagen.connect(_schlag)
	if im_glas():
		_einziehen(haus)
	_auflegen()

## Er ist nach Rockos Finale hier eingezogen.
static func im_glas() -> bool:
	return bool(Spiel.stand.rocko.get("wurm_im_glas", false))

func _einziehen(haus: Node3D) -> void:
	_glas = WurmPlatzhalter.holen("einmachglas")
	haus.find_child("Glas", true, false).add_child(_glas)
	_wurm = Wurmfigur.new()
	_glas.find_child("Wurm", true, false).add_child(_wurm)
	_wurm.gross = 0.035
	_wurm.miene = "singen"

func nah(o: Vector3) -> bool:
	return Vector2(o.x - ORT.x, o.z - ORT.y).length() < NAH and o.y > -4.0

## Näher am Glas als am Plattenspieler?
func _am_glas(o: Vector3) -> bool:
	return _glas != null and o.distance_to(_glas.global_position) < o.distance_to(_teller.global_position)

func aufforderung() -> String:
	if _am_glas(welt.ich.ort):
		return "E: Ans Glas klopfen"
	if not Schallplatte.laeuft(Spiel.stand):
		return "E: Platte umdrehen (die Hälfte mehr Geld)"
	return "E: Andere Platte auflegen (jetzt: %s)" % platte_heisst(_gewaehlt())

func benutzen() -> void:
	if _am_glas(welt.ich.ort):
		_klopfen.rpc()
	elif not Schallplatte.laeuft(Spiel.stand):
		Spiel.platte_wenden()
	else:
		var alle := platten()
		_legt_auf.rpc(alle[(alle.find(_gewaehlt()) + 1) % alle.size()])

# ---------- Die Platten ----------

## 0 = eure Mühlenmelodie, sonst die Nummer einer geschafften Schicht, für die es eine Aufnahme gibt
static func platten() -> PackedInt32Array:
	var aus := PackedInt32Array([0])
	for nr in range(1, Spiel.stand.tiefste + 1):
		if _datei(nr) != "":
			aus.append(nr)
	return aus

static func _datei(nr: int) -> String:
	for n: String in ["musik_%d_kern" % nr, "musik_%d_gitarre" % nr, "musik_%d_band" % nr, "musik_%d_1" % nr]:
		if ResourceLoader.exists("res://assets/klaenge/%s.ogg" % n):
			return n
	return ""

static func platte_heisst(nr: int) -> String:
	return "eure Mühlenmelodie" if nr == 0 else String(Spiel.bal.schicht(nr)["name"])

func _gewaehlt() -> int:
	var nr := int(Spiel.stand.rocko.get("platte_nr", 0))
	return nr if nr in platten() else 0

@rpc("any_peer", "call_local", "reliable")
func _legt_auf(nr: int) -> void:
	if not nr in platten():
		return
	Spiel.stand.rocko["platte_nr"] = nr
	_hoch.x.x = 1.0
	Klang.spiele("platte_umdrehen", _teller.global_position, 1.2, 0.7)
	_auflegen()

func _auflegen() -> void:
	var nr := _gewaehlt()
	_musik.stream = null
	if nr > 0:
		var s := load("res://assets/klaenge/%s.ogg" % _datei(nr)) as AudioStreamOggVorbis
		s.loop = true
		_musik.stream = s

func _gewendet(von_milbe: bool) -> void:
	_hoch.x.x = 1.0
	_ton = 0
	Klang.spiele("platte_umdrehen", _teller.global_position)
	welt.effekte.zeigen("funken", _teller.global_position + Vector3.UP * 0.3)
	if von_milbe:
		welt.hinweis.emit("Eine Milbe hat im Lager die Platte umgedreht. Seufzend.")

## Die beste Melodie der Mühle, langsam und mit Knistern
func _schlag(nr: int) -> void:
	if _spielt() and _gewaehlt() == 0 and nr % SCHLAEGE == 0:
		var halb := Muehle.MELODIE[_ton % Muehle.MELODIE.size()]
		_ton += 1
		Klang.spiele("spieluhr", _teller.global_position, pow(2.0, (halb - 12) / 12.0), 0.7)

func _spielt() -> bool:
	return Schallplatte.laeuft(Spiel.stand) and _hoch.x.x < 0.2 and not welt.ich.im_nabel()

# ---------- Das Glas ----------

@rpc("any_peer", "call_local", "reliable")
func _klopfen() -> void:
	if _glas == null:
		return
	Klang.spiele("glas_klappert", _glas.global_position, 1.5, 0.6)
	_klopft = _klopft + 1 if _klopf_uhr > 0.0 else 1
	_klopf_uhr = KLOPF_S
	_wurm.singt(0.6)
	if _klopft >= KLOPFEN:
		_klopft = 0
		Klang.spiele("schlaflied_wurm", _glas.global_position)

func _process(dt: float) -> void:
	_klopf_uhr -= dt
	var an := Schallplatte.laeuft(Spiel.stand)
	_hoch.ziel.x = 0.0 if an else 1.0
	var h := _hoch.schritt(dt).x
	_arm.rotation = Vector3(0.0, lerpf(0.42, -0.10, h), 0.10 * clampf(h, 0.0, 1.0))
	if an:
		_teller.rotate_object_local(Vector3.UP, -dt * 3.5)
	var weit := global_position.distance_to(welt.ich.ort)
	Klang.schleife("platte", 0.8 * (1.0 - smoothstep(4.0, 14.0, weit)) if _spielt() else 0.0)
	if _musik.stream and _spielt() != _musik.playing:
		if _musik.playing:
			_musik.stop()
		else:
			_musik.play()
	if _musik.playing and weit < 14.0:
		Klang.musik.leiser(0.2, 0.3)
	if _wurm:
		_wurm.legen(_im_glas_legen(), dt)

func _im_glas_legen() -> PackedVector3Array:
	var rund := Wurmfigur.rolle_legen(0.19, 0.14)
	rund[0] += Vector3(0, 0.16 + 0.02 * sin(Time.get_ticks_msec() * 0.003), 0.03) # schaut heraus
	rund[1] += Vector3(0, 0.08, 0.02)
	return rund

func _exit_tree() -> void:
	Klang.schleife("platte", 0.0)
