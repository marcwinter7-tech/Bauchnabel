class_name Fusselfeld
extends Node3D
## Alle losen Teile: liegen, rollen, eingesaugt werden, zur Mühle fliegen.
## Liegende Teile kosten nichts, nur bewegte werden gerechnet. Haare haben ihre eigene Datei (haarfeld.gd).

var flug_s := 0.0                     # so lange war das Teil unterwegs, das gerade trifft
signal getroffen(spieler: int, teil: Dictionary, ort: Vector3, trichter_nr: int)
signal angekommen(spieler: int, teil: Dictionary, ort: Vector3)
signal angesaugt(kennung: int, spieler: int)
signal geroestet(ort: Vector3, ring: int)
signal aufgekommen(ort: Vector3, wucht: float)
signal daneben(menge: float, spieler: int)

const KOERPER_R := 1.15      # so viel Platz schafft sich ein Putzer in einem Haufen
enum Z { FREI, LIEGT, ROLLT, SOG, SCHUSS, DECKE, SCHWARM } # DECKE gehört zur Oberfläche einer Schicht, siehe decke.gd. SCHWARM folgt einem Magneten, siehe schwarm.gd

const MAX := 6000
const FORMEN := 5
const RASTER := 128
const ZELLE := 1.0
static var SCHWERKRAFT := 13.0        # Nachwirkung "Federleicht" senkt sie
const HALT_JE_BILD := 90            # so viele Teile je Bild auf Halt prüfen, alle in gut einer Sekunde
const HALT_FALLEN := 12             # so viele beginnen höchstens je Bild zu fallen
const HALT_AKTIV := 450
const HALT_LUFT := 0.08
const DRAENGELN_S := 5.0               # so lange drängen sich rollende Teile, danach bleibt eins am Boden haften, statt am Hang ewig zu zappeln
const RINGBONUS := 1.3              # geröstet durch den Feuerring
const HAAR_NORMAL := Color("a5441a")
static var HAARFARBE := HAAR_NORMAL   # Nachwirkung "Goldstaub" vergoldet sie

var gelaende: Gelaende
var trichter: Array[Vector3] = []   # Mitten der Öffnungen in Ruhelage: 0 = Mühle, danach die Fangtrichter
var ringe: Array[Transform3D] = []  # Feuerringe vor den Trichtern, Achse Z
var decke: Decke
var schwarm: Schwarm
var spirale := 0.0                    # Ereignishorizont
var planeten: Planeten              # Schicht 20: Loses weicht ihnen aus
var _wer_saugt := 0
var trichter_radius := 2.5
var zielhilfe := 1.0
var koerper: Array[Vector3] = []   # Füße aller Spieler in Ruhehöhe
var muendungen: Dictionary = {}     # Spieler -> {"ort": Vector3, "richtung": Vector3} in Ruhelage
var blickpunkt := Vector3.ZERO      # für die Feinheit beim Zeichnen
var lose := 0                       # liegende und rollende Teile

var _z := PackedByteArray()
var _ort := PackedVector3Array()
var _tempo := PackedVector3Array()
var _dreh: Array[Basis] = []
var _groesse := PackedFloat32Array()
var _farbe := PackedColorArray()
var _menge := PackedFloat64Array()
var _wert := PackedFloat64Array()
var _art := PackedInt32Array()     # Form, Schicht und Fusionsstufe, siehe tank.gd
var _wer := PackedInt32Array()
var _uhr := PackedFloat32Array()
var _rollt_seit := PackedFloat32Array()
var _dauer := PackedFloat32Array()
var _von := PackedVector3Array()
var _schiefe := PackedVector3Array()
var _schl := PackedInt64Array()     # Netzkennung

var _aktiv := PackedInt32Array()
var _frei := PackedInt32Array()
var _kopf := PackedInt32Array()     # Raster: erstes Teil je Zelle
var _naechst := PackedInt32Array()
var _davor := PackedInt32Array()
var _zelle := PackedInt32Array()
# Zeichnen: je Form drei Feinheiten. Jede Liste ist lückenlos, damit nur Sichtbares Zeit kostet.
const STUFEN := 3
const NAH_M := 5.5
const FERN_M := 20.0
var _mm: Array[MultiMesh] = []
var _knoten: Array[MultiMeshInstance3D] = []
var _belegt: Array[PackedInt32Array] = [] # je MultiMesh: Platz -> Teil
var _platz := PackedInt32Array()          # Teil -> Platz
var _in := PackedInt32Array()             # Teil -> MultiMesh oder -1
var _lage: Array[Transform3D] = []
var _pruef := 0
var _halt := 0
var _wuerfel := RandomNumberGenerator.new()
var _nach_schl: Dictionary = {}
var _zaehler := 0
var _bild := 0
var _sorte: Dictionary = {}               # Schicht -> erster Platz in _mm
var _kugel: Dictionary = {}               # fliegt als getrocknete Schlammkugel
var _kugel_mm: MultiMesh
var _glut := PackedFloat32Array()         # Teil -> glüht (Feuerring)

func _init() -> void:
	_z.resize(MAX); _art.resize(MAX)
	_ort.resize(MAX); _tempo.resize(MAX); _von.resize(MAX); _schiefe.resize(MAX)
	_groesse.resize(MAX); _menge.resize(MAX); _wert.resize(MAX); _uhr.resize(MAX); _rollt_seit.resize(MAX); _dauer.resize(MAX)
	_farbe.resize(MAX); _wer.resize(MAX); _schl.resize(MAX)
	_naechst.resize(MAX); _davor.resize(MAX); _zelle.resize(MAX)
	_zelle.fill(-1)
	_kopf.resize(RASTER * RASTER)
	_kopf.fill(-1)
	_dreh.resize(MAX)
	_dreh.fill(Basis())
	_platz.resize(MAX); _in.resize(MAX); _in.fill(-1)
	_glut.resize(MAX)
	_lage.resize(MAX); _lage.fill(Transform3D())
	for i in range(MAX - 1, -1, -1):
		_frei.append(i)

func _ready() -> void:
	_sorte_bauen(1)

