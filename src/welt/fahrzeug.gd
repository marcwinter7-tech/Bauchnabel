class_name Fahrzeug
extends Node3D
## Gemeinsames für Boot und Saugmobil: Plätze, Ein- und Aussteigen, Lage übers Netz, Rückkehr zum Trichter.
## Wer zuerst sitzt, lenkt und rechnet die Fahrt. Alle dürfen dabei saugen, schießen und schäumen.

const NAH := 3.4
const SENDEN_S := 0.066
const ABGLEICH_S := 3.0
const ZURUECK_S := 10.0               # so lange steht es verlassen herum, dann kommt es zum Trichter
const WEIT_WEG := 25.0
const SITZHOEHE := 0.72               # Füße so weit unter dem Sitz, dass man gerade darüberschaut

var welt: Welt
var ort := Vector3.INF                # Ruhehöhe
var gier := 0.0
var neigung := Basis()
var tempo := Vector3.ZERO
var sitze: Array[int] = []
var da := false
var bild: Node3D
var ap: AnimationPlayer
var gesichert := []                   # [x, z, Blickrichtung]
var _sitzorte: Array[Node3D] = []
var _dreh := 0.0                      # Drehtempo, rad/s
var _sende := 0.0
var _abgleich := 0.0
var _hart := 0.0
var _daheim := Vector3i.MAX            # hier hat es sich zuletzt selbst hingestellt
var _verlassen := 0.0
var _gier_alt := 0.0
var _wippt := Feder.new(60.0, 6.0)
var _strudel := 0.0

# ---------- Das macht jedes Fahrzeug anders ----------

func kauf() -> String: return ""
func modell() -> String: return ""
func anrede() -> String: return ""
func plaetze() -> int: return 2
func breite() -> float: return 1.5
func abstand() -> float: return 0.6   # Winkel am Trichter, damit nicht alles aufeinandersteht
func erklaerung() -> String: return ""
func passt_hier() -> bool: return true
func _fahren(_dt: float) -> void: pass
func _bewegt(_dt: float) -> void: pass

# ----------

func _ready() -> void:
	name = kauf().to_pascal_case()
	sitze.resize(plaetze())
	sitze.fill(0)

func mein_platz() -> int:
	return sitze.find(welt.ich.id)

func besetzt() -> bool:
	return sitze.max() > 0

func nah(p: Vector3) -> bool:
	return da and mein_platz() < 0 and p.distance_to(ort) < NAH and sitze.has(0) and _strudel <= 0.0

func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	if welt.schichtwelt == null or not Spiel.frei(kauf()) or not passt_hier():
		return
	if not da:
		_aufstellen()
	if welt.schichtwelt.stoepsel and welt.schichtwelt.stoepsel.strudelt():
		_im_strudel(dt)
		return
	var platz := mein_platz()
	if welt.ich.steuerung.benutzen_neu and platz < 0 and nah(welt.ich.ort) and welt.blickwahl.ist("fahrzeug") and welt.schrubbi.nah(welt.ich) < 0:
		_platz_bitte.rpc_id(1, true)
	elif platz >= 0 and (welt.ich.steuerung.benutzen_neu or welt.ich.steuerung.springen):
		_platz_bitte.rpc_id(1, false)
		platz = mein_platz()               # als Gastgeber ist man jetzt schon draußen
	_abgleich -= dt
	if Netz.verbunden and Spiel.bin_gastgeber() and _abgleich <= 0.0: # auch für alle, die später dazukommen
		_abgleich = ABGLEICH_S
		_plaetze.rpc(sitze, -1)
		if not besetzt():
			_lage.rpc(ort, gier, neigung.get_rotation_quaternion(), Vector3.ZERO)
	_hart -= dt
	if platz == 0:
		_fahren(dt)
		_sende -= dt
		if Netz.verbunden and _sende <= 0.0:
			_sende = SENDEN_S
			_lage.rpc(ort, gier, neigung.get_rotation_quaternion(), tempo)
	elif besetzt():
		ort += tempo * dt
	else:
		tempo = tempo.lerp(Vector3.ZERO, minf(1.0, dt * 1.5))
		_dreh = 0.0
		_treiben(dt)
	_bewegt(dt)
	_zeigen(platz, dt)

