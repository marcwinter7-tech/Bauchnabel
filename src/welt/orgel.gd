class_name Orgel
extends Node3D
## Das Ende von Schicht 8: Fünf Korken kommen durch die Luke, stecken in den Schloten, eine Zündschnur läuft um alle herum.
## Ein Funke, eine halbe Sekunde Stille, dann spielt der Bauch einen Akkord und hebt alle bis über den Nabelrand.
## Der Gastgeber entscheidet, wer was trägt und wann es weitergeht. Bild und Fahrt laufen überall nach derselben Uhr.

enum P {WARTET, KORKEN, SCHNUR, BRENNT, STILLE, AKKORD, WEISS, VORBEI}
enum K {SEILT, LIEGT, GETRAGEN, STECKT, FLIEGT}

const ABSEILEN_S := 5.0
const KORKEN_NAH := 2.9
const SCHLOT_NAH := 3.4
const RADIUS := 3.7                   # im Kreis um die Mitte warten die Korken
const STILLE_S := 0.5
const AUF_AB := 1.9                   # so lange steht man noch zwischen den Säulen
const AUF_S := 2.6
const OBEN := Vector3(0, 9.0, 6.0)
const RUND_AB := AUF_AB + AUF_S       # ab hier schwebt man über dem Rand
const RUND_S := 5.0
const FALL_S := 3.4
const AKKORD_S := RUND_AB + RUND_S + FALL_S
const PUNKT_M := 0.6
const STUECK := 24                    # so viele Punkte hat ein fertiges Stück Schnur
const DICK := 0.055

class Korken:
	var art := K.SEILT
	var wer := 0
	var ort := Vector3.ZERO           # Unterseite, Ruhehöhe
	var schlot := -1
	var bild: Node3D
	var seil: MeshInstance3D
	var ap: AnimationPlayer
	var weg := Vector3.ZERO
	var hieb := 0.0                   # federt beim Hineinschlagen

class Strang:                         # ein Ende der Zündschnur
	var wer := 0
	var punkte := PackedVector3Array()
	var stuecke: Array[MeshInstance3D] = []
	var gebaut := 0                   # so viele Punkte stecken in fertigen Stücken

var welt: Welt
var phase := P.WARTET
var uhr := 0.0
var von_selbst := false
var zug := 0.0                        # Wind aus dem Nabel, legt Haare und Fell um
var korken: Array[Korken] = []
var straenge: Array[Strang] = []
var _saeulen: Node3D
var _oben: Node3D                     # dieselben Säulen über dem Nabelrand
var _start := Vector3.ZERO
var _gier := 0.0
var _funke: Array[Node3D] = []
var _warnen := 0.0
var _selbst_uhr := 0.0

func zahlen() -> Dictionary:
	return Pupsschlote.zahlen(Spiel.bal)["orgel"]

func schlote() -> Schlote:
	return welt.schichtwelt.schlote

func aufbauen(w: Welt, d: Dictionary) -> void:
	welt = w
	name = "Orgel"
	if Spiel.stand.unten_offen():
		phase = P.VORBEI
	else:
		_wieder(d)

func packen() -> Dictionary:
	var l := []
	for s in straenge:
		var p := PackedFloat32Array()
		for q in s.punkte:
			p.append_array([snappedf(q.x, 0.01), snappedf(q.z, 0.01)])
		l.append(Array(p))
	return {"phase": mini(phase, P.SCHNUR) if phase < P.VORBEI else 0, "korken": schlote().korken if schlote() else 0, "schnur": l}

func auspacken(d: Dictionary) -> void:
	if phase == P.WARTET:
		_wieder(d)

## Nach dem Laden: Korken bleiben, die Schnur auch. Nur der Druck beginnt von vorn.
func _wieder(d: Dictionary) -> void:
	if int(d.get("phase", 0)) < P.KORKEN:
		return
	_beginnen(true)
	var bits := int(d.get("korken", 0))
	for k in 5:
		if bits & (1 << k):
			_steckt(k, k, true)
	if int(d["phase"]) >= P.SCHNUR:
		_schnur_an()
		var l: Array = d.get("schnur", [])
		for i in mini(l.size(), straenge.size()):
			for j in range(1, l[i].size() / 2):
				_punkt(i, float(l[i][j * 2]), float(l[i][j * 2 + 1]))

func laeuft() -> bool:
	return phase != P.WARTET

## Ab dem Funken gehört das Bild dem Akkord, Anzeige und Menüs warten.
func kino() -> bool:
	return phase in [P.STILLE, P.AKKORD, P.WEISS]

