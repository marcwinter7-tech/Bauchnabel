class_name Muehle
extends Node3D
## Die Fusselmühle: Trichter, Räder, Münzen und die Spieluhr. Rechnet kein Geld, zeigt nur, was Spiel bucht.

const HOEHE := 4.93      # Trichteröffnung über dem Boden
const EINSINKEN := 0.12
# Teil: [Achse, Tempo im Verhältnis zum ersten Rad]
const RAEDER := {
	"Rad_1": [Vector3.BACK, 1.0], "Rad_2": [Vector3.BACK, -1.83], "Rad_3": [Vector3.BACK, -2.44], "kauf_mahlwerk_1": [Vector3.BACK, -1.29],
	"Kurbel": [Vector3.BACK, 1.0], "kauf_schwung": [Vector3.BACK, 1.0],
	"Walze_1": [Vector3.RIGHT, 1.6], "Walze_2": [Vector3.RIGHT, -1.6], "Spieluhr": [Vector3.RIGHT, 0.5],
}
# Eigene kleine Melodie in Halbtönen über dem Grundton, zwei Teile zu 16 Tönen
const MELODIE: PackedInt32Array = [0, 7, 4, 7, 9, 7, 4, 2, 0, 4, 7, 12, 11, 7, 9, 7, 5, 9, 12, 9, 7, 4, 7, 2, 4, 5, 2, -1, 0, 4, 2, 0]
const ZWEITE: PackedInt32Array = [-12, -5, -12, -5, -7, -3, -8, -5, -12, -8, -5, 0, -5, -8, -7, -5]

var welt: Welt
var ruhe := Vector3.ZERO
var _modell: Node3D
var _teile: Dictionary = {}
var _ap: AnimationPlayer
var _schild: Label3D
var _tempo := 0.6
var _zeiger := Feder.new(60.0, 6.0)
var _ton := 0
var _summe := 0.0
var _summe_uhr := 0.0
var _zahl: Label3D
var _zahl_feder := Feder.new(300.0, 16.0)
var _muenz_uhr := 0.0
var _ton_uhr := 0.0
var _warteschlange := 0

func _ready() -> void:
	_modell = Modelle.laden("muehle")
	_modell.position.y = -EINSINKEN
	add_child(_modell)
	for name: String in RAEDER.keys() + ["Zeiger", "Muenzauswurf", "Anzeige"]:
		_teile[name] = _modell.find_child(name, true, false)
	_ap = _modell.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_schild = Label3D.new()
	_schild.font = Stil.anzeige()
	_schild.font_size = 96
	_schild.pixel_size = 0.0052
	_schild.modulate = Color("2a1710")
	_schild.outline_size = 0
	_schild.position = Vector3(0, 0, 0.03)
	(_teile["Anzeige"] as Node3D).add_child(_schild)
	_zahl = Label3D.new()
	_zahl.font = Stil.anzeige()
	_zahl.font_size = 150
	_zahl.outline_size = 36
	_zahl.modulate = Color("ffd98a")
	_zahl.outline_modulate = Color("3a1a10")
	_zahl.pixel_size = 0.008
	_zahl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_zahl.no_depth_test = true
	_zahl.position = Vector3(0, HOEHE + 1.9, 0)
	_zahl.visible = false
	add_child(_zahl)
	Spiel.gutgeschrieben.connect(_gutschrift)

func _gutschrift(betrag: float, _menge_neu: float, schwung: float) -> void:
	_summe = (_summe if _summe_uhr > 0.0 else 0.0) + betrag
	_summe_uhr = 1.1
	_zahl.text = "+" + Zahlen.geld(_summe)
	_zahl.visible = true
	_zahl_feder.stoss(Vector3(0, 2.4, 0))
	# Der Trichter staucht sich; bei schnellen Treffern nur so oft, dass man jeden Hüpfer sieht
	if _ap and (not _ap.is_playing() or _ap.current_animation_position > 0.22):
		_ap.stop()
		_ap.play("treffer")
	_warteschlange = mini(_warteschlange + 1, 3)
	if _muenz_uhr <= 0.0:
		_muenz_uhr = lerpf(0.16, 0.07, schwung)
		welt.effekte.zeigen("muenzen", ruhe + (_teile["Muenzauswurf"] as Node3D).position)
		Klang.spiele("muenze", global_position, 1.0, 0.7) # gestimmt wie die Spieluhr, darum ohne zufällige Tonhöhe

