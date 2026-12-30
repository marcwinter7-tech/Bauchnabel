class_name Klumpen
extends Brocken
## Die Klumpen der Kaugummihöhle: am Boden, an der Wand und frei an Fäden. Frost macht sie zu Glas, ein Stoß zerlegt sie.
## Verliert ein hängender seinen letzten Faden, fällt er.

const BODEN := 0
const WAND := 1
const HAENGT := 2
const GEFALLEN := 3
const STEIGT := 4                     # aufgepumpt auf dem Weg zur Decke
const STEIGT_M_S := 3.2
const BLAEHT := 0.55                  # so viel größer wird er als Blase
const ETAGEN := [4.5, 7.5, 10.5]      # Höhen der hängenden Klumpen über dem Boden
const HART_ZEIGT := 1.0               # so viel Frost sieht man, solange er Glas ist
const TAU_ZEIGT := 0.6

var faeden := Faeden.new()

func aufbauen(w: Welt, m: Masse, t: Thema, anzahl: int, gesichert: Array, _adern: Array = []) -> void:
	welt = w
	masse = m
	thema = t
	var l := Spiel.bal.schicht(t.nr)
	voll = float(l["brocken"][2]["flocken"])
	haerte = float(l["haerte"])
	var z := RandomNumberGenerator.new()
	z.seed = 900 + t.nr
	var ort_anteil: Dictionary = Kaugummi.zahlen(Spiel.bal)["klumpen_ort"]
	for k in anzahl:
		var b := Berg.new()
		b.sorte = t.grosse[k % t.grosse.size()]
		b.radius = z.randf_range(1.25, 2.1)
		var q := float((k * 7) % 10) / 10.0 # gleichmäßig gemischt, auch wenn nach einem Nieser nur ein Teil da ist
		b.wo = BODEN if q < float(ort_anteil["boden"]) else (WAND if q < float(ort_anteil["boden"]) + float(ort_anteil["wand"]) else HAENGT)
		if b.wo == HAENGT:
			b.radius *= 0.85
		_platz_suchen(b, z)
		b.rest = voll
		if k < gesichert.size():
			b.rest = float(gesichert[k][0])
			b.arbeit = float(gesichert[k][1])
			b.schuebe = int(gesichert[k][2])
			if gesichert[k].size() > 3 and int(gesichert[k][3]) == GEFALLEN:
				b.wo = GEFALLEN
		b.y = b.y0
		b.frei = b.rest > 0.0
		b.bild = _bild_bauen(k, z)
		add_child(b.bild)
		liste.append(b)
	faeden.klumpen = self
	faeden.welt = w
	faeden.name = "Faeden"
	add_child(faeden)
	for b in liste: # erst der Platz, dann die Fäden dazwischen
		if b.wo in [BODEN, GEFALLEN]:
			b.y = _soll(b)
		_stellen(b)
	faeden.legen(z)

func _platz_suchen(b: Berg, z: RandomNumberGenerator) -> void:
	for versuch in 60:
		var a := z.randf() * TAU
		var eng := 3.3 if b.wo == BODEN else 2.9
		if b.wo == WAND:
			var p := Vector3(cos(a) * 17.6, z.randf_range(-66.5, -58.6), sin(a) * 17.6)
			var r := minf(17.6, Look.wandradius(p)) - b.radius * 0.35
			b.x = cos(a) * r; b.z = sin(a) * r; b.y0 = p.y
		else:
			var r := sqrt(z.randf_range(16.0, 240.0))
			b.x = cos(a) * r; b.z = sin(a) * r
			b.y0 = INF if b.wo == BODEN else -Thema.fuer(5).tiefe + ETAGEN[z.randi() % 3] + z.randf_range(0.0, 1.2)
		var frei := Vector2(b.x - Fangtrichter.ERSTER.x, b.z - Fangtrichter.ERSTER.y).length() > (3.6 if b.wo != WAND else 0.0)
		for c in liste:
			var hoch := 0.0 if b.wo == BODEN and c.wo == BODEN else (b.y0 if b.wo != BODEN else -68.0) - (c.y0 if c.wo != BODEN else -68.0)
			if Vector3(c.x - b.x, hoch, c.z - b.z).length() < eng * (1.0 - versuch / 80.0):
				frei = false
		if frei:
			return

