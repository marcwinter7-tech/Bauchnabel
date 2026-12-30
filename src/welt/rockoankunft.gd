class_name Rockoankunft
extends Node
## Der Umzug zu Rocko, einmal je Spielstand: dunkel in der Lederjacke, letzter Refrain, Reißverschluss, Sofa, Schnarchen.
## Etwa 45 Sekunden, man läuft die ganze Zeit frei herum. Jeder Rechner spielt es selbst ab, zu entscheiden gibt es nichts.

signal fertig

const HUEPFER_M := 0.5
const DANKE := 13.0
const REISST := 18.0
const OFFEN := 24.5
const SOFA := 29.0
const SCHNARCHT := 33.0
const NICKT := 38.0
const ENDE := 44.0

var welt: Welt
var t := 0.0

func aufbauen() -> void:
	name = "Rockoankunft"
	Klang.takt.geschlagen.connect(_huepfen)
	welt.kulisse.buehne.jacke(0.0)
	welt.nacht.verdunkeln(1.0)

func _process(dt: float) -> void:
	var vor := t
	t += dt
	Klang.schleife("publikum", 0.5 * smoothstep(1.0, 5.0, t) * (1.0 - smoothstep(OFFEN, SOFA, t)))
	if _jetzt(vor, 1.5):
		welt.einblendung.emit("Bumm. Bumm. Bumm.", "Es ist dunkel und riecht nach Haarspray.")
	if _jetzt(vor, 7.5):
		welt.hinweis.emit("Von draußen, dumpf durch Leder: der letzte Refrain.")
	if _jetzt(vor, DANKE):
		Klang.spiele_flach("rocko_danke")
		welt.hinweis.emit("„DANKE! IHR WART SUPER!“")
	if _jetzt(vor, REISST):
		Klang.spiele_flach("reissverschluss")
		welt.hinweis.emit("Ein Reißverschluss, so lang wie eine Straße …")
	if t > REISST and vor < OFFEN + 1.0:
		var auf := clampf((t - REISST - 0.6) / Rockobuehne.JACKE_S, 0.0, 1.0)
		welt.kulisse.buehne.jacke(auf)
		welt.nacht.verdunkeln(1.0 - smoothstep(0.05, 0.8, auf))
	if _jetzt(vor, SOFA):
		_wumms()
	if _jetzt(vor, SCHNARCHT):
		Klang.spiele_flach("rocko_schnarcht_0")
		welt.hinweis.emit("Rocko schläft. Es klingt wie ein Verstärker.")
	if _jetzt(vor, NICKT):
		welt.einblendung.emit("Rockos Bauch", "Sein Herz schlägt weiter. Eine Milbe nickt schon mit.")
	if t >= ENDE:
		Klang.schleife("publikum", 0.0)
		if Spiel.bin_gastgeber():
			Spiel.rocko_merken("angekommen", true)
		fertig.emit()
		queue_free()

func _jetzt(vor: float, wann: float) -> bool:
	return vor < wann and t >= wann

func _wumms() -> void:
	Klang.spiele_flach("sofa")
	Klang.spiele_flach("landen", 0.5)
	welt.hinweis.emit("WUMMS. Rocko lässt sich aufs Sofa fallen.")
	welt.ich.wackeln(1.0)
	_hoch(1.8)
	for k in 5:
		var w := k * TAU / 5.0
		welt.effekte.zeigen("staub", welt.ich.ort + Vector3(cos(w) * 3.0, 0.2, sin(w) * 3.0))

func _huepfen(_nr: int) -> void:
	if t < REISST:
		_hoch(HUEPFER_M)

## Alle hüpfen, ob sie wollen oder nicht. Wer Wackeln abgeschaltet hat, bleibt stehen.
func _hoch(meter: float) -> void:
	var ich := welt.ich
	if ich.am_boden and not ich.gebunden and Einstellungen.hole("wackeln"):
		ich.tempo.y = sqrt(2.0 * Spieler.FALL * meter)
		ich.am_boden = false
