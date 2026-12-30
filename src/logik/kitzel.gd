class_name Kitzel
extends RefCounted
## Regeln des Kitzelrauschs: Anzeige füllen, 20 Sekunden lachen, dann ist Bruno eine Weile erschöpft.
## Der Zustand steht im Spielstand, gerechnet wird beim Gastgeber. Zahlen in balancing.json, Block "kitzelrausch".

var anzeige := 0.0                # 0 bis 100
var pause := 0.0                  # Sekunden, in denen sich nichts füllt
var rausch := 0.0                 # Restsekunden Lachen
var fenster := 0.0                # Sekunden nach der Pause, in denen der nächste Rausch ein Lachanfall wird
var doppelt := false              # der laufende oder letzte war einer
var saat := 1                     # danach richten sich die Kicherpunkte

func aus_daten(d: Dictionary) -> void:
	anzeige = clampf(float(d.get("anzeige", 0.0)), 0.0, 100.0)
	pause = maxf(0.0, float(d.get("pause", 0.0)))
	fenster = maxf(0.0, float(d.get("fenster", 0.0)))
	doppelt = d.get("doppelt", false)
	saat = int(d.get("saat", 1))

func als_daten() -> Dictionary: # wer mitten im Lachen speichert, hat danach die Pause vor sich
	return {"anzeige": snappedf(anzeige, 0.1), "pause": snappedf(pause, 0.1), "fenster": snappedf(fenster, 0.1), "doppelt": doppelt, "saat": saat}

func voll(z: Dictionary) -> bool:
	return anzeige >= float(z["voll"]) and pause <= 0.0 and rausch <= 0.0

## feder, punkt = Sekunden, die in diesem Schritt auf Haut oder auf einem Kicherpunkt gestrichen wurde (alle Spieler zusammen). chor_je_s = was der Kitzelchor von selbst dazugibt
func schritt(z: Dictionary, dt: float, feder: float, punkt: float, schwung_voll: bool, mal := 1.0, chor_je_s := 0.0, fenster_s := 0.0) -> void:
	if rausch > 0.0:
		rausch = maxf(0.0, rausch - dt)
		return
	if pause > 0.0:
		pause = maxf(0.0, pause - dt)
		if pause <= 0.0 and not doppelt: # nach einem Lachanfall kommt erst wieder ein gewöhnlicher
			fenster = fenster_s
		return
	fenster = maxf(0.0, fenster - dt)
	anzeige = minf(float(z["voll"]), anzeige + mal * (feder * float(z["feder_je_s"]) + punkt * float(z["kicherpunkt_je_s"]) + (float(z["serie_je_s"]) * dt if schwung_voll else 0.0) + chor_je_s * dt))

## Eine Ladung Konfetti aus der Glitzerpresse
func dazu(z: Dictionary, punkte: float) -> void:
	if rausch <= 0.0 and pause <= 0.0:
		anzeige = minf(float(z["voll"]), anzeige + punkte)

func starten(z: Dictionary, mit_punkten: bool) -> bool:
	if not voll(z):
		return false
	anzeige = 0.0
	doppelt = fenster > 0.0
	fenster = 0.0
	rausch = float(z["dauer_s"])
	pause = float(z["pause_s_mit_kicherpunkten" if mit_punkten else "pause_s"])
	saat = saat * 31 % 9973 + 7
	return true