func _soll(b: Berg) -> float:
	return masse.hoehe(b.x, b.z) + groesse(b) * 0.35 if b.wo in [BODEN, GEFALLEN] else b.y0

func _stellen(b: Berg) -> void:
	var g := groesse(b)
	b.frei = b.rest > 0.0
	b.bild.visible = b.frei
	if not b.frei:
		return
	b.bild.position = Vector3(b.x, b.y, b.z) + b.neig.x
	var weg := (b.bild.position.distance_to(welt.ich.kamera.global_position) if welt.ich else INF) - KAMERA_LUFT
	var dick := 1.0 + BLAEHT * b.luft
	b.bild.scale = Vector3(dick, dick * (1.0 + 0.06 * b.luft * sin(_uhr * 7.0 + b.x)), dick) * minf(g, maxf(weg / 1.2, g * 0.3)) * 2.0
	var st := roundi(b.frost * 40.0) * 100 + roundi(b.arbeit * 12.0)
	if st == b.stufe:
		return
	b.stufe = st
	for mi: MultiMeshInstance3D in b.bild.get_children():
		var c := mi.multimesh.get_instance_custom_data(0)
		mi.multimesh.set_instance_custom_data(0, Color(b.arbeit * 0.7 * b.frost, b.frost, c.b, c.a))

## Das Eis wächst von der Seite her, von der gesprüht wird
func _treffer_merken(k: int) -> void:
	var wer: Spieler = null
	for s: Spieler in welt.spieler.values():
		if wer == null or s.auge().distance_squared_to(ort(k)) * (0.1 if s.werkzeug == "frost" else 1.0) < wer.auge().distance_squared_to(ort(k)) * (0.1 if wer.werkzeug == "frost" else 1.0):
			wer = s
	if wer:
		for mi: MultiMeshInstance3D in liste[k].bild.get_children():
			mi.set_instance_shader_parameter("treffer", (wer.auge() - ort(k)).normalized())

func _process(dt: float) -> void:
	_uhr += dt
	for k in liste.size():
		var b := liste[k]
		if b.rest <= 0.0:
			b.bild.visible = false
			continue
		var war := b.hart
		b.hart = maxf(0.0, b.hart - dt)
		if war > 0.0 and b.hart <= 0.0:
			Klang.spiele("frost_taut", ort(k), 1.0, 0.7)
		var soll_frost := HART_ZEIGT if b.hart > 0.0 else minf(b.arbeit, 1.0) * TAU_ZEIGT
		if soll_frost > 0.0 and b.frost <= 0.0:
			_treffer_merken(k)
		b.frost = move_toward(b.frost, soll_frost, dt * (1.4 if soll_frost > b.frost else 0.35))
		b.zug_uhr -= dt
		var ziel := b.zug * 0.3 if b.zug_uhr > 0.0 else Vector3.ZERO
		if b.wo == HAENGT: # hängt und pendelt leise
			ziel += Vector3(sin(_uhr * 0.7 + k), 0.4 * sin(_uhr * 0.9 + k * 2.0), cos(_uhr * 0.6 + k)) * 0.05 * (1.0 - b.frost)
		b.neig.ziel = ziel
		b.neig.schritt(dt)
		b.luft = move_toward(b.luft, b.luft_soll, dt * 1.6)
		if b.wo == STEIGT:
			_steigen(k, dt)
		else:
			b.luft_soll = 0.0
		if b.wo in [BODEN, GEFALLEN]:
			var soll := _soll(b)
			if b.y > soll + 0.02:
				b.fall += 12.0 * dt
				b.y = maxf(soll, b.y - b.fall * dt)
				if b.y <= soll + 0.02:
					_aufprall(k)
			else:
				b.y = lerpf(b.y, soll, minf(1.0, dt * 4.0))
				b.fall = 0.0
		_stellen(b)