# ---------- 1: Die Korken kommen ----------

@rpc("authority", "call_local", "reliable")
func _los() -> void:
	_beginnen(false)

func _beginnen(schon_da: bool) -> void:
	if phase != P.WARTET:
		return
	phase = P.KORKEN
	uhr = ABSEILEN_S + 1.0 if schon_da else 0.0
	var garn := CylinderMesh.new()
	garn.top_radius = 0.05
	garn.bottom_radius = 0.05
	garn.height = 1.0
	garn.radial_segments = 8
	garn.rings = 0
	for k in 5:
		var c := Korken.new()
		var w := TAU * (k + 0.5) / 5.0
		c.ort = Vector3(sin(w) * RADIUS, 0, cos(w) * RADIUS)
		c.ort.y = welt.gelaende.hoehe(c.ort.x, c.ort.z)
		c.bild = Modelle.laden("schlotkorken")
		c.ap = c.bild.find_child("AnimationPlayer", true, false)
		c.ap.get_animation("wackeln").loop_mode = Animation.LOOP_LINEAR
		add_child(c.bild)
		c.seil = MeshInstance3D.new()
		c.seil.mesh = garn
		c.seil.material_override = Look.stoff("Strick")
		add_child(c.seil)
		if schon_da:
			c.art = K.LIEGT
			c.seil.visible = false
		korken.append(c)
	if not schon_da:
		Klang.spiele_flach("bauch_rumpelt")
		welt.ich.wackeln(1.6)
		welt.hinweis.emit("Der ganze Boden wackelt! Milben seilen fünf Korken ab: packen und in die Schlote schlagen.")

func _abseilen() -> void:
	for k in 5:
		var c := korken[k]
		if c.art != K.SEILT:
			continue
		var f := clampf((uhr - 0.45 * k) / (ABSEILEN_S - 1.8), 0.0, 1.0)
		var unten := c.ort.y
		var y := lerpf(Schlote.DECKE + 1.5, unten, 1.0 - pow(1.0 - f, 1.6))
		var pendelt := (1.0 - f) * 0.25
		var o := Vector3(c.ort.x * lerpf(0.45, 1.0, smoothstep(0.0, 0.6, f)), y, c.ort.z * lerpf(0.45, 1.0, smoothstep(0.0, 0.6, f)))
		o += Vector3(sin(uhr * 2.3 + k), 0, cos(uhr * 1.9 + k)) * pendelt
		c.bild.position = o
		c.bild.rotation = Vector3(sin(uhr * 2.3 + k) * pendelt * 0.3, uhr * 0.3 * (1.0 - f) + k, 0)
		var lang := Schlote.DECKE + 2.0 - (y + 2.2)
		c.seil.visible = lang > 0.1
		c.seil.position = Vector3(o.x, y + 2.2 + lang * 0.5, o.z)
		c.seil.scale = Vector3(1, maxf(lang, 0.1), 1)
		if f >= 1.0:
			c.art = K.LIEGT
			c.seil.visible = false
			Klang.spiele("kruste_faellt", c.ort, 1.2, 0.7)
			welt.effekte.zeigen("staub", c.ort)

# ---------- 2: Packen, tragen, hineinschlagen ----------

func traegt(id: int) -> int:
	for k in korken.size():
		if korken[k].art == K.GETRAGEN and korken[k].wer == id:
			return k
	return -1

func _korken_bei(p: Vector3) -> int:
	var best := -1
	var nah_ist := KORKEN_NAH
	for k in korken.size():
		if korken[k].art == K.LIEGT and korken[k].ort.distance_to(p) < nah_ist:
			nah_ist = korken[k].ort.distance_to(p)
			best = k
	return best

func _schlot_bei(p: Vector3) -> int:
	for k in 5:
		var m := schlote().muendung[k]
		if schlote().korken & (1 << k) == 0 and Vector2(p.x - m.x, p.z - m.z).length() < SCHLOT_NAH and p.y > m.y - 1.6:
			return k
	return -1

func nah(p: Vector3) -> bool:
	return aufforderung_fuer(p) != ""

func aufforderung() -> String:
	return aufforderung_fuer(welt.ich.ort)