## Jede Schicht hat ihre eigenen Netze: je Form drei Feinheiten. Die Liste _mm wächst mit jeder neuen Sorte.
func _sorte_bauen(schicht: int) -> void:
	var t := Thema.fuer(schicht)
	if _sorte.has(schicht):
		return
	for andere: int in _sorte: # gleiche Netze werden geteilt
		if Thema.fuer(andere).sorten[0].datei == t.sorten[0].datei:
			_sorte[schicht] = _sorte[andere]
			return
	_sorte[schicht] = _mm.size()
	for f in FORMEN:
		var so := t.sorten[f]
		if t.stein:
			for name: String in [so.stoff, so.stoff_fern]:
				(Look.material(name) as ShaderMaterial).set_shader_parameter("boden_folgen", true)
		for stufe in STUFEN:
			var mat := Look.material(so.stoff if stufe == 0 else so.stoff_fern)
			var m := MultiMesh.new()
			m.transform_format = MultiMesh.TRANSFORM_3D
			m.use_colors = true
			m.use_custom_data = t.stein
			m.mesh = so.netz(stufe)
			m.instance_count = [90, MAX / FORMEN, MAX / FORMEN][stufe]
			m.visible_instance_count = 0
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = m
			mi.material_override = mat
			mi.custom_aabb = AABB(Vector3(-70, -340, -70), Vector3(140, 390, 140))
			add_child(mi)
			_mm.append(m)
			_knoten.append(mi)
			_belegt.append(PackedInt32Array())

const PERLEN: Array[Color] = [Color(0.10, 0.42, 0.44), Color(0.86, 0.22, 0.16), Color(0.16, 0.34, 0.70), Color(0.95, 0.55, 0.16), Color(0.86, 0.42, 0.50), Color(0.96, 0.90, 0.78), Color(0.42, 0.24, 0.50)]

func _toenung(i: int) -> Color:
	var a := _art[i]
	if Tank.schicht_von(a) == 6 and Tank.stufe_von(a) == 0:
		if i % FORMEN == 2: # Glasperlen von einer gerissenen Kette
			return PERLEN[i / FORMEN % PERLEN.size()]
		return (Color(1.7, 1.25, 0.5) if Tank.form_von(a) == 4 else Thema.muenzton(_farbe[i])) if i % FORMEN == 0 else Color.WHITE
	return _farbe[i] if not Tank.schicht_von(a) in [3, 4, 8] or Tank.stufe_von(a) > 0 else (Color(2.2, 1.35, 0.3) if Tank.form_von(a) == 4 else Color.WHITE)

func _nachfaerben(i: int) -> void:
	if _in[i] < 0:
		return
	var m := _mm[_in[i]]
	m.set_instance_color(_platz[i], _toenung(i).lerp(Color(2.4, 0.9, 0.25), 0.55 * _glut[i]))
	if Tank.schicht_von(_art[i]) == 9: # Salz trägt seine Farbe als Nummer, Goldkörner sind Bernstein und leuchten
		var gold := Tank.form_von(_art[i]) == 4
		m.set_instance_custom_data(_platz[i], Look.salz_wert(0, 1.0 if gold else _glut[i], 1 if gold else salzfarbe(_farbe[i]), fmod(i * 0.618, 1.0)))
	elif Tank.schicht_von(_art[i]) == 11 and m.use_custom_data: # Lacksplitter tragen eine der drei Farben ihrer Spitzen
		m.set_instance_color(_platz[i], Color.WHITE * (1.0 + _glut[i]))
		m.set_instance_custom_data(_platz[i], Color(0, 0, _spitzenton(_farbe[i]), fmod(i * 0.618, 1.0)))
	elif m.use_custom_data:
		m.set_instance_custom_data(_platz[i], Color(0, 0.0 if Tank.schicht_von(_art[i]) == 5 else _glut[i], 0, fmod(i * 0.618, 1.0)))

static var _salzfarben: Dictionary = {}

## Die Nummer 0 bis 6 zu einer der sieben Salzfarben
static func salzfarbe(c: Color) -> int:
	var h := c.to_rgba32()
	if not _salzfarben.has(h):
		var best := 0
		for f in 7:
			var q := Color(Look.SALZ_TOENE[f])
			var b := Color(Look.SALZ_TOENE[best])
			if Vector3(q.r - c.r, q.g - c.g, q.b - c.b).length_squared() < Vector3(b.r - c.r, b.g - c.g, b.b - c.b).length_squared():
				best = f
		_salzfarben[h] = best
	return _salzfarben[h]

static func _spitzenton(c: Color) -> float: # 0 Pink, 0,33 Petrol, 0,66 Gelb
	return 0.33 if c.b > c.r else 0.66 if c.g > c.b else 0.0

## Welches der fünf Netze dieses Teil hat. In der Milbenstadt sind nur die mittleren Teile Müllbündel mit Schleife.
func _form(i: int) -> int:
	if Tank.schicht_von(_art[i]) == 20: # drei Sorten Staub, zwei Monde
		return 3 + i % 2 if Tank.form_von(_art[i]) == 5 else i % 3
	if Tank.schicht_von(_art[i]) != 7:
		return i % FORMEN
	return 3 + i % 2 if Tank.form_von(_art[i]) == 5 else i % 3

func _einblenden(i: int, stufe: int) -> void:
	var k: int = _sorte[Tank.schicht_von(_art[i])] + _form(i) * STUFEN + stufe
	if _in[i] == k or _kugel.has(i):
		return
	if _belegt[k].size() >= _mm[k].instance_count: # Nah-Plätze sind knapp
		if _in[i] >= 0:
			return
		k += 1
	_ausblenden(i)
	_in[i] = k
	_platz[i] = _belegt[k].size()
	_belegt[k].append(i)
	_mm[k].visible_instance_count = _belegt[k].size()
	_nachfaerben(i)
	_mm[k].set_instance_transform(_platz[i], _lage[i])
	if _lage[i].origin.y > Kulisse.SONNENLOS and _knoten[k].layers != 1:
		_knoten[k].layers = 1

func _ausblenden(i: int) -> void:
	var k := _in[i]
	if k < 0:
		return
	# das letzte Teil der Liste rückt in die Lücke
	var letzter := _belegt[k].size() - 1
	var j := _belegt[k][letzter]
	var p := _platz[i]
	if j != i:
		_belegt[k][p] = j
		_platz[j] = p
		_nachfaerben(j)
		_mm[k].set_instance_transform(p, _lage[j])
	_belegt[k].resize(letzter)
	_mm[k].visible_instance_count = letzter
	_in[i] = -1

func _stufe_fuer(i: int) -> int:
	var d := _lage[i].origin.distance_squared_to(blickpunkt)
	return 0 if d < NAH_M * NAH_M else (1 if d < FERN_M * FERN_M else 2)

## Reihum prüfen, ob ein Teil feiner oder gröber gezeichnet werden sollte.
func _feinheit_pruefen() -> void:
	for k in MAX / 10:
		_pruef = (_pruef + 1) % MAX
		if _in[_pruef] >= 0:
			_einblenden(_pruef, _stufe_fuer(_pruef))

