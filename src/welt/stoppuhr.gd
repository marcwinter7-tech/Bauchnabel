class_name Stoppuhr
extends Node3D
## Zweiter Anlauf: In alten Schichten hängt am Trichter eine Stoppuhr aus einem Hemdknopf und tickt gegen eure Bestzeit.
## Schneller als letztes Mal: Goldregen am Trichter.

const REGEN_S := 10.0
const REGEN_JE_S := 5.0

var welt: Welt
var _bild: Node3D
var _spieler: AnimationPlayer
var _regen := 0.0
var _puffer := 0.0
var _regen_ort := Vector3.ZERO
var _tick := 0.0

func aufbauen() -> void:
	name = "Stoppuhr"
	Spiel.schneller_geschafft.connect(_geschafft)

static func laeuft() -> bool:
	return Spiel.frei("zweiter_anlauf") and Nieser.ist_alt(Spiel.stand, Spiel.stand.schicht_nr) and not Spiel.stand.unten_offen() and Spiel.stand.bestzeit.has(Spiel.stand.schicht_nr)

static func rest() -> float:
	return float(Spiel.stand.bestzeit.get(Spiel.stand.schicht_nr, 0.0)) - Spiel.stand.schichtzeit()

static func uhr(s: float) -> String:
	return "%d:%02d" % [int(s) / 60, int(s) % 60]

func _ort() -> Vector3:
	var t := welt.fusselfeld.trichter
	return t[1] if t.size() > 1 and Spiel.stand.schicht_nr >= 2 else t[0]

func _process(dt: float) -> void:
	var da := laeuft()
	if da and _bild == null:
		_bild = Modelle.laden("stoppuhr")
		_spieler = _bild.find_child("AnimationPlayer", true, false)
		add_child(_bild)
		_spieler.play("ticken")
		welt.hinweis.emit("Zweiter Anlauf! Eure Bestzeit hier unten: %s" % uhr(Spiel.stand.bestzeit[Spiel.stand.schicht_nr]))
	if _bild:
		_bild.visible = da or _regen > 0.0
		var o := _ort()
		var zu := welt.ich.ort - o
		_bild.position = o + Vector3(0, 2.1 + 0.08 * sin(Time.get_ticks_msec() * 0.002), 0) + Vector3.UP * welt.gelaende.versatz(o.x, o.z)
		_bild.rotation.y = lerp_angle(_bild.rotation.y, atan2(zu.x, zu.z), 1.0 - exp(-dt * 3.0))
	if da and rest() > 0.0 and rest() < 10.0:
		_tick -= dt
		if _tick <= 0.0:
			_tick = 1.0
			Klang.spiele_flach("kugel_klack", 1.6, 0.5)
	if _regen > 0.0:
		_regen -= dt
		if Spiel.bin_gastgeber():
			_puffer += dt * REGEN_JE_S
			while _puffer >= 1.0:
				_puffer -= 1.0
				var w := randf() * TAU
				welt.gold_an(_regen_ort + Vector3(cos(w), 0, sin(w)) * sqrt(randf()) * 4.5)

func _geschafft(nr: int, zeit: float, vorher: float) -> void:
	_regen = REGEN_S
	_regen_ort = _ort()
	if _spieler:
		_spieler.play("druecken")
	Klang.spiele_flach("stoppuhr")
	Klang.spiele_flach("kauf")
	welt.einblendung.emit("%s schneller!" % uhr(maxf(1.0, vorher - zeit)), "Schicht %d in %s. Goldregen!" % [nr, uhr(zeit)])
