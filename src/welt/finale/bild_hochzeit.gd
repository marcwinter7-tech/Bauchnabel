class_name BildHochzeit
extends Finalebild
## Bild 6: Die Hochzeit. Durch den Spalt im Hemd fällt ein Streifen Licht. Man sitzt nebeneinander auf der Lichterkette und schaut.
## Orgel, die letzten zwei Töne vom Marsch, "Ja." Dann kracht Reis herein, 25 Sekunden lang darf man alles einsaugen.

const AKKORD := 6.0
const MARSCH := 11.0
const FRAGE := 17.0
const JA := 21.5
const REIS := 25.5
const KOERNER := 46
const RAND := 22.3                     # näher kommt man der Nabelmitte nicht, solange es Reis regnet
const SAUG_WEIT := 12.0
const DANKE_NACH := 2.5
const REIHE := 23.4                    # vorn am Nabelrand, dort ist der Blick zum Spalt frei

class Korn:
	var n: MeshInstance3D
	var v := Vector3.ZERO
	var dreh := Vector3.ZERO
	var liegt := false
	var sog := -1.0
	var wer := 0

var hemd := Hemd.new()
var klein := KleinerFussel.new()
var _sitz := Vector3.ZERO
var _koerner: Array[Korn] = []
var _kommt := 0
var _reis_s := 25.0
var _gezaehlt := 0.0
var _wert_je := 0.0
var _hub := Feder.new(22.0, 3.4)
var _zahl: Label3D

func beginnen() -> void:
	_reis_s = float(Urnest.zahlen(Spiel.bal)["finale"]["reis_s"])
	f.reisgeld = 0.0
	f.blende.farbe(Color("120c0a"), 0.0, 3.0)
	hemd.welt = welt
	add_child(hemd)
	hemd.dahinter("hochzeit")
	hemd.licht(0.0)
	add_child(klein)
	klein.muetze_auf(true)
	var o := Vector2(-1.6 + 1.2 * mein_platz(), REIHE)
	_sitz = Vector3(o.x, welt.gelaende.hoehe(o.x, o.y) + 1.5, o.y)
	welt.ich.sitzt = true
	welt.haarfeld.raeumen(Vector3(0, 0, REIHE - 3.0), 7.5) # sonst stechen Halme durch das Hemd
	hinsetzen(_sitz, _spalt())
	klein.position = Vector3(3.0, welt.gelaende.hoehe(3.0, REIHE) + 1.42, REIHE)
	klein.look_at(_spalt() * Vector3(1, 0, 1) + Vector3.UP * klein.position.y, Vector3.UP, true)
	klein.ruhe("sitzen", 0.0)
	var schnur := Seil.new("Strick")
	schnur.dicke = 0.05
	add_child(schnur)
	schnur.spannen(Vector3(-6.5, klein.position.y + 0.25, REIHE + 0.1), Vector3(6.5, klein.position.y + 0.25, REIHE + 0.1), 0.8)
	f.ton["gaeste"] = [0.7, 1.0]
	# Der Reis ist so viel wert wie eine gute Minute Arbeit am Ende dieser Schicht.
	var lage: Dictionary = Spiel.stand.lagen.get(Nieser.BRUNO_ENDE, {})
	_wert_je = float(lage.get("verdient", 0.0)) * 0.06 / KOERNER

func _spalt() -> Vector3:
	return Hemd.SPALT

func schritt(dt: float) -> void:
	var t := f.t
	hemd.licht(smoothstep(1.0, 5.0, t))
	if jetzt(AKKORD):
		Klang.spiele_flach("orgel_akkord", 1.0, 0.9)
	if jetzt(MARSCH):
		Klang.spiele_flach("marsch_ende")
	if jetzt(FRAGE):
		f.ton["gaeste"] = [0.15, 1.0]
		welt.hinweis.emit("Eine Stimme fragt etwas. Alles hält den Atem an.")
		Klang.spiele_flach("bruno_ha2", 0.8, 0.5)
	if t > FRAGE and t < JA:
		_hub.ziel = Vector3.UP * 0.6 * smoothstep(FRAGE, JA, t)
	if jetzt(JA):
		Klang.spiele_flach("bruno_ja")
		f.blende.sprechen("„Ja.“", 2.6, 110, Color("fff0d0"))
		_hub.ziel = Vector3.ZERO
		_hub.v.y = 7.0
		klein.huepfen(1.5)
		klein.quiek(1.4)
	if jetzt(JA + 2.0):
		f.ton["gaeste"] = [1.0, 1.0]
		Klang.spiele_flach("chor_jubel", 0.9)
	if jetzt(REIS):
		welt.ich.sitzt = false
		welt.ich.schleudern(Vector3(0, 2.0, 1.5))
		welt.einblendung.emit("Reis!", "Alles, was hereinfällt, gehört euch.")
	welt.gelaende.luft = _hub.schritt(dt).y
	welt.ich.ansicht.ruht = t < REIS
	if t < REIS:
		welt.ich.sitzt = true
		welt.ich.ort = _sitz
	else:
		_reis(dt)
	var aus := REIS + _reis_s
	if jetzt(aus):
		f.ton["gaeste"] = [0.25, 1.0]
	if jetzt(aus + 1.0) or jetzt(aus + 1.7): # eine Hand klopft von außen zweimal ganz vorsichtig
		Klang.spiele_flach("rums", 0.7, 0.5)
		welt.ich.wackeln(0.9)
		welt.ich.kopfstoss(Vector3(0, -1.2, 0))
		_hub.v.y = -3.0
	if jetzt(aus + DANKE_NACH):
		Klang.spiele_flach("bruno_danke")
		f.blende.sprechen("„Danke, ihr da drin.“", 3.4, 78, Color("fff0d0"))
	if t >= aus + 7.0 and Spiel.bin_gastgeber():
		f.weiter()

