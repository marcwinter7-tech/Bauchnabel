class_name Stuerme
extends Node3D
## Alle Wirbelstürme einer Schicht: fliegen als Glas, wandern zum Blick des Werfers, lösen Festes, tragen Loses in einer Spirale
## und verbeugen sich über dem Trichter. Wer hineinläuft, fährt mit. Arbeit und Trichter bucht der Gastgeber.

const HOECHSTENS := 4                 # so viele Würfe zugleich, bei Zwillingen je zwei halbe
const TRAEGT := 150                   # so viele Teile hebt ein Sturm
const HOCH := 8.5
const RUESSEL_HOCH := 34.0
const TAKT_S := 0.2
const BEUGT_S := 1.5
const RUNDEN_S := 3.2                 # so lange trägt er einen Spieler herum
const FLUG := 17.0
const BAUTEN := ["wirbelglas", "schatztornado", "haarhurrikan"]

class Sturm:
	var nr := 0
	var wer := 0
	var ort := Vector3.ZERO           # Fuß
	var ziel := Vector3.ZERO
	var v := Vector3.ZERO
	var uhr := 0.0
	var lebt := 10.0
	var r := 4.0
	var hoch := HOCH
	var arbeit := 0.0                 # was noch zu verteilen ist, nur beim Gastgeber
	var arbeit_ganz := 0.0
	var kraft := 0.0
	var bau := "wirbelglas"           # aus welchem Glas er kam, siehe BAUTEN
	var feuer: Feuerwirbel
	var tempo := 6.0
	var zwilling: Sturm
	var bild: MeshInstance3D
	var ton: AudioStreamPlayer3D
	var beugt := -1.0
	var trichter := -1
	var pause := 0.0                  # nach einer Verbeugung
	var teile := PackedInt64Array()
	var dreh := 1.0

class Glas:
	var bild: Node3D
	var von := Vector3.ZERO
	var nach := Vector3.ZERO
	var uhr := 0.0
	var dauer := 0.5
	var daten: Array

var welt: Welt
var liste: Array[Sturm] = []
var geschuettet := 0.0                # Fusseln, die Stürme direkt in den Trichter gebracht haben
var _glaeser: Array[Glas] = []
var _takt := 0.0
var _nummer := 0
var _reitet: Sturm                    # in diesem Sturm steckt der eigene Spieler
var _reit_uhr := 0.0
var _reit_wo := 0.0
var _reit_pause := 0.0
static var _stoff: ShaderMaterial

func aufbauen(w: Welt) -> void:
	welt = w

func _zahlen() -> Dictionary:
	return Urnest.zahlen(Spiel.bal)["wirbel"]

## Wohin schaut dieser Spieler? Der erste Punkt am Boden, höchstens so weit weg.
func blickziel(s: Spieler, weit: float) -> Vector3:
	var p := s.auge()
	var b := s.blick()
	for k in int(weit / 0.5):
		var q := p + b * 0.5
		if Vector2(q.x, q.z).length() > Gelaende.WAND - 1.5 or q.y < welt.gelaende.hoehe(q.x, q.z):
			break
		p = q
		for t in welt.schichtwelt.trichter.liste: # wer auf den Trichter schaut, meint ihn und nicht die Wand dahinter
			if Vector2(t.x - p.x, t.z - p.z).length() < 1.5 and absf(p.y - t.y + 1.0) < 2.2:
				return Vector3(t.x, welt.gelaende.hoehe(t.x, t.z), t.z)
	p.y = welt.gelaende.hoehe(p.x, p.z)
	return p

# ---------- Werfen ----------

func werfen(von: Vector3, nach: Vector3, arbeit: float, kraft: float, art: String, bau: String) -> void:
	_geworfen.rpc(von, nach, arbeit, kraft, art, bau)