## Weich und noch nie aufgepumpt?
func aufpumpbar(k: int) -> bool:
	var b := liste[k]
	return b.rest > 0.0 and b.hart <= 0.0 and b.wo != STEIGT and not b.gepumpt

## Jemand pustet hinein, er bläht sich.
func schwillt(k: int, anteil: float) -> void:
	liste[k].luft_soll = clampf(anteil, 0.0, 1.0) * 0.7

func steigen(k: int) -> void:
	var b := liste[k]
	if b.rest <= 0.0:
		return
	b.wo = STEIGT
	b.gepumpt = true
	b.fall = 0.0
	Klang.spiele("blase_pustet", ort(k), 0.7)

func _steigen(k: int, dt: float) -> void:
	var b := liste[k]
	b.luft_soll = 1.0
	b.fall = move_toward(b.fall, STEIGT_M_S, dt * 3.0)
	b.y += b.fall * dt
	b.neig.ziel = Vector3(sin(_uhr * 1.3 + k), 0, cos(_uhr * 1.1 + k)) * 0.25
	var g := groesse(b) * (1.0 + BLAEHT)
	if b.y + g * 0.8 < welt.schichtwelt.hoehle.decke_ueber(b.x, b.z):
		return
	# an der Decke platzt er, der Rest fällt herunter
	b.wo = GEFALLEN
	b.fall = 0.0
	b.luft = 0.0
	Klang.spiele("blase_plopp", ort(k), 0.6)
	welt.effekte.zeigen("kaugummi", ort(k))
	welt.effekte.zeigen("kaugummi", ort(k) + Vector3.UP * 0.5)
	if Spiel.bin_gastgeber():
		_arbeit_dazu(k, float(Kaugummi.zahlen(Spiel.bal)["rueckspuelung"]["platzt_arbeit_anteil"]), ort(k) + Vector3.UP * 3.0)

## Ohne Faden kein Halt. Beim Aufprall ist er schon ein Stück gelöst, und was gefroren war, zerspringt.
func fallen(k: int) -> void:
	var b := liste[k]
	if b.wo != HAENGT or b.rest <= 0.0:
		return
	b.wo = GEFALLEN
	b.fall = 0.0
	Klang.spiele("faden_reisst", ort(k))

func _aufprall(k: int) -> void:
	var b := liste[k]
	var wucht := b.fall
	b.fall = 0.0
	if wucht < 3.0:
		return
	var o := ort(k)
	Klang.spiele("klumpen_faellt", o, randf_range(0.9, 1.1), clampf(wucht / 12.0, 0.3, 1.0))
	welt.effekte.zeigen("kaugummi", o)
	b.neig.stoss(Vector3.DOWN * 2.0)
	var weg := welt.ich.ort - o
	if weg.length() < groesse(b) + 1.2: # man wird weich zur Seite gehüpft
		welt.ich.schleudern((weg * Vector3(1, 0, 1)).normalized() * 6.0 + Vector3.UP * 5.0)
	welt.ich.wackeln(0.5 * clampf(1.0 - weg.length() / 18.0, 0.0, 1.0))
	masse.lockern(b.x, b.z, 2.5, 0.6)
	if not Spiel.bin_gastgeber():
		return
	if b.hart > 0.0:
		zerschlagen(k)
	else:
		_arbeit_dazu(k, float(Kaugummi.zahlen(Spiel.bal)["fall_arbeit_anteil"]), o + Vector3.UP)

# ---------- Im Weg, darauf, daneben ----------