## Wo die große Zahl gerade auf dem Bildschirm steht, leer = nicht zu sehen
func zahl_im_bild() -> Rect2:
	var k := get_viewport().get_camera_3d()
	if not _zahl.visible or k == null or k.is_position_behind(_zahl.global_position):
		return Rect2()
	var gr := Vector2(_zahl.get_aabb().size.x, _zahl.font_size * _zahl.pixel_size) * _zahl.scale.x # die Hülle ist würfelförmig, weil sich das Schild dreht
	var ecke := (k.global_basis.x * gr.x + k.global_basis.y * gr.y) * 0.5
	var a := k.unproject_position(_zahl.global_position - ecke)
	return Rect2(a, k.unproject_position(_zahl.global_position + ecke) - a).abs()

func _spieluhr(schwung: float) -> void:
	var halb := MELODIE[_ton % MELODIE.size()]
	Klang.spiele("spieluhr", global_position + Vector3.UP * 2.0, pow(2.0, halb / 12.0), 0.8 + 0.2 * schwung)
	if schwung > 0.75 and _ton % 2 == 0 and Kaeufe.stufe(Spiel.stand, "zweite_stimme") > 0:
		Klang.spiele("spieluhr", global_position + Vector3.UP * 2.0, pow(2.0, ZWEITE[(_ton / 2) % ZWEITE.size()] / 12.0), 0.7)
	_ton += 1

func _process(dt: float) -> void:
	position = ruhe + Vector3.UP * welt.gelaende.versatz(ruhe.x, ruhe.z)
	var schwung := Spiel.muehlenwerk.schwung
	_muenz_uhr -= dt
	_ton_uhr -= dt
	if _warteschlange > 0 and _ton_uhr <= 0.0:
		_warteschlange -= 1
		_ton_uhr = lerpf(0.17, 0.095, schwung)
		_spieluhr(schwung)
	var treffer := 1.0 if Spiel.muehlenwerk.seit_treffer < 0.4 else 0.0
	_tempo = lerpf(_tempo, 0.6 + 2.4 * treffer + 11.0 * schwung, 1.0 - exp(-dt * 2.5))
	var hat_rad := Kaeufe.stufe(Spiel.stand, "schwung") > 0
	for name: String in RAEDER:
		var n: Node3D = _teile[name]
		if n:
			n.rotate_object_local(RAEDER[name][0], _tempo * dt * float(RAEDER[name][1]))
	(_teile["Kurbel"] as Node3D).visible = not hat_rad
	_zeiger.ziel = Vector3(lerpf(2.2, -2.1, schwung), 0, 0)
	(_teile["Zeiger"] as Node3D).rotation.z = _zeiger.schritt(dt).x
	_schild.text = Zahlen.geld(Spiel.stand.geld)
	_modell.position.y = -EINSINKEN + sin(Time.get_ticks_msec() * 0.03) * 0.012 * schwung
	Klang.schleife("muehle", 0.25 + 0.6 * schwung if global_position.distance_to(welt.ich.position) < 30.0 else 0.0, 0.8 + 0.5 * schwung)
	# Läuft die Mühle rund, werden aus einzelnen Münzen ein Strom
	Klang.schleife("muenz_strom", smoothstep(0.2, 0.9, schwung) * treffer * clampf(1.4 - global_position.distance_to(welt.ich.position) / 25.0, 0.0, 1.0), 0.95 + 0.15 * schwung)
	_summe_uhr -= dt
	var g := 1.0 + _zahl_feder.schritt(dt).y
	_zahl.scale = Vector3.ONE * clampf(g, 0.6, 1.7)
	_zahl.modulate.a = clampf(_summe_uhr * 2.5 + 0.6, 0.0, 1.0)
	_zahl.outline_modulate.a = _zahl.modulate.a
	if _summe_uhr < -0.3:
		_zahl.visible = false
