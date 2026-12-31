class_name Rueckspuelung
extends RefCounted
## C halten: Der Sauger bläst. Loses rollt wie Laub vor einem her, weiche Klumpen werden zu Blasen, Freunde fliegen.
## Jeder Rechner rechnet das Blasen aller Spieler selbst, nur aufgepumpte Klumpen gehen über den Gastgeber.

const KEGEL := 0.80
const TEILE := 70                     # so viele auf einmal, sonst wird es zäh

var sp: Spieler
var an := false
var ziel := -1                        # Klumpen, der gerade aufgepumpt wird
var fuellt := 0.0                     # 0 bis 1
var _gesperrt := false                # nach dem Auslösen des Kitzelrauschs erst loslassen
var _gehalten := 0.0
var _schub_uhr := 0.0

func _init(s: Spieler) -> void:
	sp = s

func zahlen() -> Dictionary:
	return Kaugummi.zahlen(Spiel.bal)["rueckspuelung"]

func schritt(dt: float) -> void:
	if sp.lokal:
		_taste(dt)
	else:
		an = sp.figur.blaest
	if not an:
		ziel = -1
		fuellt = move_toward(fuellt, 0.0, dt * 2.0)
		return
	_treiben(dt)
	if sp.lokal:
		_aufpumpen(dt)
	else:
		_freund_fliegt(dt)

func _taste(dt: float) -> void:
	var st := sp.steuerung
	if st.kitzeln_neu and Spiel.frei("kitzelrausch") and sp.welt.kitzel.regel.voll(sp.welt.kitzel.zahlen()):
		_gesperrt = true
	_gesperrt = _gesperrt and st.blasen
	_gehalten = _gehalten + dt if st.blasen else 0.0
	an = Spiel.frei("rueckspuelung") and st.blasen and not _gesperrt and _gehalten > 0.12 and not sp.gebunden and not sp.sitzt and not _ruft()
	if an and sp.werkzeug != "sauger":
		sp.werkzeug_waehlen(1)

## Dieselbe Taste ruft in Schicht 17 „Umdrehen!“, wenn er dafür wach genug ist
func _ruft() -> bool:
	var z := sp.welt.schichtwelt.zimmer if sp.welt.schichtwelt else null
	return z != null and (z.ereignisse.rufbar() or z.ereignisse.dreht_sich())

func _kegel_von() -> Vector3:
	return sp.auge() - Vector3.UP * 0.7

func _treiben(dt: float) -> void:
	var z := zahlen()
	var weite := float(z["reichweite_m"])
	var feld := sp.welt.fusselfeld
	var von := _kegel_von()
	var hin := (sp.blick() + Vector3.DOWN * 0.05).normalized()
	var flach := Vector3(hin.x, 0, hin.z).normalized()
	var funde := feld.im_kegel(von, hin, weite, KEGEL, 1.6)
	for k in mini(funde.size(), TEILE):
		var i := funde[k]
		var d := feld.ort_von(i) - von
		var nah := 1.0 - clampf(d.length() / weite, 0.0, 1.0)
		var soll := float(z["schub_m_s"]) * (0.35 + 0.65 * nah)
		var fehlt := maxf(0.0, soll - feld.tempo_von(i).dot(flach))
		var seite := flach.cross(Vector3.UP) * clampf(-d.dot(flach.cross(Vector3.UP)), -1.0, 1.0) # hält den Haufen zusammen
		feld.zupfen(i, (flach * fehlt * 0.22 + seite * 0.5 + Vector3.UP * randf() * 1.1) * minf(1.0, dt * 40.0))

## Drei Sekunden in einen weichen Klumpen pusten: Er wird zur Blase und steigt.
func _aufpumpen(dt: float) -> void:
	var sw := sp.welt.schichtwelt
	var kl := sw.brocken as Klumpen if sw else null
	var k := kl.im_blick(sp.auge(), sp.blick(), float(zahlen()["reichweite_m"])) if kl else -1
	if k >= 0 and not kl.aufpumpbar(k):
		k = -1
	if k != ziel:
		ziel = k
		fuellt = 0.0
	if k < 0:
		return
	fuellt += dt / float(zahlen()["blase_aufpusten_s"])
	kl.schwillt(k, fuellt)
	if fuellt >= 1.0:
		fuellt = 0.0
		ziel = -1
		sw.aufpumpen_melden(k)

## Pustet mich ein Freund an, fliege ich davon. Das ist Absicht.
func _freund_fliegt(dt: float) -> void:
	_schub_uhr -= dt
	var ich := sp.welt.ich
	var d := ich.ort + Vector3.UP - _kegel_von()
	if _schub_uhr > 0.0 or d.length() > float(zahlen()["reichweite_m"]) or d.normalized().dot(sp.blick()) < KEGEL or ich.gebunden or ich.sitzt:
		return
	_schub_uhr = 0.7
	ich.schleudern((Vector3(d.x, 0, d.z).normalized() + Vector3.UP * 0.75) * float(zahlen()["schub_m_s"]))
	Klang.spiele("freund_fliegt", ich.ort)
