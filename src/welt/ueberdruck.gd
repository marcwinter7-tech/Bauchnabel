class_name Ueberdruck
extends RefCounted
## Mausrad gedrückt halten: Der Helm beschlägt, drei Sekunden Luft anhalten, dann saugt der Sauger eine Sekunde lang alles
## in weitem Umkreis ein, bis der Tank voll ist. Danach atmen alle laut aus.

const VERSCHNAUFT_S := 9.0            # so lange ist man danach außer Atem
const TAKT_S := 0.05

enum Z {BEREIT, HAELT, ZIEHT, AUS}

var sp: Spieler
var zustand := Z.BEREIT
var uhr := 0.0
var beschlag := 0.0                   # 0 bis 1, wie blind das Visier ist
var geholt := 0
var _takt := 0.0

func _init(s: Spieler) -> void:
	sp = s

func _zahlen() -> Dictionary:
	return Urnest.zahlen(Spiel.bal)["ueberdruck"]

func anteil() -> float:
	return clampf(uhr / float(_zahlen()["luft_anhalten_s"]), 0.0, 1.0) if zustand == Z.HAELT else (1.0 if zustand == Z.ZIEHT else 0.0)

func schritt(dt: float) -> void:
	uhr += dt
	beschlag = move_toward(beschlag, 1.0 if zustand == Z.HAELT else 0.0, dt / (2.6 if zustand == Z.HAELT else 0.5))
	match zustand:
		Z.BEREIT:
			if sp.steuerung.luft and Spiel.frei("ueberdruck") and not sp.sitzt:
				if sp.werkzeug != "sauger":
					sp.werkzeug_waehlen(1)
				if sp.saugen.voll():
					sp.saugen.tank_voll.emit()
					zustand = Z.AUS
					uhr = VERSCHNAUFT_S - 0.6
					return
				zustand = Z.HAELT
				uhr = 0.0
				Klang.spiele_flach("luft_an")
				Klang.spiele_flach("visier_beschlaegt", 1.0, 0.7)
		Z.HAELT:
			if not sp.steuerung.luft: # wieder ausgeatmet, kostet nichts
				zustand = Z.AUS
				uhr = VERSCHNAUFT_S - 1.0
				Klang.spiele_flach("luft_aus", 1.25, 0.5)
			elif uhr >= float(_zahlen()["luft_anhalten_s"]):
				zustand = Z.ZIEHT
				uhr = 0.0
				geholt = 0
				sp.kraftschub()
				_gezogen()
		Z.ZIEHT:
			_ziehen(dt)
			if uhr >= float(_zahlen()["zug_s"]):
				zustand = Z.AUS
				uhr = 0.0
				Klang.spiele_flach("luft_aus")
				sp.kopfstoss(Vector3(0, -1.6, 0))
				sp.welt.effekte.zeigen("staub", sp.auge() + sp.blick() * 1.4)
		Z.AUS:
			if uhr > VERSCHNAUFT_S and not sp.steuerung.luft:
				zustand = Z.BEREIT

func _gezogen() -> void:
	Klang.spiele_flach("luft_zug")
	sp.welt.ueberdruck_melden()

## Alles ringsum, das Nächste zuerst, so schnell, dass der Tank in dieser einen Sekunde voll wird.
func _ziehen(dt: float) -> void:
	_takt -= dt
	if _takt > 0.0:
		return
	_takt = TAKT_S
	var weit := float(_zahlen()["reichweite_m"])
	geholt += sp.saugen.alles_holen(sp.auge(), weit, Spiel.wert("tank") * TAKT_S / float(_zahlen()["zug_s"]) * 1.3)
	sp.welt.beifussel.im_sog(sp.auge(), sp.blick(), weit, -1.0, sp.id, 25)
	for k in 3:
		var a := randf() * TAU
		var o := sp.ort + Vector3(sin(a), 0, cos(a)) * randf_range(3.0, weit)
		if Vector2(o.x, o.z).length() < Gelaende.WAND - 1.0 or not sp.im_nabel():
			o.y = sp.welt.gelaende.hoehe(o.x, o.z) + 0.4
			sp.welt.effekte.zeigen("flusen", o)