func hindernis_weg(p: Vector3, r: float) -> Vector3:
	for b in liste:
		if b.frei:
			var g := groesse(b) * ABSTAND
			if p.y < b.y + g * 0.62 * b.sorte.dicke and p.y + Spieler.AUGE + 0.2 > b.y - g * b.sorte.dicke:
				p = welt._raus(p, b.x, b.z, g + r)
	return p

func im_weg(p: Vector3, r: float) -> bool:
	for b in liste:
		if b.frei:
			var g := groesse(b) * ABSTAND
			if p.y < b.y + g * 0.62 * b.sorte.dicke and p.y + 1.2 > b.y - g and Vector2(p.x - b.x, p.z - b.z).length() < g + r:
				return true
	return false

## Man steht auf einem Klumpen nur, wenn man auch von oben kommt.
func standhoehe(x: float, z: float, h: float) -> float:
	var fuss := welt.ich.ort.y if welt.ich else -INF
	for b in liste:
		if b.frei:
			var g := groesse(b) * 0.92
			var d2 := (x - b.x) * (x - b.x) + (z - b.z) * (z - b.z)
			if d2 < g * g:
				var oben := b.y + sqrt(g * g - d2) * b.sorte.dicke
				if oben < fuss + 0.75:
					h = maxf(h, oben)
	return h

## Die nächste Klumpenoberfläche. Liefert [Nummer, Abstand] oder [-1, INF]
func naechster(p: Vector3, weite: float) -> Array:
	var best := weite
	var n := -1
	for k in liste.size():
		if liste[k].frei:
			var l := ort(k).distance_to(p) - groesse(liste[k])
			if l < best:
				best = l; n = k
	return [n, best if n >= 0 else INF]

# ---------- Frieren ----------

func gefroren(k: int) -> bool:
	return liste[k].rest > 0.0 and liste[k].hart > 0.0

## Nur beim Gastgeber: Frost trifft diese Klumpen, die Kraft teilt sich auf. kraft_je_s zählt, wie lange gesprüht wurde.
func frieren(ziele: PackedInt32Array, geleistet: float, kraft_je_s: float) -> void:
	var da := PackedInt32Array()
	for k in ziele:
		if k >= 0 and k < liste.size() and liste[k].rest > 0.0:
			da.append(k)
	for k in da:
		_frieren_eins(k, geleistet / da.size(), kraft_je_s / da.size())

func _frieren_eins(k: int, arbeit: float, kraft: float) -> void:
	var kette := Spiel.frei("splitterkette")
	var offen := PackedInt32Array()
	if kette:
		for paar: Array in Kaugummi.kette(k, faeden.nachbarn, gefroren, int(Kaugummi.zahlen(Spiel.bal)["kette"]["schritte"])):
			for n: int in faeden.nachbarn.get(paar[0], []):
				if n != k and not gefroren(n) and liste[n].rest > 0.0 and not offen.has(n):
					offen.append(n)
	var t := Kaugummi.frost_teilen(arbeit, kette, gefroren(k), offen.size())
	if gefroren(k):
		liste[k].hart = _haelt()
		_stand_senden(k)
		if t.x > 0.0:
			return # schon Glas und niemand daneben: hält ihn nur kalt
	else:
		_kaelte(k, t.x, kraft)
	for n in offen:
		_kaelte(n, t.y / offen.size(), kraft / offen.size())

func _haelt() -> float:
	return float(Kaugummi.zahlen(Spiel.bal)["frost"]["haelt_s"])

func _kaelte(k: int, arbeit: float, kraft: float) -> void:
	var b := liste[k]
	if b.arbeit >= 1.0:
		b.nach += arbeit / maxf(kraft, 0.001)
		if b.nach >= float(Kaugummi.zahlen(Spiel.bal)["frost"]["neu_frieren_s"]):
			b.nach = 0.0
			b.hart = _haelt()
			_stand_senden(k)
		return
	_arbeit_dazu(k, arbeit / (voll * Spiel.bal.flocke(thema.nr) * haerte), welt.ich.ort)
	if b.arbeit >= 1.0:
		b.hart = _haelt()
		_stand_senden(k)