func _treiben(dt: float) -> void:
	ort += tempo * dt
	ort.y = _hoehe(ort)
	if Spiel.bin_gastgeber():
		var weg := welt.spieler.values().all(func(s: Spieler) -> bool: return s.ort.distance_to(ort) > WEIT_WEG)
		_verlassen = _verlassen + dt if (weg and _daheim != _platz_jetzt()) or _fest() else 0.0 # steht es schon daheim, bleibt es dort: Die Platzsuche ist teuer
		if _verlassen > ZURUECK_S:
			_verlassen = 0.0
			_heim.rpc(randf_range(-0.2, 0.2))

## Wo es steht, zusammen mit der Schicht: Nach einem Durchbruch sucht es sich einmal neu einen Platz.
func _platz_jetzt() -> Vector3i:
	return Vector3i(roundi(ort.x), Spiel.stand.schicht_nr, roundi(ort.z))

func _hoehe(p: Vector3) -> float:
	return welt.gelaende.hoehe(p.x, p.z)

## Kommt es hier von allein nicht mehr weg?
func _fest() -> bool:
	return false

@rpc("authority", "call_local", "reliable")
func _heim(extra: float) -> void:
	gesichert = []
	_aufstellen(extra)
	welt.effekte.zeigen("staub", ort + Vector3.UP)
	Klang.spiele("plopp", ort, 0.6)

## Neben dem ersten Fangtrichter, oder dort, wo es beim Speichern stand.
func _aufstellen(extra := 0.0) -> void:
	if bild == null:
		bild = Modelle.laden(modell())
		add_child(bild)
		ap = bild.find_child("AnimationPlayer", true, false)
		for k in plaetze():
			_sitzorte.append(bild.find_child("Sitz_%d" % (k + 1), true, false))
		_gebaut()
	da = true
	tempo = Vector3.ZERO
	var t := welt.schichtwelt.trichter.liste[0]
	var a := atan2(t.x, t.z)
	var p := Vector2(t.x, t.z)
	if gesichert.size() == 3:
		ort = Vector3(gesichert[0], 0, gesichert[1])
		gier = gesichert[2]
	else:
		ort = _platz_suchen(a + abstand() + extra)
		_daheim = _platz_jetzt()
	ort.y = _hoehe(ort)
	_gier_alt = gier
	neigung = Basis(Vector3.UP, gier)

func _gebaut() -> void:
	pass

func _platz_suchen(a: float) -> Vector3:
	var mehr := 3.0 if welt.schichtwelt.zimmer else 0.0 # niemand parkt im Schlafzimmer
	for k in 24:
		var w := a + (k / 2) * 0.22 * (1.0 if k % 2 == 0 else -1.0)
		var p := _auf_kreis(w, 10.5 + mehr - (k % 5) * 1.3)
		if _frei(p):
			gier = w
			return p
	# Zwischen Klumpen ist es eng: ganz herum suchen, zur Not mit weniger Luft ringsum
	for luft: float in [0.4, 0.0, -0.3, -0.6, -0.9]:
		for k in 58:
			var w := a + (k / 2) * 0.11 * (1.0 if k % 2 == 0 else -1.0)
			for r: float in [9.2, 7.9, 10.5, 6.6, 5.3]:
				if _frei(_auf_kreis(w, r + mehr), luft):
					gier = w
					return _auf_kreis(w, r + mehr)
	return _auf_kreis(a, 8.0 + mehr)

func _auf_kreis(w: float, r: float) -> Vector3:
	return Vector3(sin(w) * r, 0, cos(w) * r)

