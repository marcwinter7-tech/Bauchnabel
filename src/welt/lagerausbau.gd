class_name Lagerausbau
extends Node3D
## Das Lager wächst mit: Nach jeder geschafften Schicht steht etwas Neues da. Wird von lager.gd angelegt.

## Name: [Ort, haarfreier Umkreis, ab so vielen geschafften Schichten, Radius zum Drumherumgehen]
const TEILE := {
	"garage": [Vector2(18.8, 33.0), 6.0, 4, 3.4],
	"hundehuette": [Vector2(15.4, 37.4), 2.6, 4, 1.5],
	"badeteich": [Vector2(8.0, 41.5), 5.6, 4, 3.6],
	"lampions": [Vector2(-15.6, 33.4), 4.4, 5, 0.0],
	"trampolin": [Vector2(-10.2, 38.4), 3.0, 5, 0.0],
	"fundbuero": [Vector2(-2.2, 43.9), 5.6, 6, 2.9],
	"fundregal": [Vector2(-7.7, 42.9), 4.6, 6, 1.7],
	"fundregal_2": [Vector2(-21.6, 31.2), 4.6, 7, 1.7],
	"gasometer": [Vector2(19.6, 25.4), 4.7, 8, 2.1],
	"sternwarte": [Vector2(20.6, 38.9), 4.6, 9, 0.0],
	"milbenviertel": [Vector2(-17.6, 40.2), 6.2, 7, 0.0],
	"ringplatz": [Vector2(16.0, 48.0), 7.6, 10, 1.3],
	"dankesbrief": [Vector2(4.6, 51.0), 6.0, 10, 0.0],
	"eierbecherbett": [Vector2(9.2, 36.7), 1.7, 10, 0.75],
	"friseursalon": [Vector2(9.8, 23.8), 4.2, 11, 2.0],
	"glockenturm": [Vector2(-4.7, 28.6), 3.4, 13, 1.35],
	"wolkenanleger": [Vector2(-20.0, 21.5), 4.4, 19, 0.0],
	"grossfund_uhr": [Vector2(4.6, 38.3), 2.6, 99, 1.2],
	"grossfund_ritter": [Vector2(2.3, 43.0), 2.6, 99, 1.0],
	"grossfund_kreisel": [Vector2(-12.6, 43.8), 3.2, 99, 1.5],
	"umzugskiste": [Vector2(-6.2, 40.0), 1.6, 99, 1.0],
}
const NACH_BRUNO := ["ringplatz", "dankesbrief", "eierbecherbett"]
const TIEF := {"milbenviertel": -0.1, "ringplatz": 0.06, "dankesbrief": 0.06, "eierbecherbett": 0.03} # so weit eingesunken, sonst Lager.SENKEN
const KLEINER := {"grossfund_uhr": 0.62, "grossfund_ritter": 0.55, "grossfund_kreisel": 0.62} # im Lager handlicher
const VIERTEL: Array[Vector3] = [Vector3(-2.6, 1.3, -1.1), Vector3(-0.2, 1.3, -1.6), Vector3(-2.9, 1.2, 1.5), Vector3(-0.4, 0.8, 1.0), Vector3(2.6, 1.3, 1.9), Vector3(2.9, 1.0, -2.2)] # Zelte, Feuer, Bühne, Bergstation: x, Radius, z
const STERNWAND: Array[Vector3] = [Vector3(-1.75, 0.7, 1.1), Vector3(-2.0, 0.7, 0.0), Vector3(-1.6, 0.7, -1.2), Vector3(-0.6, 0.7, -1.95), Vector3(0.6, 0.7, -1.95), Vector3(1.6, 0.7, -1.2), Vector3(2.0, 0.7, 0.0), Vector3(1.75, 0.7, 1.1), Vector3(0, 0.45, -0.4)] # ringsum Wand, vorn die Tür, in der Mitte das Stativ
const FLACH := { # siehe flache_stellen: x, Radius, z
	"": [Vector3(-2.1, 1.9, 30.8), Vector3(-1.5, 1.4, 33.4), Vector3(9.1, 1.6, 36.9), Vector3(5.5, 1.3, 27.0), Vector3(6.7, 1.6, 26.4), Vector3(1.2, 1.4, 34.1)],
	"hundehuette": [Vector3(14.4, 1.4, 39.1)],
	"badeteich": [Vector3(5.9, 1.9, 45.6), Vector3(12.7, 1.4, 38.6)],
	"lampions": [Vector3(-16.5, 1.6, 37.4), Vector3(-14.9, 1.4, 29.2)],
	"trampolin": [Vector3(-7.7, 1.8, 37.3), Vector3(-9.1, 1.4, 36.3), Vector3(-10.0, 1.3, 36.0), Vector3(-8.5, 1.4, 39.7)],
	"fundbuero": [Vector3(1.4, 1.5, 41.1)],
	"fundregal": [Vector3(1.4, 1.9, 37.1)],
	"gasometer": [Vector3(21.2, 1.7, 21.8)],
}
const TUCH_HOCH := 0.92                # Sprungtuch des Trampolins
const TUCH_R := 1.65
const WURF := Vector2(8.0, 15.0)       # so schnell wirft es einen mindestens und höchstens hoch