## Grobe Kugel für weit entfernte Fusseln.
static func knubbel(saat: int) -> Mesh:
	var zufall := RandomNumberGenerator.new()
	zufall.seed = 4 + saat * 31
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	s.radial_segments = 9
	s.rings = 5
	var a := s.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ph := zufall.randf() * 9.0
	for i in v.size():
		var p := v[i]
		v[i] = p * (1.0 + 0.16 * sin(p.x * 9.0 + ph) * cos(p.y * 8.0 + ph) + 0.1 * sin(p.z * 13.0 + ph))
	a[Mesh.ARRAY_VERTEX] = v
	var weiss := PackedColorArray(); weiss.resize(v.size()); weiss.fill(Color.WHITE)
	var kern := PackedVector2Array(); kern.resize(v.size())
	a[Mesh.ARRAY_COLOR] = weiss
	a[Mesh.ARRAY_TEX_UV2] = kern
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

# ---------- Anlegen und Entfernen ----------

## Abgleich zu mehreren: Kennungen aller Teile, die gerade daliegen
func liegende_kennungen() -> PackedInt64Array:
	var l := PackedInt64Array()
	for i in MAX:
		if _z[i] != Z.FREI and _z[i] != Z.DECKE:
			l.append(_schl[i])
	return l

var _fremd: Dictionary = {}

## Was hier liegt, aber beim Gastgeber zweimal hintereinander fehlt, ist dort längst aufgesaugt.
func abgleichen(beim_gastgeber: PackedInt64Array) -> void:
	var da: Dictionary = {}
	for k in beim_gastgeber:
		da[k] = true
	var neu: Dictionary = {}
	for i in MAX:
		if _z[i] == Z.LIEGT and not da.has(_schl[i]):
			if _fremd.has(_schl[i]):
				_entfernen(i)
			else:
				neu[_schl[i]] = true
	_fremd = neu

## Die Decke der neuen Schicht zählt wieder von vorn. Liegt oben noch ein altes Teil mit derselben Nummer, bekommt es
## eine eigene, sonst fände es niemand mehr und es ließe sich nie einsaugen.
func _umnummern(kennung_nr: int) -> void:
	var alt: int = _nach_schl.get(kennung_nr, -1)
	if alt < 0:
		return
	var neu := kennung_nr
	while _nach_schl.has(neu):
		neu += 1_000_000_000_000
	_schl[alt] = neu
	_nach_schl[neu] = alt

func neue_kennung() -> int:
	_zaehler += 1
	return Netz.eigene_id() * 10_000_000 + _zaehler

func anlegen(ort: Vector3, tempo: Vector3, menge := 1.0, wert := 1.0, farbe := Color.TRANSPARENT, art := 0, kennung := -1) -> int:
	if _frei.is_empty():
		return -1
	var i := _frei[_frei.size() - 1]
	_frei.resize(_frei.size() - 1)
	if kennung < 0:
		kennung = neue_kennung()
	_z[i] = Z.ROLLT
	_ort[i] = ort
	_tempo[i] = tempo
	_menge[i] = menge
	_wert[i] = wert
	_art[i] = art
	_farbe[i] = Look.fussel_farbe(_wuerfel) if farbe.a == 0.0 else farbe
	_groesse[i] = _groesse_fuer(menge, art)
	if not _sorte.has(Tank.schicht_von(art)):
		_sorte_bauen(Tank.schicht_von(art))
	_dreh[i] = Basis(Vector3.UP, randf() * TAU) if _klatscht(art) else Basis.from_euler(Vector3(randf() * TAU, randf() * TAU, randf() * TAU))
	_uhr[i] = 0.0
	_glut[i] = 0.0
	_schl[i] = kennung
	_umnummern(kennung)
	_nach_schl[kennung] = i
	_lage[i] = Transform3D(_dreh[i].scaled(Vector3.ONE * _groesse[i]), ort)
	_einblenden(i, _stufe_fuer(i))
	_aktiv.append(i)
	lose += 1
	_einsortieren(i)
	return i

## Schlamm rollt nicht: Er klatscht flach hin und bleibt mit dem Bauch nach unten liegen.
static func _klatscht(art: int) -> bool:
	return Tank.schicht_von(art) == 4 and Tank.stufe_von(art) == 0

static func _groesse_fuer(menge: float, art: int) -> float:
	var stufe := Tank.stufe_von(art)
	if stufe > 0: # Gepresstes: klein, aber dick
		return (0.95 + 0.2 * stufe) * clampf(pow(menge / float(Tank.flocke.get(Tank.schicht_von(art), 1.0)), 0.33), 0.5, 1.0)
	var schicht := Tank.schicht_von(art)
	var g := randf_range(0.42, 0.68) * pow(maxf(menge / float(Tank.flocke.get(schicht, 1.0)), 0.2), 0.33)
	return g if schicht == 1 else minf(g * 1.5, 1.05) # größer würde es die Sicht versperren

## Ein Teil der Schichtdecke: liegt, kostet nichts, bewegt sich nur, wenn decke.gd es sagt.
func decke_anlegen(ort: Vector3, groesse: float, menge: float, wert: float, farbe: Color, art: int, kennung_nr: int) -> int:
	var i := anlegen(ort, Vector3.ZERO, menge, wert, farbe, art, kennung_nr)
	if i < 0:
		return -1
	lose -= 1
	_aktiv.resize(_aktiv.size() - 1)
	_z[i] = Z.DECKE
	_groesse[i] = groesse
	_zeigen(i, _dreh[i].scaled(Vector3.ONE * groesse))
	return i

## Aus einem Teil der Decke wird ein loses, das davonrollt.
func losmachen(i: int, tempo: Vector3) -> void:
	_z[i] = Z.ROLLT
	_tempo[i] = tempo
	_uhr[i] = 0.0
	_aktiv.append(i)
	lose += 1

## Wo die Schüsse eines Spielers gerade sind.
func schuesse_von(wer: int) -> PackedVector3Array:
	var o := PackedVector3Array()
	for i in _aktiv:
		if _z[i] == Z.SCHUSS and _wer[i] == wer:
			o.append(_ort[i])
	return o

func plaetze_frei() -> int:
	return _frei.size()

## Reserviert zusammenhängende Kennungen, damit alle Mitspieler dieselben Teile meinen.
func kennungen_holen(n: int) -> int:
	var erste := Netz.eigene_id() * 10_000_000 + _zaehler + 1
	_zaehler += n
	return erste

