class_name Schlitten
extends Node3D
## Chips-Schlitten für vier: E steigt ein und aus. Wer zuerst sitzt, lenkt mit dem Blick und schiebt mit W an.
## Er rast die Hänge hinunter, bricht beim Aufprall Felsen an und zerbröselt nach einer Minute Fahrt.

const FAHRZEIT_S := 60.0
const NACHWACHSEN_S := 20.0
const HOECHST := 19.0
const NAH := 3.0
const SENDEN_S := 0.066
const ABGLEICH_S := 3.0

var welt: Welt
var ort := Vector3.INF
var gier := 0.0
var neigung := Basis()
var tempo := Vector3.ZERO
var sitze: Array[int] = [0, 0, 0, 0] # Netznummer je Platz, 0 = frei. Platz 0 lenkt.
var da := false
var _fahrt := 0.0
var _warten := 0.0
var _bild: Node3D
var _ap: AnimationPlayer
var _sende := 0.0
var _abgleich := 0.0
var _hart := 0.0
var _boden := false

func _ready() -> void:
	_bild = Modelle.laden("chips_schlitten")
	_bild.visible = false
	add_child(_bild)
	_ap = _bild.find_child("AnimationPlayer", true, false)
	for a: String in ["ruhe", "rutschen"]:
		_ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR

func mein_platz() -> int:
	return sitze.find(welt.ich.id)

func besetzt() -> bool:
	return sitze.max() > 0

func nah(p: Vector3) -> bool:
	return da and mein_platz() < 0 and p.distance_to(ort) < NAH and sitze.has(0) and not welt.seilbahn.naeher(p, ort)

func _process(dt: float) -> void:
	if not Spiel.frei("schlitten") or welt.schichtwelt == null:
		return
	if not da:
		_warten -= dt
		if _warten <= 0.0:
			_aufstellen()
		return
	_abgleich -= dt
	if Netz.verbunden and Spiel.bin_gastgeber() and _abgleich <= 0.0: # auch für alle, die später dazukommen
		_abgleich = ABGLEICH_S
		_plaetze.rpc(sitze, -1)
	var platz := mein_platz()
	if platz < 0 and nah(welt.ich.ort) and welt.ich.steuerung.benutzen_neu and not welt.ich.gebunden and not welt.schichtwelt.orgel_zuerst(welt.ich.ort):
		_platz_bitte.rpc_id(1, true)
	elif platz >= 0 and (welt.ich.steuerung.benutzen_neu or welt.ich.steuerung.springen):
		_platz_bitte.rpc_id(1, false)
		return
	if platz == 0:
		_fahren(dt)
		_sende -= dt
		if Netz.verbunden and _sende <= 0.0:
			_sende = SENDEN_S
			_lage.rpc(ort, gier, neigung.get_rotation_quaternion(), tempo)
	elif besetzt():
		ort += tempo * dt # zwischen zwei Meldungen weiterrollen
	else:
		tempo = Vector3.ZERO
		ort.y = welt.gelaende.hoehe(ort.x, ort.z)
	if besetzt():
		_fahrt += dt
		if _fahrt > FAHRZEIT_S and platz == 0:
			_zerbroeseln.rpc()
			return
	_zeigen(platz)

## Neben dem ersten Fangtrichter, dort wächst er auch nach.
func _aufstellen() -> void:
	da = true
	_fahrt = 0.0
	sitze.fill(0)
	tempo = Vector3.ZERO
	var t := welt.schichtwelt.trichter.liste[0]
	var p := Vector2(t.x, t.z)
	p = p.rotated(0.55)
	ort = Vector3(p.x, welt.gelaende.hoehe(p.x, p.y), p.y)
	gier = atan2(ort.x, ort.z)
	neigung = Basis(Vector3.UP, gier)
	_bild.visible = true
	_ap.play("ruhe")
	welt.effekte.zeigen("kruemel", ort + Vector3.UP * 0.5)

func _fahren(dt: float) -> void:
	var g := welt.gelaende
	var st := welt.ich.steuerung
	var n := g.normale(ort.x, ort.z)
	_hart -= dt
	gier = rotate_toward(gier, welt.ich.gier, dt * 2.6)
	var vorn := Vector3(-sin(gier), 0, -cos(gier))
	if _boden:
		tempo += Vector3(n.x, 0, n.z) * 30.0 * dt                      # der Hang zieht
		tempo += vorn * (9.0 * maxf(0.0, st.laufen.y) - 6.0 * maxf(0.0, -st.laufen.y)) * dt
		var flach := Vector3(tempo.x, 0, tempo.z)
		var seite := flach - vorn * flach.dot(vorn)
		flach -= seite * minf(1.0, dt * 2.4)                            # Kufen: seitlich bremst es, vorwärts kaum
		flach *= 1.0 - 0.22 * dt
		flach = flach.limit_length(HOECHST)
		tempo = Vector3(flach.x, tempo.y, flach.z)
	tempo.y -= 24.0 * dt
	var neu := ort + tempo * dt
	var frei := g.wand_weg(g.begrenzen(neu, 1.2), 1.4)
	if Vector2(frei.x - neu.x, frei.z - neu.z).length() > 0.001:
		_prallen(Vector3(frei.x - neu.x, 0, frei.z - neu.z).normalized(), -1)
		neu = Vector3(frei.x, neu.y, frei.z)
	var b := welt.schichtwelt.brocken
	for k in b.liste.size():
		if not b.liste[k].frei:
			continue
		var o := b.ort(k)
		var r := b.groesse(b.liste[k]) * 0.8 + 1.1
		var d := Vector3(neu.x - o.x, 0, neu.z - o.z)
		if d.length() < r and absf(o.y - neu.y) < r + 0.8:
			var weg := d.normalized() if d.length() > 0.01 else Vector3.RIGHT
			_prallen(weg, k)
			neu.x = o.x + weg.x * r
			neu.z = o.z + weg.z * r
	var boden := g.hoehe(neu.x, neu.z)
	_boden = neu.y <= boden + 0.05 or (_boden and neu.y - boden < 0.35 and tempo.y <= 0.5)
	if _boden:
		if tempo.y < -7.0:
			welt.ich.kopfstoss(Vector3(0, tempo.y * 0.25, 0))
			_ap.play("aufprall")
			Klang.spiele("keks_bricht", ort, 0.8, 0.5)
		# Über die Kante hinaus behält er seinen Schwung und hebt ab
		tempo.y = clampf((boden - ort.y) / maxf(dt, 0.001), -14.0, 9.0)
		neu.y = boden
	ort = neu
	var hoch := n if _boden else Vector3.UP
	var soll := Basis.looking_at((vorn - hoch * vorn.dot(hoch)).normalized(), hoch)
	neigung = neigung.orthonormalized().slerp(soll, 1.0 - exp(-dt * 9.0))