func aufforderung_fuer(p: Vector3) -> String:
	if phase == P.KORKEN and uhr > 1.0:
		if traegt(welt.ich.id) >= 0:
			var k := _schlot_bei(p)
			if k < 0:
				return "Auf einen Schlot damit!  (E: abstellen)"
			return "E: Hineinschlagen!" if schlote().seit_puff(k) == INF else "Er pufft gerade. Warten …"
		return "E: Korken packen" if _korken_bei(p) >= 0 else ""
	if phase == P.SCHNUR:
		if fertig():
			return "E: Zünden!" if _ende_bei(p) >= 0 else ""
		if haelt_ende(welt.ich.id) >= 0:
			return "Um alle Schlote herum!  %d von 5" % umrundet()
		return "E: Zündschnur nehmen" if _ende_bei(p) >= 0 else ""
	return ""

func ziel() -> String:
	match phase:
		P.KORKEN: return "Verkorkt alle fünf Schlote! %d von 5" % stecken()
		P.SCHNUR: return "Zündet die Schnur an ihrem Ende!" if fertig() else "Zündschnur außen um alle Schlote: %d von 5" % umrundet()
	return ""

## Wohin der Pfeil neben dem Ziel zeigt, null = nirgends
func wohin(von: Vector3) -> Variant:
	var ziele: Array[Vector3] = []
	if phase == P.KORKEN:
		if traegt(welt.ich.id) >= 0:
			for k in 5:
				if schlote().korken & (1 << k) == 0:
					ziele.append(schlote().muendung[k])
		else:
			for c in korken:
				if c.art == K.LIEGT:
					ziele.append(c.ort)
	elif phase == P.SCHNUR and haelt_ende(welt.ich.id) < 0:
		for s in straenge:
			if s.wer == 0 or fertig():
				ziele.append(s.punkte[-1])
	ziele.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(von) < b.distance_squared_to(von))
	return null if ziele.is_empty() else ziele[0]

func benutzen() -> void:
	if Netz.verbunden and not Spiel.bin_gastgeber():
		_will.rpc_id(1, welt.ich.ort, welt.ich.blick())
	else:
		_will(welt.ich.ort, welt.ich.blick())

@rpc("any_peer", "call_remote", "reliable")
func _will(p: Vector3, blick: Vector3) -> void:
	if not Spiel.bin_gastgeber():
		return
	var wer := welt._absender()
	if phase == P.KORKEN:
		var hat := traegt(wer)
		if hat < 0:
			var k := _korken_bei(p)
			if k >= 0:
				_packen.rpc(k, wer)
			return
		var s := _schlot_bei(p)
		if s < 0:
			var o := p + Vector3(blick.x, 0, blick.z).normalized() * 1.6
			_abstellen.rpc(hat, o)
		elif schlote().seit_puff(s) < INF:
			_ausgespuckt.rpc(hat, s)
		else:
			_steckt.rpc(hat, s, false)
	elif phase == P.SCHNUR:
		var e := _ende_bei(p)
		if fertig():
			if e >= 0:
				_phase.rpc(P.BRENNT)
		elif haelt_ende(wer) < 0 and e >= 0:
			_ende_nehmen.rpc(e, wer)

@rpc("authority", "call_local", "reliable")
func _packen(k: int, wer: int) -> void:
	korken[k].art = K.GETRAGEN
	korken[k].wer = wer
	Klang.spiele("kruste_hebt", korken[k].ort, 1.3, 0.8)
	if wer == welt.ich.id:
		welt.ich.kopfstoss(Vector3(0, -0.9, 0))

@rpc("authority", "call_local", "reliable")
func _abstellen(k: int, o: Vector3) -> void:
	var r := Vector2(o.x, o.z)
	if r.length() > 14.0:
		r = r.normalized() * 14.0
	korken[k].art = K.LIEGT
	korken[k].ort = schlote().hindernis_weg(Vector3(r.x, welt.gelaende.hoehe(r.x, r.y), r.y), 1.7)
	Klang.spiele("kruste_faellt", korken[k].ort, 1.2, 0.8)
	welt.effekte.zeigen("staub", korken[k].ort)

## Zu früh: Der Schlot pustet den Korken samt Träger wieder weg.
@rpc("authority", "call_local", "reliable")
func _ausgespuckt(k: int, s: int) -> void:
	var c := korken[k]
	var m := schlote().muendung[s]
	Klang.spiele("schlot_piep", m, 0.8)
	Klang.spiele("korken_rein_%d" % s, m, 1.4, 0.5)
	welt.effekte.zeigen("russ", m)
	if c.wer == welt.ich.id:
		welt.ich.schleudern((Vector3(-m.x, 0, -m.z).normalized() * 5.0 + Vector3.UP * 7.0))
		welt.hinweis.emit("Pffft! Zu früh. Zwischen zwei Puffs hineinschlagen.")
	var hin := Vector3(m.x, 0, m.z) * 0.55
	_abstellen(k, hin)