func ist_lose(kennung_nr: int) -> bool:
	var i: int = _nach_schl.get(kennung_nr, -1)
	return i >= 0 and (_z[i] == Z.LIEGT or _z[i] == Z.ROLLT or _z[i] == Z.DECKE)

func im_schwarm_von(kennung_nr: int, wer: int) -> bool:
	var i: int = _nach_schl.get(kennung_nr, -1)
	return i >= 0 and _z[i] == Z.SCHWARM and _wer[i] == wer

## Aus Metall und damit etwas für den Magneten
func metall(i: int) -> bool:
	return Tank.schicht_von(_art[i]) == 6 and Tank.stufe_von(_art[i]) == 0 and i % FORMEN in Thema.METALL

## Ein loses Teil hängt sich an den Schwarm eines Spielers.
func in_den_schwarm(kennung_nr: int, wer: int) -> int:
	var i: int = _nach_schl.get(kennung_nr, -1)
	if i < 0 or not ist_lose(kennung_nr):
		return -1
	if _z[i] != Z.ROLLT:
		_aktiv.append(i)
	if _z[i] == Z.DECKE:
		_wer_saugt = wer
		decke.genommen(i)
	else:
		lose -= 1
	_austragen(i)
	_z[i] = Z.SCHWARM
	_wer[i] = wer
	_uhr[i] = 0.0
	_ort[i] += Vector3.UP * _hub(i)
	return i

## Und wieder heraus: fällt (oder fliegt als Schuss) mit diesem Tempo weiter.
func aus_dem_schwarm(i: int, tempo: Vector3, als_schuss := false) -> void:
	_z[i] = Z.SCHUSS if als_schuss else Z.ROLLT
	_tempo[i] = tempo
	_uhr[i] = 0.3 if als_schuss else 0.0
	_rollt_seit[i] = 0.0
	if not als_schuss:
		lose += 1
		_einsortieren(i)

## Legt ein Teil fertig ab, ohne dass es noch rollt. Für große Mengen auf einmal.
func hinlegen(ort: Vector3, wert: float) -> void:
	var i := anlegen(ort, Vector3.ZERO, 1.0, wert)
	if i < 0:
		return
	_z[i] = Z.LIEGT
	_aktiv.resize(_aktiv.size() - 1)
	_zeigen(i, _dreh[i].scaled(Vector3.ONE * _groesse[i]))

## Lose Teile, die aus einer bestimmten Schicht stammen.
func lose_von(schicht: int) -> int:
	var n := 0
	for i in MAX:
		if (_z[i] == Z.LIEGT or _z[i] == Z.ROLLT) and Tank.schicht_von(_art[i]) == schicht:
			n += 1
	return n

## Alles Liegende als [Kennung, Ort, Farbe], für die kleinen Flocken drumherum.
func liegende() -> Array:
	var l := []
	for i in MAX:
		if _z[i] == Z.LIEGT or _z[i] == Z.ROLLT:
			l.append([_schl[i], _ort[i], _farbe[i]])
	return l

func packen() -> Dictionary:
	var o := PackedVector3Array(); var w := PackedFloat32Array(); var f := PackedColorArray(); var k := PackedInt64Array()
	var m := PackedFloat64Array(); var a := PackedInt32Array()
	for i in MAX:
		if _z[i] in [Z.LIEGT, Z.ROLLT, Z.SCHWARM]:
			o.append(_ort[i]); w.append(_wert[i]); f.append(_farbe[i]); k.append(_schl[i]); m.append(_menge[i]); a.append(_art[i])
	return {"o": o, "w": w, "f": f, "k": k, "m": m, "a": a}

func auspacken(d: Dictionary) -> void:
	leeren()
	for j in (d["o"] as PackedVector3Array).size():
		var i := anlegen(d["o"][j], Vector3.ZERO, d["m"][j], d["w"][j], d["f"][j], d["a"][j], d["k"][j])
		if i >= 0:
			_zeigen(i, _dreh[i].scaled(Vector3.ONE * _groesse[i]))

func _entfernen(i: int) -> void:
	if _z[i] == Z.LIEGT or _z[i] == Z.ROLLT:
		lose -= 1
	_z[i] = Z.FREI
	_austragen(i)
	if _nach_schl.get(_schl[i], -1) == i:
		_nach_schl.erase(_schl[i])
	_kugel.erase(i)
	_ausblenden(i)
	_frei.append(i)

## Nimmt ein loses Teil spurlos weg, zum Beispiel weil es mit anderen verklebt.
func wegnehmen(kennung_nr: int) -> void:
	if not ist_lose(kennung_nr):
		return
	var i: int = _nach_schl[kennung_nr]
	if _z[i] == Z.ROLLT:
		_aktiv.remove_at(_aktiv.find(i))
	if _z[i] in [Z.LIEGT, Z.ROLLT]:
		_entfernen(i)

func leeren() -> void:
	for i in MAX:
		if _z[i] != Z.FREI and _z[i] != Z.DECKE: # die Decke räumt sich selbst auf
			_entfernen(i)
	_aktiv.clear()
	lose = 0

func _zelle_von(p: Vector3) -> int:
	var x := clampi(int(p.x / ZELLE) + RASTER / 2, 0, RASTER - 1)
	var z := clampi(int(p.z / ZELLE) + RASTER / 2, 0, RASTER - 1)
	return z * RASTER + x

func _einsortieren(i: int) -> void:
	var c := _zelle_von(_ort[i])
	if c == _zelle[i]:
		return
	_austragen(i)
	var k := _kopf[c]
	_naechst[i] = k
	_davor[i] = -1
	if k >= 0:
		_davor[k] = i
	_kopf[c] = i
	_zelle[i] = c

func _austragen(i: int) -> void:
	var c := _zelle[i]
	if c < 0:
		return
	if _davor[i] >= 0:
		_naechst[_davor[i]] = _naechst[i]
	else:
		_kopf[c] = _naechst[i]
	if _naechst[i] >= 0:
		_davor[_naechst[i]] = _davor[i]
	_zelle[i] = -1

# ---------- Suchen ----------

