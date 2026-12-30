class_name Wandkram
extends Node3D
## Was in den Falten der Nabelwand steckt. Alles davon lässt sich einsaugen, solange man herankommt. Sinkt der Boden so weit,
## dass niemand mehr hinaufreicht, fällt der Rest von selbst herunter und liegt dann als loses Teil da.
## Über der eigenen Schicht ist die Wand leer: Dort haben die Putzer schon gearbeitet.

const REICHT := 4.5                   # so hoch über dem Boden kommt man mit dem Sauger noch hin
const JE_BILD := 40
const FALLEN := 5                     # so viele lösen sich höchstens zugleich
const FALL_ALLE_S := 0.25
const FARBE := {"keks": Color("c08a4c"), "zwieback": Color("dcae6e"), "chips": Color("efc258"), "kristall": Color("f4ece0"), "kleinkram": Color("b99a62")}

enum Z {VERDECKT, OFFEN, WEG}

class Stueck:
	var z := Z.VERDECKT
	var mm: MultiMesh
	var platz := 0
	var lage: Transform3D
	var farbe := Color.WHITE
	var fuss := Vector2.ZERO          # Stelle am Boden davor
	var eintrag: Array = []           # so kennt es der Sog, siehe beifussel.gd

var welt: Welt
var liste: Array[Stueck] = []         # bleibt vollständig: Die Nummern müssen bei allen Mitspielern gleich sein
var _thema: Thema
var _dran := 0
var _fall_uhr := 0.0
var _faellt := PackedInt32Array()
var _neu := true                      # beim Aufbauen fällt nichts, was zu hoch hängt, ist einfach nicht mehr da

func aufbauen(w: Welt, t: Thema) -> void:
	welt = w
	_thema = t
	name = "Wandkram"

## Übernimmt die Teile eines Wandstücks von Look.wand_bauen
func dazu(wand: Node3D) -> void:
	for m in wand.get_children():
		if not m.has_meta("teile"):
			continue
		var art := str(m.get_meta("art"))
		var l: Array = m.get_meta("teile")
		for i in l.size():
			var s := Stueck.new()
			s.mm = (m as MultiMeshInstance3D).multimesh
			s.platz = i
			s.lage = l[i][0]
			s.farbe = FARBE.get(art, l[i][1])
			var o := s.lage.origin
			s.fuss = Vector2(o.x, o.z).normalized() * minf(Vector2(o.x, o.z).length(), welt.gelaende.wand(o.y) - 0.8)
			liste.append(s)
			if o.y > -_thema.tiefe + 14.0 or not _neu:
				_verstecken(s)

func _ueber_boden(s: Stueck) -> float:
	return s.lage.origin.y - welt.gelaende.hoehe(s.fuss.x, s.fuss.y)

func _process(dt: float) -> void:
	if _neu:
		_neu = false
		for s in liste:
			if s.z != Z.WEG and _ueber_boden(s) > REICHT:
				_verstecken(s)
	if liste.is_empty():
		return
	for k in mini(JE_BILD, liste.size()):
		_dran = (_dran + 1) % liste.size()
		var s := liste[_dran]
		if s.z == Z.OFFEN and not s.eintrag[5]: # eingesaugt
			s.z = Z.WEG
		if s.z == Z.WEG:
			continue
		var hoch := _ueber_boden(s)
		if s.z == Z.VERDECKT and hoch > 0.0:
			s.z = Z.OFFEN
			s.eintrag = [s.mm, s.mm, s.platz, s.lage, s.farbe, true]
			welt.beifussel.anmelden(s.eintrag)
		if hoch > REICHT and Spiel.bin_gastgeber() and _faellt.size() < FALLEN and not _faellt.has(_dran):
			_faellt.append(_dran)
	_fall_uhr += dt
	if not _faellt.is_empty() and _fall_uhr > FALL_ALLE_S and welt.fusselfeld.plaetze_frei() > 400:
		_fall_uhr = 0.0
		_fallen.rpc(_faellt, welt.fusselfeld.kennungen_holen(_faellt.size()))
		_faellt = PackedInt32Array()

@rpc("authority", "call_local", "reliable")
func _fallen(nummern: PackedInt32Array, basis: int) -> void:
	for q in nummern.size():
		if nummern[q] >= liste.size():
			continue
		var s := liste[nummern[q]]
		if s.z == Z.OFFEN and s.eintrag[5]:
			_verstecken(s)
		s.z = Z.WEG
		var menge := Spiel.bal.flocke(_thema.nr)
		var o := s.lage.origin
		var nach_innen := -Vector3(o.x, 0, o.z).normalized()
		welt.fusselfeld.anlegen(o + nach_innen * 0.6, nach_innen * 1.2, menge, menge * float(Spiel.bal.schicht(_thema.nr)["wert"]), s.farbe, Tank.art_fuer(0, _thema.nr), basis + q)

func _verstecken(s: Stueck) -> void:
	s.z = Z.WEG
	if not s.eintrag.is_empty():
		s.eintrag[5] = false
	s.mm.set_instance_transform(s.platz, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -200, 0)))

func _exit_tree() -> void:
	for s in liste: # die Netze gibt es gleich nicht mehr
		if not s.eintrag.is_empty():
			s.eintrag[5] = false