@rpc("authority", "call_local", "reliable")
func _steckt(k: int, s: int, leise: bool) -> void:
	var c := korken[k]
	if c.schlot >= 0:
		return
	c.art = K.STECKT
	c.wer = 0
	c.schlot = s
	c.seil.visible = false
	schlote().korken |= 1 << s
	if leise:
		return
	c.hieb = 1.0
	var m := schlote().muendung[s]
	Klang.spiele("korken_rein_%d" % s, m)
	Klang.spiele("hammer_schlag", m, 0.8, 0.7)
	welt.effekte.zeigen("staub", m)
	if welt.ich.ort.distance_to(m) < 6.0:
		welt.ich.wackeln(0.6)
	var n := stecken()
	if n < 5:
		welt.hinweis.emit("%d von 5 Korken stecken. Hört ihr, wie er brummt?" % n)

func stecken() -> int:
	var n := 0
	for c in korken:
		n += 1 if c.art == K.STECKT else 0
	return n

func _tragen(dt: float) -> void:
	for k in korken.size():
		var c := korken[k]
		c.hieb = maxf(0.0, c.hieb - dt * 2.2)
		match c.art:
			K.LIEGT:
				c.bild.position = c.ort + Vector3.UP * (welt.gelaende.hoehe(c.ort.x, c.ort.z) - c.ort.y)
				c.bild.rotation = Vector3(0, k, 0)
			K.GETRAGEN:
				var s: Spieler = welt.spieler.get(c.wer)
				if s == null:
					if Spiel.bin_gastgeber():
						_abstellen.rpc(k, c.ort)
					continue
				var vorn := Vector3(-sin(s.gier), 0, -cos(s.gier))
				# für einen selbst hängt er vor dem Bauch, die anderen sieht man ihn über dem Kopf stemmen
				var ich := s == welt.ich
				var o := s.ort + (vorn * 2.7 + Vector3.UP * (0.15 + 0.05 * sin(uhr * 9.0) * minf(1.0, s.tempo.length())) if ich else Vector3.UP * 1.95)
				c.ort = o
				c.bild.position = c.bild.position.lerp(o, 1.0 - exp(-dt * 16.0)) if c.bild.position.distance_to(o) < 4.0 else o
				c.bild.rotation = Vector3(0.12 * sin(uhr * 4.5) if ich else 0.0, s.gier, 0.0)
			K.STECKT:
				var m := schlote().muendung[c.schlot]
				var zittern := schlote().brummt
				# erst hochgeholt, dann ein Hieb, der ihn hineintreibt und nachfedern lässt
				var ho := -1.05 + 0.9 * c.hieb * c.hieb + 0.12 * sin(c.hieb * 30.0) * c.hieb + 0.18 * zittern + 0.05 * zittern * sin(uhr * 41.0 + k)
				c.bild.position = m + Vector3.UP * ho
				c.bild.rotation = Vector3(0.05 * zittern * sin(uhr * 33.0 + k), k, 0.05 * zittern * cos(uhr * 37.0 + k))
				if zittern > 0.05 and c.ap.current_animation != "wackeln":
					c.ap.play("wackeln")
			K.FLIEGT:
				c.ort += c.weg * dt
				c.bild.position = c.ort
				c.bild.rotate_x(dt * 9.0)
				if c.ort.y > Schlote.DECKE + 1.5 and c.bild.visible:
					c.bild.visible = false
					welt.effekte.zeigen("staub", Vector3(c.ort.x, Schlote.DECKE - 0.6, c.ort.z))
		if c.art in [K.LIEGT, K.STECKT]:
			c.bild.position.y += welt.gelaende.versatz(c.ort.x, c.ort.z)

# ---------- 3: Die Zündschnur ----------

func trichter() -> Vector3:
	var t: Variant = welt.schichtwelt.trichter.liste[0]
	return Vector3(t.x, welt.gelaende.hoehe(t.x, t.z), t.z)

func _schnur_an() -> void:
	phase = P.SCHNUR
	uhr = 0.0
	for i in 2:
		var s := Strang.new()
		var o := trichter() + Vector3(1.6 if i == 0 else -1.6, 0, 1.3)
		s.punkte.append(_am_boden(o.x, o.z))
		s.punkte.append(_am_boden(o.x + (0.5 if i == 0 else -0.5), o.z + 0.3))
		straenge.append(s)
		_schnur_zeigen(s)

