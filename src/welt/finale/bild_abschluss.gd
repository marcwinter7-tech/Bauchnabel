class_name BildAbschluss
extends Finalebild
## Das Ende des Spiels, solange Rocko noch zu ist, anstelle vom Sprung: alle nebeneinander am Nabelrand, draußen tanzt die Hochzeit,
## Reis und Konfetti fallen, das ganze Orchester spielt. Dann kommt die Endtafel, und bei Bruno geht es von vorn los.

const ABENDS := Color("fff0d6")
const SATZ := 2.6
const JUBEL := 7.6
const ENDE := 9.2
const TAFEL := 13.5
const REIHE := 23.4                    # vorn am Nabelrand, dort ist der Blick zum Spalt frei
const KOERNER := 26

var hemd := Hemd.new()
var klein := KleinerFussel.new()
var _sitz := Vector3.ZERO
var _konfetti: GPUParticles3D
var _koerner: Array[Node3D] = []
var _hopp := 3.0

func beginnen() -> void:
	f.blende.farbe(ABENDS, 1.0, 0.01)
	f.orchester = 10
	f.ton["gaeste"] = [0.55, 1.0]
	hemd.welt = welt
	add_child(hemd)
	hemd.dahinter("hochzeit")
	hemd.licht(1.0)
	welt.haarfeld.raeumen(Vector3(0, 0, REIHE - 3.0), 7.5)
	var g := welt.gelaende
	var x := -1.6 + 1.2 * mein_platz()
	_sitz = Vector3(x, g.hoehe(x, REIHE) + 1.5, REIHE)
	hinsetzen(_sitz, Hemd.SPALT)
	welt.ich.sitzt = true
	welt.ich.ansicht.ruht = true
	add_child(klein)
	klein.muetze_auf(true)
	klein.position = Vector3(2.4, g.hoehe(2.4, REIHE - 2.6) + 0.1, REIHE - 2.6)
	klein.look_at(Hemd.SPALT * Vector3(1, 0, 1) + Vector3.UP * klein.position.y, Vector3.UP, true)
	klein.rotation.y += 2.2            # halb zu einem hin, damit man das Gesicht sieht
	klein.ruhe("sitzen", 0.0)
	_konfetti = BildSprung.konfetti()
	_konfetti.position = Vector3(0, 11.0, 12.0)
	_konfetti.preprocess = 2.5
	add_child(_konfetti)
	_konfetti.emitting = true
	for k in KOERNER:
		var i := MeshInstance3D.new()
		i.mesh = Look.netz("reiskorn", "Reiskorn_%d" % (k % 3))
		i.material_override = Look.stoff("Reis")
		i.scale = Vector3.ONE * (0.4 + 0.25 * fposmod(k * 0.618, 1.0))
		add_child(i)
		_koerner.append(i)
	_reis()

## Reis, der ganz langsam vorbeischwebt. Immer dieselben Körner, sie fangen oben wieder an.
func _reis() -> void:
	for k in _koerner.size():
		var a := fposmod(k * 0.618034, 1.0)
		var b := fposmod(k * 0.414214 + 0.3, 1.0)
		var u := fposmod(f.t * (0.10 + 0.05 * a) + b, 1.0)
		var i := _koerner[k]
		i.position = Vector3(lerpf(-15.0, 15.0, a) + sin(f.t * 0.7 + k) * 0.5, lerpf(19.0, -3.0, u), lerpf(4.0, 17.0, b))
		i.rotation = Vector3(f.t * (0.6 + a), f.t * (0.4 + b), k)

func schritt(_dt: float) -> void:
	var t := f.t
	welt.ich.sitzt = true
	welt.ich.ort = _sitz
	_reis()
	if jetzt(0.25):
		f.blende.farbe(ABENDS, 0.0, 3.0)
	if jetzt(SATZ):
		f.blende.sprechen("Und so kam Bruno doch noch unter die Haube.", 4.4, 60, Color("fff0d0"))
	if jetzt(JUBEL):
		f.ton["gaeste"] = [1.0, 1.0]
		Klang.spiele_flach("chor_jubel", 1.0)
		klein.huepfen(1.4)
		klein.quiek(1.4)
	if jetzt(ENDE):
		Klang.spiele_flach("hauptgewinn")
		f.blende.sprechen("Ende", 4.0, 170, Color("ffd98a"))
	if t > _hopp: # der Kleine kann nicht stillsitzen
		_hopp = t + randf_range(2.2, 4.0)
		klein.huepfen(randf_range(0.7, 1.2))
	if jetzt(TAFEL):
		f.ton["gaeste"] = [0.4, 1.0]
		f.abspann.emit()

func enden() -> void:
	welt.ich.ansicht.ruht = false
	welt.ich.sitzt = false
