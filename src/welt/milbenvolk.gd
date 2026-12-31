class_name Milbenvolk
extends Node3D
## Das Milbenvolk: bis zu 300 Milben, die laufen, klopfen, tragen und Unsinn machen.
## Jeder Rechner lässt seine eigenen laufen. Über das Netz gehen nur Pfiffe, Ziele und die Zahl.
## Was sie schaffen, rechnet allein der Gastgeber nach der Formel (logik/milben.gd). Kein Bild hier verdient Geld.

const GEHT := 1.7
const RENNT := 4.2
const KLETTERT := 3.4
const ECHTE := 12                     # so viele Milben in der Nähe sind richtige Figuren
const ECHT_M := 6.0
const SCHOENE := 40                   # so viele der nächsten haben Augen und Fell, die Figuren mitgezählt
const TRUPPS := 4
const TRUPP_S := 22.0
const HAUS_ANTEIL := 0.6              # so viel ihrer Arbeit geht an ein verschüttetes Haus
const MUND := -10                     # Nummern der Trupps im Fusselfeld: -10, -11, ...
const FACH := 300                     # Plätze je Hut
const RASTER := 81
const RASTER_M := 0.5
const EINWOHNER := 24                 # so viele leben schon hier, bevor ihr pfeifen könnt
const HUETE := ["", "nuss", "erbse", "zylinder", "party", "gasmaske"]
const FELLE: Array[Color] = [Color(0.88, 0.72, 0.48), Color(0.80, 0.42, 0.22), Color(0.42, 0.24, 0.15), Color(0.86, 0.80, 0.70), Color(0.62, 0.30, 0.32), Color(0.30, 0.42, 0.44), Color(0.82, 0.56, 0.20), Color(0.50, 0.40, 0.48)]

enum T {BUMMELT, SCHAUT, HIN, ARBEITET, BRINGT, FOLGT, JUBELT, WINKT, TANZT, HAELT, KETTE, KUGELT, TRAEGT, INNEN, HANDELT, SOG}

const ANIM := {T.BUMMELT: "ruhe", T.SCHAUT: "kopfdrehen", T.ARBEITET: "klopfen", T.JUBELT: "jubeln", T.WINKT: "winken", T.TANZT: "tanzen", T.HAELT: "festhalten", T.KETTE: "tragen", T.KUGELT: "jubeln", T.TRAEGT: "tragen", T.HANDELT: "winken", T.SOG: "festhalten"}

class Milbe:
	var nr := 0
	var ort := Vector3.ZERO
	var gier := 0.0
	var wand := 0.0                   # 1 = klettert hoch, -1 = klettert herunter
	var tat := T.BUMMELT
	var uhr := 0.0
	var dauer := 2.0
	var ziel := Vector3.ZERO
	var trupp: Trupp
	var hut := 0
	var zufall := 0.0
	var gang := 0.0
	var laeuft := false
	var rennt := false
	var hoch := 0.0                   # Hüpfer
	var steigt := 0.0
	var bild: Node3D                  # richtige Figur, nur in der Nähe
	var warten := 0.0
	var platz := 0                    # wievielte in der Schlange
	var schirm := 0.0                 # so lange steht noch der Schirm
	var boden := 0.0                  # Bodenhöhe an boden_ort, vom letzten Schritt übrig
	var boden_ort := Vector2.INF
	var fach := -1                    # wo sie zuletzt gezeichnet wurde und wie sie dabei aussah
	var gezeigt := Transform3D()
	var gangart := Color()
	var nah := 0.0                    # 1 = schöne Fassung, 0 = einfache, dazwischen wird übergeblendet
	var soll_nah := false
	var deckung := 1.0

class Trupp:
	var ort := Vector3.INF
	var haus := -1                    # Nummer der Kruste, an der sie arbeiten
	var bis := 0.0
	var folgt := 0                    # Nummer des Spielers, dem sie nachlaufen
	func gilt() -> bool:
		return bis > 0.0 and ort != Vector3.INF

class Figur:
	var knoten: Node3D
	var ap: AnimationPlayer
	var von: Milbe
	var ohne_hut := false
	var schirm := false
	var klammer: Node3D
	var netze: Array[Node] = []
	var huete: Array[Node] = []

var welt: Welt
var liste: Array[Milbe] = []
var trupps: Array[Trupp] = []
var pfiffe: Dictionary = {}           # Spieler -> Trupp
var fest := false                     # Straßenfest: alle tanzen
var versteckt := false                # der Finger kommt
var klammern := false                 # Wäscheklammer auf der Nase
var huete_weg := false                # die Bö hat sie mitgenommen
var sturm := 0.0                      # Bruno seufzt: alle halten sich fest

var chor := Kitzelchor.new()
var kleine_muehle := Milbenmuehle.new()
var kinder := Milbenkinder.new()
var basar := Basarstand.new()
var ankunft := Stadtankunft.new()
var arche := Milbenarche.new()
var post := Flugpost.new()
var zuenfte := Zuenfte.new()
var sogmilbe := Sogmilbe.new()
var naehe := Milbennaehe.new()
var _schirme: MultiMesh
var _mm: Array[MultiMesh] = []
var _last: MultiMesh
var _ballons: MultiMesh               # Schicht 8: kleine Gasballons auf dem Weg zu den Platten
var _inhaber := PackedInt32Array()    # welche Milbe in welchem Fach steht
var _fuesse := PackedVector3Array()   # wo die Spieler stehen
var _figuren: Array[Figur] = []
var _sperren: Array = []
var _raster := PackedInt32Array()
var _welt_von: Schichtwelt
var _bild := 0
var _nah_uhr := 0.0
var _buch_uhr := 0.0
var _fress_uhr := 0.0
var _budget := 0.0                    # Fusseln, die noch als sichtbare Teile verschwinden dürfen
var _murmel_uhr := 3.0
var _abgleich := 0.0
var _huch := 0.0
var _feier := 0.0                     # so lange läutet noch der Feierabend
var _fest_orte: Array[Vector3] = []
var _schlangen: Dictionary = {}       # Spieler -> Trupp der Polonaise
var _traeger: Array[Milbe] = []

func _ready() -> void:
	zuenfte.volk = self
	sogmilbe.volk = self
	add_child(sogmilbe)
	for n: Node in [naehe, chor, kleine_muehle, kinder, basar, ankunft, arche, post, zuenfte]:
		n.set("welt", welt)
		add_child(n)
	for k in TRUPPS:
		trupps.append(Trupp.new())
	for h: String in HUETE:
		var m := _multi(_ohne_hut() if h == "" else Look.netz("milbe_fern", "Fern_" + h), Look.material("milbe"), FACH)
		_mm.append(m)
	_schirme = _multi(bunt(Look.netz("milbe", "Hut_schirm")), null, 300)
	_last = _multi(Look.netz("staubfluse", "FluseMittel0"), Look.material("fluse"), 80)
	var b := Modelle.laden("gasballon_welt")
	var bild := b.find_child("Ballon", true, false) as MeshInstance3D
	_ballons = _multi(_voller_ballon(bild.mesh), bild.get_active_material(0), 80)
	b.free()

## Der Ballon aus dem Modell, fest aufgeblasen und auf 1 m Höhe gebracht
static func _voller_ballon(quelle: Mesh) -> ArrayMesh:
	var a := quelle.surface_get_arrays(0)
	var punkte: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var am := quelle as ArrayMesh
	for k in am.get_blend_shape_count():
		if am.get_blend_shape_name(k) == &"voll":
			punkte = am.surface_get_blend_shape_arrays(0)[k][Mesh.ARRAY_VERTEX]
			a[Mesh.ARRAY_NORMAL] = am.surface_get_blend_shape_arrays(0)[k][Mesh.ARRAY_NORMAL]
	var hoch := 0.01
	for p in punkte:
		hoch = maxf(hoch, p.y)
	for i in punkte.size():
		punkte[i] /= hoch
	a[Mesh.ARRAY_VERTEX] = punkte
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

