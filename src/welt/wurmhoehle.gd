class_name Wurmhoehle
extends Node3D
## Schicht 16: die Höhle des Ohrwurms. Hält den Wurm, seine Phasen, die Gegenmelodie, Ereignisse und die Schleife zusammen.
## Alles, was über das Netz geht, läuft über diesen Knoten. Jeder Rechner lässt den Wurm selbst kriechen, der Gastgeber
## bucht die Arbeit und rückt ihn einmal je Sekunde zurecht.

const KURBELT_S := 0.6                # so lange gilt eine Meldung, bis die nächste kommt
const ZURECHT_S := 1.0
const LANGT_M := 0.8                  # so weit reichen die Borsten
const HINTEN := 4                     # so viele Glieder bürsten
const UEBER_TRICHTER := 3.1           # so hoch steigt er über einen Trichter
const RUMMS_M := 4.0                  # Tamburin: So weit hüpft Loses
const SAEULE_FREI := 3.75
const SAEULE_HOCH := 15.0
const AUFTRITT_S := 6.0

var welt: Welt
var gang: Wurmgang
var figur := Wurmfigur.new()
var ereignisse := Wurmereignisse.new()
var schleife := Wurmschleife.new()
var noten := Notenflug.new()
var waben: Klangwaben
var phase := 1
var orte := PackedVector3Array()      # Mitte jedes Glieds in der Welt, ohne Atmen
var gestreift := PackedInt32Array()   # Waben, die er gerade berührt
var auftritt := 0.0                   # Rest des Phasenwechsels
var arbeit_s := 0.0                   # nur zum Messen: so lange wurde gekurbelt
var _boden := PackedFloat32Array()
var _kurbler: Dictionary = {}         # Spieler -> [Ziel, Restzeit]
var _duett: Array = []                # [Spielzeit, Arbeit, nicht diese Wabe]
var _zurecht := 0.0
var _winker := Einwinker.new()
var _nacht := 0.0
var _lichter: Array[SpotLight3D] = []
var _kegel: Array[MeshInstance3D] = []
var _uhr := 0.0
var _kratz := 0.0
var _muede := 0.0

func aufbauen(w: Welt, d: Dictionary) -> void:
	welt = w
	name = "Wurmhoehle"
	waben = w.schichtwelt.brocken as Klangwaben
	gang = Wurmgang.new(Ohrwurm.zahlen(Spiel.bal)["wurm"])
	gang.lage = Wurmgang.laenge() * 0.6 # bei der Ankunft kommt er gerade auf einen zu
	gang.auspacken(d.get("gang", []))
	_boden.resize(gang.glieder)
	for k in gang.glieder:
		orte.append(Vector3.ZERO)
		_boden[k] = _grund(gang.ort(k))
	add_child(figur)
	add_child(_winker)
	_winker.aufbauen(w, self)
	_saeule_bauen()
	add_child(noten)
	noten.aufbauen(w, self)
	var solo := Sololicht.new()
	add_child(solo)
	solo.aufbauen(w, self)
	add_child(ereignisse)
	ereignisse.aufbauen(w, self, d.get("ereignisse", {}))
	add_child(schleife)
	schleife.aufbauen(w, self, d.get("schleife", {}))
	phase = Ohrwurm.phase(Spiel.bal, Spiel.stand.anteil(Spiel.bal))
	_phase_zeigen()
	Klang.wurm.ton.connect(_ton)
	_glieder_legen(0.0)

func packen() -> Dictionary:
	return {"gang": gang.packen(), "ereignisse": ereignisse.packen(), "schleife": schleife.packen()}

func welt_packen() -> Dictionary:
	return packen()

func welt_auspacken(d: Dictionary) -> void:
	gang.auspacken(d["gang"])
	ereignisse.auspacken(d["ereignisse"])
	schleife.auspacken(d["schleife"])

func laeuft() -> bool:
	return ereignisse.laeuft() or schleife.laeuft() or auftritt > 0.0

## Der Wurm ist da und lässt sich lenken
func kurbelbar() -> bool:
	return Spiel.frei("gegenmelodie") and not Spiel.stand.unten_offen() and not schleife.fertig()

func aufforderung(s: Spieler) -> String:
	var t := schleife.aufforderung()
	if t != "" or not s.im_nabel():
		return t
	return ereignisse.aufforderung()