## Knackt bei jedem Viertel ein Stück ab und meldet den Stand.
func _arbeit_dazu(k: int, anteil: float, von: Vector3) -> void:
	var b := liste[k]
	var vorher := b.arbeit
	b.arbeit = minf(1.0, b.arbeit + anteil)
	if int(vorher * 16.0) != int(b.arbeit * 16.0):
		_stand_senden(k)
	var weg := b.rest - voll * (1.0 - Kaugummi.geloest(b.arbeit))
	if weg > 0.5:
		welt.schichtwelt.schub_senden(k, weg, false, von)

func _stand_senden(k: int) -> void:
	if Netz.verbunden:
		welt.schichtwelt.frost_stand.rpc(k, liste[k].arbeit, liste[k].hart)
	stand_setzen(k, liste[k].arbeit, liste[k].hart, true)

var _klirr_uhr: Dictionary = {}

## Bei allen: neuer Stand eines Klumpens. Wird er gerade zu Glas, hört man es.
func stand_setzen(k: int, arbeit: float, hart: float, eigene := false) -> void:
	var b := liste[k]
	if not eigene:
		b.arbeit = arbeit
	if hart > 0.0 and b.frost < 0.95 and _uhr - float(_klirr_uhr.get(k, -9.0)) > 2.0:
		_klirr_uhr[k] = _uhr
		Klang.spiele("frost_voll", ort(k), 1.0 / pow(groesse(b) / 1.6, 0.4))
		welt.effekte.zeigen("frost", ort(k))
	b.hart = maxf(hart, 0.0) if not eigene else b.hart

## Ohne Frost: Hammer und Harke federn zurück. Ist er Glas, genügt der erste Schlag.
func arbeiten(k: int, geleistet: float, _kraft_je_s: float, von: Vector3) -> void:
	var b := liste[k]
	if b.rest <= 0.0:
		return
	if b.hart > 0.0:
		zerschlagen(k)
		return
	var zaeh := 6.0 if Spiel.frei("frost") else 1.0 # die Kraft des Sprühers zählt nur für Frost
	_arbeit_dazu(k, geleistet / zaeh / (voll * Spiel.bal.flocke(thema.nr) * haerte), von)
	if b.arbeit >= 1.0:
		b.hart = 0.5
		zerschlagen(k)

## Kaugummi klebt im Rohr: Nur das Riesenmaul aus der Überraschungskugel schluckt gefrorene Klumpen am Stück.
func schluckbar(k: int) -> bool:
	return Ueberraschung.hat("maul") and gefroren(k)

func verschlucken(k: int, wer: int, kennung: int) -> void:
	super(k, wer, kennung)
	liste[k].hart = 0.0
	faeden.klumpen_weg(k)

# ---------- Zerschlagen ----------

## Nur beim Gastgeber: Ein Stoß trifft Glas. Mit Splitterkette läuft er durch alles Gefrorene weiter.
func zerschlagen(k: int) -> void:
	if k < 0 or k >= liste.size() or not gefroren(k):
		return
	var schritte := int(Kaugummi.zahlen(Spiel.bal)["kette"]["schritte"]) if Spiel.frei("splitterkette") else 0
	var ks := PackedInt32Array()
	var wann := PackedInt32Array()
	for paar: Array in Kaugummi.kette(k, faeden.nachbarn, gefroren, schritte):
		ks.append(paar[0])
		wann.append(paar[1])
		liste[paar[0]].hart = 60.0 # die Kette läuft schon, hier taut nichts mehr
	var frei := welt.fusselfeld.plaetze_frei() - 300
	var teile := clampi(roundi(voll / 4.5), 3, clampi(frei / ks.size(), 3, 26))
	welt.schichtwelt.klirren.rpc(ks, wann, welt.fusselfeld.kennungen_holen(teile * ks.size()), teile)