## Lose Teile im Kegel, das nächste zuerst. Gibt Indizes zurück.
func im_kegel(ort: Vector3, richtung: Vector3, weite: float, cos_winkel: float, nah := 1.2) -> PackedInt32Array:
	var funde: Array[Vector2] = []
	var x0 := clampi(int((ort.x - weite) / ZELLE) + RASTER / 2 - 1, 0, RASTER - 1)
	var x1 := clampi(int((ort.x + weite) / ZELLE) + RASTER / 2 + 1, 0, RASTER - 1)
	var z0 := clampi(int((ort.z - weite) / ZELLE) + RASTER / 2 - 1, 0, RASTER - 1)
	var z1 := clampi(int((ort.z + weite) / ZELLE) + RASTER / 2 + 1, 0, RASTER - 1)
	for cz in range(z0, z1 + 1):
		for cx in range(x0, x1 + 1):
			var i := _kopf[cz * RASTER + cx]
			while i >= 0:
				if _z[i] == Z.LIEGT or _z[i] == Z.ROLLT or _z[i] == Z.DECKE:
					var d := _ort[i] - ort
					var l := d.length()
					if l < weite and (l < nah or d.dot(richtung) > l * cos_winkel):
						funde.append(Vector2(l, i))
				i = _naechst[i]
	funde.sort()
	var aus := PackedInt32Array()
	for f in funde:
		aus.append(int(f.y))
	return aus

func naechstes(ort: Vector3, richtung: Vector3, weite: float) -> int:
	var a := im_kegel(ort, richtung, weite, 0.72, 0.0)
	return a[0] if not a.is_empty() else -1

func ort_von(i: int) -> Vector3:
	return _ort[i]

## Ort eines Teils nach Kennung, INF wenn es das nicht mehr gibt.
func ort_zu(kennung_nr: int) -> Vector3:
	var i: int = _nach_schl.get(kennung_nr, -1)
	return _ort[i] if i >= 0 else Vector3.INF

func tempo_von(i: int) -> Vector3:
	return _tempo[i]

func kennung(i: int) -> int:
	return _schl[i]

func teil(i: int) -> Dictionary:
	return {"menge": _menge[i], "wert": _wert[i], "farbe": _farbe[i], "art": _art[i]}

# ---------- Bewegen ----------

## Der Sog zupft an allem im Kegel, bevor es abhebt.
func zupfen(i: int, zug: Vector3) -> void:
	if _z[i] == Z.DECKE:
		decke.zupfen(i, minf(0.5, zug.length()))
		return
	if _z[i] == Z.LIEGT:
		_z[i] = Z.ROLLT
		_uhr[i] = 0.0
		_aktiv.append(i)
	_tempo[i] += zug

## Alles Lose innerhalb von r wandert nach außen, als würde der Boden kippen.
func hinaustreiben(r: float, tempo: float) -> void:
	for i in MAX:
		if (_z[i] == Z.LIEGT or _z[i] == Z.ROLLT) and Vector2(_ort[i].x, _ort[i].z).length() < r:
			var weg := (_ort[i] * Vector3(1, 0, 1)).normalized()
			zupfen(i, weg * maxf(0.0, tempo - _tempo[i].dot(weg)))

func stossen(ort: Vector3, radius: float, tempo: Vector3) -> void:
	for i in im_kegel(ort, Vector3.UP, radius, -1.0):
		var weg := (_ort[i] - ort) * Vector3(1, 0, 1)
		zupfen(i, (weg.normalized() * 1.4 + tempo * 0.35 + Vector3.UP * randf() * 0.8) * 0.4)

func ansaugen(kennung_nr: int, spieler: int, dauer_faktor := 1.0) -> bool:
	var i: int = _nach_schl.get(kennung_nr, -1)
	if i < 0 or not (ist_lose(kennung_nr) or im_schwarm_von(kennung_nr, spieler)):
		return false
	if not _z[i] in [Z.ROLLT, Z.SCHWARM]:
		_aktiv.append(i)
	if _z[i] == Z.DECKE:
		_wer_saugt = spieler
		decke.genommen(i)
	elif _z[i] != Z.SCHWARM:
		lose -= 1
	_z[i] = Z.SOG
	angesaugt.emit(kennung_nr, spieler)
	_austragen(i)
	_wer[i] = spieler
	_von[i] = _ort[i] + Vector3.UP * _hub(i)
	_uhr[i] = 0.0
	var m: Dictionary = muendungen.get(spieler, {"ort": _ort[i], "richtung": Vector3.UP})
	var d := _ort[i].distance_to(m["ort"])
	_dauer[i] = clampf(0.16 + d * 0.055, 0.2, 0.62) * dauer_faktor
	_schiefe[i] = Vector3(randf_range(-1, 1), randf_range(0.2, 1.2), randf_range(-1, 1)) * (0.15 + d * 0.1)
	if Spiel.frei("stachelschlucker") and Tank.schicht_von(_art[i]) >= 11: # im hohen Bogen hinein
		_schiefe[i] = Vector3(randf_range(-0.5, 0.5), 2.6 + d * 0.45, randf_range(-0.5, 0.5))
		_dauer[i] *= 1.35
	return true

## Verschießt ein Teil. Liefert die Kennung.
func schiessen(spieler: int, ort: Vector3, tempo: Vector3, t: Dictionary, kennung_nr := -1) -> int:
	var i := anlegen(ort, tempo, t["menge"], t["wert"], t["farbe"], t["art"], kennung_nr)
	if i < 0:
		return -1
	lose -= 1
	_austragen(i)
	_z[i] = Z.SCHUSS
	_wer[i] = spieler
	if Spiel.frei("schlammkugeln") and Tank.schicht_von(_art[i]) == 4:
		_kugel[i] = true
		_ausblenden(i)
	return _schl[i]

## Lenkt eine Flugbahn, die knapp danebengehen würde, in den nächsten Trichter.
func zielen(ort: Vector3, tempo: Vector3) -> Vector3:
	var flach := Vector2(tempo.x, tempo.z)
	for tr in trichter:
		var h := tr.y - ort.y
		var wurzel := tempo.y * tempo.y - 2.0 * SCHWERKRAFT * h
		if wurzel < 0.0:
			continue
		var ziel := Vector2(tr.x - ort.x, tr.z - ort.z)
		var t := (tempo.y + sqrt(wurzel)) / SCHWERKRAFT
		if t < 0.05 or (flach * t).distance_to(ziel) > trichter_radius + zielhilfe:
			continue
		var innen := Vector2.from_angle(randf() * TAU) * sqrt(randf()) * trichter_radius * 0.55
		var neu := (ziel + innen) / t
		return Vector3(neu.x, tempo.y, neu.y)
	return tempo

func _process(dt: float) -> void:
	schritt(minf(dt, 0.05))