func _am_boden(x: float, z: float) -> Vector3:
	return Vector3(x, welt.gelaende.hoehe(x, z) + DICK * 1.4, z)

func haelt_ende(id: int) -> int:
	for i in straenge.size():
		if straenge[i].wer == id:
			return i
	return -1

func _ende_bei(p: Vector3) -> int:
	for i in straenge.size():
		var s := straenge[i]
		if (s.wer == 0 or fertig()) and s.punkte[s.punkte.size() - 1].distance_to(p) < 3.0:
			return i
	return 0 if fertig() and trichter().distance_to(p) < 4.5 else -1

func _reihen() -> Array:
	return straenge.map(func(s: Strang) -> PackedVector3Array: return s.punkte)

func umrundet() -> int:
	return Pupsschlote.umrundet(_reihen(), schlote().muendung)

func fertig() -> bool:
	return umrundet() >= 5

@rpc("authority", "call_local", "reliable")
func _ende_nehmen(i: int, wer: int) -> void:
	straenge[i].wer = wer
	Klang.spiele("ballon_quietscht", straenge[i].punkte[-1], 1.3, 0.5)
	if wer == welt.ich.id:
		welt.hinweis.emit("Einmal außen um alle fünf Schlote herum. Sie legt sich dorthin, wo du läufst.")

@rpc("authority", "call_local", "reliable")
func _punkt(i: int, x: float, z: float) -> void:
	var war := umrundet()
	straenge[i].punkte.append(_am_boden(x, z))
	_schnur_zeigen(straenge[i])
	var ist := umrundet()
	if ist > war:
		Klang.spiele_flach("ring_pling", 1.0 + 0.12 * ist)
		if ist >= 5:
			for s in straenge:
				s.wer = 0
			welt.hinweis.emit("Rundherum! Jetzt fehlt nur noch ein Funke.")

func _legen(dt: float) -> void:
	if not Spiel.bin_gastgeber() or fertig():
		return
	for i in straenge.size():
		var s := straenge[i]
		if s.wer == 0:
			continue
		var sp: Spieler = welt.spieler.get(s.wer)
		if sp == null or not sp.im_nabel():
			_ende_nehmen.rpc(i, 0)
			continue
		var letzt: Vector3 = s.punkte[-1]
		var d := Vector2(sp.ort.x - letzt.x, sp.ort.z - letzt.z)
		if d.length() > 4.0: # geflogen: Die Schnur fällt gerade nach
			d = d.normalized() * PUNKT_M * 2.0
			_punkt.rpc(i, letzt.x + d.x, letzt.z + d.y)
		elif d.length() > PUNKT_M:
			_punkt.rpc(i, sp.ort.x, sp.ort.z)
	if uhr > float(zahlen()["hoechstens_s"]) or von_selbst: # die Milben ziehen sie zu Ende
		_selbst_uhr -= dt
		if _selbst_uhr <= 0.0:
			_selbst_uhr = 0.09
			var s := straenge[0]
			if s.wer != 0:
				_ende_nehmen.rpc(0, 0)
			var l: Vector3 = s.punkte[-1]
			var w := atan2(l.z, l.x) + 0.065
			var r := lerpf(Vector2(l.x, l.z).length(), Pupsschlote.AUSSEN_M, 0.18)
			_punkt.rpc(0, cos(w) * r, sin(w) * r)

## Fertige Stücke bleiben stehen, nur das letzte wird neu gebaut.
func _schnur_zeigen(s: Strang, ab := 0.0) -> void:
	var n := s.punkte.size()
	var nr := maxi(0, (n - 2) / STUECK)
	while s.stuecke.size() <= nr:
		var m := MeshInstance3D.new()
		m.material_override = Look.stoff("Strick")
		add_child(m)
		s.stuecke.append(m)
	for k in range(int(ab) / STUECK if ab > 0.0 else maxi(0, nr - 1), nr + 1):
		var von := maxi(k * STUECK, int(ab))
		var bis := mini((k + 1) * STUECK, n - 1)
		if bis - von < 1:
			s.stuecke[k].mesh = null
			continue
		if ab > 0.0 and von == k * STUECK:
			break # noch unberührt
		s.stuecke[k].mesh = Knoten.schlauch(s.punkte.slice(von, bis + 1), DICK, 6)

# ---------- 4: Der Funke läuft ----------