@rpc("any_peer", "call_local", "reliable")
func _geworfen(von: Vector3, nach: Vector3, arbeit: float, kraft: float, art: String, bau: String) -> void:
	if bau not in BAUTEN or not von.is_finite() or not nach.is_finite() or not is_finite(arbeit) or not is_finite(kraft):
		return
	var wer := welt._absender()
	kraft = clampf(kraft, 0.0, Spiel.wert("loesekraft") * 8.0)
	arbeit = clampf(arbeit, 0.0, kraft * float(_zahlen()["arbeit_speicher_s"]))
	var g := Glas.new()
	g.bild = Modelle.laden(bau + "_fern")
	add_child(g.bild)
	g.von = von
	g.nach = nach
	g.dauer = clampf(von.distance_to(nach) / FLUG, 0.2, 1.1)
	g.daten = [wer, arbeit, kraft, art, bau]
	_glaeser.append(g)
	Klang.spiele("werfen", von)

func _glas_fliegt(g: Glas, dt: float) -> bool:
	g.uhr += dt
	var t := clampf(g.uhr / g.dauer, 0.0, 1.0)
	var p := g.von.lerp(g.nach, t) + Vector3.UP * sin(t * PI) * g.dauer * 1.6
	g.bild.position = p + Vector3.UP * welt.gelaende.versatz(p.x, p.z)
	g.bild.rotation += Vector3(9.0, 3.0, 0.0) * dt
	if t < 1.0:
		return true
	g.bild.queue_free()
	Klang.spiele("glas_bricht", g.nach)
	welt.effekte.zeigen("eisstaub", g.nach + Vector3.UP * 0.4)
	welt.effekte.zeigen("staub", g.nach + Vector3.UP * 0.6)
	_entstehen(g)
	return false

func _entstehen(g: Glas) -> void:
	var wuerfe: Dictionary = {}
	for s in liste:
		wuerfe[s.nr] = true
	if wuerfe.size() >= HOECHSTENS:
		var alt: int = (wuerfe.keys() as Array).min()
		for s in liste:
			if s.nr == alt:
				s.uhr = maxf(s.uhr, s.lebt - 0.6)
	_nummer += 1
	var z := Urnest.zahlen(Spiel.bal)
	var zwei: bool = g.daten[3] == "zwillingssturm"
	var ruessel: bool = g.daten[3] == "riesenruessel"
	var neu: Array[Sturm] = []
	for k in (2 if zwei else 1):
		var s := Sturm.new()
		s.nr = _nummer
		s.wer = g.daten[0]
		s.arbeit = float(g.daten[1]) / (2.0 if zwei else 1.0)
		s.arbeit_ganz = s.arbeit
		s.kraft = float(g.daten[2]) / (2.0 if zwei else 1.0)
		s.bau = g.daten[4]
		s.tempo = float(z["wirbel"]["tempo_m_s"])
		s.r = float(z["zwilling"]["radius_m"] if zwei else (z["ruessel"]["radius_m"] if ruessel else z["wirbel"]["radius_m"]))
		s.lebt = float(z["ruessel"]["lebt_s"] if ruessel else z["wirbel"]["lebt_s"])
		if s.bau == "haarhurrikan": # so viel breiter, langlebiger und gemächlicher als ein gewöhnlicher Sturm
			var h: Dictionary = Haarspray.zahlen(Spiel.bal)["umbau"]
			s.r *= float(h["radius_m"]) / float(z["wirbel"]["radius_m"])
			s.lebt *= float(h["lebt_s"]) / float(z["wirbel"]["lebt_s"])
			s.tempo = float(h["tempo_m_s"])
		s.hoch = RUESSEL_HOCH if ruessel else HOCH * (0.8 if zwei else 1.0)
		s.dreh = -1.0 if k == 1 else 1.0
		s.ort = g.nach + (Vector3(1.6, 0, 0) * (1.0 if k == 0 else -1.0) if zwei else Vector3.ZERO)
		s.ziel = g.nach
		s.bild = _bild(s)
		add_child(s.bild)
		if s.bau == "haarhurrikan":
			s.bild.set_instance_shader_parameter("feuer", 1.0)
			s.feuer = Feuerwirbel.new()
			add_child(s.feuer)
			s.feuer.aufbauen(s.r, minf(s.hoch, HOCH), s.dreh)
		liste.append(s)
		neu.append(s)
	if zwei:
		neu[0].zwilling = neu[1]
		neu[1].zwilling = neu[0]
	if welt.ich.ort.distance_to(g.nach) < 9.0:
		welt.ich.wackeln(0.4)