## Netz mit mehreren Stoffen fürs MultiMesh: jede Fläche behält ihren eigenen.
static func bunt(netz: Mesh) -> Mesh:
	var m := netz.duplicate() as Mesh
	for i in m.get_surface_count():
		var alt := netz.surface_get_material(i)
		m.surface_set_material(i, Look.stoff(alt.resource_name if alt else "Perlmutt"))
	return m

## Die Fernfassung gibt es nur mit Hut. Ohne Hut ist sie das, was zwei Fassungen gemeinsam haben.
static func _ohne_hut() -> Mesh:
	var a := Look.netz("milbe_fern", "Fern_nuss").surface_get_arrays(0)
	var auch: Dictionary = {}
	for p: Vector3 in Look.netz("milbe_fern", "Fern_zylinder").surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		auch[p.snappedf(0.001)] = true
	var punkte: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var alt: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var neu := PackedInt32Array()
	for i in range(0, alt.size(), 3):
		if auch.has(punkte[alt[i]].snappedf(0.001)) and auch.has(punkte[alt[i + 1]].snappedf(0.001)) and auch.has(punkte[alt[i + 2]].snappedf(0.001)):
			neu.append_array([alt[i], alt[i + 1], alt[i + 2]])
	a[Mesh.ARRAY_INDEX] = neu
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

func _multi(netz: Mesh, stoff: Material, n: int) -> MultiMesh:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_custom_data = true
	m.use_colors = true
	m.mesh = netz
	m.instance_count = n
	for k in n:                        # ohne das ist die Farbe 0, und mit ihr verschwinden Augen, Hutfarbe und Beinschwung
		m.set_instance_color(k, Color.WHITE)
	m.visible_instance_count = 0
	var i := MultiMeshInstance3D.new()
	i.multimesh = m
	i.material_override = stoff
	i.custom_aabb = AABB(Vector3(-25, -140, -25), Vector3(90, 160, 90))
	add_child(i)
	return m

# ---------- Wie viele ----------

func arbeitet() -> bool:
	return Spiel.stand.milben > 0.0

func stadt() -> Stadt:
	return welt.schichtwelt.stadt if welt.schichtwelt else null

func schlote() -> Schlote:
	return welt.schichtwelt.schlote if welt.schichtwelt else null

## Mit Gasmaske trauen sie sich an die Schlote und tragen Gas zu den Platten.
func mit_maske() -> bool:
	return schlote() != null and Spiel.frei("gasmasken")

func kruste() -> Kruste:
	return welt.schichtwelt.brocken as Kruste if welt.schichtwelt else null

func soll() -> int:
	if welt.schichtwelt == null or not welt.ich.im_nabel() or welt.ich.ort.y > Masse.rand - 40.0 and welt.ich.ort.y > _boden() + 45.0:
		return 0
	if welt.schichtwelt.zimmer and welt.schichtwelt.zimmer.auszug.laeuft(): # sie gehen leise, einer nach dem anderen
		return maxi(0, liste.size() - 2)
	var n := int(Spiel.stand.milben)
	if stadt():
		n = maxi(n, EINWOHNER + 2 * stadt().befreite())
	return mini(n, int(Milben.stadt(Spiel.bal)["gezeichnet_hoechstens"]))

func _boden() -> float:
	return welt.gelaende.hoehe(0, 0)

func _neue_welt() -> void:
	sogmilbe.haengt = null
	_welt_von = welt.schichtwelt
	for f in _figuren:
		f.von = null
		f.knoten.visible = false
	liste.clear()
	zuenfte.loesen()
	pfiffe.clear()
	fest = false
	versteckt = false
	klammern = false
	huete_weg = false
	_feier = 0.0
	_schlangen.clear()
	_traeger.clear()
	for t in trupps:
		t.bis = 0.0
	_raster.resize(0)
	if stadt() == null and schlote() == null:
		return
	while _figuren.size() < ECHTE:     # hinter dem Ladebild, sonst hakt es bei der ersten Begegnung
		_figur_bauen()
	_raster.resize(RASTER * RASTER)
	_raster.fill(-1)
	_sperren = stadt().sperren.duplicate() if stadt() else []
	if schlote():
		for o in schlote().muendung:
			_sperren.append([Vector3(o.x, _boden(), o.z), 2.7, 9.0])
	for t in welt.schichtwelt.trichter.liste:
		_sperren.append([Vector3(t.x, _boden(), t.z), 2.5, 3.0])
	for nr in _sperren.size():
		_ins_raster(nr)

func _ins_raster(nr: int) -> void:
	var o: Vector3 = _sperren[nr][0]
	var r: float = _sperren[nr][1]
	var ci := roundi((o.x + 20.0) / RASTER_M)
	var cj := roundi((o.z + 20.0) / RASTER_M)
	for j in range(maxi(0, cj - 6), mini(RASTER, cj + 7)):
		for i in range(maxi(0, ci - 6), mini(RASTER, ci + 7)):
			var hier := Vector2(i * RASTER_M - 20.0 - o.x, j * RASTER_M - 20.0 - o.z).length()
			if hier < r + 0.4:
				_raster[j * RASTER + i] = nr

## Etwas Neues steht auf dem Platz, die Milben gehen darum herum.
func sperre_dazu(o: Vector3, r: float, hoch: float) -> void:
	if not _raster.is_empty():
		_sperren.append([o, r, hoch])
		_ins_raster(_sperren.size() - 1)

func _anpassen() -> void:
	if welt.schichtwelt != _welt_von:
		_neue_welt()
	var n := soll()
	var erste := liste.is_empty()
	while liste.size() < n:
		var m := Milbe.new()
		m.nr = liste.size()
		m.zufall = fmod(m.nr * 0.618034, 1.0)
		m.ort = _heimat(m) if erste else _tuer()
		m.gier = randf() * TAU
		m.dauer = randf_range(0.3, 4.0)
		liste.append(m)
		if not erste:
			welt.effekte.zeigen("staub", m.ort)
			m.steigt = 2.5
	while liste.size() > n:
		var m: Milbe = liste.pop_back()
		_traeger.erase(m)
		_figur_weg(m)

## Am Anfang sitzen alle rund um den Brunnen und vor den hellen Häusern.
func _heimat(m: Milbe) -> Vector3:
	if stadt() and m.nr >= EINWOHNER:
		return _tuer()
	var a := m.nr * 2.39996
	var r := 3.2 + 4.8 * sqrt(fmod(m.nr * 0.37, 1.0)) if stadt() else 2.0 + 9.0 * sqrt(fmod(m.nr * 0.37, 1.0))
	return _auf(Vector3(sin(a) * r, 0, cos(a) * r))

func _tuer() -> Vector3:
	var s := stadt()
	if s:
		for k in 12:
			var nr := randi() % s.plan.size()
			if s.bauten[nr].licht > 0.9:
				return _auf(s.plan[nr][0] * Vector3(randf_range(-0.4, 0.4), 0, 1.7))
	return _heimat_zufall()

func _heimat_zufall() -> Vector3:
	var a := randf() * TAU
	var r := randf_range(3.6, 8.0)
	return _auf(Vector3(sin(a) * r, 0, cos(a) * r))

func _auf(p: Vector3) -> Vector3:
	var v := Vector2(p.x, p.z).limit_length(Masse.rand - 0.7)
	return Vector3(v.x, welt.gelaende.hoehe(v.x, v.y), v.y)

# ---------- Pfeife ----------

