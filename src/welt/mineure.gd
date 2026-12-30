class_name Mineure
extends RefCounted
## Umbau aus Milbenpfeife und Sprengbrause: Linke Taste schickt fünf Milben mit der Sprengladung dorthin, wohin man zeigt.
## Hier steht nur, wann es wieder geht und wohin. Was die Milben tun, steht in mineurtrupp.gd.

const WEITE := 24.0
const GEBEN_S := 0.27                 # dann ist der Sack in der Bewegung "losschicken" aus der Hand

var sp: Spieler
var laedt := 0.0                      # Restzeit bis zur nächsten Ladung
var ziel := Vector3.INF
var benutzt := false
var _gibt := -1.0

func _init(s: Spieler) -> void:
	sp = s

func zahlen() -> Dictionary:
	return Milben.stadt(Spiel.bal)["umbau"]

func bereit() -> bool:
	return laedt <= 0.0 and _gibt < 0.0

func schritt(dt: float) -> void:
	var war := laedt
	laedt = maxf(0.0, laedt - dt)
	var dran := sp.werkzeug == "milben_mineure"
	if _gibt >= 0.0:
		_gibt -= dt
		if _gibt < 0.0:
			sp.welt.volk.mineure_los.rpc(sp.auge() + sp.blick() * 1.2, ziel)
			laedt = float(zahlen()["laden_s"])
		return
	if not dran:
		return
	if war > 0.0 and laedt <= 0.0: # der nächste Sack ist da
		Klang.spiele("milbe_murmelt", sp.auge(), 1.5)
		sp.ansicht.anim("ziehen")
	if not sp.steuerung.saugen or not bereit():
		return
	ziel = zeigt_auf()
	benutzt = true
	_gibt = GEBEN_S
	sp.ansicht.anim("losschicken")
	Klang.spiele("pfiff_kurz", sp.auge())

## Der Brocken oder die Bodenstelle, auf die man schaut
func zeigt_auf() -> Vector3:
	var g := sp.welt.gelaende
	var sw := sp.welt.schichtwelt if sp.im_nabel() else null
	var p := sp.auge()
	for k in 60:
		p += sp.blick() * (WEITE / 60.0)
		if sw:
			for b in sw.brocken.liste.size():
				if sw.brocken.liste[b].frei and sw.brocken.ort(b).distance_to(p) < sw.brocken.groesse(sw.brocken.liste[b]) * 0.6:
					var ab := (sp.ort - sw.brocken.ort(b)) * Vector3(1, 0, 1)
					var am := sw.brocken.ort(b) + ab.normalized() * minf(ab.length(), sw.brocken.groesse(sw.brocken.liste[b]) * 0.6 + 0.6)
					return Vector3(am.x, g.hoehe(am.x, am.z), am.z)
		if p.y <= g.hoehe(p.x, p.z):
			break
	var v := Vector2(p.x, p.z)
	if sp.im_nabel():
		v = v.limit_length(Masse.rand - 1.2)
	return Vector3(v.x, g.hoehe(v.x, v.y), v.y)