func _frei(p: Vector3, luft := 0.4) -> bool:
	if welt.schichtwelt.zimmer and absf(p.x) < Hausplan.HALB.x + 1.0 and p.z < Hausplan.HALB.y + 1.0 and p.z > -Hausplan.HALB.y - 1.0:
		return false
	p.y = _hoehe(p)
	return welt.schichtwelt.hindernis_weg(p, breite() + luft).distance_to(p) < 0.05

func packen() -> Array:
	return [snappedf(ort.x, 0.1), snappedf(ort.z, 0.1), snappedf(gier, 0.01)] if da else gesichert

## Grundbewegung: Schub nach vorn, Haftung zur Seite, Anschlag an allem, was im Weg steht. Liefert den neuen Ort in der Ebene.
func _gleiten(dt: float, schub: float, seitlich: float, bremse: float, hoechst: float) -> Vector3:
	var vorn := Vector3(-sin(gier), 0, -cos(gier))
	var flach := Vector3(tempo.x, 0, tempo.z) + vorn * schub * dt
	var laengs := flach.dot(vorn)
	var quer := flach - vorn * laengs
	flach = vorn * laengs * exp(-bremse * dt) + quer * exp(-seitlich * dt)
	if flach.length() > hoechst: # nach einem Schub sinkt es weich wieder ab
		flach = flach.normalized() * lerpf(flach.length(), hoechst, minf(1.0, dt * 2.5))
	tempo = Vector3(flach.x, tempo.y, flach.z)
	var neu := ort + Vector3(tempo.x, 0, tempo.z) * dt
	var frei := welt.gelaende.wand_weg(welt.gelaende.begrenzen(neu, 1.0), breite())
	neu = _prall(neu, frei, -1)
	var b := welt.schichtwelt.brocken
	for k in b.liste.size():
		if not b.liste[k].frei:
			continue
		var o := b.ort(k)
		var r := b.groesse(b.liste[k]) * 0.8 + breite() * 0.75
		var d := Vector3(neu.x - o.x, 0, neu.z - o.z)
		if d.length() < r and absf(o.y - ort.y) < r + 1.0:
			neu = _prall(neu, o + (d.normalized() if d.length() > 0.01 else Vector3.RIGHT) * r, k)
	var t := welt.schichtwelt.trichter.hindernis_weg(neu, breite() * 0.8)
	neu = _prall(neu, t, -1)
	if welt.schichtwelt.see:
		neu = _prall(neu, welt.schichtwelt.see.ente.hindernis_weg(neu), -1)
	if welt.schichtwelt.kleinstadt: # das Rathaus steht mitten auf dem Markt
		neu = _prall(neu, welt.schichtwelt.kleinstadt.hindernis_weg(neu, breite() * 0.8), -1)
	return neu

func _prall(neu: Vector3, frei: Vector3, k: int) -> Vector3:
	var weg := Vector3(frei.x - neu.x, 0, frei.z - neu.z)
	if weg.length() < 0.001:
		return neu
	var n := weg.normalized()
	var hinein := -tempo.dot(n)
	if hinein > 0.0:
		tempo += n * hinein * 1.45
		_dreh += signf(n.cross(Vector3(-sin(gier), 0, -cos(gier))).y) * minf(hinein * 0.22, 2.2)
		if hinein > 3.0 and _hart <= 0.0:
			_hart = 0.4
			_stoss.rpc(ort - n * breite(), hinein)
			_getroffen(k, hinein)
	return Vector3(frei.x, neu.y, frei.z)

## Mit Schwung gegen einen Brocken gefahren. k = -1: nur gegen die Wand
func _getroffen(_k: int, _wucht: float) -> void:
	pass

@rpc("any_peer", "call_local", "unreliable")
func _stoss(p: Vector3, wucht: float) -> void:
	_wippt.stoss(Vector3(0, minf(wucht * 0.35, 3.5), 0))
	_aufprall(p, wucht)
	if mein_platz() >= 0:
		welt.ich.wackeln(minf(1.1, wucht * 0.09))
		welt.ich.kopfstoss(Vector3(0, -0.6, minf(2.0, wucht * 0.2)))