func benutzen() -> bool:
	return schleife.benutzen() or ereignisse.benutzen()

# ---------- Die Höhle ----------

## Die Säule in der Mitte: unten und oben ausgestellt wie ein Trompetentrichter, aus derselben Haut wie die Wand
func _saeule_bauen() -> void:
	var profil := []
	for k in 25:
		var t := k / 24.0
		var y := lerpf(-3.0, 26.0, t)
		var r := Ohrwurm.SAEULE_R - 0.05 + 2.2 * exp(-(y + 0.6) * 0.95) * float(y > -3.1) + 0.16 * sin(y * 1.7) + 6.0 * smoothstep(13.0, 26.0, y)
		profil.append(Vector2(minf(r, 9.0), y))
	var m := MeshInstance3D.new()
	m.name = "Saeule"
	m.mesh = Fangtrichter._drehen(profil, 72)
	m.material_override = Look.material("saeule")
	m.position.y = -welt.schichtwelt.thema.tiefe
	add_child(m)

func hindernis_weg(p: Vector3, r: float) -> Vector3:
	if p.y > -welt.schichtwelt.thema.tiefe + SAEULE_HOCH:
		return p
	p = welt._raus(p, 0.0, 0.0, SAEULE_FREI + r)
	if schleife.fertig():
		return p
	for k in orte.size():
		var dy := p.y + 0.8 - orte[k].y
		var dick := Wurmgang.dicke(k) * 0.92
		if dy > 0.55 * dick + 0.8 or absf(dy) > dick + 0.6: # wer oben steht, reitet mit
			continue
		p = welt._raus(p, orte[k].x, orte[k].z, sqrt(maxf(0.1, dick * dick - minf(dy * dy, dick * dick * 0.8))) + r)
	return p

## Auf seinem Rücken kann man stehen. fuss: So hoch ist man gerade, sonst wird man von unten hinaufgezogen.
func standhoehe(x: float, z: float, h: float, fuss: float) -> float:
	if schleife.fertig():
		return h
	for k in orte.size():
		var dick := Wurmgang.dicke(k) * 0.94
		var d2 := (x - orte[k].x) * (x - orte[k].x) + (z - orte[k].z) * (z - orte[k].z)
		if d2 < dick * dick * 0.8:
			var oben := orte[k].y + sqrt(dick * dick - d2)
			if fuss > oben - 0.75:
				h = maxf(h, oben)
	return h

func glied_unter(o: Vector3) -> int:
	for k in orte.size():
		var dick := Wurmgang.dicke(k) * 0.94
		if Vector2(o.x - orte[k].x, o.z - orte[k].z).length() < dick * 0.9 and o.y > orte[k].y + dick * 0.35 and o.y < orte[k].y + dick + 0.35:
			return k
	return -1

# ---------- Der Wurm ----------

## Höhe des Bodens unter einem Glied. Über Trichter steigt er hinweg, ohne hinzusehen.
func _grund(p: Vector3) -> float:
	var h := welt.gelaende.hoehe(p.x, p.z) + 0.1
	for t in welt.schichtwelt.trichter.liste:
		h += UEBER_TRICHTER * (1.0 - smoothstep(2.4, 6.2, Vector2(p.x - t.x, p.z - t.z).length()))
	return h

func _glieder_legen(dt: float) -> void:
	var folgt := 1.0 - exp(-dt * 5.0) if dt > 0.0 else 1.0
	var klatscht := ereignisse.zucken()
	for k in gang.glieder:
		var p := gang.ort(k)
		_boden[k] = lerpf(_boden[k], _grund(p) + 0.35 * float(gestreift.size() > 0 and k > 11), folgt)
		orte[k] = Vector3(p.x, _boden[k] + Wurmgang.dicke(k) * 0.96 + p.y + klatscht * absf(sin(k * 0.9)), p.z)
	schleife.stellen(orte, dt)
	var gezeigt := PackedVector3Array()
	for o in orte:
		gezeigt.append(o + Vector3.UP * welt.gelaende.versatz(o.x, o.z))
	figur.legen(gezeigt, dt)