## Bei allen gerufen. art: 0 kurz (dorthin), 1 lang (mir nach), 2 Triller (Hüte hoch), 3 lang vorbei
@rpc("any_peer", "call_local", "reliable")
func pfiff(wer: int, art: int, ort: Vector3, haus: int) -> void:
	var s: Spieler = welt.spieler.get(wer)
	if s == null:
		return
	Klang.spiele(["pfiff_kurz", "pfiff_lang", "pfiff_triller", "pfiff_kurz"][art], s.auge())
	if art == 2:
		for m in liste:
			if m.ort.distance_to(s.ort) < 30.0:
				_wechsel(m, T.JUBELT, randf_range(1.0, 1.7))
				m.steigt = randf_range(2.0, 3.6)
				m.warten = randf_range(0.0, 0.25)
		Klang.spiele("chor_jubel", s.ort)
		return
	if not arbeitet() or fest or versteckt:
		return
	var t: Trupp = pfiffe.get(wer, Trupp.new())
	pfiffe[wer] = t
	t.ort = ort
	t.haus = haus
	t.folgt = wer if art == 1 else 0
	t.bis = float(Milben.stadt(Spiel.bal)["pfeife"]["ziel_gilt_s"])
	if art == 3: # der lange Pfiff ist vorbei, sie bleiben dran, bis man anderswohin zeigt
		t.folgt = wer
		return
	for m in liste: # erst schauen alle her, dann laufen sie los
		m.trupp = null
		_wechsel(m, T.SCHAUT, randf_range(0.3, 0.6) + m.ort.distance_to(s.ort) * 0.012)
		m.ziel = s.ort
		m.warten = randf_range(0.0, 0.16)
	get_tree().create_timer(0.28, false).timeout.connect(func() -> void: Klang.spiele("chor_antwort", s.ort + s.blick() * 4.0))

## Bei allen gerufen: Fünf Milben tragen eine Sprengladung von hier nach dort.
@rpc("any_peer", "call_local", "reliable")
func mineure_los(von: Vector3, nach: Vector3) -> void:
	if not von.is_finite() or not nach.is_finite() or not Umbau.hat(Spiel.stand, "milben_mineure") or von.distance_to(nach) > Mineure.WEITE * 1.6:
		return
	var t := Mineurtrupp.new()
	t.welt = welt
	add_child(t)
	t.los(von, nach)

func _pfiff_von(p: Vector3) -> Trupp:
	var best: Trupp = null
	for t: Trupp in pfiffe.values():
		if t.gilt() and (best == null or t.ort.distance_to(p) < best.ort.distance_to(p)):
			best = t
	return best

# ---------- Der Gastgeber verteilt die Arbeit ----------

func _planen(dt: float) -> void:
	for k in TRUPPS:
		var t := trupps[k]
		t.bis -= dt
		var kr := kruste()
		if t.bis > 0.0 and not (t.haus >= 0 and kr and kr.liste[t.haus].rest <= 0.0):
			continue
		t.haus = _haus_suchen(k) if kr and k < 3 else -1
		t.ort = kr.ort(t.haus) if t.haus >= 0 else _platte_suchen() if mit_maske() and k < 3 else _loses_suchen(k == 3 and zuenfte.traeger())
		t.bis = TRUPP_S * randf_range(0.7, 1.3)
		if k == 1 and Spiel.frei("zunft_graeber"):
			t.bis *= 0.4
		elif k == 3 and zuenfte.traeger(): # eine Kette soll eine Weile stehen
			t.bis *= 1.8
		_trupp.rpc(k, t.ort, t.haus, t.bis)

@rpc("authority", "call_remote", "reliable")
func _trupp(k: int, ort: Vector3, haus: int, bis: float) -> void:
	trupps[k].ort = ort
	trupps[k].haus = haus
	trupps[k].bis = bis + 5.0

## Angefangene Häuser zuerst, dann die nächsten. Nie eines, an dem schon ein anderer Trupp klopft.
func _haus_suchen(fuer: int) -> int:
	var kr := kruste()
	var best := -1
	var punkte := INF
	var graeber := fuer == 1 and Spiel.frei("zunft_graeber")
	for k in kr.liste.size():
		var b := kr.liste[k]
		if b.rest <= 0.0:
			continue
		var belegt := welt.schichtwelt.brett.vergeben(k)
		for j in TRUPPS:
			belegt = belegt or (j != fuer and trupps[j].haus == k and trupps[j].bis > 0.0)
		if belegt:
			continue
		var p := kr.ort(k).distance_to(welt.ich.ort) * 0.5 + absf(b.y0 - _boden()) * 1.2 - b.arbeit * 14.0 + fmod(k * 0.618, 1.0) * 6.0
		if graeber: # die Gräber sind immer einen Schritt voraus
			p = zuenfte.graeber_punkte(kr.ort(k))
		if p < punkte:
			punkte = p
			best = k
	return best

## Eine Kruste in der Nähe des Spielers, an die sie ihr Gas bringen
func _platte_suchen() -> Vector3:
	var pl := welt.schichtwelt.brocken
	var best := Vector3.INF
	var punkte := INF
	for k in pl.liste.size():
		if pl.liste[k].rest > 0.0:
			var p := absf(pl.ort(k).distance_to(welt.ich.ort) - 5.0) + randf() * 6.0
			if p < punkte:
				punkte = p
				best = pl.ort(k)
	return _auf(best) if best != Vector3.INF else _loses_suchen()

## fern: weit genug vom Trichter weg, dass sich eine Eimerkette lohnt
func _loses_suchen(fern := false) -> Vector3:
	var beste := Vector3.ZERO
	var viel := -1.0
	for k in 14:
		var a := randf() * TAU
		var r := (Masse.rand - 2.0) * sqrt(randf())
		var p := _auf(Vector3(sin(a) * r, 0, cos(a) * r))
		var n := minf(12.0, welt.fusselfeld.im_kegel(p + Vector3.UP * 0.4, Vector3.UP, 2.6, -1.0).size()) - p.distance_to(welt.ich.ort) * 0.12
		if fern:
			n -= maxf(0.0, 9.0 - zuenfte.bis_trichter(p)) * 6.0
		if n > viel or beste == Vector3.ZERO:
			viel = n
			beste = p
	return beste

func _aktive() -> Array[Trupp]:
	var l: Array[Trupp] = []
	for t: Trupp in pfiffe.values():
		if t.gilt():
			l.append(t)
	return l if not l.is_empty() else trupps

## Einmal je Sekunde kommt aufs Konto, was das Volk nach der Formel geschafft hat, egal wo die Figuren gerade sind.
func buchen(dt: float) -> void:
	var nr := Spiel.stand.schicht_nr
	if Admin.helfer_ruhen or Spiel.stand.unten_offen() or welt.anfall.laeuft or welt.schichtwelt == null:
		return
	var w := Spiel.werte("gastgeber")
	var menge := Milben.rate(Spiel.bal, w, Spiel.stand.milben, welt.spieler.size()) * dt
	if menge < 0.5:
		return
	Spiel.helfer_buchen(menge, menge * float(Spiel.bal.schicht(nr)["wert"]) * Helfer.wertfaktor(Spiel.bal, w), nr)
	var stuecke := menge / Spiel.bal.flocke(nr)
	var aktiv := _aktive()
	var kr := kruste()
	var fest_da: Array[Trupp] = []
	for t in aktiv:
		if kr and t.haus >= 0 and kr.liste[t.haus].rest > 0.0:
			fest_da.append(t)
	var am_haus := stuecke * (HAUS_ANTEIL if aktiv == trupps else 0.85) if not fest_da.is_empty() else 0.0
	for t in fest_da:
		kr.volk_arbeitet(t.haus, am_haus / fest_da.size())
	var lose := stuecke - am_haus
	if welt.schichtwelt.piercing:
		lose -= welt.schichtwelt.piercing.helfer_trug(lose)
	_budget = minf(_budget + lose, lose * 4.0)
	var masse := welt.schichtwelt.masse
	var n := 4
	for k in n:
		var o := aktiv[k % aktiv.size()].ort
		if o == Vector3.INF or k >= 2:
			var a := randf() * TAU
			var r := (Masse.rand - 2.0) * sqrt(randf())
			o = Vector3(sin(a) * r, 0, cos(a) * r)
		masse.nehmen(o.x, o.z, lose / n, 3.0)