func schritt(dt: float) -> void:
	_bild += 1
	_feinheit_pruefen()
	_halt_pruefen()
	for fuss in koerper:
		_beiseite(fuss, dt)
	var n := 0
	var vorher := _aktiv.size()
	for k in vorher:
		var i := _aktiv[k]
		var weiter := false
		match _z[i]:
			Z.ROLLT: weiter = _rollen(i, dt)
			Z.SOG: weiter = _saugen(i, dt)
			Z.SCHUSS: weiter = _fliegen(i, dt)
			Z.SCHWARM: weiter = schwarm != null and schwarm.bewegen(i, dt)
		if weiter:
			_aktiv[n] = i
			n += 1
	# Während der Schleife neu dazugekommene Teile behalten
	for k in range(vorher, _aktiv.size()):
		_aktiv[n] = _aktiv[k]
		n += 1
	_aktiv.resize(n)
	_kugeln_zeigen()

## Nichts bleibt in der Luft liegen. Reihum wird nachgesehen, ob ein ruhendes Teil noch Halt hat: am Boden oder auf einem
## anderen Teil. Ist der Grund weg (Schicht durchbrochen, Haufen darunter weggesaugt), fällt es, und was darauf lag, gleich danach.
func _halt_pruefen() -> void:
	var fallen := HALT_FALLEN
	for k in HALT_JE_BILD:
		_halt = (_halt + 1) % MAX
		if _z[_halt] != Z.LIEGT or hat_halt(_halt):
			continue
		if _aktiv.size() >= HALT_AKTIV: # sonst ruckelt es, die übrigen kommen gleich dran
			_halt -= 1
			return
		_loslassen(_halt)
		fallen -= 1
		if fallen <= 0:
			return

func _loslassen(i: int) -> void:
	_z[i] = Z.ROLLT
	_uhr[i] = 0.0
	_tempo[i] = Vector3.ZERO
	_aktiv.append(i)

func hat_halt(i: int) -> bool:
	var p := _ort[i]
	if gelaende.im_all(p): # im All braucht nichts Halt
		return true
	var r := _groesse[i] * 0.42
	if p.y <= gelaende.ablage(p) + r + HALT_LUFT:
		return true
	for cz: int in [-RASTER, 0, RASTER]:
		for cx in range(-1, 2):
			var q := _zelle[i] + cz + cx
			if q < 0 or q >= _kopf.size():
				continue
			var j := _kopf[q]
			while j >= 0:
				if j != i:
					var d := p - _ort[j]
					var platz := (r + _groesse[j] * 0.42) * 0.92 + HALT_LUFT
					if d.length_squared() < platz * platz and d.y > d.length() * 0.15:
						return true
				j = _naechst[j]
	return false

## Wer durch einen Haufen läuft, schiebt die großen Teile zur Seite. Sonst steckt der Kopf mitten in einem Keks.
func _beiseite(fuss: Vector3, dt: float) -> void:
	for i in im_kegel(fuss + Vector3.UP * 1.3, Vector3.UP, 3.0, -1.0):
		if _z[i] == Z.DECKE or _groesse[i] < 0.75:
			continue
		var ab := Vector3(_ort[i].x - fuss.x, 0, _ort[i].z - fuss.z)
		var l := ab.length()
		var platz := KOERPER_R + _groesse[i] * 0.5
		if l >= platz:
			continue
		ab = ab / l if l > 0.05 else Vector3(sin(i), 0, cos(i))
		zupfen(i, ab * minf(2.0, (platz - l) * 18.0 * dt) + Vector3.UP * 3.0 * dt)
		_ort[i] += ab * (platz - l) * minf(1.0, dt * 9.0)
		_einsortieren(i)

## Getrockneter Schlamm: rissig und matt wie ein Keks, nur dunkler
static var _kugel_stoff: ShaderMaterial

static func kugel_stoff() -> ShaderMaterial:
	if _kugel_stoff == null:
		_kugel_stoff = Look.stoff("Keks").duplicate()
		for w: Array in [["farbe", Color("#7a553c")], ["kruste", Color("#3d2617")], ["hell", Color("#a3805f")]]:
			_kugel_stoff.set_shader_parameter(w[0], w[1])
	return _kugel_stoff

func _kugeln_zeigen() -> void:
	if _kugel_mm == null:
		if _kugel.is_empty():
			return
		var form := SphereMesh.new()
		form.radius = 0.5
		form.height = 1.0
		form.radial_segments = 20
		form.rings = 12
		_kugel_mm = MultiMesh.new()
		_kugel_mm.transform_format = MultiMesh.TRANSFORM_3D
		_kugel_mm.mesh = form
		_kugel_mm.instance_count = 160
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = _kugel_mm
		mi.material_override = kugel_stoff()
		mi.custom_aabb = AABB(Vector3(-70, -340, -70), Vector3(140, 390, 140))
		add_child(mi)
	var n := 0
	for i: int in _kugel:
		if n < _kugel_mm.instance_count:
			_kugel_mm.set_instance_transform(n, _lage[i])
			n += 1
	_kugel_mm.visible_instance_count = n

## Kitzelrausch: Alles, was liegt, schwebt. Je Form eine andere Höhe, gerechnet wird weiter am Boden.
func schweben(hoch: float, uhr: float) -> void:
	for k in _knoten.size():
		var f := k / STUFEN
		_knoten[k].position.y = hoch * (0.5 + 2.4 * fmod(f * 0.618, 1.0) + 0.3 * sin(uhr * 1.7 + f * 2.1))

func _hub(i: int) -> float:
	return _knoten[_in[i]].position.y if _in[i] >= 0 else 0.0

func _zeigen(i: int, b: Basis) -> void:
	_lage[i] = Transform3D(b, _ort[i] if not _z[i] in [Z.SOG, Z.SCHUSS, Z.SCHWARM] else _ort[i] - Vector3.UP * _hub(i))
	if _in[i] >= 0:
		_mm[_in[i]].set_instance_transform(_platz[i], _lage[i])
		if _lage[i].origin.y > Kulisse.SONNENLOS and _knoten[_in[i]].layers != 1: # kommt ans Licht: sofort wieder mit Schatten
			_knoten[_in[i]].layers = 1

var _tiefe_nr := 0

## Je Bild ein Netz: Liegen alle seine Teile tiefer, als die Sonne reicht, braucht es für sie keinen Schatten (siehe Kulisse).
func tief_sortieren(zeigen: bool) -> void:
	_tiefe_nr = (_tiefe_nr + 1) % _knoten.size()
	var k := _tiefe_nr
	if zeigen:
		_knoten[k].layers = 1
		return
	if _belegt[k].is_empty() or _knoten[k].layers != 1:
		return
	for i in _belegt[k]:
		if _lage[i].origin.y > Kulisse.SONNENLOS:
			return
	_knoten[k].layers = Kulisse.TIEF