## Waben an seinen letzten Gliedern
func _beruehrt() -> PackedInt32Array:
	var aus := PackedInt32Array()
	for k in waben.liste.size():
		if not waben.steht(k):
			continue
		var o := waben.ort(k)
		for q in HINTEN:
			var g := gang.glieder - 1 - q
			if o.distance_to(orte[g]) - waben.groesse(waben.liste[k]) <= Wurmgang.dicke(g) + LANGT_M:
				aus.append(k)
				break
	return aus

func hinterteil() -> Vector3:
	return orte[gang.glieder - 1]

func kopf() -> Vector3:
	return orte[0]

# ---------- Kurbeln ----------

func kurbeln_melden(ziel: Vector3, sekunden: float, takt_mal: float) -> void:
	_kurbelt.rpc(ziel, sekunden, takt_mal)

@rpc("any_peer", "call_local", "reliable")
func _kurbelt(ziel: Vector3, sekunden: float, takt_mal: float) -> void:
	var wer := welt._absender()
	var s: Spieler = welt.spieler.get(wer)
	if s == null or not ziel.is_finite() or not is_finite(sekunden) or not is_finite(takt_mal) or not kurbelbar():
		return
	_kurbler[wer] = [ziel, KURBELT_S]
	if schleife.offen():
		schleife.gekurbelt(wer, ziel, clampf(sekunden, 0.0, Ohrwurm.SCHUB_HOECHSTENS_S))
	elif Spiel.bin_gastgeber() and s.im_nabel() and _in_reichweite(s.ort):
		_buchen(wer, clampf(sekunden, 0.0, Ohrwurm.SCHUB_HOECHSTENS_S), clampf(takt_mal, 1.0, 1.5))

func _in_reichweite(o: Vector3) -> bool:
	var weit := float(Ohrwurm.zahlen(Spiel.bal)["gegenmelodie"]["reichweite_m"])
	for k in orte.size():
		if orte[k].distance_to(o) < weit:
			return true
	return false

static func wahl_von(wer: int) -> String:
	return Kaeufe.gewaehlt(Spiel.bal, Spiel.stand, Spiel.profil_von(wer), "gegenmelodie")

## Reihenfolge der Spieler fürs Solo, bei allen gleich
func platz(wer: int) -> int:
	var alle := welt.spieler.keys()
	alle.sort()
	return maxi(0, alle.find(wer))

func hat_solo(wer: int) -> bool:
	return wahl_von(wer) == "solo" and Ohrwurm.hat_solo(Spiel.bal, Spiel.stand.spielzeit, platz(wer), welt.spieler.size())

func _buchen(wer: int, sekunden: float, takt_mal: float) -> void:
	arbeit_s += sekunden
	var arbeit := Spiel.wert("loesekraft") * float(Spiel.bal.roh["rechenmodell"]["loese_je_kraft"]) * sekunden * takt_mal
	match wahl_von(wer):
		"solo":
			arbeit *= Ohrwurm.solo_mal(Spiel.bal, Spiel.stand.spielzeit, platz(wer), welt.spieler.size())
		"duett":
			var spaeter := float(Ohrwurm.zahlen(Spiel.bal)["duett"]["nach_schlaegen"]) * Klang.takt.schlag_s()
			_duett.append([Spiel.stand.spielzeit + spaeter, Ohrwurm.duett_arbeit(Spiel.bal, arbeit)])
	_verteilen(arbeit, _beruehrt(), -1)

func _verteilen(arbeit: float, dran: PackedInt32Array, ausser: int) -> void:
	var offen := func(k: int) -> float: return (1.0 - waben.liste[k].arbeit) * waben.noetig()
	var teile := Ohrwurm.verteilen(arbeit, dran, waben.naechste(hinterteil(), ausser), offen)
	var kraft := Spiel.wert("loesekraft")
	for k: int in teile:
		waben.arbeiten(k, teile[k], kraft, hinterteil())

## Zweite Stimme: dieselbe Arbeit, leiser, an einer anderen Wabe
func _zweite_stimmen() -> void:
	while not _duett.is_empty() and Spiel.stand.spielzeit >= float(_duett[0][0]):
		var a: Array = _duett.pop_front()
		var dran := _beruehrt()
		var andere := waben.naechste(hinterteil(), dran[0] if not dran.is_empty() else waben.naechste(hinterteil()))
		if andere < 0:
			andere = waben.naechste(hinterteil())
		if andere >= 0:
			_verteilen(a[1], PackedInt32Array([andere]), -1)
			_zweite_stimme.rpc(andere)