func _bild(s: Sturm) -> MeshInstance3D:
	if _stoff == null:
		_stoff = ShaderMaterial.new()
		_stoff.shader = load("res://src/welt/wirbel.gdshader")
		_stoff.set_shader_parameter("rausch", load("res://assets/texturen/rausch3d.res"))
		_stoff.render_priority = 2
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	q.subdivide_depth = 24
	q.subdivide_width = 2
	m.mesh = q
	m.material_override = _stoff
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.custom_aabb = AABB(Vector3(-2, -0.6, -2), Vector3(4, 2.0, 4))
	m.scale = Vector3(s.r, s.hoch, s.r)
	m.set_instance_shader_parameter("zufall", fmod(s.nr * 0.618 + (0.3 if s.dreh < 0.0 else 0.0), 1.0))
	m.set_instance_shader_parameter("kraft", 0.0)
	return m

# ---------- Lenken ----------

func eigener(wer: int) -> Sturm:
	for k in range(liste.size() - 1, -1, -1):
		if liste[k].wer == wer:
			return liste[k]
	return null

func lenken(s: Spieler) -> void:
	var st := eigener(s.id)
	if st:
		_lenkt.rpc(blickziel(s, 26.0))

@rpc("any_peer", "call_local", "unreliable_ordered")
func _lenkt(ziel: Vector3) -> void:
	if not ziel.is_finite():
		return
	var st := eigener(welt._absender())
	if st:
		st.ziel = ziel
		if st.zwilling:
			st.zwilling.ziel = ziel

func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	for k in range(_glaeser.size() - 1, -1, -1):
		if not _glas_fliegt(_glaeser[k], dt):
			_glaeser.remove_at(k)
	_takt -= dt
	var arbeiten := _takt <= 0.0
	if arbeiten:
		_takt = TAKT_S
	var laut := 0.0
	for k in range(liste.size() - 1, -1, -1):
		var s := liste[k]
		_wandern(s, dt)
		_tragen(s, dt, arbeiten)
		if arbeiten and Spiel.bin_gastgeber():
			_loesen(s)
			if s.bau == "schatztornado":
				_sortieren(s)
		_zeigen(s)
		laut = maxf(laut, clampf(1.2 - welt.ich.ort.distance_to(s.ort) / 26.0, 0.0, 1.0) * _staerke(s))
		if s.uhr >= s.lebt and s.beugt < 0.0:
			_vergehen(s)
			liste.remove_at(k)
	Klang.schleife("wirbel", laut * 0.9, 1.0)
	_mitfahren(dt)

func _staerke(s: Sturm) -> float:
	return smoothstep(0.0, 0.7, s.uhr) * smoothstep(0.0, 0.8, s.lebt - s.uhr)

