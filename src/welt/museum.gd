class_name Museum
extends Node3D
## Was im Lager aus Schicht 6 steht: Gebotszettel und Hammer im Fundbüro, das Regal mit jedem ersten Fund,
## der Münzweg und die drei Großfunde. Wird vom Lagerausbau gefüttert.

const WEG: Array[Vector2] = [Vector2(3.0, 36.0), Vector2(2.2, 38.0), Vector2(1.0, 39.8), Vector2(-0.6, 41.2)]
const FAECHER := 40
const IM_FACH := 0.4                  # Funde sind 1,2 m groß, das Fach 0,57
const IN_KISTE := 0.55
const RITT_S := 7.0
const GRUESST_AB := 6.0

var welt: Welt
var _regal: Node3D                    # die ersten 40 Funde
var _regal_2: Node3D                  # alle weiteren, kommt mit Schicht 8
var _im_regal: Dictionary = {}
var _zettel: Array[Label3D] = []
var _hammer: AnimationPlayer
var _uhr: Node3D
var _ritter: AnimationPlayer
var _kreisel: Node3D
var _kreisel_ap: AnimationPlayer
var _gegruesst := false
var _dreht := 0.0                     # so lange tanzt der Kreisel noch
var _reitet := -1.0
var _gier := 0.0

func _ready() -> void:
	Spiel.zugeschlagen.connect(func(_id: String, _b: float, _m: float) -> void:
		regal_fuellen()
		if _hammer:
			_hammer.stop()
			_hammer.play("zuschlag"))
	Spiel.basar_geaendert.connect(func(_neu: Dictionary) -> void: regal_fuellen())
	Spiel.fund_gemacht.connect(func(_id: String, _b: float) -> void: regal_fuellen())

func dazu(name: String, n: Node3D) -> void:
	match name:
		"fundbuero":
			_buero(n)
		"fundregal":
			_regal = n
			regal_fuellen()
			Look.pflaster_legen(self, WEG, func(x: float, z: float) -> float: return welt.gelaende.hoehe(x, z))
		"fundregal_2":
			_regal_2 = n
			regal_fuellen()
		"umzugskiste":
			_kiste_fuellen(n)
		"grossfund_uhr":
			_uhr = n
			_kollision_weg(n)
			var ap := n.find_child("AnimationPlayer", true, false) as AnimationPlayer
			ap.play("aufklappen")
		"grossfund_ritter":
			_kollision_weg(n)
			_ritter = n.find_child("AnimationPlayer", true, false)
			_ritter.play("aufstehen")
			_ritter.seek(1.19, true)
			_ritter.pause()
		"grossfund_kreisel":
			_kollision_weg(n)
			_kreisel = n
			_kreisel_ap = n.find_child("AnimationPlayer", true, false)
			_kreisel_ap.get_animation("drehen").loop_mode = Animation.LOOP_LINEAR

func _kollision_weg(n: Node3D) -> void:
	(n.find_child("Kollision", true, false) as Node3D).visible = false

func _buero(n: Node3D) -> void:
	var pult := Modelle.laden("auktionspult")
	(n.find_child("Pult", true, false) as Node3D).add_child(pult)
	_hammer = pult.find_child("AnimationPlayer", true, false)
	for k in Versteigerung.PLAETZE:
		var papier := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.62, 0.5)
		q.center_offset = Vector3(0, -0.25, 0)
		papier.mesh = q
		papier.material_override = Look.stoff("PappeRot" if k % 2 == 0 else "PappeBlau")
		var l := Label3D.new()
		l.font = Stil.anzeige()
		l.font_size = 31
		l.pixel_size = 0.0026
		l.modulate = Stil.CREME
		l.outline_size = 0
		l.width = 220
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		l.position = Vector3(0, -0.25, 0.012)
		papier.add_child(l)
		(n.find_child("Zettel_%d" % k, true, false) as Node3D).add_child(papier)
		_zettel.append(l)

## Welches Fach gehört diesem Fund? Reihenfolge wie in den Schichten, damit Lücken zeigen, was noch fehlt.
## Jeder Riese hat sein eigenes Regal, -1 = gehört nicht in dieses.
static func fach(id: String, riese := Riese.BRUNO) -> int:
	var k := 0
	var nummern := Fundstuecke.ARTEN.keys()
	nummern.sort()
	for nr: int in nummern:
		if Riese.von_schicht(Spiel.bal, nr) != riese:
			continue
		for a: Array in Fundstuecke.ARTEN[nr]:
			if a[0] == id:
				return k
			k += 1
	return -1