## Bei allen: Schritt für Schritt zerspringt die Kette, jeder Ton höher als der vorige.
func klirren(ks: PackedInt32Array, wann: PackedInt32Array, basis: int, teile: int) -> void:
	var takt := float(Kaugummi.zahlen(Spiel.bal)["kette"]["abstand_s"])
	for i in ks.size():
		var k := ks[i]
		liste[k].hart = 60.0
		var los := func() -> void:
			if not is_inside_tree():
				return
			Klang.spiele("splitter", ort(k))
			if i > 0:
				Klang.spiele("splitter_kette", ort(k), pow(2.0, [0, 2, 4, 7, 9, 12, 14, 16][mini(i, 7)] / 12.0))
			zerspringen(k, basis + i * teile, teile)
		if i == 0:
			los.call()
		else:
			get_tree().create_timer(takt * wann[i] + 0.012 * i, false).timeout.connect(los)
	if ks.size() >= 4:
		welt.hinweis.emit("Splitterkette! %d auf einen Schlag." % ks.size())

func zerspringen(k: int, basis: int, teile: int) -> void:
	var b := liste[k]
	if b.rest <= 0.0:
		return
	var o := ort(k)
	var g := groesse(b)
	var flocken := b.rest
	b.rest = 0.0
	b.frei = false
	b.hart = 0.0
	b.schuebe += 1
	b.bild.visible = false
	_streuen(k, o, g, flocken, basis, teile, 5.5)
	welt.schichtwelt.hoehle.splittern(o, g)
	faeden.klumpen_weg(k)
	var weg := welt.ich.ort - o
	welt.ich.wackeln(0.7 * clampf(1.0 - weg.length() / 20.0, 0.0, 1.0))

func _streuen(k: int, o: Vector3, g: float, flocken: float, basis: int, teile: int, wucht: float) -> void:
	var z := RandomNumberGenerator.new()
	z.seed = k * 977 + liste[k].schuebe
	var menge := flocken / maxi(teile, 1) * Spiel.bal.flocke(thema.nr)
	var wert := float(Spiel.bal.schicht(thema.nr)["wert"])
	for q in teile:
		var r := Vector3(z.randfn(), z.randfn() * 0.7 + 0.25, z.randfn()).normalized()
		if liste[k].wo == WAND: # von der Wand weg
			r = (r - Vector3(o.x, 0, o.z).normalized() * 1.2).normalized()
		welt.fusselfeld.anlegen(o + r * g * z.randf_range(0.2, 0.9), r * z.randf_range(1.0, wucht), menge, menge * wert, thema.farbe(z), Tank.art_fuer(0, thema.nr), basis + q)

## Bei allen: ein Stück knackt ab, bevor er ganz bricht.
func schub(k: int, flocken: float, letzter: bool, von: Vector3, basis: int, teile: int) -> void:
	var b := liste[k]
	if letzter:
		zerspringen(k, basis, teile)
		return
	b.rest = maxf(0.0, b.rest - flocken)
	b.schuebe += 1
	var o := ort(k)
	var hin := (von - o).normalized()
	_streuen(k, o + hin * groesse(b) * 0.6, groesse(b) * 0.5, flocken, basis, teile, 3.0)
	b.neig.stoss(hin * 1.6)
	Klang.spiele("splitter", o, randf_range(1.25, 1.5), 0.45)
	welt.effekte.zeigen("frost", o + hin * groesse(b))

func packen() -> Array:
	var a := super()
	for k in a.size():
		a[k].append(GEFALLEN if liste[k].wo == STEIGT else liste[k].wo)
	return a

func abstuerzen() -> void:
	for k in liste.size():
		if liste[k].rest > 0.0:
			liste[k].wo = GEFALLEN
	faeden.alle_weg()