func _wandern(s: Sturm, dt: float) -> void:
	s.uhr += dt
	s.pause -= dt
	if s.beugt >= 0.0:
		s.beugt += dt
		if s.beugt > BEUGT_S:
			s.beugt = -1.0
			s.pause = 2.0
			s.trichter = -1
		return
	var z := Urnest.zahlen(Spiel.bal)
	var tempo := s.tempo
	var geritten := _reiter(s)
	if geritten != null and Spiel.frei("sturmritt"):
		tempo = float(z["sturmritt"]["tempo_m_s"])
	var hin := (s.ziel - s.ort) * Vector3(1, 0, 1)
	var soll := hin.limit_length(1.0) * tempo
	if s.feuer and geritten == null and s.pause <= 0.0:
		var takt := Klang.takt
		soll = Feuerwirbel.walzer(s.uhr, takt.schlag_s() if takt.laeuft() else Feuerwirbel.SCHRITT_S, hin.limit_length(1.0), tempo, s.dreh)
	if s.zwilling and is_instance_valid(s.zwilling.bild) and s.zwilling in liste: # sie umkreisen einander und stoßen kichernd zusammen
		var ab := (s.ort - s.zwilling.ort) * Vector3(1, 0, 1)
		var weit := maxf(ab.length(), 0.1)
		soll += ab / weit * (3.4 - weit) * 1.6 + Vector3(-ab.z, 0, ab.x) / weit * 4.0
		if weit < 1.2 and s.dreh > 0.0 and randf() < dt * 6.0:
			Klang.spiele("milbe_kichert", s.ort + Vector3.UP * 3.0, 0.55, 0.7)
	elif s.feuer == null:
		soll += Vector3(sin(s.uhr * 2.3), 0, cos(s.uhr * 1.9)) * 0.9
	s.v = s.v.lerp(soll, 1.0 - exp(-dt * 2.6))
	var neu := s.ort + s.v * dt
	var q := Vector2(neu.x, neu.z).limit_length(Gelaende.WAND - 2.0)
	neu.x = q.x
	neu.z = q.y
	var nest := welt.schichtwelt.nest
	if nest and nest.akt < Urnest.KLEIN: # um ihn herum, dicht am Fell
		neu = welt._raus(neu, nest.figur.ort.x, nest.figur.ort.z, nest.figur.radius() + s.r * 0.25)
	neu.y = lerpf(s.ort.y, welt.gelaende.hoehe(neu.x, neu.z), 1.0 - exp(-dt * 7.0))
	s.ort = neu
	if s.pause <= 0.0 and s.teile.size() >= 8 and Spiel.bin_gastgeber():
		for k in welt.schichtwelt.trichter.liste.size():
			var t := welt.schichtwelt.trichter.liste[k]
			if Vector2(t.x - neu.x, t.z - neu.z).length() < s.r * 0.5 + 1.6:
				_verbeugen(s, k)
				break

func _reiter(s: Sturm) -> Spieler:
	return welt.ich if _reitet == s else null

func _zeigen(s: Sturm) -> void:
	s.bild.position = s.ort + Vector3.UP * (welt.gelaende.versatz(s.ort.x, s.ort.z) + 0.5 * 0.0)
	s.bild.set_instance_shader_parameter("kraft", _staerke(s))
	if s.feuer:
		s.feuer.position = s.bild.position
		s.feuer.zeigen(s.uhr, _staerke(s))
	var b := sin(clampf(s.beugt / BEUGT_S, 0.0, 1.0) * PI) if s.beugt >= 0.0 else 0.0
	s.bild.set_instance_shader_parameter("beugt", b)
	if s.beugt >= 0.0 and s.trichter >= 0 and s.trichter < welt.schichtwelt.trichter.liste.size():
		var t := welt.schichtwelt.trichter.liste[s.trichter]
		var hin := Vector3(t.x - s.ort.x, 0, t.z - s.ort.z)
		s.bild.set_instance_shader_parameter("wohin", hin.normalized() if hin.length() > 0.2 else Vector3.BACK)

# ---------- Loses hebt ab ----------