func _aufprall(p: Vector3, _wucht: float) -> void:
	welt.effekte.zeigen("staub", p)

func _zeigen(platz: int, dt: float) -> void:
	var v := welt.gelaende.versatz(ort.x, ort.z)
	var f := _wippt.schritt(dt)
	bild.transform = Transform3D(neigung, ort + Vector3.UP * (v + _tief() + f.y * 0.08))
	if platz >= 0:
		var ich := welt.ich
		ich.sitzt = true
		ich.tempo = Vector3.ZERO
		ich.am_boden = true
		var s := _sitzorte[platz]
		ich.ort = bild.global_transform * _im_modell(s) - Vector3.UP * (v + SITZHOEHE)
		ich.gier = wrapf(ich.gier + angle_difference(_gier_alt, gier), -PI, PI) # man dreht sich mit
	_gier_alt = gier

var _im_modell_puffer: Dictionary = {}

func _im_modell(n: Node3D) -> Vector3:
	if not _im_modell_puffer.has(n):
		_im_modell_puffer[n] = bild.global_transform.affine_inverse() * n.global_position
	return _im_modell_puffer[n]

func _tief() -> float:
	return 0.0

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
		_verlassen = 0.0
		_wippt.stoss(Vector3(0, -1.6, 0))
		_eingestiegen(frisch)
		if frisch == mein_platz():
			welt.hinweis.emit(erklaerung() if frisch == 0 else "Mitfahren: umschauen, saugen, schießen. E steigt aus.")

func _eingestiegen(_platz: int) -> void:
	Klang.spiele("landen", ort)

@rpc("authority", "call_local", "reliable")
func _aussteigen(wer: int) -> void:
	raus(wer)

func raus(wer: int) -> void:
	var k := sitze.find(wer)
	if k < 0:
		return
	sitze[k] = 0
	if wer == welt.ich.id:
		welt.ich.sitzt = false
		welt.ich.verfolger = false
		welt.ich.ansicht.visible = true
		var seite := Vector3(cos(gier), 0, -sin(gier))
		welt.ich.ort += Vector3.UP * SITZHOEHE + seite * 0.4
		welt.ich.schleudern(tempo * 0.6 + seite * 4.0 + Vector3.UP * 6.0)
	if k == 0: # der Nächste übernimmt den Lenker
		for j in range(1, sitze.size()):
			if sitze[j] > 0:
				sitze[0] = sitze[j]
				sitze[j] = 0
				break

@rpc("any_peer", "call_remote", "unreliable_ordered")
func _lage(o: Vector3, gi: float, q: Quaternion, v: Vector3) -> void:
	var wer := welt._absender()
	if da and (wer == sitze[0] or (sitze[0] == 0 and wer == 1)):
		ort = ort.lerp(o, 0.5) if ort.distance_to(o) < 4.0 else o
		gier = gi
		neigung = Basis(q)
		tempo = v

## Der Stöpsel ist gezogen: alle raus, dann dreht es sich hinunter.
func _im_strudel(dt: float) -> void:
	if _strudel <= 0.0:
		for wer: int in sitze.duplicate():
			if wer > 0:
				raus(wer)
	_strudel += dt
	var p := Vector2(ort.x, ort.z).rotated(dt * (0.4 + 0.8 * _strudel)) * exp(-dt * (0.12 + 0.2 * _strudel))
	ort = Vector3(p.x, _hoehe(Vector3(p.x, 0, p.y)) - maxf(0.0, _strudel - 3.4) * 1.6, p.y)
	gier -= dt * (0.8 + _strudel)
	neigung = Basis(Vector3.UP, gier) * Basis(Vector3.RIGHT, 0.12 * _strudel)
	bild.transform = Transform3D(neigung, ort + Vector3.UP * (_tief() + welt.gelaende.versatz(ort.x, ort.z)))