## Hin und wieder verschwindet ein sichtbares Teil in den Händen eines Trupps.
func _fressen(dt: float) -> void:
	_fress_uhr -= dt
	if _fress_uhr > 0.0 or _budget < 1.0 or Spiel.stand.unten_offen():
		return
	_fress_uhr = 0.16
	var aktiv := _aktive()
	var k := randi() % aktiv.size()
	var t := aktiv[k]
	if t.ort == Vector3.INF:
		return
	var o := _mund_ort(t)
	var feld := welt.fusselfeld
	for i in feld.im_kegel(o, Vector3.UP, 3.2, -1.0):
		var menge := float(feld.teil(i)["menge"]) / Spiel.bal.flocke(Spiel.stand.schicht_nr)
		if menge <= _budget:
			_budget -= menge
			welt._sog.rpc(feld.kennung(i), MUND - (k % 5))
			return

func _mund_ort(t: Trupp) -> Vector3:
	if t.folgt > 0 and welt.spieler.has(t.folgt):
		return (welt.spieler[t.folgt] as Spieler).ort + Vector3.UP * 0.5
	return t.ort + Vector3.UP * 0.3

# ---------- Jedes Bild ----------

func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	if not Spiel.laeuft:
		return
	position.y = welt.gelaende.versatz(0, 9)
	_bild += 1
	_anpassen()
	for t: Trupp in pfiffe.values():
		t.bis -= dt
		if t.folgt > 0 and welt.spieler.has(t.folgt):
			t.ort = (welt.spieler[t.folgt] as Spieler).ort
	if Spiel.bin_gastgeber() and arbeitet():
		if welt.schichtwelt:
			_planen(dt)
			_fressen(dt)
		_buch_uhr += dt
		if _buch_uhr >= 1.0:
			buchen(_buch_uhr)
			_buch_uhr = 0.0
		_abgleich += dt
		if _abgleich > 5.0 and Netz.verbunden:
			_abgleich = 0.0
			_zahl.rpc(Spiel.stand.milben)
	var aktiv := _aktive()
	for k in mini(5, aktiv.size()):
		if aktiv[k].ort != Vector3.INF:
			welt.fusselfeld.muendungen[MUND - k] = {"ort": _mund_ort(aktiv[k]), "richtung": Vector3.UP}
	if liste.is_empty():
		_zeichnen()
		Klang.schleife("trappeln", 0.0)
		Klang.schleife("trappeln_viele", 0.0)
		return
	_huch -= dt
	_feier -= dt
	_reihen()
	var auge := welt.ich.auge()
	var eile := _nachtschicht(dt)
	for f in _figuren:
		f.ap.speed_scale = eile
	_fuesse.clear()
	for s: Spieler in welt.spieler.values():
		_fuesse.append(s.ort)
	for m in liste:
		var weit := m.ort.distance_squared_to(auge)
		if weit < 200.0:
			_leben(m, dt * eile)
		elif (_bild + m.nr) % 3 == 0: # weit weg reicht jedes dritte Bild
			_leben(m, dt * eile * 3.0)
	_figuren_verteilen(auge, dt)
	_zeichnen()
	_klingen(auge, dt)

@rpc("authority", "call_remote", "unreliable")
func _zahl(n: float) -> void:
	Spiel.stand.milben = n

func _wechsel(m: Milbe, tat: T, dauer := 2.0) -> void:
	m.tat = tat
	m.uhr = 0.0
	m.dauer = dauer
	m.laeuft = false
	m.rennt = false

## Nachtschicht: Unter dem Shirt leuchten sie wie Glühwürmchen, und alles geht doppelt so schnell.
func _nachtschicht(dt: float) -> float:
	var n := welt.nacht.dunkel() if Spiel.frei("nachtschicht") else 0.0
	if absf(n - _leuchtet) > 0.004 or n == 0.0 and _leuchtet > 0.0:
		_leuchtet = n
		for name: String in ["milbe", "milbe_nah"]:
			(Look.material(name) as ShaderMaterial).set_shader_parameter("nachtglanz", lerpf(0.35, 3.2, n))
		if _gluehen.is_empty() and n > 0.0:
			for k in GLUEHT:
				var l := OmniLight3D.new()
				l.light_color = Color("ffd070")
				l.omni_range = 5.0
				l.shadow_enabled = false
				add_child(l)
				_gluehen.append(l)
	for k in _gluehen.size():
		var l := _gluehen[k]
		var m: Milbe = liste[k * 7 % liste.size()] if not liste.is_empty() else null
		l.visible = m != null and _leuchtet > 0.02
		if l.visible:
			l.position = l.position.lerp(m.ort + Vector3.UP * 0.9, 1.0 - exp(-dt * 5.0))
			l.light_energy = 1.5 * _leuchtet
	return lerpf(1.0, float(Milben.stadt(Spiel.bal)["nachtschicht"]["tempo_bild_mal"]), n)

const GLUEHT := 5
var _leuchtet := 0.0
var _gluehen: Array[OmniLight3D] = []

func _leben(m: Milbe, dt: float) -> void:
	m.uhr += dt
	if m.warten > 0.0:
		m.warten -= dt
		return
	if m.hoch > 0.0 or m.steigt > 0.0:
		m.hoch = maxf(0.0, m.hoch + m.steigt * dt)
		m.steigt = m.steigt - 11.0 * dt if m.hoch > 0.0 else 0.0
	_ausweichen(m)
	match m.tat:
		T.BUMMELT:
			m.laeuft = false
			if m.uhr > m.dauer:
				_naechste_tat(m)
		T.SCHAUT:
			_drehen(m, m.ziel - m.ort, dt, 16.0)
			if m.uhr > m.dauer:
				_naechste_tat(m)
		T.HIN:
			if _gehen(m, m.ziel, RENNT if m.rennt else GEHT, dt, 0.25) or m.uhr > 25.0:
				if m.trupp and m.trupp.gilt() and arbeitet():
					_wechsel(m, T.ARBEITET, randf_range(2.5, 6.0))
				else:
					_wechsel(m, T.BUMMELT, 0.0 if versteckt or zuenfte.haendler(m.nr) or fest or _feier > 0.0 else randf_range(1.0, 5.0))
		T.ARBEITET:
			if m.trupp:
				_drehen(m, m.trupp.ort - m.ort, dt, 8.0)
			if m.uhr > m.dauer or m.trupp == null or not m.trupp.gilt():
				_wechsel(m, T.BRINGT)
				m.ziel = _trichter(m)
		T.BRINGT:
			if _gehen(m, m.ziel, GEHT * 1.5, dt, 0.5) or m.uhr > 25.0:
				if m.nr % 5 == 0:
					m.steigt = 2.2
				_naechste_tat(m)
		T.FOLGT:
			var s: Spieler = welt.spieler.get(m.trupp.folgt) if m.trupp and m.trupp.gilt() else null
			if s == null:
				_naechste_tat(m)
			else:
				_folgen(m, s, dt)
		T.JUBELT, T.WINKT, T.TANZT:
			if m.tat == T.TANZT and (fest or _feier > 0.0):
				m.gier += dt * (0.8 if m.nr % 2 == 0 else -0.8)
			elif m.tat == T.WINKT:
				_drehen(m, welt.ich.ort - m.ort, dt, 5.0)
			if m.uhr > m.dauer:
				_naechste_tat(m)
		T.HAELT:
			if sturm <= 0.0:
				_wechsel(m, T.BUMMELT, randf_range(0.2, 1.0))
		T.TRAEGT, T.INNEN:
			pass
		T.KUGELT:
			_gehen(m, m.ziel, 3.5, dt, 0.1)
			if m.uhr > 0.55:
				_wechsel(m, T.SCHAUT, 0.8)
				m.ziel = welt.ich.ort
		T.KETTE:
			zuenfte.schritt(m, dt)
		T.SOG:
			sogmilbe.schritt(m)
		T.HANDELT:
			zuenfte.handel_schritt(m, dt)