func _tragen(s: Sturm, dt: float, suchen: bool) -> void:
	var feld := welt.fusselfeld
	var kraft := _staerke(s)
	if suchen and kraft > 0.3:
		_heben(s)
	var oben := minf(s.hoch, HOCH) * 0.85
	var n := 0
	var noch := PackedInt64Array()
	for k in s.teile:
		var i: int = feld._nach_schl.get(k, -1)
		if i < 0 or feld._z[i] != Fusselfeld.Z.ROLLT:
			continue
		var p := feld._ort[i]
		var d := Vector3(p.x - s.ort.x, 0, p.z - s.ort.z)
		var u := clampf((p.y - s.ort.y) / oben, 0.0, 1.0)
		if d.length() > s.r * 1.9 or kraft < 0.15:
			continue
		noch.append(k)
		n += 1
		var weit := s.r * (0.22 + 0.62 * u) * (0.75 + 0.5 * fmod(k * 0.618, 1.0))
		var aus := d.normalized() if d.length() > 0.05 else Vector3.RIGHT
		var rund := Vector3(-aus.z, 0, aus.x) * s.dreh
		var soll := rund * (6.0 + 3.0 * u) + aus * (weit - d.length()) * 5.0 + s.v
		soll.y = (oben * (0.25 + 0.7 * fmod(k * 0.377, 1.0)) - (p.y - s.ort.y)) * 2.2 + sin(s.uhr * 3.0 + k) * 1.5
		feld._tempo[i] = feld._tempo[i].lerp(soll, 1.0 - exp(-dt * 7.0)) + Vector3.UP * Fusselfeld.SCHWERKRAFT * dt
		feld._uhr[i] = 0.0
	s.teile = noch

## Was in seinem Fuß liegt, hebt ab. Aus der Masse holt er selbst nur wenig, dafür ist der Sauger da.
func _heben(s: Sturm) -> void:
	var feld := welt.fusselfeld
	var frei := TRAEGT - s.teile.size()
	if frei <= 0:
		return
	var da: Dictionary = {}
	for k in s.teile:
		da[k] = true
	for i in feld.im_kegel(s.ort + Vector3.UP, Vector3.UP, s.r * 0.8, -1.0):
		if feld._z[i] == Fusselfeld.Z.DECKE:
			feld.zupfen(i, Vector3.ONE * 0.4)
			continue
		if da.has(feld.kennung(i)):
			continue
		feld.zupfen(i, Vector3.UP * 3.0)
		s.teile.append(feld.kennung(i))
		frei -= 1
		if frei <= 0:
			return

## Der Gastgeber zieht aus der Schichtdecke ein paar Teile hoch, alle sehen dieselben.
@rpc("authority", "call_local", "reliable")
func _aufwirbeln(nr: int, zweiter: bool, kennungen: PackedInt64Array) -> void:
	var feld := welt.fusselfeld
	for s in liste:
		if s.nr != nr or (s.dreh < 0.0) != zweiter:
			continue
		for k in kennungen:
			var i: int = feld._nach_schl.get(k, -1)
			if i >= 0 and feld._z[i] == Fusselfeld.Z.DECKE:
				feld._wer_saugt = 0
				feld.decke.genommen(i)
				feld.losmachen(i, Vector3.UP * 4.0)
				s.teile.append(k)

# ---------- Festes lösen (nur Gastgeber) ----------

func _loesen(s: Sturm) -> void:
	var sw := welt.schichtwelt
	var feld := welt.fusselfeld
	if _staerke(s) < 0.4:
		return
	var ziele := sw.brocken.in_reichweite(s.ort, s.r)
	if not ziele.is_empty() and s.arbeit > 0.0:
		# Das Nächste zuerst, damit es wirklich abgeht
		var l := Array(ziele)
		l.sort_custom(func(a: int, b: int) -> bool: return sw.brocken.ort(a).distance_squared_to(s.ort) < sw.brocken.ort(b).distance_squared_to(s.ort))
		var n := mini(l.size(), 3)
		var jetzt := minf(s.arbeit, s.arbeit_ganz / (s.lebt * 0.55) * TAKT_S)
		s.arbeit -= jetzt
		for q in n:
			var k: int = l[q]
			sw.brocken.zieht_an(k, s.ort)
			var teil := jetzt / n * sw.brocken.werkzeug_mal(k, s.bau)
			sw.brocken.arbeiten(k, teil, maxf(s.kraft, teil / TAKT_S), s.ort)
			if s.feuer and sw.haarspray:
				sw.haarspray.feuer_springt(k)
	if s.teile.size() < TRAEGT / 2 and feld.lose < 700:
		var kennungen := PackedInt64Array()
		for i in feld.im_kegel(s.ort + Vector3.UP, Vector3.UP, s.r * 0.8, -1.0):
			if feld._z[i] == Fusselfeld.Z.DECKE:
				kennungen.append(feld.kennung(i))
				if kennungen.size() >= 4:
					break
		if not kennungen.is_empty():
			_aufwirbeln.rpc(s.nr, s.dreh < 0.0, kennungen)