var welt: Welt
var _matte: Node3D
var _da: Dictionary = {}               # Name -> [Node3D, Ruheort, Feder]
var museum := Museum.new()
var laternen: Gaslaternen              # nach Schicht 8
var sternwarte: Sternwarte             # nach Schicht 9
var friseur: Friseursalon
var turm: Glockenturm

## Steht das schon? Das meiste kommt nach einer Schicht, Großfunde sobald sie geborgen sind, das Fundbüro auch mit der Versteigerung.
static func _verdient(name: String, geschafft: int) -> bool:
	if name.begins_with("grossfund_"):
		return Spiel.stand.funde.has(name)
	if name == "umzugskiste": # Brunos Funde ziehen mit um
		return Kaeufe.stufe(Spiel.stand, name) > 0 and Riese.nummer(Spiel.bal, Spiel.stand) != Riese.BRUNO
	if name in NACH_BRUNO: # Ring, Brief und Eierbecher gibt es erst, wenn Bruno geheiratet hat
		return Riese.nummer(Spiel.bal, Spiel.stand) != Riese.BRUNO
	return geschafft >= int(TEILE[name][2]) or name == "fundbuero" and Kaeufe.stufe(Spiel.stand, "versteigerung") > 0

## Hier liegt etwas flach auf der Haut und ragt über den freien Platz hinaus: Dort wächst kein Fell, sonst stechen die Stoppeln durch.
## Die großen Haare bleiben. "" = von Anfang an
static func flache_stellen(name: String) -> Array[Vector3]: # x, Radius, z
	var l: Array[Vector3] = []
	l.assign(FLACH.get(name, []))
	if name == "gasometer":
		for p in Gaslaternen.ORTE:
			l.append(Vector3(p.x, 1.5, p.y))
	return l

static func freie_stellen(geschafft: int) -> Array[Vector3]: # x, Radius, z
	var l: Array[Vector3] = []
	for name: String in TEILE:
		if _verdient(name, geschafft):
			l.append(Vector3(TEILE[name][0].x, TEILE[name][1], TEILE[name][0].y))
	if _verdient("fundregal", geschafft): # der Münzweg bleibt frei
		for p in Museum.WEG:
			l.append(Vector3(p.x, 1.9, p.y))
	if Spiel.stand.nieser > 0:
		l.append(Vector3(Waescheleine.ORT.x, 2.9, Waescheleine.ORT.y))
	if geschafft >= 8:
		for p in Gaslaternen.ORTE:
			l.append(Vector3(p.x, 0.9, p.y))
		l.append(Vector3(Gaslaternen.SCHLAEFER.x, Gaslaternen.SCHLAEFER_R, Gaslaternen.SCHLAEFER.y))
	if geschafft >= 4: # hier kommt die Umbaubank hin, sobald sie gekauft ist
		l.append(Vector3(Umbaubank.ORT.x, 3.0, Umbaubank.ORT.y))
	return l

func hindernisse() -> Array[Vector3]:
	var l: Array[Vector3] = []
	if _da.has("gasometer"):
		for p in Gaslaternen.ORTE:
			l.append(Vector3(p.x, 0.45, p.y))
		l.append(Vector3(Gaslaternen.SCHLAEFER.x, 2.2, Gaslaternen.SCHLAEFER.y))
	for name: String in _da:
		if float(TEILE[name][3]) > 0.0:
			l.append(Vector3(TEILE[name][0].x, TEILE[name][3], TEILE[name][0].y))
	if _da.has("dankesbrief"): # eine Reihe über die ganze Breite der Serviette
		for k in range(-4, 5):
			var p := (_da["dankesbrief"][3] as Basis) * Vector3(k * 1.2, 0, 0)
			l.append(Vector3(TEILE["dankesbrief"][0].x + p.x, 0.6, TEILE["dankesbrief"][0].y + p.z))
	for d: Array in [["milbenviertel", VIERTEL], ["sternwarte", STERNWAND]]: # zwischen Zelten, Feuer und Bühne kann man herumlaufen
		if _da.has(d[0]):
			for h: Vector3 in d[1]:
				var p := (_da[d[0]][3] as Basis) * Vector3(h.x, 0, h.z)
				l.append(Vector3(TEILE[d[0]][0].x + p.x, h.y, TEILE[d[0]][0].y + p.z))
	return l

