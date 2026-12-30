class_name Bohnenkanone
extends Node3D
## Steht am Trichter und zielt in den Trinkhalm. Alle 150 s fliegt eine Bohne zu Bruno hinauf. Danach rumpelt es,
## und alle Schlote haben Hochdruck.

const NAH := 2.6
const LADEN_S := 0.6
const RAUS_S := 0.10
const KLAPPERT_S := 3.4
const STILL_S := 2.2                  # die lange Stille, dann das "Glupp"
const HOCH := 1.35

var welt: Welt
var wartet := 0.0                     # bis zur nächsten Bohne
var schuesse := 0                     # für die Messung
var _bild: Node3D
var _ap: AnimationPlayer
var _bohne: Node3D
var _t := -1.0                        # Ablauf nach dem Schuss
var _lose: Node3D
var _platz := Vector3.ZERO
var _gier := 0.0

func zahlen() -> Dictionary:
	return Pupsschlote.zahlen(Spiel.bal)["bohne"]

func aufbauen(w: Welt, d: Dictionary) -> void:
	welt = w
	name = "Bohnenkanone"
	wartet = float(d.get("wartet", 0.0))
	if float(d.get("t", -1.0)) >= 0.0: # mitten im Rumpeln gespeichert: Es geht weiter
		_t = float(d["t"])

func packen() -> Dictionary:
	return {"wartet": snappedf(wartet, 0.1), "t": snappedf(_t, 0.1)}

func _bauen() -> void:
	_bild = Modelle.laden("bohnenkanone")
	add_child(_bild)
	_bild.scale = Vector3.ONE * HOCH
	_ap = _bild.find_child("AnimationPlayer", true, false)
	_bohne = _bild.find_child("Bohne", true, false)
	_lose = Modelle.laden("bohne")
	_lose.visible = false
	add_child(_lose)
	var t := welt.schichtwelt.trichter.liste[0]
	var a := atan2(t.x, t.z) + 0.9
	_platz = Vector3(t.x + sin(a) * 3.3, 0, t.z + cos(a) * 3.3)
	_gier = atan2(t.x - _platz.x, t.z - _platz.z) # Front ist +Z
	welt.effekte.zeigen("staub", Vector3(_platz.x, welt.gelaende.hoehe(_platz.x, _platz.z) + 0.6, _platz.z))

func da() -> bool:
	return _bild != null

func hindernis_weg(p: Vector3, r: float) -> Vector3:
	return welt._raus(p, _platz.x, _platz.z, 1.15 + r) if da() and p.y < _platz.y + 3.0 else p

func nah(p: Vector3) -> bool:
	return da() and Vector2(p.x - _platz.x, p.z - _platz.z).length() < NAH and p.y < _platz.y + 3.0

func laeuft() -> bool:
	return _t >= 0.0

func bereit() -> bool:
	return da() and wartet <= 0.0 and _t < 0.0 and not welt.schichtwelt.orgel.laeuft()

func aufforderung() -> String:
	return "E: Bohne in Brunos Mund schießen" if bereit() else "Bohnen einweichen …  %d s" % ceili(wartet) if wartet > 0.0 else ""

func benutzen() -> void:
	_schiessen.rpc_id(1)

@rpc("any_peer", "call_local", "reliable")
func _schiessen() -> void:
	if Spiel.bin_gastgeber() and bereit():
		_schuss.rpc()

@rpc("authority", "call_local", "reliable")
func _schuss() -> void:
	wartet = float(zahlen()["alle_s"])
	schuesse += 1
	_t = 0.0
	_ap.play("laden")
	Klang.spiele("korken_rein_4", _platz, 1.6, 0.5)

func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	if welt == null or not Spiel.frei("bohnenkanone"):
		return
	if _bild == null:
		_bauen()
	wartet = maxf(0.0, wartet - dt)
	_platz.y = welt.gelaende.hoehe(_platz.x, _platz.z)
	var v := welt.gelaende.versatz(_platz.x, _platz.z)
	_bild.position = _platz + Vector3.UP * v
	_bild.rotation.y = _gier
	_bohne.visible = _t < LADEN_S + RAUS_S and (wartet <= 0.0 or _t >= 0.0)
	if _t < 0.0:
		return
	var war := _t
	_t += dt
	var ab := LADEN_S + RAUS_S
	if war < LADEN_S and _t >= LADEN_S:
		_ap.play("schuss")
	if war < ab and _t >= ab:
		Klang.spiele("bohne_schuss", _platz)
		welt.effekte.zeigen("staub", (_bild.find_child("Muendung", true, false) as Node3D).global_position)
		welt.ich.wackeln(0.4 * clampf(1.0 - welt.ich.ort.distance_to(_platz) / 12.0, 0.0, 1.0))
		_lose.visible = true
		Klang.spiele("bohne_klappert", _platz + Vector3.UP * 8.0)
	var t := _t - ab
	if t >= 0.0 and t < 1.4: # im Bogen in den Halm, dann hinauf
		var tr := welt.schichtwelt.trichter.liste[0]
		var von := (_bild.find_child("Muendung", true, false) as Node3D).global_position
		var halm := Vector3(tr.x, von.y + 2.4, tr.z)
		_lose.position = von.bezier_interpolate(von + Vector3.UP * 1.5, halm + Vector3.UP * 1.2, halm, clampf(t / 0.45, 0.0, 1.0)) + Vector3.UP * maxf(0.0, t - 0.45) * 26.0
		_lose.rotation += Vector3(5.0, 3.0, 1.0) * dt
	else:
		_lose.visible = false
	var glupp := ab + KLAPPERT_S + STILL_S
	if war < glupp and _t >= glupp:
		Klang.spiele_flach("bohne_glupp")
		welt.hinweis.emit("Glupp.")
	if war < glupp + 1.0 and _t >= glupp + 1.0:
		Klang.spiele_flach("bauch_rumpelt")
	if _t > glupp + 1.0: # wandert von oben nach unten: wird stärker
		var f := clampf((_t - glupp - 1.0) / float(zahlen()["rumpeln_s"]), 0.0, 1.0)
		welt.ich.wackeln(0.04 + 0.22 * f * f)
		if randf() < dt * 3.0 * f:
			(welt.schichtwelt.brocken as Platten).stampfen(Vector3(randf_range(-14, 14), 0, randf_range(-14, 14)), 4.0)
	if _t >= glupp + 1.0 + float(zahlen()["rumpeln_s"]):
		_t = -1.0
		if Spiel.bin_gastgeber() and not Spiel.stand.unten_offen():
			welt.schichtwelt.schlote.hochdruck_an.rpc()