@rpc("authority", "call_local", "reliable")
func _phase(p: P) -> void:
	phase = p
	uhr = 0.0
	match p:
		P.SCHNUR:
			_schnur_an()
			welt.hinweis.emit("Alle fünf brummen! Holt die Zündschnur am Trichter und lauft außen um alle Schlote.")
			Klang.spiele_flach("bereit")
		P.BRENNT:
			Klang.spiele("funke", trichter())
			for i in straenge.size():
				var l := OmniLight3D.new()
				l.light_color = Color("ffb45a")
				l.light_energy = 3.0
				l.omni_range = 6.0
				add_child(l)
				_funke.append(l)
		P.STILLE:
			for l in _funke:
				l.queue_free()
			_funke.clear()
			for s in straenge:
				for m in s.stuecke:
					m.queue_free()
			straenge.clear()
			Klang.alle_schleifen_aus()
			schlote().still = true
			Einstellungen.verstummen(1.0)
		P.AKKORD:
			_akkord_los()
		P.WEISS:
			_weiss()

func _brennen(dt: float) -> void:
	var lang := float(zahlen()["druck_s"])
	var f := clampf(uhr / lang, 0.0, 1.0)
	schlote().brummt = f
	for i in straenge.size():
		var s := straenge[i]
		var wo := (s.punkte.size() - 1) * f
		var k := mini(int(wo), s.punkte.size() - 2)
		var o: Vector3 = s.punkte[k].lerp(s.punkte[k + 1], wo - k)
		if s.punkte.size() > 4:
			_schnur_zeigen(s, maxf(wo, 0.001))
			for alt in mini(k / STUECK, s.stuecke.size()):
				s.stuecke[alt].mesh = null
			_funke[i].position = o + Vector3.UP * 0.35
			(_funke[i] as OmniLight3D).light_energy = randf_range(2.0, 4.5)
			_warnen -= dt
			if _warnen <= 0.0:
				_warnen = 0.06
				welt.effekte.zeigen("funken", o)
		else:
			(_funke[i] as OmniLight3D).visible = false
	Klang.schleife("schnur_brennt", 1.0, 0.9 + 0.35 * f)
	welt.ich.wackeln(0.05 + 0.45 * f * f)
	if uhr >= lang and Spiel.bin_gastgeber():
		_phase.rpc(P.STILLE)

# ---------- 5 und 6: Der Akkord ----------

func _akkord_los() -> void:
	var s := schlote()
	Einstellungen.verstummen(0.0)
	Klang.spiele_flach("orgel_akkord")
	s.korken = 0
	s.brummt = 0.0
	for c in korken:
		if c.schlot < 0:
			continue
		c.art = K.FLIEGT
		c.ort = c.bild.position
		c.weg = Vector3(randf_range(-3, 3), 46.0, randf_range(-3, 3))
		c.ap.play("plopp")
		welt.effekte.zeigen("konfetti", c.ort + Vector3.UP)
	_saeulen = Look.saeulen_bauen(self, s.knoten)
	_start = welt.ich.ort
	_gier = welt.ich.gier
	var ich := welt.ich
	welt.schichtwelt.alle_absteigen()
	_start = ich.ort
	ich.gebunden = true
	ich.wackeln(1.8)
	ich.fuehren(_kamera)

## Wo die Reise gerade ist: erst zwischen den Säulen, dann durch die Luke bis über den Rand, dann der Fall.
func _reise() -> Vector3:
	var nr := Netz.platz_von(welt.ich.id)
	var seite := Vector3((nr % 2) * 2.4 - 1.2 if welt.spieler.size() > 1 else 0.0, 0.0, (nr / 2) * 2.0)
	var oben := OBEN + seite
	if uhr < AUF_AB:
		var hoch := smoothstep(0.5, AUF_AB, uhr) * 2.2
		return _start.lerp(Vector3(0, _start.y, 0) + seite * 0.5, 0.35 * smoothstep(0.3, AUF_AB, uhr)) + Vector3.UP * hoch
	if uhr < RUND_AB:
		var f := (uhr - AUF_AB) / AUF_S
		var von := _start.lerp(Vector3(0, _start.y, 0) + seite * 0.5, 0.35) + Vector3.UP * 2.2
		var g := smoothstep(0.0, 1.0, pow(f, 0.85))
		var p := von.lerp(oben, g)
		var in_luke := smoothstep(0.0, 0.10, g) # bis zur Luke ist man über der Mitte
		var quer := Vector2(von.x, von.z).lerp(Vector2(oben.x, oben.z) * smoothstep(0.7, 1.0, g), in_luke)
		return Vector3(quer.x, p.y, quer.y)
	if uhr < RUND_AB + RUND_S:
		var t := uhr - RUND_AB
		return oben + Vector3(sin(t * 0.7) * 0.4, 1.1 * sin(minf(t / RUND_S, 1.0) * PI) + 0.12 * sin(t * 2.1), 0)
	var u := uhr - RUND_AB - RUND_S
	var y := oben.y - 9.0 * u * u
	return Vector3(oben.x * maxf(0.0, 1.0 - u), y, oben.z * maxf(0.0, 1.0 - u * 1.2))