func aufbauen() -> void:
	museum.welt = welt
	museum.name = "Museum"
	add_child(museum)
	for d: Array in [[Spiel.gekauft, "versteigerung"], [Spiel.gekauft, "umzugskiste"], [Spiel.fund_gemacht, "grossfund_"]]:
		(d[0] as Signal).connect(func(id: String, _x: Variant) -> void:
			if id.begins_with(d[1]):
				welt.lager_wachsen())
	for name: String in TEILE:
		if _verdient(name, Spiel.stand.geschafft):
			_stellen(name)

## Mitten im Spiel: Neues ploppt auf, Haare an der Stelle machen Platz.
func wachsen() -> bool:
	var neu := false
	if Spiel.stand.geschafft == 4:
		_platz_machen(Umbaubank.ORT, 3.0)
	for name: String in TEILE:
		if not _da.has(name) and _verdient(name, Spiel.stand.geschafft):
			neu = true
			var o: Vector2 = TEILE[name][0]
			_platz_machen(o, TEILE[name][1])
			if name == "gasometer":
				for p in Gaslaternen.ORTE:
					_platz_machen(p, 0.9)
				_platz_machen(Gaslaternen.SCHLAEFER, Gaslaternen.SCHLAEFER_R)
			if name == "fundregal":
				for p in Museum.WEG:
					_platz_machen(p, 1.9)
			for f in flache_stellen(name):
				welt.flaum.roden(Vector3(f.x, 0, f.z), f.y)
			_stellen(name)
			(_da[name][2] as Feder).x = Vector3.ONE * -1.0
	return neu

func _platz_machen(o: Vector2, r: float) -> void:
	welt.haarfeld.raeumen(Vector3(o.x, 0, o.y), r)
	welt.flaum.roden(Vector3(o.x, welt.gelaende.hoehe(o.x, o.y), o.y), r)

## Höhe des Sprungtuchs an dieser Stelle, -INF daneben
func tuch(p: Vector3) -> float:
	if _matte == null or Vector2(p.x, p.z).distance_to(TEILE["trampolin"][0]) > TUCH_R:
		return -INF
	return (_da["trampolin"][1] as Vector3).y + TUCH_HOCH

## Jemand landet auf dem Tuch: Es gibt nach und wirft ihn wieder hoch, mit gehaltener Leertaste jedes Mal höher.
func abwerfen(wucht: float, will_hoch: bool) -> float:
	federn.rpc(clampf(wucht / 14.0, 0.25, 1.0))
	return clampf(wucht * (1.12 if will_hoch else 0.78), WURF.x if will_hoch else 0.0, WURF.y)

@rpc("any_peer", "call_local", "unreliable")
func federn(staerke: float) -> void:
	if _matte and is_finite(staerke):
		Look.trampolin_federn(_matte, clampf(staerke, 0.1, 1.0))
		Klang.spiele("faden_boing", _matte.global_position, 1.25 - 0.4 * staerke, 0.4 + 0.6 * staerke)