## Wer gerade nichts tut, sucht sich etwas. Jede achte Milbe bummelt lieber.
func _naechste_tat(m: Milbe) -> void:
	if versteckt: # hinein ins nächste helle Haus
		if m.trupp == null and m.tat == T.BUMMELT:
			_wechsel(m, T.INNEN)
			return
		m.trupp = null
		_wechsel(m, T.HIN)
		m.rennt = true
		m.ziel = _naechste_tuer(m.ort)
		return
	if fest or _feier > 0.0:
		_feiern(m)
		return
	var p := _pfiff_von(m.ort)
	if p == null and zuenfte.haendler(m.nr):
		m.trupp = null
		m.ziel = zuenfte.stand_platz(m.nr)
		_wechsel(m, T.HANDELT if Vector2(m.ort.x - m.ziel.x, m.ort.z - m.ziel.z).length() < 0.6 else T.HIN, randf_range(12.0, 24.0))
		m.rennt = m.tat == T.HIN and m.nr % 2 == 0
		return
	if arbeitet() and (p or m.nr % 8 != 7):
		m.trupp = p if p else zuenfte.trupp_von(m.nr)
		if m.trupp.gilt():
			if m.trupp.folgt > 0:
				_wechsel(m, T.FOLGT)
				return
			_wechsel(m, T.HIN)
			m.rennt = p != null or m.nr % 3 == 0
			m.ziel = _platz(m)
			return
	m.trupp = null
	var w := randf()
	if w < 0.55:
		_wechsel(m, T.HIN)
		m.ziel = _tuer() if stadt() and randf() < 0.5 else _heimat_zufall()
	elif w < 0.65 and m.ort.distance_to(welt.ich.ort) < 7.0:
		_wechsel(m, T.WINKT, 1.8)
	elif w < 0.72:
		_wechsel(m, T.TANZT, 2.9)
	else:
		_wechsel(m, T.BUMMELT, randf_range(1.0, 5.0))

## Um ein Haus herum, aber nie auf einer anderen Stufe als das Haus. Loses liegt einfach verstreut.
func _platz(m: Milbe) -> Vector3:
	var t := m.trupp
	var kr := kruste()
	if t.haus >= 0 and kr:
		var o := kr.ort(t.haus)
		var y := kr.liste[t.haus].y0
		var vorn: Transform3D = stadt().plan[kr.haus[t.haus]][0]
		var g := vorn.basis.get_scale().x
		for k in 5:
			var a := randf_range(-2.4, 2.4) * (1.0 - k * 0.18)
			var p := o + (vorn.basis.z.normalized().rotated(Vector3.UP, a)) * (1.85 * g + randf() * 0.9)
			p = _auf(p)
			if absf(p.y - y) < 0.9:
				return p
		return _auf(vorn * Vector3(randf_range(-0.8, 0.8), 0, 2.0))
	var w := randf() * TAU
	return _auf(t.ort + Vector3(sin(w), 0, cos(w)) * (0.4 + 3.0 * sqrt(randf())))

func _trichter(m: Milbe) -> Vector3:
	if mit_maske() and m.nr % TRUPPS < 3: # neues Gas holen
		var o := schlote().muendung[(m.nr / TRUPPS + int(m.uhr)) % 5]
		var w := atan2(m.ort.x - o.x, m.ort.z - o.z) + (m.zufall - 0.5) * 1.4
		return _auf(Vector3(o.x + sin(w) * 3.2, 0, o.z + cos(w) * 3.2))
	var l := welt.fusselfeld.trichter
	var t: Vector3 = l[mini(1, l.size() - 1)]
	var a := m.zufall * TAU
	return _auf(t + Vector3(sin(a), 0, cos(a)) * 2.7)

## Mir nach: eine lange Schlange, jede läuft der vorigen hinterher.
func _folgen(m: Milbe, s: Spieler, dt: float) -> void:
	var platz := m.platz
	var ab := float(Milben.stadt(Spiel.bal)["pfeife"]["folgen_abstand_m"])
	var spur := _spur(s)
	var i := int((ab + platz * 0.32) / 0.4)
	var p: Vector3 = spur[mini(i, spur.size() - 1)] if not spur.is_empty() else s.ort
	if i >= spur.size(): # die Spur ist noch kurz: im Pulk dahinter
		p -= s.blick() * Vector3(1, 0, 1) * (0.5 + (i - spur.size()) * 0.05)
	p += Vector3(sin(m.nr * 2.4), 0, cos(m.nr * 2.4)) * 0.35
	var weit := Vector2(p.x - m.ort.x, p.z - m.ort.z).length()
	m.rennt = weit > 1.5
	if _gehen(m, p, clampf(weit * 2.2, 1.0, 8.0), dt, 0.3):
		_drehen(m, s.ort - m.ort, dt, 6.0)

var _spuren: Dictionary = {}          # Spieler -> die letzten Orte, alle 40 cm einer

func _spur(s: Spieler) -> Array:
	var l: Array = _spuren.get_or_add(s.id, [])
	if l.is_empty() or (l[0] as Vector3).distance_to(s.ort) > 0.4:
		l.push_front(s.ort)
		if l.size() > 220:
			l.pop_back()
	return l

# ---------- Laufen ----------

func _drehen(m: Milbe, hin: Vector3, dt: float, tempo := 9.0) -> void:
	if absf(hin.x) + absf(hin.z) > 0.02:
		m.gier = lerp_angle(m.gier, atan2(hin.x, hin.z), 1.0 - exp(-dt * tempo))

## Geradeaus, um Häuser herum, Wände senkrecht hoch. true = angekommen
func _gehen(m: Milbe, ziel: Vector3, tempo: float, dt: float, bis: float) -> bool:
	var hier := m.boden if m.laeuft and m.boden_ort.x == m.ort.x and m.boden_ort.y == m.ort.z else welt.gelaende.hoehe(m.ort.x, m.ort.z)
	if m.ort.y > hier + 0.3: # hängt noch an der Kante: erst herunterklettern
		m.ort.y = maxf(hier, m.ort.y - KLETTERT * 1.4 * dt)
		m.wand = move_toward(m.wand, -1.0, dt * 7.0)
		m.laeuft = true
		return false
	var d := Vector3(ziel.x - m.ort.x, 0, ziel.z - m.ort.z)
	var weit := d.length()
	if weit < bis:
		m.wand = move_toward(m.wand, 0.0, dt * 6.0)
		m.laeuft = false
		return true
	m.laeuft = true
	var hin := d / weit
	var neu := m.ort + hin * minf(tempo * dt, weit)
	if not _raster.is_empty():
		var k := clampi(roundi((neu.z + 20.0) / RASTER_M), 0, RASTER - 1) * RASTER + clampi(roundi((neu.x + 20.0) / RASTER_M), 0, RASTER - 1)
		if _raster[k] >= 0:
			var h: Vector3 = _sperren[_raster[k]][0]
			var ab := Vector3(neu.x - h.x, 0, neu.z - h.z)
			var r: float = _sperren[_raster[k]][1]
			if ab.length() < r and absf(m.ort.y - h.y) < _sperren[_raster[k]][2]:
				var seite := Vector3(-ab.z, 0, ab.x).normalized() * (1.0 if ab.cross(hin).y < 0.0 or (absf(ab.cross(hin).y) < 0.01 and m.nr % 2 == 0) else -1.0) # auf der Seite vorbei, auf der das Ziel liegt
				neu = h + ab.normalized() * r + seite * tempo * dt
				neu.y = m.ort.y
				hin = (seite + hin * 0.4).normalized()
	var v := Vector2(neu.x, neu.z).limit_length(Masse.rand - 0.5)
	neu = Vector3(v.x, m.ort.y, v.y)
	var h2 := welt.gelaende.hoehe(neu.x, neu.z)
	m.boden = h2
	m.boden_ort = Vector2(neu.x, neu.z)
	_drehen(m, hin, dt)
	if h2 > m.ort.y + 0.4: # Wand: senkrecht hoch
		m.ort.y = minf(h2, m.ort.y + KLETTERT * dt)
		m.wand = move_toward(m.wand, 1.0, dt * 7.0)
		return false
	m.wand = move_toward(m.wand, 0.0, dt * 6.0)
	m.ort = Vector3(neu.x, maxf(h2, m.ort.y - 5.0 * dt) if h2 > m.ort.y - 0.4 else m.ort.y, neu.z)
	return false