## Schatztornado: Ein Fund in seiner Nähe schwebt nach innen und landet im Rucksack.
func _sortieren(s: Sturm) -> void:
	var f := welt.schichtwelt.funde
	if f.liegt == "" or Vector2(f.ort.x - s.ort.x, f.ort.z - s.ort.z).length() > s.r * 1.5:
		return
	if Vector2(f.ort.x - s.ort.x, f.ort.z - s.ort.z).length() < s.r * 0.5:
		welt.schichtwelt.fund_nehmen.rpc()
	else:
		_fund_zieht.rpc(s.ort)

@rpc("authority", "call_local", "unreliable_ordered")
func _fund_zieht(hin: Vector3) -> void:
	var f := welt.schichtwelt.funde
	var weg := (hin - f.ort) * Vector3(1, 0, 1)
	f.ort += weg.limit_length(1.6)
	f._hoch = maxf(f._hoch, 0.8)

# ---------- Über dem Trichter ----------

func _verbeugen(s: Sturm, trichter: int) -> void:
	var hinein := PackedInt64Array()
	var alle := s.teile.duplicate()
	var anteil := float(_zahlen()["direkt_anteil"])
	for k in alle.size():
		if fmod((k + 1) * anteil, 1.0) < anteil - 0.0001 or fmod((k + 1) * anteil, 1.0) == 0.0:
			hinein.append(alle[k])
	_verbeugt.rpc(s.nr, s.dreh < 0.0, trichter, alle, hinein, s.ort)

@rpc("authority", "call_local", "reliable")
func _verbeugt(nr: int, zweiter: bool, trichter: int, alle: PackedInt64Array, hinein: PackedInt64Array, ort: Vector3) -> void:
	var feld := welt.fusselfeld
	var tr := welt.schichtwelt.trichter
	if trichter >= tr.liste.size():
		return
	var t := tr.liste[trichter]
	var oben := Vector3(t.x, t.y, t.z)
	for s in liste:
		if s.nr == nr and (s.dreh < 0.0) == zweiter:
			s.beugt = 0.0
			s.trichter = trichter
			s.ort = ort
			s.teile.clear()
			s.lebt = maxf(s.lebt, s.uhr + BEUGT_S)
	Klang.spiele("wirbel_verbeugt", oben)
	var drin: Dictionary = {}
	for k in hinein:
		drin[k] = true
	var menge := 0.0
	var wert := 0.0
	for k in alle:
		var i: int = feld._nach_schl.get(k, -1)
		if i < 0 or not feld._z[i] in [Fusselfeld.Z.ROLLT, Fusselfeld.Z.LIEGT]:
			continue
		if drin.has(k):
			menge += feld._menge[i]
			wert += feld._wert[i]
			feld._entfernen(i)
			continue
		# der Rest regnet um den Trichter herum
		var a := fmod(k * 0.618, 1.0) * TAU
		var r := 2.6 + 2.6 * fmod(k * 0.377, 1.0)
		var hin := oben + Vector3(sin(a) * r, 0, cos(a) * r) - feld._ort[i]
		feld.zupfen(i, Vector3.ZERO)
		feld._tempo[i] = Vector3(hin.x, 0, hin.z) * 0.9 + Vector3.UP * 5.0
	if menge <= 0.0:
		return
	geschuettet += menge
	tr.getroffen(trichter, menge / Spiel.bal.flocke(welt.schichtwelt.thema.nr))
	if Spiel.bin_gastgeber():
		Spiel.treffer_melden(menge, wert, welt.schichtwelt.thema.nr)