## Schwerelos: Es gleitet aus und bleibt nach höchstens sechs Metern stehen. Die Planeten schieben es beiseite.
func _treiben(i: int, dt: float) -> bool:
	var v := Sternstaub.treiben(_tempo[i], dt)
	var p := _ort[i] + v * dt
	if planeten:
		p = planeten.schieben(p, _groesse[i] * 0.4)
	p = gelaende.im_kugelraum(p, 1.0)
	var h := gelaende.ablage(p) + _groesse[i] * 0.42
	if p.y < h and p.y > h - 2.5: # auf dem Rasen bleibt es liegen
		p.y = h
		v.y = maxf(v.y, 0.0)
	var weg := p - _ort[i]
	_ort[i] = p
	_tempo[i] = v
	_einsortieren(i)
	var l := weg.length()
	if l > 0.0005:
		_dreh[i] = _dreh[i].rotated(weg.cross(Vector3(0.3, 0.8, 0.5)).normalized(), l * 0.9)
	_zeigen(i, _dreh[i].scaled(Vector3.ONE * _groesse[i]))
	_uhr[i] = _uhr[i] + dt if v.length_squared() < 0.02 else 0.0
	if _uhr[i] > 0.3:
		_z[i] = Z.LIEGT
		_rollt_seit[i] = 0.0
		_dreh[i] = _dreh[i].orthonormalized()
		return false
	return true

const FANG := 1.25                     # im All zieht der Trichter etwas weiter an als sonst
const SCHUSS_S := 3.0                  # so lange fliegt dort ein Schuss, dann treibt er

## Im All fliegt alles geradeaus, und der Trichter fängt von jeder Seite.
func _fliegen_im_all(i: int, dt: float) -> bool:
	var v := _tempo[i]
	var p := _ort[i]
	_uhr[i] += dt
	var q := p + v * dt
	for k in trichter.size():
		if trichter[k].y > Gelaende.ALL_AB:
			continue
		var s := Geometry3D.get_closest_point_to_segment(trichter[k], p, q)
		if s.distance_to(trichter[k]) <= trichter_radius * FANG:
			flug_s = _uhr[i]
			getroffen.emit(_wer[i], teil(i), s, k)
			_entfernen(i)
			return false
	_ort[i] = q
	var l := v.length()
	var vz := v / maxf(l, 0.001)
	var g := _groesse[i] * smoothstep(-0.05, 0.4, _uhr[i])
	var seite := vz.cross(Vector3.UP if absf(vz.y) < 0.95 else Vector3.RIGHT).normalized()
	var hoch := seite.cross(vz)
	var dreh := _uhr[i] * 7.0 + i
	var s2 := seite * cos(dreh) + hoch * sin(dreh)
	_zeigen(i, Basis(s2 * g * 0.88, vz.cross(s2) * g * 0.88, vz * g * 1.3))
	if _uhr[i] > SCHUSS_S or gelaende.im_kugelraum(q, 1.0) != q or planeten and planeten.trifft(q):
		_z[i] = Z.ROLLT
		_uhr[i] = 0.0
		daneben.emit(_menge[i], _wer[i])
		lose += 1
		_tempo[i] = v * 0.3
		_einsortieren(i)
	return true

func _rollen(i: int, dt: float) -> bool:
	if gelaende.im_all(_ort[i]):
		return _treiben(i, dt)
	if gelaende.sterne and gelaende.tief and _ort[i].y < Gelaende.PFUETZE: # durch die Pfütze ins All
		var hin := Vector3(_ort[i].x, 0, _ort[i].z).normalized() * 9.0
		_ort[i] = Gelaende.ALL_MITTE + hin + Vector3(0, 11.0 + fmod(i * 0.618, 1.0) * 5.0, 0)
		_tempo[i] = Vector3(0, -2.0, 0) + hin * 0.3
		return true
	var v := _tempo[i]
	var p := _ort[i]
	var r := _groesse[i] * 0.42
	v.y -= SCHWERKRAFT * dt
	v *= 1.0 - 0.35 * dt
	p += v * dt
	var frei := gelaende.wand_weg(p, r)
	if frei != p: # prallt an der Wand ab
		v = v.bounce(Vector3(-p.x, 0, -p.z).normalized()) * 0.45
		p = p.move_toward(frei, 0.4) # wer noch hinter den Falten steckt, kommt hervor, statt zu springen
	var platt := _klatscht(_art[i])
	var luft := _groesse[i] * 0.18 if platt else r
	var boden := gelaende.ablage(p) + luft
	var am_boden := false
	if p.y <= boden:
		var nrm := gelaende.ablage_normale(p)
		var hinein := v.dot(nrm)
		if hinein < 0.0:
			if hinein < -3.0:
				aufgekommen.emit(p, -hinein)
			v -= nrm * hinein * (1.32 if hinein < -1.2 else 1.0)
		p.y = boden
		am_boden = true
		v *= maxf(0.0, 1.0 - (3.4 if _rollt_seit[i] < DRAENGELN_S or gelaende.auf_der_lippe(p) else 40.0) * dt)
	# Nachbarn wegdrücken, damit Haufen auch Haufen bleiben
	_rollt_seit[i] += dt
	if (i + _bild) & 1 == 0 and _rollt_seit[i] < DRAENGELN_S:
		var c := _zelle[i]
		for cz: int in [-RASTER, 0, RASTER]:
			for cx in range(-1, 2):
				var q := c + cz + cx
				if q < 0 or q >= _kopf.size():
					continue
				var j := _kopf[q]
				while j >= 0:
					if j != i:
						var d := p - _ort[j]
						var platz := (r + _groesse[j] * 0.42) * 0.92
						var l2 := d.length_squared()
						if l2 < platz * platz:
							var l := sqrt(l2)
							var ab := d / l if l > 0.001 else Vector3(0.1, 1, 0).normalized()
							p += ab * (platz - l) * 0.55
							var rein := v.dot(ab)
							if rein < 0.0:
								v -= ab * rein * 1.05
							if ab.y > 0.35:
								am_boden = true
					j = _naechst[j]
	p = gelaende.begrenzen(p, 0.5) if not gelaende.tief or p.y > Gelaende.LIPPE else p
	p.y = maxf(p.y, gelaende.ablage(p) + luft)
	var weg := p - _ort[i]
	_ort[i] = p
	_tempo[i] = v
	_einsortieren(i)
	var flach := Vector3(weg.z, 0.0, -weg.x)
	var l3 := flach.length()
	if l3 > 0.0005 and not platt:
		_dreh[i] = _dreh[i].rotated(flach / l3, l3 / r * 0.8)
	if am_boden and v.length_squared() < 0.12:
		_uhr[i] += dt
	else:
		_uhr[i] = maxf(0.0, _uhr[i] - dt * 0.5)
	_zeigen(i, _dreh[i].scaled(Vector3.ONE * _groesse[i]))
	if _uhr[i] > 0.35:
		_z[i] = Z.LIEGT
		_rollt_seit[i] = 0.0
		_dreh[i] = _dreh[i].orthonormalized()
		return false
	return true