func _kamera(dt: float, k: Camera3D) -> void:
	var s := welt.ich
	s.tempo = Vector3.ZERO
	s.kamera_normal(dt)
	var hin := Vector3.ZERO
	if uhr < RUND_AB:
		var mitte := (Vector3(0, Schlote.DECKE - 2.5, 0) - s.auge()).normalized()
		var erst := Vector3(-sin(_gier), 0.15, -cos(_gier))
		hin = erst.slerp(mitte, smoothstep(0.2, AUF_AB, uhr)) if uhr < AUF_AB else mitte.slerp((BrunosGesicht.richtung() + Vector3(0, 0.35 * (1.0 - smoothstep(AUF_AB, RUND_AB, uhr)), 0)).normalized(), smoothstep(AUF_AB + 0.2, RUND_AB, uhr))
	elif uhr < RUND_AB + RUND_S:
		hin = BrunosGesicht.richtung() + Vector3(0, -0.08, 0)
	else:
		var u := smoothstep(0.0, 1.6, uhr - RUND_AB - RUND_S)
		hin = (BrunosGesicht.richtung() + Vector3(0, -0.08, 0)).normalized().slerp(Vector3(0, -0.93, -0.36), u)
	hin = hin.normalized()
	k.global_basis = Basis.looking_at(hin, Vector3.UP if absf(hin.y) < 0.98 else Vector3(0, 0, -1)) * Basis.from_euler(Vector3(0, 0, 0.04 * sin(uhr * 0.9)))
	var weit := float(Einstellungen.hole("sichtfeld"))
	var ruhe := smoothstep(RUND_AB, RUND_AB + 1.6, uhr) * (1.0 - smoothstep(RUND_AB + RUND_S - 0.4, RUND_AB + RUND_S + 0.5, uhr))
	k.fov = lerpf(weit + 10.0 * smoothstep(AUF_AB, AUF_AB + 0.6, uhr), minf(weit, 58.0), ruhe)

func _spielen(dt: float) -> void:
	var vor := uhr - dt
	var s := welt.ich
	s.ort = _reise()
	var kraft := smoothstep(0.0, 0.5, uhr) * (1.0 - smoothstep(RUND_AB + RUND_S + 0.6, AKKORD_S, uhr))
	var e := []
	for k in 5:
		e.append(smoothstep(0.14 * k, 0.14 * k + 0.35, uhr))
	var unten := s.ort.y < -40.0
	Look.saeulen_setzen(_saeulen, kraft if unten else 0.0, e)
	if _oben == null and s.ort.y > -40.0:
		_oben_bauen()
	if _oben and not unten:
		Look.saeulen_setzen(_oben, kraft)
	# Der Bauch bläst hinaus: Fell und Haare liegen vom Nabel weg
	zug = 2.6 * kraft * smoothstep(RUND_AB - 1.0, RUND_AB + 0.5, uhr)
	if vor < RUND_AB - 0.6 and uhr >= RUND_AB - 0.6:
		welt.anfall.gesicht.pose("laecheln")
	if vor < RUND_AB and uhr >= RUND_AB:
		Klang.spiele_flach("flattern", 0.6)
		welt.effekte.zeigen("flusen", s.ort + Vector3(-4, 1, -9))
		welt.effekte.zeigen("flusen", s.ort + Vector3(5, 2, -11))
	if vor < RUND_AB + RUND_S + 1.0 and uhr >= RUND_AB + RUND_S + 1.0:
		welt.anfall.gesicht.pose("ruhe")
	var fall := clampf((uhr - RUND_AB - RUND_S) / FALL_S, 0.0, 1.0)
	Einstellungen.verstummen(smoothstep(0.35, 1.0, fall))
	Weissblende.holen(get_tree()).weiss(smoothstep(0.55, 0.97, fall))
	if uhr >= AKKORD_S and Spiel.bin_gastgeber():
		_phase.rpc(P.WEISS)