## Was bei Bruno zuletzt gefunden wurde, liegt obenauf: so viel, wie Plätze in der Kiste sind.
func _kiste_fuellen(kiste: Node3D) -> void:
	var l: Array = Spiel.stand.funde.keys().filter(func(id: String) -> bool: return fach(id, Riese.BRUNO) >= 0)
	l.sort_custom(func(a: String, b: String) -> bool: return fach(a, Riese.BRUNO) > fach(b, Riese.BRUNO))
	for k in l.size():
		var platz := kiste.find_child("Fach_%02d" % k, true, false) as Node3D
		if platz == null:
			return
		var n := Fundstuecke.modell(l[k])
		n.scale = Vector3.ONE * IN_KISTE
		platz.add_child(n)

func regal_fuellen() -> void:
	var riese := Riese.von_schicht(Spiel.bal, Spiel.stand.schicht_nr) # jeder Riese hat seine eigenen Funde im Regal
	for id: String in Spiel.stand.funde:
		var k := fach(id, riese)
		var regal := _regal if k < FAECHER else _regal_2
		if k < 0 or k >= FAECHER * 2 or regal == null or _im_regal.has(id):
			continue
		var n := Fundstuecke.modell(id)
		n.scale = Vector3.ONE * IM_FACH
		n.rotation.y = 0.4 * sin(k * 2.4)
		(regal.find_child("Fach_%02d" % (k % FAECHER), true, false) as Node3D).add_child(n)
		_im_regal[id] = true

func _process(dt: float) -> void:
	for k in _zettel.size():
		var papier := _zettel[k].get_parent() as Node3D
		papier.visible = k < Spiel.stand.auktionen.size()
		if papier.visible:
			var a: Array = Spiel.stand.auktionen[k]
			_zettel[k].text = "%s\n%s" % [Fundstuecke.name_von(str(a[0])), Zahlen.geld(float(a[1]) * Versteigerung.gebot(Versteigerung.schritt(Spiel.bal, float(a[2]))))]
			papier.rotation.x = 0.12 * sin(Time.get_ticks_msec() * 0.0021 + k)
	if _uhr: # zeigt die gespielte Zeit
		var t := Spiel.stand.spielzeit
		for z: Array in [["Zeiger_Stunde", 43200.0], ["Zeiger_Minute", 3600.0], ["Zeiger_Sekunde", 60.0]]:
			(_uhr.find_child(z[0], true, false) as Node3D).rotation.z = -TAU * fposmod(t, z[1]) / float(z[1])
	if _ritter:
		var weit := welt.ich.ort.distance_to(_ritter.get_parent().global_position)
		if weit < GRUESST_AB and not _gegruesst:
			_gegruesst = true
			_ritter.play("salutieren")
			Klang.spiele("ritter_salut", _ritter.get_parent().global_position + Vector3.UP * 3.0, 1.0, 0.7)
		elif weit > GRUESST_AB * 1.8:
			_gegruesst = false
	_kreisel_drehen(dt)

# ---------- Der Kreisel: E, und man sitzt drauf ----------

func kreisel_nah(p: Vector3) -> bool:
	return _kreisel != null and _reitet < 0.0 and p.distance_to(_kreisel.global_position) < 3.4

func aufsitzen() -> void:
	_reitet = 0.0
	_gier = welt.ich.gier
	welt.ich.sitzt = true
	_antreiben.rpc()

@rpc("any_peer", "call_local", "reliable")
func _antreiben() -> void:
	if _kreisel:
		_dreht = RITT_S + 1.5
		_kreisel_ap.play("drehen")

func _kreisel_drehen(dt: float) -> void:
	if _kreisel == null or _dreht <= 0.0:
		return
	_dreht -= dt
	var kraft := smoothstep(0.0, 2.5, _dreht) * smoothstep(0.0, 1.5, RITT_S + 1.5 - _dreht)
	_kreisel_ap.speed_scale = 0.2 + 1.4 * kraft
	Klang.schleife("kreisel_singt", kraft * clampf(1.2 - welt.ich.ort.distance_to(_kreisel.global_position) / 20.0, 0.0, 1.0), 0.8 + 0.4 * kraft)
	if _dreht <= 0.0:
		_kreisel_ap.pause()
		Klang.schleife("kreisel_singt", 0.0)
	if _reitet < 0.0:
		return
	_reitet += dt
	var ich := welt.ich
	ich.ort = _kreisel.position + _kreisel.basis.orthonormalized() * Vector3(0, 5.0 * _kreisel.scale.y, 0) - Vector3.UP * welt.gelaende.versatz(_kreisel.position.x, _kreisel.position.z)
	ich.gier = wrapf(ich.gier + dt * 5.0 * kraft, -PI, PI)
	ich.wackeln(0.05 * kraft)
	if _reitet > RITT_S or ich.steuerung.springen: # und runter, in die Richtung, in die man gerade schaut
		_reitet = -1.0
		ich.sitzt = false
		ich.schleudern(ich.blick() * Vector3(7, 0, 7) + Vector3.UP * 6.0)
