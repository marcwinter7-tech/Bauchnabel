class_name Glueckskeks
extends Node3D
## Alle fünf Minuten taucht ein Glückskeks auf und bleibt 90 Sekunden. Wer ihn knackt, wählt einen von drei Wünschen.
## Der Wunsch gilt eine Minute lang für alle.

const ALLE_S := 300.0
const BLEIBT_S := 90.0
const WAHL_S := 14.0
const DAUER_S := 60.0
const NAH := 3.2

## Kennung: [Name, Beschreibung, Werte und Faktoren]
const WUENSCHE := {
	"sog": ["Doppelter Sog", "Der Sauger zieht zweimal so stark", {"saugkraft": 2.0, "schussrate": 1.5}],
	"kraft": ["Doppelte Kraft", "Harke, Hammer und Brause schaffen das Doppelte", {"loesekraft": 2.0}],
	"schwung": ["Dreifacher Schwung", "Die Mühle ist sofort in Fahrt", {"schwung_je_fussel": 3.0, "schwung_haltezeit_s": 3.0}],
	"fuesse": ["Leichte Füße", "Alle laufen wie der Wind", {"lauftempo": 1.6}],
	"gold": ["Goldregen", "Goldene Brocken fallen vom Himmel", {}],
}
const SPRUECHE: Array[String] = [
	"Wer den Nabel ehrt, ist der Fussel wert.",
	"Auch der größte Riese hat klein angefangen. Sehr klein sogar.",
	"Heute ist ein guter Tag, um nicht zu niesen.",
	"Der Keks, den du suchst, sucht auch dich.",
	"Vertraue niemandem, der Krümel zählt.",
	"Du wirst bald etwas Klebriges finden.",
	"Glück ist, wenn der Tank voll und der Trichter nah ist.",
	"Eine Reise von tausend Haaren beginnt mit einer Schere.",
	"Wer zuletzt saugt, saugt am besten.",
	"Dein nächster großer Fund ist rund und riecht nach Käse.",
	"Lächle. Unter dir schläft jemand.",
	"Nicht alles, was glänzt, ist Gold. Manches ist Schweiß.",
]

var welt: Welt
var da := false
var ort := Vector3.ZERO
var wahl: Array[String] = []      # liegt gerade zur Wahl, nur bei dem, der geknackt hat
var spruch := ""
var texte := WUENSCHE
var wahl_uhr := 0.0
var _bild: Node3D
var _ap: AnimationPlayer
var _uhr := 90.0
var _rest := 0.0
var _zerfall := -1.0
var _zeit := 0.0

func _process(dt: float) -> void:
	_zeit += dt
	if _zerfall >= 0.0:
		_zerfall += dt
		if _zerfall > 6.0:
			_zerfall = -1.0
			_bild.queue_free()
	if not wahl.is_empty():
		wahl_uhr -= dt
		var st := welt.ich.steuerung
		if st.zahl >= 1 and st.zahl <= wahl.size():
			_waehlen(st.zahl - 1)
		elif wahl_uhr <= 0.0:
			_waehlen(0)
	if not Spiel.frei("glueckskeks"):
		return
	if not da:
		if Spiel.bin_gastgeber() and welt.schichtwelt and not Spiel.stand.unten_offen():
			_uhr -= dt
			if _uhr <= 0.0:
				_uhr = ALLE_S
				var a := randf() * TAU
				var r := randf_range(4.0, 13.0)
				_legen.rpc(sin(a) * r, cos(a) * r)
		return
	ort.y = welt.gelaende.hoehe(ort.x, ort.z)
	_bild.position = ort + Vector3.UP * welt.gelaende.versatz(ort.x, ort.z)
	_bild.rotation.y += dt * 0.5
	_rest -= dt
	if _rest <= 0.0 and Spiel.bin_gastgeber():
		_weg.rpc()
	elif nah(welt.ich.ort) and (welt.autospieler != null or welt.ich.steuerung.benutzen_neu and welt.blickwahl.ist("keks")):
		if Spiel.bin_gastgeber():
			_knacken_pruefen(welt.ich.id)
		else:
			_knacken_anfragen.rpc_id(1)

func nah(p: Vector3) -> bool:
	return da and p.distance_to(ort) < NAH

@rpc("authority", "call_local", "reliable")
func _legen(x: float, z: float) -> void:
	if _zerfall >= 0.0:
		_zerfall = -1.0
		_bild.queue_free()
	da = true
	ort = Vector3(x, welt.gelaende.hoehe(x, z), z)
	_rest = BLEIBT_S
	_bild = Modelle.laden("glueckskeks")
	_ap = _bild.find_child("AnimationPlayer", true, false)
	_ap.get_animation("ruhe").loop_mode = Animation.LOOP_LINEAR
	_ap.play("ruhe")
	var l := OmniLight3D.new()
	l.light_color = Color("ffd27a")
	l.omni_range = 8.0
	l.light_energy = 2.5
	_bild.find_child("Schein", true, false).add_child(l)
	add_child(_bild)
	welt.hinweis.emit("Irgendwo hüpft ein Glückskeks! Er bleibt 90 Sekunden.")
	Klang.spiele("keks_glueck", ort)

@rpc("authority", "call_local", "reliable")
func _weg() -> void:
	da = false
	_bild.queue_free()

@rpc("any_peer", "call_remote", "reliable")
func _knacken_anfragen() -> void:
	_knacken_pruefen(multiplayer.get_remote_sender_id())

func _knacken_pruefen(wer: int) -> void:
	if Spiel.bin_gastgeber() and da:
		_geknackt.rpc(wer, randi())

@rpc("authority", "call_local", "reliable")
func _geknackt(wer: int, saat: int) -> void:
	da = false
	_zerfall = 0.0
	_ap.play("aufbrechen")
	Klang.spiele("keks_bricht", ort)
	Klang.spiele("fund", ort)
	welt.effekte.zeigen("kruemel", ort + Vector3.UP * 0.8)
	if wer != welt.ich.id:
		welt.hinweis.emit("Glückskeks geknackt! Gleich gibt es einen Wunsch.")
		return
	var z := RandomNumberGenerator.new()
	z.seed = saat
	var alle: Array = WUENSCHE.keys()
	wahl.clear()
	while wahl.size() < 3:
		var w: String = alle[z.randi() % alle.size()]
		if not wahl.has(w):
			wahl.append(w)
	spruch = SPRUECHE[z.randi() % SPRUECHE.size()]
	wahl_uhr = WAHL_S if welt.autospieler == null else 1.0

func _waehlen(k: int) -> void:
	var id := wahl[k]
	wahl.clear()
	_erfuellen.rpc(id)

@rpc("any_peer", "call_local", "reliable")
func _erfuellen(id: String) -> void:
	if not WUENSCHE.has(id):
		return
	var w: Array = WUENSCHE[id]
	welt.hinweis.emit("Wunsch erfüllt: %s, eine Minute lang!" % w[0] if id != "gold" else "Wunsch erfüllt: Goldregen!")
	Klang.spiele_flach("knistern_gold")
	Klang.spiele_flach("fund_nehmen")
	if id == "gold":
		if Spiel.bin_gastgeber():
			welt.schichtwelt.gold_regnen()
	else:
		Spiel.wunsch_setzen(w[2], DAUER_S)