func _vergehen(s: Sturm) -> void:
	welt.effekte.zeigen("staub", s.ort + Vector3.UP * 1.0)
	s.bild.queue_free()
	if s.feuer:
		s.feuer.queue_free()
	if s.zwilling:
		s.zwilling.zwilling = null
	if _reitet == s:
		_absetzen(true)

# ---------- Mitten hinein ----------

func reitet() -> bool:
	return _reitet != null

func _mitfahren(dt: float) -> void:
	var ich := welt.ich
	_reit_pause -= dt
	if _reitet == null:
		if _reit_pause > 0.0 or ich.gebunden or ich.sitzt or ich.gefuehrt.is_valid():
			return
		for s in liste:
			if _staerke(s) > 0.6 and s.beugt < 0.0 and Vector2(ich.ort.x - s.ort.x, ich.ort.z - s.ort.z).length() < s.r * 0.34 and absf(ich.ort.y - s.ort.y) < 3.0:
				_einsteigen(s)
				return
		return
	_reit_uhr += dt
	var s := _reitet
	_reit_wo += dt * TAU / (RUNDEN_S / 3.0) * s.dreh * (0.35 if Spiel.frei("sturmritt") else 1.0)
	var lenkt := Spiel.frei("sturmritt")
	var r := s.r * (0.18 if lenkt else 0.5)
	var hoch := minf(5.4, 1.0 + _reit_uhr * 2.4)
	ich.ort = ich.ort.lerp(s.ort + Vector3(sin(_reit_wo) * r, hoch, cos(_reit_wo) * r), 1.0 - exp(-dt * 7.0))
	ich.wackeln(0.08)
	if lenkt:
		ich.saugen.einholen(ich.ort, Spiel.wert("saug_reichweite") + 2.0, 1.0, dt)
		var vorn := Vector3(-sin(ich.gier), 0, -cos(ich.gier))
		var ziel := s.ort + vorn * (5.0 if ich.steuerung.laufen.y >= 0.0 else 0.0)
		_reit_melden -= dt
		if _reit_melden <= 0.0:
			_reit_melden = 0.1
			_ritt.rpc(s.nr, s.dreh < 0.0, ziel)
		if ich.steuerung.springen or ich.steuerung.benutzen_neu and _reit_uhr > 0.4:
			_absetzen(false)
	else:
		ich.gier = wrapf(ich.gier - dt * 1.4 * s.dreh, -PI, PI)
		if _reit_uhr > RUNDEN_S:
			_absetzen(true)

var _reit_melden := 0.0

@rpc("any_peer", "call_local", "unreliable_ordered")
func _ritt(nr: int, zweiter: bool, ziel: Vector3) -> void:
	for s in liste:
		if s.nr == nr and (s.dreh < 0.0) == zweiter and ziel.is_finite():
			s.ziel = ziel

func _einsteigen(s: Sturm) -> void:
	_reitet = s
	_reit_uhr = 0.0
	_reit_wo = atan2(welt.ich.ort.x - s.ort.x, welt.ich.ort.z - s.ort.z)
	welt.ich.sitzt = true
	welt.ich.kopfstoss(Vector3(0, 1.2, 0))
	Klang.spiele_flach("federsprung")
	if Spiel.frei("sturmritt"):
		welt.hinweis.emit("Sturmritt! Er fliegt, wohin du schaust. Leertaste: abspringen")

func _absetzen(sanft: bool) -> void:
	var s := _reitet
	_reitet = null
	_reit_pause = 2.5
	var ich := welt.ich
	if not ich.sitzt:
		return
	ich.sitzt = false
	ich._hoehe_weich = ich.ort.y
	var weg := (ich.ort - s.ort) * Vector3(1, 0, 1)
	ich.schleudern((weg.normalized() if weg.length() > 0.1 else Vector3.BACK) * (3.0 if sanft else 6.0) + Vector3.UP * (4.0 if sanft else 6.0))

func _exit_tree() -> void:
	Klang.schleife("wirbel", 0.0)
	Klang.schleife("glas_klappert", 0.0)
	if _reitet and welt and is_instance_valid(welt.ich):
		welt.ich.sitzt = false