func _oben_bauen() -> void:
	var halter: Array[Node3D] = []
	for k in 5:
		var h := Node3D.new()
		var w: float = [2.55, 0.6, 3.5, -0.35, -1.57][k] # vorn bleibt der Blick auf Bruno frei
		h.position = Vector3(cos(w) * 11.0, -14.0, -sin(w) * 11.0)
		var m := Marker3D.new()
		m.name = "Oeffnung"
		h.add_child(m)
		add_child(h)
		halter.append(h)
	_oben = Look.saeulen_bauen(self, halter, 70.0, 80.0)
	_oben.get_node("Ballen").visible = false

# ---------- 7 und 8: Weiß und Stille ----------

func _weiss() -> void:
	phase = P.WEISS
	Einstellungen.verstummen(1.0)
	var blende := Weissblende.holen(get_tree())
	blende.stille()
	for n in [_saeulen, _oben]:
		if n:
			n.queue_free()
	_saeulen = null
	_oben = null
	zug = 0.0
	for c in korken:
		c.bild.queue_free()
		c.seil.queue_free()
	korken.clear()
	var s := welt.ich
	s.loslassen()
	s.gebunden = false
	s.tempo = Vector3.ZERO
	s.ort = Vector3(0, welt.gelaende.hoehe(0, 0), 3.0)
	s.kamera.fov = float(Einstellungen.hole("sichtfeld"))
	schlote().still = false
	phase = P.VORBEI
	if Spiel.LETZTE_SCHICHT == 8:
		blende.klar.connect(func() -> void: welt.hinweis.emit("Ganz still ist es. Tief unter euch knirscht etwas wie Salz …"), CONNECT_ONE_SHOT)
	if Spiel.bin_gastgeber():
		welt.durchbruch()

# ---------- Jeder Frame ----------

func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	if welt == null:
		return
	uhr += dt
	match phase:
		P.WARTET:
			if Spiel.bin_gastgeber() and Spiel.ist_bereit() and not welt.kitzel.lacht() and not schlote().laeuft():
				_los.rpc()
		P.KORKEN:
			if uhr < ABSEILEN_S + 1.0:
				_abseilen()
			_tragen(dt)
			_korken_helfen(dt)
			if Spiel.bin_gastgeber() and stecken() == 5:
				_phase.rpc(P.SCHNUR)
		P.SCHNUR:
			_tragen(dt)
			_legen(dt)
			if von_selbst and Spiel.bin_gastgeber() and fertig():
				_phase.rpc(P.BRENNT)
		P.BRENNT:
			_tragen(dt)
			_brennen(dt)
		P.STILLE:
			if uhr >= STILLE_S and Spiel.bin_gastgeber():
				_phase.rpc(P.AKKORD)
		P.AKKORD:
			_tragen(dt)
			_spielen(dt)
	if phase in [P.KORKEN, P.SCHNUR, P.BRENNT]:
		for c in korken:
			if c.schlot >= 0:
				Klang.schleife("schlot_brummt_%d" % c.schlot, 0.55 + 0.45 * schlote().brummt, 1.0 + 0.05 * schlote().brummt)

## Wer nach zwei Minuten noch nicht fertig ist, dem helfen die Milben: alle 15 Sekunden sitzt ein Korken mehr.
func _korken_helfen(dt: float) -> void:
	if not Spiel.bin_gastgeber() or uhr < ABSEILEN_S + 1.0 or not (von_selbst or uhr > float(zahlen()["hoechstens_s"])):
		return
	_selbst_uhr -= dt
	if _selbst_uhr > 0.0:
		return
	_selbst_uhr = 2.0 if von_selbst else 15.0
	for k in korken.size():
		if korken[k].art == K.LIEGT:
			for s in 5:
				if schlote().korken & (1 << s) == 0:
					_steckt.rpc(k, s, false)
					return

func mitspieler_weg(id: int) -> void:
	if not Spiel.bin_gastgeber():
		return
	var k := traegt(id)
	if k >= 0:
		_abstellen.rpc(k, korken[k].ort)
	var e := haelt_ende(id)
	if e >= 0:
		_ende_nehmen.rpc(e, 0)

func _exit_tree() -> void:
	for k in 5:
		Klang.schleife("schlot_brummt_%d" % k, 0.0)
	Klang.schleife("schnur_brennt", 0.0)
	if kino() and welt and welt.ich:
		welt.ich.gefuehrt = Callable()
		Einstellungen.verstummen(0.0)