@rpc("authority", "call_local", "unreliable")
func _zweite_stimme(k: int) -> void:
	if k >= 0 and k < waben.liste.size():
		waben.leuchten(k, 0.7)

func gekurbelt() -> bool:
	return not _kurbler.is_empty()

## Alle, die gerade kurbeln: Es gilt die Mitte ihrer Ziele.
func lenkziel() -> Vector3:
	var summe := Vector3.ZERO
	for a: Array in _kurbler.values():
		summe += a[0]
	return summe / _kurbler.size() if not _kurbler.is_empty() else Vector3.INF

## Zeigen die Ziele weit auseinander?
func uneins() -> bool:
	for a: Array in _kurbler.values():
		if (a[0] as Vector3).distance_to(lenkziel()) > 4.0:
			return true
	return false

@rpc("authority", "call_remote", "reliable")
func waben_stand(ks: PackedInt32Array, werte: PackedFloat32Array) -> void:
	waben.stand_setzen(ks, werte)

@rpc("authority", "call_remote", "unreliable")
func _zurechtruecken(a: Array) -> void:
	var neu := Wurmgang.new(Ohrwurm.zahlen(Spiel.bal)["wurm"])
	neu.auspacken(a)
	var weg := wrapf(neu.lage - gang.lage, -Wurmgang.laenge() * 0.5, Wurmgang.laenge() * 0.5)
	if absf(weg) > 3.0:
		gang.auspacken(a)
		return
	gang.lage = fposmod(gang.lage + weg * 0.35, Wurmgang.laenge())
	for k in gang.glieder:
		gang.seite[k] = lerpf(gang.seite[k], neu.seite[k], 0.35)
		gang.hoch[k] = lerpf(gang.hoch[k], neu.hoch[k], 0.35)

# ---------- Phasen ----------

func _phase_pruefen() -> void:
	var p := Ohrwurm.phase(Spiel.bal, Spiel.stand.anteil(Spiel.bal))
	if p > phase and Spiel.bin_gastgeber() and welt.schichtwelt.ruhig():
		_auftritt.rpc(p)

@rpc("authority", "call_local", "reliable")
func _auftritt(p: int) -> void:
	phase = clampi(p, 1, 4)
	auftritt = AUFTRITT_S
	_phase_zeigen()
	Klang.spiele("wurm_stolz", kopf())
	Klang.wurm.neues()
	welt.hinweis.emit(["", "", "Der Ohrwurm hat ein Tamburin gefunden.", "Der Ohrwurm hat jetzt eine Trompete. Oje.", "Der Ohrwurm hat jetzt eine ganze Band. Und eine Jacke."][phase])
	for k in 3:
		welt.effekte.zeigen("konfetti", kopf() + Vector3(randf_range(-2, 2), 3.0, randf_range(-2, 2)))

func _phase_zeigen() -> void:
	figur.phase_setzen(phase)
	gang.schwung = 2.0 if phase >= 4 else 1.0
	Klang.wurm.phase(phase - 1)
	if phase >= 4 and _lichter.is_empty():
		for k in 2:
			_scheinwerfer_dazu(k)

## In der vierten Phase hat er eigene Scheinwerfer, sie laufen ihm nach.
func _scheinwerfer_dazu(k: int) -> void:
	var l := SpotLight3D.new()
	l.light_color = [Color("ff8fd8"), Color("8fd0ff")][k]
	l.light_energy = 9.0
	l.spot_range = 26.0
	l.spot_angle = 13.0
	l.spot_attenuation = 0.6
	add_child(l)
	_lichter.append(l)
	var m := MeshInstance3D.new()
	m.mesh = RockoPlatzhalter.rolle(0.25, 3.0, 1.0, 24)
	(m.mesh as CylinderMesh).cap_top = false
	(m.mesh as CylinderMesh).cap_bottom = false
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	s.cull_mode = BaseMaterial3D.CULL_DISABLED
	s.albedo_color = Color(l.light_color, 0.035)
	m.material_override = s
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	_kegel.append(m)