## Steht hier kein Haus, kein Trichter und kein Brunnen im Weg?
func platz_frei(p: Vector3) -> bool:
	for h: Array in _sperren:
		if Vector2(p.x - h[0].x, p.z - h[0].z).length() < float(h[1]) + 0.1 and absf(p.y - h[0].y) < float(h[2]):
			return false
	return Vector2(p.x, p.z).length() < Masse.rand - 0.6

## Der nächste Ort neben dem Hindernis, in dem dieser liegt
func aus_dem_weg(p: Vector3) -> Vector3:
	for h: Array in _sperren:
		var ab := Vector3(p.x - h[0].x, 0, p.z - h[0].z)
		if ab.length() < float(h[1]) + 0.12 and absf(p.y - h[0].y) < float(h[2]):
			var q: Vector3 = h[0] + ab.normalized() * (float(h[1]) + 0.15)
			return Vector3(q.x, p.y, q.z)
	return p

## Wer ihnen auf die Füße tritt: Sie rollen sich zur Kugel und hüpfen weg. Es kommt nie eine zu Schaden.
func _ausweichen(m: Milbe) -> void:
	if m.tat in [T.KUGELT, T.TRAEGT, T.INNEN, T.SOG] or fest and m.tat == T.FOLGT:
		return
	for fuss in _fuesse:
		var ab := Vector3(m.ort.x - fuss.x, 0, m.ort.z - fuss.z)
		if absf(m.ort.y - fuss.y) < 1.0 and ab.length_squared() < 0.36:
			var weg := (ab.normalized() if ab.length_squared() > 0.001 else Vector3.RIGHT).rotated(Vector3.UP, randf_range(-0.5, 0.5))
			_wechsel(m, T.KUGELT, 0.55)
			m.ziel = _auf(m.ort + weg * 2.0)
			m.steigt = 3.2
			if _huch <= 0.0:
				_huch = 0.5
				Klang.spiele("milbe_murmelt", m.ort, 1.5)
			return

# ---------- Zeichnen ----------

func _hut(nr: int) -> int:
	if mit_maske():
		return 5
	if huete_weg or ankunft.schirme():
		return 0
	if fest and nr % 2 == 0:
		return 4
	if nr % 6 in [0, 3] and Spiel.frei("zunft_traeger"):
		return 1
	if nr % 6 in [1, 4] and Spiel.frei("zunft_graeber"):
		return 2
	if nr % 6 == 2 and Spiel.frei("zunft_haendler"):
		return 3
	return 0

func _lage(m: Milbe) -> Transform3D:
	if m.tat == T.SOG:
		return sogmilbe.lage(m)
	var b := Basis(Vector3.UP, m.gier)
	if m.wand != 0.0:
		b = b * Basis(Vector3.RIGHT, -1.35 * m.wand)
	if m.tat == T.ARBEITET and m.bild == null:
		b = b * Basis(Vector3.RIGHT, 0.45 * absf(sin(m.uhr * 11.0 + m.nr)))
	elif m.tat == T.KUGELT:
		b = b * Basis(Vector3.RIGHT, m.uhr * 11.5)
	elif m.tat == T.HAELT and m.bild == null: # flattert waagerecht im Wind
		b = Basis(Vector3.UP, m.gier) * Basis(Vector3.RIGHT, -1.2 + 0.15 * sin(m.uhr * 24.0 + m.nr))
	var g := 0.92 + 0.22 * m.zufall
	return Transform3D(b.scaled_local(Vector3.ONE * g), m.ort + Vector3.UP * (m.hoch + (0.3 if m.tat == T.KUGELT else 0.0)))

func _zeichnen() -> void:
	var n := PackedInt32Array()
	n.resize(_mm.size())
	if _inhaber.is_empty():
		_inhaber.resize(_mm.size() * FACH)
		_inhaber.fill(-1)
	var huete := PackedInt32Array()    # der Hut hängt nur am Rest durch sechs, beim Fest an gerade und ungerade
	for i in 6:
		huete.append(_hut(i))
	var lasten := 0
	var ballons := 0
	var maske := mit_maske()
	klammern = klammern or schlote() != null and not maske
	naehe.klammern = klammern
	var offen_schirm := ankunft.schirme()
	var n_schirm := 0
	for m in liste:
		m.schirm = maxf(0.0, m.schirm - get_process_delta_time())
		if m.tat == T.INNEN:
			if m.bild:
				_figur_weg(m)
			continue
		var traegt := m.tat == T.BRINGT or (m.tat == T.FOLGT and m.nr % 3 == 0 and arbeitet() and not fest)
		var soll_gang := 2.0 if traegt or m.tat in [T.KETTE, T.TRAEGT] else 3.0 if m.tat in [T.JUBELT, T.TANZT, T.WINKT, T.HANDELT] else 1.0 if m.laeuft else 0.0
		m.gang = move_toward(m.gang, soll_gang, 0.12)
		var t := _lage(m)
		if maske and m.nr % TRUPPS < 3 and m.tat in [T.HIN, T.ARBEITET] and m.trupp and ballons < _ballons.instance_count:
			var g := 0.42 + 0.12 * m.zufall # er zerrt an der Schnur und wippt beim Gehen
			var o := t * Vector3(0.1, 0.62, 0) + schlote().windrichtung() * 0.12 + Vector3.UP * 0.05 * sin(m.uhr * 6.0 + m.nr)
			_ballons.set_instance_transform(ballons, Transform3D(Basis(Vector3.UP, m.nr).scaled(Vector3.ONE * g), o))
			_ballons.set_instance_color(ballons, Color.WHITE)
			_ballons.set_instance_custom_data(ballons, Color(m.zufall, 0, 0, 0))
			ballons += 1
			traegt = false
		if offen_schirm:
			_schirme.set_instance_transform(n_schirm, t * Transform3D(Basis.from_scale(Vector3.ONE * 1.8), Vector3(0, 0.42, -0.01)))
			n_schirm += 1
		if traegt and not maske and lasten < _last.instance_count:
			var g := 0.24 + 0.14 * m.zufall
			_last.set_instance_transform(lasten, Transform3D(Basis(Vector3.UP, m.nr).scaled(Vector3.ONE * g), t * Vector3(0, 0.66, 0)))
			_last.set_instance_color(lasten, Color.from_hsv(0.6, 0.06, 0.7 + 0.25 * m.zufall))
			_last.set_instance_custom_data(lasten, Color(m.zufall, 0.5, 0, 0))
			lasten += 1
		m.nah = move_toward(m.nah, 1.0 if m.soll_nah and m.bild == null else 0.0, get_process_delta_time() / Milbennaehe.BLENDET_S)
		if m.nah > 0.0:
			naehe.zeigen(huete[m.nr % 6], t, _gangart(m), m.nah)
		if m.bild:
			m.bild.transform = t
			continue
		if m.nah >= 1.0:
			m.fach = -1
			continue
		var h := huete[m.nr % 6]
		var fach := h * FACH + n[h]
		var gleich := m.fach == fach and _inhaber[fach] == m.nr
		var gangart := _gangart(m)
		var deckung := Milbennaehe.deckung(m.nah)
		if not gleich or m.deckung != deckung:
			_mm[h].set_instance_color(n[h], Color(1, 1, 1, deckung))
			m.deckung = deckung
		if not gleich or m.gezeigt != t: # wer still steht, muss nicht neu geschrieben werden
			_mm[h].set_instance_transform(n[h], t)
			m.gezeigt = t
		if not gleich or m.gangart != gangart:
			_mm[h].set_instance_custom_data(n[h], gangart)
			m.gangart = gangart
		m.fach = fach
		_inhaber[fach] = m.nr
		n[h] += 1
	for h in _mm.size():
		_mm[h].visible_instance_count = n[h]
	_last.visible_instance_count = lasten
	_ballons.visible_instance_count = ballons
	_schirme.visible_instance_count = n_schirm