func _stellen(name: String) -> void:
	var o: Vector2 = TEILE[name][0]
	var g := welt.gelaende
	var n: Node3D
	if name == "friseursalon":
		friseur = Friseursalon.new()
		friseur.welt = welt
		friseur.aufbauen()
		n = friseur
	elif name == "umzugskiste":
		n = RockoPlatzhalter.modell(name)
	elif name == "glockenturm":
		turm = Glockenturm.new()
		turm.welt = welt
		turm.aufbauen()
		n = turm
	elif name == "wolkenanleger":
		n = WolkenPlatzhalter.wolkenanleger()
		n.position = Vector3(o.x, g.hoehe(o.x, o.y), o.y)
		welt.himmelslager.boote = n
	else:
		n = load(Look.M + (name if Modelle.da(name) else name.trim_suffix("_2")) + ".glb").instantiate()
		Look.einkleiden(n)
		Look.lampen(n)
	add_child(n)
	# Der Bauch ist rund: nach der Neigung über die ganze Breite kippen, sonst versinkt eine Seite
	var neigung := Vector3(g.hoehe(o.x - 3.0, o.y) - g.hoehe(o.x + 3.0, o.y), 6.0, g.hoehe(o.x, o.y - 3.0) - g.hoehe(o.x, o.y + 3.0)).normalized()
	n.basis = Basis(Quaternion(Vector3.UP, neigung)) * Basis(Vector3.UP, atan2(Gelaende.START.x - o.x, Gelaende.START.y - o.y))
	n.basis = n.basis.scaled(Vector3.ONE * float(KLEINER.get(name, 1.0)))
	_da[name] = [n, Vector3(o.x, g.hoehe(o.x, o.y) - float(TIEF.get(name, Lager.SENKEN)), o.y), Feder.new(150.0, 9.0), n.basis]
	museum.dazu(name, n)
	match name:
		"gasometer":
			laternen = Gaslaternen.new()
			laternen.welt = welt
			laternen.gasometer = n
			laternen.name = "Gaslaternen"
			add_child(laternen)
		"sternwarte":
			sternwarte = Sternwarte.new()
			sternwarte.welt = welt
			sternwarte.haus = n
			sternwarte.name = "Sternwarte"
			add_child(sternwarte)
			sternwarte.aufbauen()
		"garage":
			if Kaeufe.stufe(Spiel.stand, "saugmobil") > 0 and Spiel.stand.schicht_nr != 4:
				_bewohner(n, "Stellplatz", "saugmobil", 1.0)
		"trampolin":
			_matte = n.find_child("Matte", true, false)
		"milbenviertel":
			_viertel(n)
		"eierbecherbett":
			var u := Urmitbewohner.new()
			u.welt = welt
			u.bett = n.find_child("Liegt", true, false)
			add_child(u)
		"badeteich":
			_bewohner(n, "Ente", "badeente", 0.0)

## Acht Milben wohnen im Viertel: kochen, winken, tanzen vor der Bühne, liegen in der Hängematte
func _viertel(n: Node3D) -> void:
	for k in 8:
		var platz := n.find_child("Platz_%d" % k, true, false) as Node3D
		var m := Modelle.laden("milbe_mittel")
		platz.add_child(m)
		for was: String in ["Koffer", "Klammer", "Zunge"]:
			var teil := m.find_child(was, true, false) as Node3D
			if teil:
				teil.visible = false
		for h: Node3D in m.find_children("Hut_*", "Node3D", true, false):
			h.visible = h.name.begins_with("Hut_" + ["nuss", "party", "erbse", "zylinder"][k % 4]) and k != 7
		for t: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
			t.set_instance_shader_parameter("fell", Milbenvolk.FELLE[(k * 3 + 1) % 8])
		var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var tut: String = ["ruhe", "klopfen", "tanzen", "winken", "tanzen", "tanzen", "ruhe", "jubeln"][k]
		ap.get_animation(tut).loop_mode = Animation.LOOP_LINEAR
		ap.play(tut)
		ap.seek(k * 0.13)

## mass = 1 lässt die Größe, 0 passt das Modell auf 1,5 m ein
func _bewohner(haus: Node3D, marker: String, datei: String, mass: float) -> void:
	var m := haus.find_child(marker, true, false) as Node3D
	var n := Modelle.laden(datei)
	if m == null or n == null:
		return
	if mass == 0.0:
		var lang := 0.1
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			lang = maxf(lang, mi.get_aabb().get_longest_axis_size())
		mass = 1.5 / lang
	for mi: Node3D in n.find_children("Kollision*", "", true, false): # nur zum Rechnen da
		mi.visible = false
	n.scale = Vector3.ONE * mass
	m.add_child(n)

func _process(dt: float) -> void:
	if _da.has("lampions"):
		Look.lampions_wiegen(_da["lampions"][0], Time.get_ticks_msec() * 0.001)
	for name: String in _da:
		var d: Array = _da[name]
		var o: Vector2 = TEILE[name][0]
		var n := d[0] as Node3D
		n.position = (d[1] as Vector3) + Vector3.UP * welt.gelaende.versatz(o.x, o.y)
		var f := d[2] as Feder
		if f.x != Vector3.ZERO:
			n.basis = (d[3] as Basis).scaled(Vector3.ONE * maxf(0.12, 1.0 + f.schritt(dt).x))
			if f.x.length() + f.v.length() < 0.002:
				f.x = Vector3.ZERO
				n.basis = d[3]