func _lichter_fuehren() -> void:
	for k in _lichter.size():
		var a := _uhr * 0.22 + k * PI
		var von := Vector3(sin(a) * 12.0, -welt.schichtwelt.thema.tiefe + 15.0, cos(a) * 12.0)
		var zu := kopf() if k == 0 else orte[7]
		_lichter[k].position = von
		_lichter[k].look_at(zu + Vector3(0.01, 0, 0))
		var weit := von.distance_to(zu)
		_kegel[k].transform = Transform3D(Basis(Quaternion(Vector3.DOWN, (zu - von).normalized())).scaled_local(Vector3(1, weit, 1)), (von + zu) * 0.5)

# ---------- Sein Lied ----------

func _ton(stelle: int, zurueck: bool) -> void:
	if not is_inside_tree() or schleife.fertig():
		return
	figur.singt(0.55 if zurueck else 1.0)
	for k in gestreift:
		waben.leuchten(k, 1.0)
	waben.alle_leuchten(stelle, ereignisse.glanz())
	if not zurueck:
		noten.fliegt(stelle)
	if stelle == 7 and not zurueck and phase >= 3 and not gekurbelt():
		_blasen()

## Trompete am Ende der Zeile: Was davor lose liegt, fliegt weit in seine Blickrichtung.
func _blasen() -> void:
	figur.blaest()
	var hin := ((orte[0] - orte[2]) * Vector3(1, 0, 1)).normalized()
	var o := kopf() + hin * 2.0 + Vector3.DOWN * 1.0
	for i in welt.fusselfeld.im_kegel(o, hin, 7.0, 0.55):
		welt.fusselfeld.zupfen(i, hin * randf_range(5.0, 9.0) + Vector3.UP * randf_range(1.5, 4.0))
	welt.effekte.zeigen("staub", o + hin * 2.0)

## Tamburin: Bei jedem zweiten Schlag klatscht das Hinterteil auf.
func _rummst() -> void:
	figur.rasselt()
	var o := hinterteil()
	if gang.hoch[gang.glieder - 1] > 1.5:
		return
	gang.hoch[gang.glieder - 1] += 0.35
	for i in welt.fusselfeld.im_kegel(o + Vector3.DOWN * 1.2, Vector3.UP, RUMMS_M, -1.0):
		welt.fusselfeld.zupfen(i, Vector3(randf_range(-1, 1), randf_range(1.6, 3.2), randf_range(-1, 1)))
	welt.effekte.zeigen("staub", o + Vector3.DOWN * 1.5)

# ---------- Jedes Bild ----------

var _alter_schlag := 0

func _process(dt: float) -> void:
	_uhr += dt
	auftritt = maxf(0.0, auftritt - dt)
	for wer: int in _kurbler.keys():
		_kurbler[wer][1] -= dt
		if _kurbler[wer][1] <= 0.0 or not welt.spieler.has(wer):
			_kurbler.erase(wer)
	var vorher := orte.duplicate()
	if schleife.fuehrt():
		pass # dort bewegt ihn die Schleife
	elif not Spiel.stand.unten_offen():
		var ziel := lenkziel()
		if ziel != Vector3.INF:
			ziel.y = maxf(0.0, ziel.y - welt.gelaende.hoehe(ziel.x, ziel.z) - Wurmgang.dicke(gang.glieder - 1))
		gang.schritt(dt, ziel, ereignisse.liegt_still())
	gestreift = _beruehrt() if gekurbelt() else PackedInt32Array()
	_glieder_legen(dt)
	_mitnehmen(vorher)
	_klingen(dt)
	_gesicht(dt)
	if phase >= 4:
		_lichter_fuehren()
	var nr := floori(Klang.takt.klingt()) if Klang.takt.laeuft() else 0
	if nr != _alter_schlag:
		_alter_schlag = nr
		figur.puls_takt = 1.0
		if phase >= 2 and nr % 2 == 0 and not gekurbelt() and not ereignisse.liegt_still() and not schleife.fuehrt():
			_rummst()
	figur.puls_takt = maxf(0.0, figur.puls_takt - dt * 3.0)
	_nacht_schritt(dt)
	if gestreift.size() > 0:
		_kratz -= dt
		if _kratz <= 0.0:
			_kratz = 0.14
			var k := gestreift[randi() % gestreift.size()]
			welt.effekte.zeigen("wabenstaub", waben.ort(k) + waben.normale(k) * 0.4)
			waben.zieht_an(k, hinterteil())
	if not Spiel.bin_gastgeber() or Spiel.stand.unten_offen():
		return
	_zweite_stimmen()
	_phase_pruefen()
	_zurecht += dt
	if Netz.verbunden and _zurecht > ZURECHT_S and not schleife.fuehrt():
		_zurecht = 0.0
		_zurechtruecken.rpc(gang.packen())