func _prallen(weg: Vector3, k: int) -> void:
	var hinein := -tempo.dot(weg)
	if hinein <= 0.0:
		return
	tempo += weg * hinein * 1.5
	if hinein < 4.0 or _hart > 0.0:
		return
	_hart = 0.35
	_aufprall.rpc(ort, hinein)
	if k >= 0:
		var kraft := Spiel.wert("loesekraft") * float(Spiel.bal.roh["rechenmodell"]["loese_je_kraft"])
		welt.schichtwelt.arbeit_melden(k, kraft * hinein * 0.18, kraft)

@rpc("any_peer", "call_local", "unreliable")
func _aufprall(p: Vector3, wucht: float) -> void:
	_ap.play("aufprall")
	Klang.spiele("keks_bricht", p, 0.65)
	welt.effekte.zeigen("kruemel", p + Vector3.UP * 0.6)
	if mein_platz() >= 0:
		welt.ich.wackeln(minf(1.2, wucht * 0.09))

func _zeigen(platz: int) -> void:
	var v := welt.gelaende.versatz(ort.x, ort.z)
	_bild.transform = Transform3D(neigung, ort + Vector3.UP * v)
	if not _ap.is_playing() or _ap.current_animation in ["ruhe", "rutschen"]:
		var soll := "rutschen" if tempo.length() > 2.0 else "ruhe"
		if _ap.current_animation != soll:
			_ap.play(soll, 0.2)
	if platz >= 0:
		var sitz := _bild.find_child("Sitz_%d" % (platz + 1), true, false) as Node3D
		welt.ich.gebunden = true
		welt.ich.ort = ort + neigung * sitz.position - Vector3.UP * 0.35
		Klang.schleife("rutschen", clampf(tempo.length() / 13.0, 0.0, 1.0), 0.7 + tempo.length() * 0.03)
		if tempo.length() > 6.0 and randf() < 0.2:
			welt.effekte.zeigen("staub", ort - tempo.normalized() * 1.3)

## Der Gastgeber vergibt die Plätze, sonst säßen zwei gleichzeitig am Lenker.
@rpc("any_peer", "call_local", "reliable")
func _platz_bitte(rein: bool) -> void:
	if not Spiel.bin_gastgeber():
		return
	var wer := welt._absender()
	var k := sitze.find(0)
	if not rein:
		_aussteigen.rpc(wer)
	elif da and k >= 0 and not sitze.has(wer):
		sitze[k] = wer
		_plaetze.rpc(sitze, k)

@rpc("authority", "call_local", "reliable")
func _plaetze(neu: Array[int], frisch: int) -> void:
	sitze = neu.duplicate()
	if frisch >= 0:
		Klang.spiele("landen", ort)
		if frisch == 0 and mein_platz() == 0:
			welt.hinweis.emit("W schiebt an, der Blick lenkt, E steigt aus")

@rpc("authority", "call_local", "reliable")
func _aussteigen(wer: int) -> void:
	_raus(wer, Vector3.UP * 6.0)

func _raus(wer: int, schub: Vector3) -> void:
	var k := sitze.find(wer)
	if k < 0:
		return
	sitze[k] = 0
	if wer == welt.ich.id:
		welt.ich.gebunden = false
		welt.ich.schleudern(tempo * 0.7 + schub)
		Klang.schleife("rutschen", 0.0)
	if k == 0: # der Nächste übernimmt den Lenker
		for j in range(1, 4):
			if sitze[j] > 0:
				sitze[0] = sitze[j]
				sitze[j] = 0
				break

## Ein Mitspieler ist gegangen
func vergessen(wer: int) -> void:
	_raus(wer, Vector3.ZERO)

@rpc("any_peer", "call_remote", "unreliable_ordered")
func _lage(o: Vector3, gi: float, q: Quaternion, v: Vector3) -> void:
	if welt._absender() == sitze[0]:
		ort = o
		gier = gi
		neigung = Basis(q)
		tempo = v

@rpc("any_peer", "call_local", "reliable")
func _zerbroeseln() -> void:
	for wer: int in sitze.duplicate():
		if wer > 0:
			_raus(wer, Vector3.UP * 7.0)
	da = false
	_warten = NACHWACHSEN_S
	_bild.visible = false
	Klang.spiele("keks_bricht", ort, 0.6)
	for k in 3:
		welt.effekte.zeigen("kruemel", ort + Vector3(randf_range(-1, 1), 0.5, randf_range(-1, 1)))
	welt.effekte.zeigen("staub", ort)
	welt.hinweis.emit("Der Schlitten ist zerbröselt. Am Trichter wächst gleich ein neuer.")
