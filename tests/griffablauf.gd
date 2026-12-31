class_name Griffablauf
extends RefCounted
## Ein Durchgang mit einem Werkzeug vor den eigenen Augen: nehmen, zweimal tippen, halten, loslassen, dann das nächste.
## Treibt tests/griffprobe.tscn (Zahlen) und bild.sh szene=griff (Bilder).

const ALLE := ["hand", "schere", "sauger", "rasierer", "hobel", "harke", "hammer", "schaum", "frost", "feder", "angel", "pfeife", "magnet", "milben_mineure",
	"gasballon", "zuender", "blubberbombe", "lichtsense", "laserpointer", "taschenspiegel", "peitsche", "eislawine", "splitterschlag", "wirbelglas"]
const DAUER := 5.4
## Wann was geschieht, in Sekunden nach dem Nehmen: tippen, tippen, halten von bis
const TIPPEN := [1.2, 1.75]
const HALTEN := [2.4, 4.0]

## Dorthin, wo das Werkzeug etwas zu tun hat: Haut und Haare oben, sonst vor einen Brocken im Nabel
static func hin(welt: Welt, name: String) -> void:
	var ich := welt.ich
	if name in ["hand", "schere", "rasierer", "hobel", "feder"]:
		var o := Vector3(9.0, 0, 37.0)
		ich.ort = Vector3(o.x, welt.gelaende.hoehe(o.x, o.z), o.z)
		ich.blicke_zu(welt.gelaende.punkt(13.0, 41.0) if welt.gelaende.has_method("punkt") else Vector3(13, welt.gelaende.hoehe(13, 41), 41))
	else:
		var b := welt.schichtwelt.brocken
		var beste := Vector3.INF
		for i in b.liste.size():
			if b.liste[i].frei and (beste == Vector3.INF or b.ort(i).length() < beste.length()):
				beste = b.ort(i)
		if beste == Vector3.INF:
			beste = Vector3(0, welt.gelaende.hoehe(0, 0), 0)
		var von := beste + (Vector3(0.5, 0, 0) - beste * Vector3(1, 0, 1)).normalized() * 4.2
		ich.ort = Vector3(von.x, welt.gelaende.hoehe(von.x, von.z), von.z)
		ich.blicke_zu(beste)
	ich._hoehe_weich = ich.ort.y
	ich.tempo = Vector3.ZERO

static func nehmen(ich: Spieler, name: String) -> void:
	ich.werkzeug = name
	ich.ansicht.wechseln(name)

static func schritt(ich: Spieler, t: float) -> void:
	var s := ich.steuerung
	var an := t >= HALTEN[0] and t < HALTEN[1]
	for a: float in TIPPEN:
		an = an or (t >= a and t < a + 0.12)
	s.saugen = an
	s.schiessen = false