## Wer auf ihm steht, fährt mit.
func _mitnehmen(vorher: PackedVector3Array) -> void:
	var ich := welt.ich
	if ich == null or not ich.am_boden or not ich.im_nabel() or ich.sitzt:
		return
	var k := glied_unter(ich.ort)
	if k >= 0:
		var weg := orte[k] - vorher[k]
		if weg.length() < 1.0:
			ich.ort += Vector3(weg.x, maxf(0.0, weg.y), weg.z)

func _klingen(_dt: float) -> void:
	var ich := welt.ich
	if ich == null:
		return
	var da := ich.im_nabel() and not beleidigt() and not Spiel.stand.unten_offen() and not schleife.stumm() and not ereignisse.liegt_still()
	Klang.wurm.singe(da)
	Klang.wurm.ort = kopf()
	Klang.wurm.kurbeln(gekurbelt())
	Klang.wurm.arbeitet = ich.saugen.an or gekurbelt()
	var nah := 1.0 - smoothstep(5.0, 26.0, ich.ort.distance_to(hinterteil())) if ich.im_nabel() else 0.0
	var rueck := gekurbelt() and gang.tempo < -0.4
	Klang.schleife("wurm_piept", 0.45 * nah if rueck else 0.0)
	Klang.schleife("borsten", 0.7 * nah if gestreift.size() > 0 else 0.0)
	Klang.schleife("wurm_kriecht", 0.35 * nah if absf(gang.tempo) > 0.4 else 0.0, 0.8 + 0.1 * absf(gang.tempo))
	Klang.schleife("wabe_summt", 0.22 if ich.im_nabel() and waben.naechste(ich.ort) >= 0 and waben.ort(waben.naechste(ich.ort)).distance_to(ich.ort) < 6.0 else 0.0)

## Während der Ohrwurmkur summen alle etwas anderes.
func beleidigt() -> bool:
	return Spiel.frei("ohrwurmkur") and welt.kitzel.lacht()

func _gesicht(dt: float) -> void:
	figur.blick_auf = welt.ich.auge() if welt.ich else Vector3.INF
	var m := schleife.miene()
	if m == "" and beleidigt():
		m = "beleidigt"
	if m == "":
		m = ereignisse.miene()
	if m == "":
		if auftritt > 0.0:
			m = "stolz"
		elif gekurbelt():
			m = "schielen"
			_muede += dt
			if fmod(_muede, 19.0) > 17.6: # nur ganz kurz, dann schüttelt er sich
				m = "muede"
		else:
			m = "singen"
	figur.miene = m

## Hinter jeder freien Stelle wird es Nacht: Bernstein wird zu Blau, gemalte Sterne leuchten auf.
func _nacht_schritt(dt: float) -> void:
	var frei := 1.0
	if waben.liste.size() > 0:
		var n := 0.0
		for b in waben.liste:
			n += b.rest / waben.voll
		frei = 1.0 - n / waben.liste.size()
	_nacht = lerpf(_nacht, smoothstep(0.03, 0.62, frei) if _nacht > 0.0 or dt > 0.0 else 0.0, 1.0 - exp(-dt * 0.8))
	for name: String in ["rillen_boden", "klangwabe", "klangnote", "saeule"]:
		(Look.material(name) as ShaderMaterial).set_shader_parameter("nacht", _nacht)
	(Look.material("rillen_boden") as ShaderMaterial).set_shader_parameter("nadel", Vector3(kopf().x, kopf().z, 1.0))
	(Look.material("rillen_boden") as ShaderMaterial).set_shader_parameter("takt", figur.puls_takt)

func _exit_tree() -> void:
	for n: String in ["kurbel", "wurm_piept", "borsten", "wurm_kriecht", "wabe_summt"]:
		Klang.schleife(n, 0.0)
	Klang.wurm.singe(false)
	Klang.wurm.kurbeln(false)