# ---------- Reis ----------

func _reis(dt: float) -> void:
	var seit := f.t - REIS
	Klang.schleife("reis", clampf(1.2 - absf(seit - _reis_s * 0.4) / (_reis_s * 0.6), 0.0, 0.8))
	while _kommt < KOERNER and seit > _kommt * (_reis_s * 0.72) / KOERNER:
		_neues_korn(_kommt)
		_kommt += 1
	var ich := welt.ich
	_auffangen(ich)
	var saugt := ich.steuerung.saugen
	var m := ich.muendung()
	var duese: Vector3 = m["ort"]
	for k in _koerner.size():
		var i := _koerner[k]
		if i.n == null:
			continue
		if i.sog >= 0.0:
			_verschlucken(k, i, dt)
			continue
		if not i.liegt:
			i.v.y -= 14.0 * dt
			i.n.position += i.v * dt
			i.n.rotation += i.dreh * dt
			var b := welt.gelaende.hoehe(i.n.position.x, i.n.position.z) + 0.35
			if i.n.position.y < b:
				i.n.position.y = b
				if i.v.y < -3.0:
					Klang.spiele("rums", i.n.position, randf_range(1.4, 1.9), 0.45)
					welt.effekte.zeigen("staub", i.n.position)
					if i.n.position.distance_to(ich.ort) < 9.0:
						ich.wackeln(0.8)
				i.v = Vector3(i.v.x * 0.5, -i.v.y * 0.32, i.v.z * 0.5)
				i.dreh *= 0.5
				if i.v.length() < 1.2:
					i.liegt = true
		if saugt and i.v.length() < 30.0:
			var hin := i.n.position - duese
			if hin.length() < SAUG_WEIT and hin.normalized().dot(ich.blick()) > 0.72:
				i.sog = 0.0
				i.wer = ich.id
				f.sagen("korn", k)

## Beim Reissammeln rutscht niemand in den Nabel: Die Lichterkette am Rand federt einen zurück auf den Bauch.
func _auffangen(ich: Spieler) -> void:
	var weg := Vector2(ich.ort.x, ich.ort.z)
	if weg.length() > RAND:
		return
	var hin := weg.normalized() if weg.length() > 1.0 else Vector2(0, 1)
	var auf := hin * (RAND + 0.4)
	ich.ort = Vector3(auf.x, welt.gelaende.hoehe(auf.x, auf.y) + 0.3, auf.y)
	ich.schleudern(Vector3(hin.x * 5.0, 5.0, hin.y * 5.0))
	Klang.spiele("springfeder", ich.ort, 1.1, 0.7)

func _neues_korn(k: int) -> void:
	var z := RandomNumberGenerator.new()
	z.seed = 5000 + k
	var i := Korn.new()
	i.n = MeshInstance3D.new()
	i.n.mesh = Look.netz("reiskorn", "Reiskorn_%d" % (k % 3))
	i.n.material_override = Look.stoff("Reis")
	i.n.scale = Vector3.ONE * z.randf_range(0.55, 0.95)
	add_child(i.n)
	var von := _spalt() + Vector3(z.randf_range(-3, 3), z.randf_range(-1, 4), 0)
	var ziel := Vector3(z.randf_range(-8, 8), 0, z.randf_range(25, 34))
	var flug := z.randf_range(1.5, 2.1)
	i.n.position = von
	i.v = Vector3((ziel.x - von.x) / flug, (welt.gelaende.hoehe(ziel.x, ziel.z) - von.y) / flug + 7.0 * flug, (ziel.z - von.z) / flug)
	i.dreh = Vector3(z.randf_range(-4, 4), z.randf_range(-4, 4), z.randf_range(-4, 4))
	_koerner.append(i)

func _verschlucken(k: int, i: Korn, dt: float) -> void:
	i.sog += dt / 0.42
	var s: Spieler = welt.spieler.get(i.wer)
	var ziel: Vector3 = s.muendung()["ort"] if s else i.n.position
	var u := smoothstep(0.0, 1.0, i.sog)
	i.n.position = i.n.position.lerp(ziel, 1.0 - pow(1.0 - minf(u, 0.99), dt * 14.0))
	i.n.scale = i.n.scale.lerp(Vector3.ONE * 0.04, 1.0 - exp(-dt * 8.0 * u))
	i.n.rotation += Vector3(9, 12, 0) * dt
	if i.sog >= 1.0:
		i.n.queue_free()
		i.n = null
		_gezaehlt += 1.0
		f.reisgeld += _wert_je
		Klang.spiele("glocke_%d" % (k % 5), ziel, 1.0 + 0.02 * _gezaehlt, 0.8)
		if s and s.lokal:
			s.ansicht.rueckstoss(Vector3(0, 0.3, 1.1))
			welt.hinweis.emit("Reis: %s" % Zahlen.geld(f.reisgeld))

func gesagt(wer: int, was: String, wert: Variant) -> void:
	if was != "korn" or int(wert) >= _koerner.size():
		return
	var i := _koerner[int(wert)]
	if i.n and i.sog < 0.0:
		i.sog = 0.0
		i.wer = wer

func enden() -> void:
	welt.ich.ansicht.ruht = false
	welt.ich.sitzt = false
	welt.gelaende.luft = 0.0
	Klang.schleife("reis", 0.0)