func _gangart(m: Milbe) -> Color:
	return Color(m.gang, (2.2 if m.rennt else 1.3) if m.laeuft else 0.001, m.zufall, fmod(m.nr * 0.381966, 1.0))

## Gleich knallt es: Wer nah dran ist, wird weggepustet, die anderen klappen Schirme auf. Es kommt nie eine zu Schaden.
func ducken(o: Vector3, weit: float) -> void:
	for m in liste:
		if m.tat in [T.TRAEGT, T.INNEN]:
			continue
		var ab := Vector3(m.ort.x - o.x, 0, m.ort.z - o.z)
		if ab.length() < weit:
			_wechsel(m, T.KUGELT)
			m.ziel = _auf(m.ort + (ab.normalized() if ab.length() > 0.1 else Vector3.RIGHT) * 3.0)
			m.steigt = randf_range(3.5, 6.0)
		elif ab.length() < weit + 7.0:
			m.schirm = 1.6
			_wechsel(m, T.SCHAUT, randf_range(0.9, 1.5))
			m.ziel = o

## Niemand steht im Bild: Wer zwischen diesen beiden Orten ist, kullert zur Seite.
func gasse(von: Vector3, nach: Vector3, breit := 1.3) -> void:
	var a := Vector2(von.x, von.z)
	var b := Vector2(nach.x, nach.z)
	for m in liste:
		if m.tat in [T.KUGELT, T.TRAEGT, T.INNEN, T.SOG]:
			continue
		var o := Vector2(m.ort.x, m.ort.z)
		var ab := o - Geometry2D.get_closest_point_to_segment(o, a, b)
		if absf(m.ort.y - nach.y) < 3.0 and ab.length() < breit:
			var quer := (b - a).orthogonal().normalized() * (1.0 if (b - a).orthogonal().dot(ab) >= 0.0 else -1.0)
			_wechsel(m, T.KUGELT, 0.55)
			m.ziel = _auf(m.ort + Vector3(quer.x, 0, quer.y) * (breit - ab.length() + 0.9))
			m.steigt = 2.4

## Die nächsten Milben sind richtige Figuren mit Augen, Händen und Mienen.
func _figuren_verteilen(auge: Vector3, dt: float) -> void:
	_nah_uhr -= dt
	if _nah_uhr <= 0.0:
		_nah_uhr = 0.25
		var nah := PackedInt64Array()  # Abstand in mm und Platz in der Liste in einer Zahl, das sortiert schnell
		for i in liste.size():
			var m := liste[i]
			var d := m.ort.distance_to(auge)
			if d < Milbennaehe.WEIT_M and m.tat != T.INNEN:
				nah.append(int(d * 1000.0 + (0.0 if m.soll_nah or m.bild else 1000.0)) * 1000 + i) # wer schon schön ist, bleibt es etwas länger
			m.soll_nah = false
		nah.sort()
		var frei := ECHTE
		var neue: Array[Milbe] = []
		var alte: Array[Milbe] = []
		for r in mini(SCHOENE, nah.size()):
			var m := liste[nah[r] % 1000]
			m.soll_nah = true
			if frei > 0 and m.ort.distance_to(auge) < ECHT_M + (1.2 if m.bild else 0.0):
				frei -= 1
				alte.append(m)
				if m.bild == null:
					neue.append(m)
		for f in _figuren:
			if f.von and f.von not in alte:
				_figur_weg(f.von)
		for m: Milbe in neue.slice(0, 3): # höchstens drei neue auf einmal, sonst ruckelt es
			_figur_geben(m)
	for f in _figuren:
		if f.von:
			_figur_spielen(f)

func _figur_geben(m: Milbe) -> void:
	var f: Figur = null
	for q in _figuren:
		if q.von == null:
			f = q
	if f == null:
		if _figuren.size() >= ECHTE:
			return
		f = _figur_bauen()
	f.von = m
	f.ohne_hut = false
	f.schirm = false
	m.bild = f.knoten
	f.knoten.visible = true
	for n: MeshInstance3D in f.netze:
		n.set_instance_shader_parameter("fell", FELLE[int(fmod(m.nr * 0.381966, 1.0) * 7.999)])
	var hut: String = HUETE[_hut(m.nr)]
	for n: Node3D in f.huete:
		n.visible = hut != "" and n.name.begins_with("Hut_" + hut)
	f.ap.play("ruhe")
	f.ap.seek(m.zufall * 0.3)

func _figur_bauen() -> Figur:
	var f := Figur.new()
	f.knoten = Modelle.laden("milbe")
	f.knoten.visible = false
	add_child(f.knoten)
	f.ap = f.knoten.find_child("AnimationPlayer", true, false)
	for a: String in ["ruhe", "laufen", "rennen", "tragen", "klopfen", "jubeln", "winken", "festhalten", "tanzen"]:
		f.ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	for n: String in ["Koffer", "Klammer", "Zunge"]:
		(f.knoten.find_child(n, true, false) as Node3D).visible = false
	f.klammer = f.knoten.find_child("Klammer", true, false)
	f.netze = f.knoten.find_children("*", "MeshInstance3D", true, false)
	f.huete = f.knoten.find_children("Hut_*", "Node3D", true, false)
	_figuren.append(f)
	return f

func _figur_weg(m: Milbe) -> void:
	for f in _figuren:
		if f.von == m:
			f.von = null
			f.knoten.visible = false
			m.nah = 1.0
	m.bild = null

func _figur_spielen(f: Figur) -> void:
	var m := f.von
	var a: String = ANIM.get(m.tat, "ruhe")
	f.klammer.visible = klammern
	if huete_weg and not f.ohne_hut:
		f.ohne_hut = true
		for n: Node3D in f.huete:
			n.visible = false
	if (m.schirm > 0.0) != f.schirm:
		f.schirm = m.schirm > 0.0
		(f.knoten.find_child("Hut_schirm", true, false) as Node3D).visible = f.schirm
	if m.tat == T.BRINGT and not mit_maske() or (m.tat == T.FOLGT and m.nr % 3 == 0 and m.laeuft and not fest):
		a = "tragen"
	elif m.laeuft:
		a = "rennen" if m.rennt else "laufen"
	elif m.tat in [T.HIN, T.FOLGT]:
		a = "tanzen" if fest else "ruhe"
	elif m.tat == T.HANDELT:
		a = zuenfte.gebaerde(m)
	if f.ap.current_animation != a and not (a == "kopfdrehen" and f.ap.assigned_animation == a):
		Nachlauf.spiele(f.ap, a, 0.12)

# ---------- Klang ----------

func _klingen(auge: Vector3, dt: float) -> void:
	var laut := 0.0
	var viele := 0
	for m in liste:
		if m.laeuft:
			var d := m.ort.distance_to(auge)
			if d < 12.0:
				laut += (1.0 - d / 12.0) * 0.12
				viele += 1
	Klang.schleife("trappeln_viele" if viele > 25 else "trappeln", minf(laut, 0.7), 1.0)
	Klang.schleife("trappeln" if viele > 25 else "trappeln_viele", 0.0)
	_murmel_uhr -= dt
	if _murmel_uhr <= 0.0:
		_murmel_uhr = randf_range(1.6, 5.0)
		var m: Milbe = liste[randi() % liste.size()]
		if m.ort.distance_to(auge) < 10.0:
			Klang.spiele("milbe_murmelt", m.ort, 0.9 + 0.35 * m.zufall)