func _saugen(i: int, dt: float) -> bool:
	_uhr[i] += dt
	var t := minf(_uhr[i] / _dauer[i], 1.0)
	var m: Dictionary = muendungen.get(_wer[i], {})
	if m.is_empty():
		_entfernen(i)
		return false
	var ziel: Vector3 = m["ort"]
	var vorn: Vector3 = ziel + (m["richtung"] as Vector3) * (0.5 + _von[i].distance_to(ziel) * 0.28)
	# Erst zögern, dann reißen: die Zeit läuft beschleunigt
	var e := t * t * (0.35 + 0.65 * t)
	var a := _von[i].lerp(_von[i] + _schiefe[i], minf(1.0, e * 2.0)).lerp(vorn, e)
	var p := a.lerp(vorn.lerp(ziel, e), e)
	if spirale > 0.0: # der Ereignishorizont: Alles biegt sich in einer Schraube hinein
		var s := (m["richtung"] as Vector3)
		var q := s.cross(Vector3.UP if absf(s.y) < 0.95 else Vector3.RIGHT).normalized()
		var w := _uhr[i] * 9.0 + i * 0.7
		p += (q * cos(w) + s.cross(q) * sin(w)) * spirale * sin(t * PI) * minf(1.7, 0.12 * _von[i].distance_to(ziel) + 0.25)
	var lauf := p - _ort[i]
	_ort[i] = p
	var g := _groesse[i] * (1.0 if t < 0.7 else lerpf(1.0, 0.22, (t - 0.7) / 0.3))
	g = minf(g, 0.16 + 0.42 * p.distance_to(ziel)) # quetscht sich zusammen, damit nichts die Sicht füllt
	var l := lauf.length()
	if l > 0.001:
		var vz := lauf / l
		var streck := clampf(1.0 + l / maxf(dt, 0.001) * 0.035, 1.0, 2.3)
		var seite := vz.cross(Vector3.UP if absf(vz.y) < 0.95 else Vector3.RIGHT).normalized()
		var hoch := seite.cross(vz)
		var quer := g / sqrt(streck)
		_zeigen(i, Basis(seite * quer, hoch * quer, vz * g * streck))
	if t >= 1.0:
		angekommen.emit(_wer[i], teil(i), p)
		_entfernen(i)
		return false
	return true

func _fliegen(i: int, dt: float) -> bool:
	if gelaende.im_all(_ort[i]):
		return _fliegen_im_all(i, dt)
	var v := _tempo[i]
	var p := _ort[i]
	_uhr[i] += dt
	v.y -= SCHWERKRAFT * dt
	var q := p + v * dt
	var frei := gelaende.wand_weg(q, 0.3)
	if frei != q:
		v = v.bounce(Vector3(-q.x, 0, -q.z).normalized()) * 0.4
		q = frei
	if _glut[i] <= 0.0:
		for k in ringe.size():
			var a := ringe[k].affine_inverse() * p
			var b := ringe[k].affine_inverse() * q
			if a.z * b.z < 0.0 and Vector2(a.x, a.y).lerp(Vector2(b.x, b.y), a.z / (a.z - b.z)).length() < Feuerring.RADIUS:
				_glut[i] = 1.0
				_wert[i] *= RINGBONUS
				_nachfaerben(i)
				geroestet.emit(q, k)
	if v.y < 0.0:
		for k in trichter.size():
			var tr := trichter[k]
			if p.y < tr.y or q.y > tr.y:
				continue
			var s := p.lerp(q, (p.y - tr.y) / maxf(p.y - q.y, 0.0001))
			if Vector2(s.x - tr.x, s.z - tr.z).length() <= trichter_radius:
				flug_s = _uhr[i]
				getroffen.emit(_wer[i], teil(i), s, k)
				_entfernen(i)
				return false
	_ort[i] = q
	_tempo[i] = v
	var l := v.length()
	var g := _groesse[i] * smoothstep(-0.05, 0.4, _uhr[i]) # wächst erst im Flug, sonst verdeckt es das Bild
	var vz := v / maxf(l, 0.001)
	var seite := vz.cross(Vector3.UP if absf(vz.y) < 0.95 else Vector3.RIGHT).normalized()
	var hoch := seite.cross(vz)
	var dreh := _uhr[i] * 7.0 + i
	var s2 := seite * cos(dreh) + hoch * sin(dreh)
	_zeigen(i, Basis(s2 * g * 0.88, vz.cross(s2) * g * 0.88, vz * g * 1.3))
	if q.y < gelaende.hoehe(q.x, q.z) + _groesse[i] * 0.4:
		_z[i] = Z.ROLLT
		_uhr[i] = 0.0
		if _kugel.erase(i): # daneben: zerplatzt wieder zu Schlamm
			_einblenden(i, 1)
		daneben.emit(_menge[i], _wer[i])
		if _glut[i] > 0.0: # daneben: abgekühlt, sonst könnte man endlos rösten
			_glut[i] = 0.0
			_wert[i] /= RINGBONUS
			_nachfaerben(i)
		lose += 1
		_tempo[i] = v * Vector3(0.5, 0.6, 0.5)
		_einsortieren(i)
	return true

# ---------- Verteilen ----------

func rieseln(anzahl: int, zufall: RandomNumberGenerator, basis := -1, wert := 1.0, hoehe := 9.0) -> void:
	for k in anzahl:
		var w := zufall.randf_range(-0.9, 0.9) * Gelaende.HALBWINKEL
		var r := zufall.randf_range(Gelaende.INNEN + 4.0, Gelaende.AUSSEN - 4.0)
		var p := Vector3(sin(w) * r, 0.0, cos(w) * r)
		p.y = gelaende.hoehe(p.x, p.z) + hoehe + zufall.randf() * hoehe
		anlegen(p, Vector3(zufall.randf_range(-1.5, 1.5), 0, zufall.randf_range(-1.5, 1.5)), 1.0, wert, Color.TRANSPARENT, 0, basis + k if basis >= 0 else -1)