# ---------- Von außen ----------

## Eine Tür ist aufgegangen: Zwei bis vier Milben schauen heraus und winken. Es sind die, die gerade keiner sieht.
func aus_der_tuer(nr: int) -> void:
	var t: Transform3D = stadt().plan[nr][0]
	var auge := welt.ich.auge()
	var n := 2 + nr % 3
	for m in liste:
		if n == 0:
			return
		if m.tat in [T.INNEN, T.TRAEGT] or fest:
			continue
		var d := m.ort - auge
		if d.length() < 9.0 or (d.length() < 22.0 and d.normalized().dot(welt.ich.blick()) > 0.5):
			continue
		n -= 1
		m.ort = _auf(t * Vector3((n - 1) * 0.55, 0, 1.55 + 0.2 * (n % 2)))
		m.trupp = null
		m.wand = 0.0
		m.gier = atan2(t.basis.z.x, t.basis.z.z)
		m.steigt = 2.4
		m.warten = 0.2 * n
		_wechsel(m, T.WINKT, 3.0 + 0.4 * n)
	Klang.spiele("chor_jubel", t.origin, 1.1, 0.7)

## Wer in welcher Schlange an wievielter Stelle läuft
func _reihen() -> void:
	var n: Dictionary = {}
	for m in liste:
		if m.tat == T.FOLGT:
			m.platz = n.get(m.trupp, 0)
			n[m.trupp] = m.platz + 1

func _feiern(m: Milbe) -> void:
	if fest and m.trupp and m.trupp in _schlangen.values():
		_wechsel(m, T.FOLGT)
		return
	m.trupp = null
	var o := _fest_orte[m.nr % _fest_orte.size()] if fest and not _fest_orte.is_empty() else Vector3(0, _boden(), 0)
	var r := (0.5 + 1.5 * sqrt(m.zufall)) if fest else (3.2 + 5.0 * sqrt(m.zufall))
	var platz := _auf(o + Vector3(sin(m.nr * 2.4), 0, cos(m.nr * 2.4)) * r)
	if m.ort.distance_to(platz) > 1.4:
		_wechsel(m, T.HIN)
		m.rennt = true
		m.ziel = platz
	else:
		_wechsel(m, T.TANZT, randf_range(3.0, 8.0))

## Straßenfest: Acht Gruppen tanzen an ihren Plätzen und warten auf die Polonaise.
func fest_beginnen(orte: Array[Vector3]) -> void:
	fest = true
	_fest_orte = orte
	pfiffe.clear()
	zuenfte.loesen()
	for m in liste:
		m.trupp = null
		_wechsel(m, T.JUBELT, randf_range(0.8, 1.6))
		m.steigt = randf_range(2.0, 3.4)

func gruppe_folgt(k: int, wer: int) -> void:
	var t: Trupp = _schlangen.get(wer)
	if t == null:
		t = Trupp.new()
		t.folgt = wer
		t.bis = 1e9
		t.ort = _fest_orte[k] if k < _fest_orte.size() else Vector3.ZERO
		_schlangen[wer] = t
	for m in liste:
		if m.nr % 8 == k and m.tat != T.TRAEGT:
			m.trupp = t
			_wechsel(m, T.JUBELT, randf_range(0.2, 0.9))
			m.steigt = 2.6

## Die Nächsten am Brunnen packen an, zwei Drittel am Brunnen, der Rest unter dem Schlüssel.
func tragen_beginnen(n: int) -> void:
	_traeger.clear()
	var nah := liste.filter(func(m: Milbe) -> bool: return m.tat != T.INNEN)
	nah.sort_custom(func(a: Milbe, b: Milbe) -> bool: return a.ort.length_squared() < b.ort.length_squared())
	for m: Milbe in nah.slice(0, n):
		_traeger.append(m)
		_wechsel(m, T.TRAEGT)
		m.wand = 0.0

func _hinstellen(m: Milbe, p: Vector3, hin: Vector3) -> void:
	var dt := get_process_delta_time()
	m.ort = m.ort.move_toward(p, dt * 9.0) if m.ort.distance_to(p) > 0.6 else m.ort.lerp(p, 1.0 - exp(-dt * 14.0))
	_drehen(m, hin, dt, 10.0)

func traeger_stellen(brunnen: Vector3, radius: float, schluessel: Vector3, richtung: Vector3) -> void:
	var am_brunnen := _traeger.size() * 2 / 3
	for i in _traeger.size():
		var m := _traeger[i]
		if i < am_brunnen:
			var a := i * TAU / am_brunnen
			_hinstellen(m, Vector3(brunnen.x + sin(a) * radius, _boden(), brunnen.z + cos(a) * radius), -Vector3(sin(a), 0, cos(a)))
		else:
			var j := i - am_brunnen
			var n := maxi(1, (_traeger.size() - am_brunnen) / 2)
			var p := schluessel - richtung * (j / 2 - (n - 1) * 0.5) * (2.8 / n) + richtung.cross(Vector3.UP) * (0.22 if j % 2 == 0 else -0.22)
			_hinstellen(m, Vector3(p.x, _boden(), p.z), richtung)

## Alle rund um den Schlüssel, und dann geht es im Kreis herum.
func kreis_drehen(ort: Vector3, radius: float, winkel: float) -> void:
	for i in _traeger.size():
		var a := i * TAU / maxi(1, _traeger.size()) - winkel
		var p := ort + Vector3(sin(a), 0, cos(a)) * (radius + 0.45 * (i % 2))
		_hinstellen(_traeger[i], Vector3(p.x, _boden(), p.z), Vector3(-cos(a), 0, sin(a)))

func traeger_frei() -> void:
	for m in _traeger:
		_wechsel(m, T.HAELT, 99.0)
	_traeger.clear()
	sturm = 1.0
	get_tree().create_timer(4.0, false).timeout.connect(func() -> void: sturm = 0.0)

## Die Feierabendglocke: Alle rennen auf den Markt und tanzen.
func tanzen(s: float) -> void:
	_feier = s
	for m in liste:
		if m.tat not in [T.INNEN, T.TRAEGT]:
			m.trupp = null
			_wechsel(m, T.JUBELT, randf_range(0.3, 1.2))

func jubeln(s: float) -> void:
	for m in liste:
		_wechsel(m, T.JUBELT, randf_range(0.6, 1.0) * s)
		m.steigt = randf_range(2.0, 3.4)
		m.warten = randf_range(0.0, 0.3)

func _naechste_tuer(p: Vector3) -> Vector3:
	var s := stadt()
	var best := p
	var weit := INF
	if s:
		for nr in s.plan.size():
			var t: Transform3D = s.plan[nr][0]
			var d := t.origin.distance_to(p) + absf(t.origin.y - p.y)
			if s.bauten[nr].licht > 0.9 and d < weit:
				weit = d
				best = t * Vector3(0, 0, 1.65)
	return _auf(best)

func verstecken(an: bool) -> void:
	versteckt = an
	for m in liste:
		if an:
			m.trupp = null
			_wechsel(m, T.SCHAUT, randf_range(0.1, 0.6))
			m.ziel = welt.ich.ort
			m.steigt = 2.8
		elif m.tat == T.INNEN: # vorsichtig wieder heraus
			_wechsel(m, T.SCHAUT, randf_range(0.5, 2.5))
			m.ort = _naechste_tuer(m.ort)
			m.ziel = Vector3.ZERO
			m.steigt = 2.0

func festhalten(an: bool) -> void:
	sturm = 1.0 if an else 0.0
	for m in liste:
		if an:
			_wechsel(m, T.HAELT, 99.0)
			m.gier = 0.6
