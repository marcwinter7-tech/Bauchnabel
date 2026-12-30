class_name Gas
extends Node3D
## Alles, was mit eingefangenem Gas passiert: Ballons an der Schnur, Funken, Knalle, Ketten, Knallfrösche, Rußdiamanten.
## Wer füllt, rechnet seine Arbeit selbst. Was knallt und was dabei bricht, entscheidet allein der Gastgeber.

enum Z {TREIBT, LIEGT, SICKERT, WEG}

const GROSS := 4.0                    # so viel größer als das Modell ist ein Ballon draußen, prall 3,5 m
const HOEHE := 1.5                    # so hoch über dem Boden treibt der Knoten
const HOECHSTENS := 5                 # Ballons je Spieler, danach sickert der älteste aus
const SICKERT_S := 4.0
const SINKT_NACH_S := 4.0             # ohne Zünder klemmt er sich von selbst in einen Spalt
const TREIBT_S := 22.0                # mit Zünder darf er länger treiben
const FUNKE_TEMPO := 15.0
const FUNKE_FALL := 11.0
const FUNKE_TRIFFT := 1.2
const HILFT_GRAD := 14.0
const PULSE_S := 1.35                 # der große Rums kündigt sich an
const HELL_JE_S := 3
const DIAMANT_CHANCE := 0.3

class Ballon:
	var id := 0
	var wer := 0
	var ort := Vector3.ZERO           # Knoten, Ruhehöhe
	var arbeit := 0.0
	var fuell := 1.0
	var zustand := Z.TREIBT
	var alter := 0.0
	var seit := 0.0                   # seit dem Absetzen
	var zuendet := false
	var bild: Node3D
	var haut: MeshInstance3D
	var schnur: Schlauch
	var wippt := Feder.new(30.0, 3.0)
	var zufall := 0.0
	func mitte() -> Vector3:
		return ort + Vector3.UP * hoch() * 0.55
	func hoch() -> float:
		return GROSS * lerpf(0.3, 0.86, fuell)

class Funke:
	var ort := Vector3.ZERO
	var v := Vector3.ZERO
	var meiner := false
	var uhr := 0.0
	var bild: Node3D

var welt: Welt
var ballons: Array[Ballon] = []
var ketten := PackedInt32Array()      # Längen, für die Messung
var gewirkt := 0.0                    # Arbeit aller Knalle, für die Tests
var _funken: Array[Funke] = []
var _spaeter: Array = []              # [Restzeit, Aufruf]
var _hell := 0.0
var _licht: Array[OmniLight3D] = []
var _abgleich := 0.0
var _frosch: MultiMesh
var _froesche: Array = []             # [Ort, Tempo, Drehung, Alter, Lebenszeit]
var _frosch_uhr := 0.0
var _diamant: Node3D
var _diamant_ort := Vector3.INF
var _diamant_pause := 0.0
var _qualm: Dictionary = {}           # Spieler -> Restzeit
var _qualm_uhr := 0.0

func zahlen() -> Dictionary:
	return Pupsschlote.zahlen(Spiel.bal)

func platten() -> Platten:
	return welt.schichtwelt.brocken as Platten

func aufbauen(w: Welt, d: Dictionary) -> void:
	welt = w
	name = "Gas"
	for k in 3:
		var l := OmniLight3D.new()
		l.light_color = Color("b9e07a")
		l.omni_range = 16.0
		l.light_energy = 0.0
		l.visible = false
		add_child(l)
		_licht.append(l)
	_froesche_bauen()
	auspacken(d)

func packen() -> Dictionary:
	var l := []
	for b in ballons:
		if b.zustand != Z.WEG:
			l.append([b.id, b.wer, snappedf(b.ort.x, 0.1), snappedf(b.ort.z, 0.1), b.arbeit, snappedf(b.fuell, 0.01)])
	return {"ballons": l}

## Gefüllte Ballons liegen nach dem Laden abgesetzt da.
func auspacken(d: Dictionary) -> void:
	for a: Array in d.get("ballons", []):
		if _finden(int(a[0])) == null:
			_neu(int(a[0]), int(a[1]), Vector3(a[2], welt.gelaende.hoehe(a[2], a[3]) + 0.3, a[3]), float(a[4]), float(a[5])).zustand = Z.LIEGT

func spaeter(s: float, was: Callable) -> void:
	_spaeter.append([s, was])

func _finden(id: int) -> Ballon:
	for b in ballons:
		if b.id == id and b.zustand != Z.WEG:
			return b
	return null

## Der Ballon, den dieser Spieler gerade an der Schnur hat
func an_der_schnur(wer: int) -> Ballon:
	for k in range(ballons.size() - 1, -1, -1):
		if ballons[k].wer == wer and ballons[k].zustand == Z.TREIBT and not ballons[k].zuendet:
			return ballons[k]
	return null

func eigene(wer: int) -> Array[Ballon]:
	return ballons.filter(func(b: Ballon) -> bool: return b.wer == wer and b.zustand in [Z.TREIBT, Z.LIEGT] and not b.zuendet)

# ---------- Gas holen ----------

## Woraus man von hier aus füllen kann: [Ort der Quelle, Nummer der Wolke oder -1 bis -5 für die Schlote]. Leer = nichts nah genug
func quelle(auge: Vector3, hin: Vector3) -> Array:
	var weit := float(zahlen()["ballon"]["reichweite_m"])
	var best := []
	var gut := INF
	var s := welt.schichtwelt.schlote
	for k in 5:
		if s.korken & (1 << k):
			continue
		var fuss := Vector3(s.muendung[k].x, clampf(auge.y - 0.4, Thema.SCHLOTGRUND + 1.0, s.muendung[k].y + 0.5), s.muendung[k].z)
		var d := maxf(0.0, fuss.distance_to(auge) - 1.7)
		if d < weit:
			var w := d + 5.0 * (1.0 - hin.dot((fuss - auge).normalized()))
			if w < gut:
				gut = w
				best = [s.muendung[k] + Vector3.UP * 0.3, -1 - k]
	for q in s.wolken:
		if q.weg >= 0.0 or q.alter < 1.0:
			continue
		var d := maxf(0.0, q.ort.distance_to(auge) - q.r)
		if d < weit:
			var w := d + 4.0 * (1.0 - hin.dot((q.ort - auge).normalized())) - 1.0
			if w < gut:
				gut = w
				best = [q.ort, q.id]
	return best

func wolke_verbraucht(id: int) -> void:
	_verbraucht.rpc_id(1, id)

@rpc("any_peer", "call_local", "reliable")
func _verbraucht(id: int) -> void:
	if Spiel.bin_gastgeber() and welt.schichtwelt.schlote.wolke(id):
		welt.schichtwelt.schlote.wolke_weg.rpc(id)

# ---------- Ballons ----------

func _neu(id: int, wer: int, o: Vector3, arbeit: float, fuell: float) -> Ballon:
	var b := Ballon.new()
	b.id = id
	b.wer = wer
	b.ort = o
	b.arbeit = arbeit
	b.fuell = clampf(fuell, 0.05, 1.0)
	b.zufall = fmod(id * 0.618, 1.0)
	b.bild = Modelle.laden("gasballon_welt")
	add_child(b.bild)
	b.haut = b.bild.find_child("Ballon", true, false)
	(b.bild.find_child("Schnur", true, false) as Node3D).visible = false
	b.schnur = Schlauch.new(0.022, Color("efe3c8"))
	add_child(b.schnur)
	b.schnur.legen(o, o + Vector3.DOWN)
	ballons.append(b)
	_ballon_zeigen(b, 0.0)
	return b

## Vom Spieler, der gefüllt hat
func loslassen(o: Vector3, arbeit: float, fuell: float) -> void:
	_zaehler += 1
	_los.rpc(welt.ich.id * 4096 + _zaehler % 4096, o, arbeit, fuell)

var _zaehler := 0

@rpc("any_peer", "call_local", "reliable")
func _los(id: int, o: Vector3, arbeit: float, fuell: float) -> void:
	var wer := welt._absender()
	if not o.is_finite() or not is_finite(arbeit) or not is_finite(fuell) or arbeit < 0.0 or _finden(id):
		return
	var hoechst := Spiel.wert("loesekraft") * float(Spiel.bal.roh["rechenmodell"]["loese_je_kraft"]) * float(zahlen()["knall"]["rums_speicher_s"]) * 2.1 # Hochdruck kann beim Füllen enden
	var b := _neu(id, wer, o, minf(arbeit, hoechst), fuell)
	b.wippt.stoss(Vector3(0, 3.0, 0))
	Klang.spiele("ballon_los", o)
	var alte := eigene(wer)
	if alte.size() > HOECHSTENS:
		_sickern(alte[0])

func absetzen(b: Ballon) -> void:
	_ab.rpc(b.id, b.ort)

@rpc("any_peer", "call_local", "reliable")
func _ab(id: int, o: Vector3) -> void:
	var b := _finden(id)
	if b and b.zustand == Z.TREIBT and o.is_finite():
		b.ort = o
		b.zustand = Z.LIEGT
		b.seit = 0.0
		Klang.spiele("ballon_quietscht", b.mitte(), 0.8)
		b.wippt.stoss(Vector3(0, -3.0, 0))

func _sickern(b: Ballon) -> void:
	b.zustand = Z.SICKERT
	b.seit = 0.0

func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	if welt == null or welt.schichtwelt == null:
		return
	var i := 0
	while i < _spaeter.size():
		_spaeter[i][0] -= dt
		if _spaeter[i][0] <= 0.0:
			var was: Callable = _spaeter[i][1]
			_spaeter.remove_at(i)
			was.call()
		else:
			i += 1
	var sickert := 0.0
	i = 0
	while i < ballons.size():
		var b := ballons[i]
		b.alter += dt
		b.seit += dt
		match b.zustand:
			Z.TREIBT: _treiben(b, dt)
			Z.LIEGT: _liegen(b, dt)
			Z.SICKERT:
				_aussickern(b, dt)
				sickert = maxf(sickert, 1.0 - b.ort.distance_to(welt.ich.ort) / 14.0)
		if b.zustand == Z.WEG:
			b.bild.queue_free()
			b.schnur.queue_free()
			ballons.remove_at(i)
			continue
		i += 1
		_ballon_zeigen(b, dt)
	Klang.schleife("gas_sickert", clampf(sickert, 0.0, 1.0))
	_funken_fliegen(dt)
	_froesche_huepfen(dt)
	_diamant_liegt(dt)
	_qualmen(dt)
	_hell = maxf(0.0, _hell - dt)
	for l in _licht:
		l.light_energy = maxf(0.0, l.light_energy - dt * (6.0 + l.light_energy * 6.0))
		l.visible = l.light_energy > 0.01
	_diamant_pause = maxf(0.0, _diamant_pause - dt)
	if Netz.verbunden and Spiel.bin_gastgeber():
		_abgleich -= dt
		if _abgleich <= 0.0:
			_abgleich = 1.0
			var l := PackedFloat64Array()
			for b in ballons:
				l.append_array([b.id, b.ort.x, b.ort.y, b.ort.z])
			_orte.rpc(l)

@rpc("authority", "call_remote", "unreliable_ordered")
func _orte(l: PackedFloat64Array) -> void:
	for k in l.size() / 4:
		var b := _finden(int(l[k * 4]))
		if b and b.wer != welt.ich.id:
			b.ort = b.ort.lerp(Vector3(l[k * 4 + 1], l[k * 4 + 2], l[k * 4 + 3]), 0.4)

func _treiben(b: Ballon, dt: float) -> void:
	var s := welt.schichtwelt.schlote
	var z: Dictionary = zahlen()["ballon"]
	var o := b.ort + s.wind(b.ort) * float(z["treibt_m_s"]) * dt
	var sp: Spieler = welt.spieler.get(b.wer)
	var schnur := float(z["schnur_m"])
	if sp and sp.im_nabel(): # an der Schnur: Wer weggeht, zieht ihn hinter sich her
		var d := Vector3(o.x - sp.ort.x, 0, o.z - sp.ort.z)
		if d.length() > schnur:
			o -= d.normalized() * minf(d.length() - schnur, 9.0 * dt)
	o = _frei(o, b.hoch() * 0.4)
	var soll := welt.gelaende.hoehe(o.x, o.z) + HOEHE + 0.35 * sin(b.alter * 1.1 + b.zufall * 9.0)
	o.y = lerpf(o.y, soll, 1.0 - exp(-dt * 1.2))
	b.ort = o
	var ohne := not Spiel.frei("zuender")
	if b.alter > (SINKT_NACH_S if ohne else TREIBT_S) and b.wer == welt.ich.id and not b.zuendet:
		absetzen(b)

## Prallt an Schloten, Trichter und Wand weich ab
func _frei(o: Vector3, r: float) -> Vector3:
	for k in 5:
		var m := welt.schichtwelt.schlote.muendung[k]
		o = _weg_von(o, m.x, m.z, 2.4 + r)
	for t in welt.schichtwelt.trichter.liste:
		o = _weg_von(o, t.x, t.z, 2.6 + r)
	var weit := Vector2(o.x, o.z).length()
	var rand := Gelaende.WAND - 1.2 - r
	return o if weit < rand else Vector3(o.x / weit * rand, o.y, o.z / weit * rand)

func _weg_von(o: Vector3, x: float, z: float, r: float) -> Vector3:
	var d := Vector2(o.x - x, o.z - z)
	if d.length() >= r or d.length() < 0.01:
		return o
	d = d.normalized() * r
	return Vector3(x + d.x, o.y, z + d.y)

func _liegen(b: Ballon, dt: float) -> void:
	b.ort.y = lerpf(b.ort.y, welt.gelaende.hoehe(b.ort.x, b.ort.z) + 0.15, 1.0 - exp(-dt * 3.0))
	if b.seit > 0.6 and not Spiel.frei("zuender") and not b.zuendet:
		_sickern(b)

## Ohne Funken: Das Gas kriecht unter die Platten ringsum und hebt sie knackend an.
func _aussickern(b: Ballon, dt: float) -> void:
	var f := clampf(b.seit / SICKERT_S, 0.0, 1.0)
	var pl := platten()
	var weit := float(zahlen()["knall"]["radius_m"])
	b.ort.y = lerpf(b.ort.y, welt.gelaende.hoehe(b.ort.x, b.ort.z) + 0.15, 1.0 - exp(-dt * 3.0))
	for k in pl.liste.size():
		var d := Vector2(pl.liste[k].x - b.ort.x, pl.liste[k].z - b.ort.z).length()
		if d < weit:
			pl.anheben(k, (1.0 - d / weit * 0.6) * sin(f * PI))
	if not b.has_meta("teil"):
		b.set_meta("teil", 0)
	var teil := int(f * 8.0)
	while int(b.get_meta("teil")) < teil:
		b.set_meta("teil", int(b.get_meta("teil")) + 1)
		if Spiel.bin_gastgeber():
			anwenden(b.arbeit / 8.0, b.ort, weit)
		Klang.spiele("kruste_hebt", b.ort, randf_range(0.9, 1.2), 0.6)
		welt.effekte.zeigen("gaswoelkchen", b.ort + Vector3(randf_range(-1, 1), 0.3, randf_range(-1, 1)))
	if f >= 1.0:
		b.zustand = Z.WEG
		for k in pl.liste.size():
			pl.anheben(k, 0.0)
		Klang.spiele("schlot_piep", b.ort, 1.3, 0.6)

func _ballon_zeigen(b: Ballon, dt: float) -> void:
	var f := b.fuell
	if b.zustand == Z.SICKERT:
		f *= 1.0 - 0.95 * smoothstep(0.0, 1.0, b.seit / SICKERT_S)
	b.haut.set_blend_shape_value(0, minf(1.0, f * 1.35) * (1.0 - smoothstep(0.74, 1.0, f)))
	b.haut.set_blend_shape_value(1, smoothstep(0.74, 1.0, f))
	var gross := GROSS * lerpf(0.25, 1.0, 1.0 - pow(1.0 - clampf(b.alter / 0.7, 0.0, 1.0), 3.0))
	var w := b.wippt.schritt(dt) if dt > 0.0 else Vector3.ZERO
	var s := welt.schichtwelt.schlote
	var wi := s.wind(b.ort)
	var neigt := 0.16 if b.zustand == Z.TREIBT else 0.07
	var q := Basis(Vector3(wi.z, 0, -wi.x).normalized(), neigt * wi.length() + 0.05 * sin(b.alter * 1.9 + b.zufall * 7.0)) if wi.length() > 0.01 else Basis()
	var zittert := 1.0 + (0.05 * sin(b.alter * 60.0) if b.zuendet else 0.0)
	var v := welt.gelaende.versatz(b.ort.x, b.ort.z)
	b.bild.transform = Transform3D(q * Basis(Vector3.UP, b.zufall * TAU + sin(b.alter * 0.4) * 0.6) * Basis().scaled(Vector3(1.0 - w.y * 0.05, 1.0 + w.y * 0.08, 1.0 - w.y * 0.05) * gross * zittert), b.ort + Vector3.UP * v)
	var sp: Spieler = welt.spieler.get(b.wer)
	var fest := b.ort + Vector3.UP * v
	b.schnur.visible = b.zustand in [Z.TREIBT, Z.LIEGT]
	if b.schnur.visible and dt > 0.0:
		var hand := Vector3(b.ort.x + 0.6, welt.gelaende.hoehe(b.ort.x + 0.6, b.ort.z) + v, b.ort.z) # abgesetzt schleift nur ein Ende
		if b.zustand == Z.TREIBT and sp:
			hand = sp.ort + Vector3.UP * (0.95 + welt.gelaende.versatz(sp.ort.x, sp.ort.z)) + Vector3(cos(sp.gier), 0, -sin(sp.gier)) * 0.24
		b.schnur.straff = 1.04
		b.schnur.schritt(hand, fest, welt.gelaende, 0.0, dt)

# ---------- Funken ----------

## Wirft einen Funken. Liegt ein Ballon oder eine Wolke ungefähr in der Blickrichtung, trifft der Bogen genau dorthin.
func funke_werfen(o: Vector3, hin: Vector3) -> void:
	var ziel := _zielhilfe(o, hin)
	var v := hin * FUNKE_TEMPO + Vector3.UP * 3.0
	if ziel != Vector3.INF:
		var t := maxf(0.15, o.distance_to(ziel) / FUNKE_TEMPO)
		v = (ziel - o) / t + Vector3.UP * FUNKE_FALL * 0.5 * t
	_funke.rpc(o, v)

func _zielhilfe(o: Vector3, hin: Vector3) -> Vector3:
	var best := Vector3.INF
	var gut := cos(deg_to_rad(HILFT_GRAD))
	for b in ballons:
		if b.zustand in [Z.TREIBT, Z.LIEGT] and not b.zuendet and b.mitte().distance_to(o) < 24.0:
			var c := hin.dot((b.mitte() - o).normalized()) + 0.04 # Ballons gehen vor
			if c > gut:
				gut = c
				best = b.mitte()
	for q in welt.schichtwelt.schlote.offene():
		if q.ort.distance_to(o) < 22.0:
			var c := hin.dot((q.ort - o).normalized())
			if c > gut:
				gut = c
				best = q.ort
	return best

@rpc("any_peer", "call_local", "reliable")
func _funke(o: Vector3, v: Vector3) -> void:
	if not o.is_finite() or not v.is_finite() or _funken.size() > 24:
		return
	var f := Funke.new()
	f.ort = o
	f.v = v.limit_length(40.0)
	f.meiner = welt._absender() == welt.ich.id
	f.bild = _funke_bauen()
	add_child(f.bild)
	_funken.append(f)
	Klang.spiele("funke", o)

func _funke_bauen() -> Node3D:
	var n := Node3D.new()
	var k := SphereMesh.new()
	k.radius = 0.07
	k.height = 0.14
	k.radial_segments = 8
	k.rings = 4
	var m := MeshInstance3D.new()
	m.mesh = k
	m.material_override = _glut_stoff()
	n.add_child(m)
	var l := OmniLight3D.new()
	l.light_color = Color("ffb45a")
	l.omni_range = 5.0
	l.light_energy = 1.6
	n.add_child(l)
	var p := GPUParticles3D.new()
	p.amount = 40
	p.lifetime = 0.45
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-20, -20, -20), Vector3(40, 40, 40))
	var pm := ParticleProcessMaterial.new()
	pm.spread = 180.0
	pm.initial_velocity_max = 1.4
	pm.gravity = Vector3(0, -3, 0)
	pm.scale_min = 0.25
	pm.scale_max = 0.6
	p.process_material = pm
	p.draw_pass_1 = k
	p.material_override = _glut_stoff()
	n.add_child(p)
	return n

static var _glut: StandardMaterial3D

static func _glut_stoff() -> StandardMaterial3D:
	if _glut == null:
		_glut = StandardMaterial3D.new()
		_glut.albedo_color = Color("ffd08a")
		_glut.emission_enabled = true
		_glut.emission = Color("ff9a3c")
		_glut.emission_energy_multiplier = 4.0
	return _glut

func _funken_fliegen(dt: float) -> void:
	var i := 0
	while i < _funken.size():
		var f := _funken[i]
		f.uhr += dt
		var schritte := ceili(f.v.length() * dt / 0.5)
		var weg := false
		for k in schritte:
			var t := dt / schritte
			f.v.y -= FUNKE_FALL * t
			f.ort += f.v * t
			var was := _trifft(f.ort)
			if not was.is_empty():
				weg = true
				if f.meiner:
					_zuenden.rpc_id(1, was[0], was[1])
				break
			if f.ort.y < welt.gelaende.hoehe(f.ort.x, f.ort.z) + 0.1 or f.uhr > 4.0 or Vector2(f.ort.x, f.ort.z).length() > Gelaende.WAND:
				weg = true
				_verpufft(f.ort)
				break
		f.bild.position = f.ort + Vector3.UP * welt.gelaende.versatz(f.ort.x, f.ort.z)
		if weg:
			f.bild.queue_free()
			_funken.remove_at(i)
		else:
			i += 1

## Kein Gas in der Nähe: "pff", ein Räuchlein, nichts verloren.
func _verpufft(o: Vector3) -> void:
	Klang.spiele("schlot_piep", o, 0.7, 0.5)
	welt.effekte.zeigen("russ", o + Vector3.UP * 0.2)

func _trifft(o: Vector3) -> Array:
	for b in ballons:
		if b.zustand in [Z.TREIBT, Z.LIEGT] and not b.zuendet and b.mitte().distance_to(o) < b.hoch() * 0.5 + FUNKE_TRIFFT:
			return ["ballon", b.id]
	for q in welt.schichtwelt.schlote.offene():
		if q.ort.distance_to(o) < q.r * 0.8:
			return ["wolke", q.id]
	return []

# ---------- Zünden: nur der Gastgeber ----------

func wahl(wer: int) -> String:
	return Kaeufe.gewaehlt(Spiel.bal, Spiel.stand, profil_von(wer), "gas")

func profil_von(wer: int) -> String:
	return Spiel.profil if wer == welt.ich.id else "gastgeber" if wer == 1 else "gast%d" % wer

@rpc("any_peer", "call_local", "reliable")
func _zuenden(art: String, id: int) -> void:
	if not Spiel.bin_gastgeber() or not Spiel.frei("zuender"):
		return
	var s := welt.schichtwelt.schlote
	var z := zahlen()
	var ort := Vector3.INF
	var erster := _finden(id) if art == "ballon" else null
	var wolke := s.wolke(id) if art == "wolke" else null
	if erster and not erster.zuendet:
		ort = erster.mitte()
	elif wolke:
		ort = wolke.ort
	if ort == Vector3.INF: # der andere war schneller
		return
	# was in der Nähe liegt und mitgeht
	var orte := PackedVector3Array()
	var wer := []                     # [Art, Nummer]
	for q in s.offene():
		if q != wolke:
			orte.append(q.ort)
			wer.append(["wolke", q.id])
	for b in ballons:
		if b != erster and b.zustand in [Z.TREIBT, Z.LIEGT] and not b.zuendet:
			orte.append(b.mitte())
			wer.append(["ballon", b.id])
	var k: Dictionary = z["kette"]
	var reihe := [[art, id]]
	if Spiel.frei("kettenreaktion"):
		for nr in Pupsschlote.kette(ort, orte, float(k["sprung_m"]), int(k["hoechstens"])):
			reihe.append(wer[nr])
	var arbeit := 0.0
	var gross := ""
	for r: Array in reihe:
		if r[0] == "ballon":
			var b := _finden(r[1])
			b.zuendet = true
			arbeit += b.arbeit
			gross = wahl(b.wer) if gross == "" else gross
	ketten.append(reihe.size())
	if arbeit <= 0.0 and reihe.size() == 1: # nur eine Wolke, keine gespeicherte Arbeit: sie verpufft als Stichflamme
		gross = ""
	_kette.rpc(reihe, arbeit, gross if arbeit > 0.0 else "")
	if welt.kitzel.lacht() and Spiel.frei("lachgas"):
		welt.kitzel.nochmal.rpc()

## Alle rechnen dieselbe Reihe und lassen sie im selben Takt hochgehen.
@rpc("authority", "call_local", "reliable")
func _kette(reihe: Array, arbeit: float, gross: String) -> void:
	var z := zahlen()
	var teile := Pupsschlote.anteile(reihe.size(), float(z["kette"]["anteil_wolken"]))
	var vor := 0.0
	if gross == "der_grosse_rums":
		vor = PULSE_S
		_pulse(reihe)
	for i in reihe.size():
		var r: Array = reihe[i]
		if r[0] == "ballon":
			var b := _finden(r[1])
			if b:
				b.zuendet = true
		else:
			var q := welt.schichtwelt.schlote.wolke(r[1])
			if q:
				spaeter(maxf(0.0, vor + (i - 1) * float(z["kette"]["abstand_s"])), func() -> void: q.glimmt = 1.0)
		spaeter(vor + i * float(z["kette"]["abstand_s"]), _hochgehen.bind(r[0], r[1], i, reihe.size(), arbeit * teile[i], gross))

func _pulse(reihe: Array) -> void:
	var o := _ort_von(reihe[0][0], reihe[0][1])
	Klang.spiele("rums", o) # drei Herzschläge stecken schon im Klang
	for k in 3:
		spaeter(k * PULSE_S / 3.0, func() -> void:
			var nah := clampf(1.0 - welt.ich.ort.distance_to(o) / 30.0, 0.0, 1.0)
			welt.ich.wackeln((0.2 + 0.12 * k) * nah)
			Knallbild.welle(o, 0.35 + 0.15 * k)
			platten().stampfen(o, 7.0))

func _ort_von(art: String, id: int) -> Vector3:
	var b := _finden(id) if art == "ballon" else null
	if b:
		return b.mitte()
	var q := welt.schichtwelt.schlote.wolke(id) if art == "wolke" else null
	return q.ort if q else Vector3.INF

func _hochgehen(art: String, id: int, nr: int, von: int, arbeit: float, gross: String) -> void:
	var o := _ort_von(art, id)
	if o == Vector3.INF: # die Wolke ist inzwischen verweht: Es knallt dort, wo der vorige war
		o = _letzter
	_letzter = o
	if art == "ballon":
		var b := _finden(id)
		if b:
			b.zustand = Z.WEG
	else:
		for q in welt.schichtwelt.schlote.wolken:
			if q.id == id:
				q.weg = maxf(q.weg, 0.0)
	var z: Dictionary = zahlen()["knall"]
	var weit := Pupsschlote.reisst_um(zahlen(), gross) * (1.0 + 0.05 * nr)
	var wucht := clampf((0.55 if arbeit <= 0.0 else 1.0) * (1.5 if gross == "der_grosse_rums" and nr == 0 else 1.0) + 0.06 * nr, 0.4, 1.8)
	knall_zeigen(o, weit, wucht, nr, gross == "der_grosse_rums" and nr == 0)
	if gross == "knallfroesche" and nr == 0:
		_froesche_los(o, int(z["froesche"]), float(z["froesche_dauer_s"]))
	if Spiel.bin_gastgeber() and arbeit > 0.0:
		if gross == "knallfroesche" and nr == 0: # dieselbe Arbeit, fein verteilt über vier Sekunden
			for k in 16:
				var p := o + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).limit_length(1.0) * weit
				spaeter(0.2 + k * float(z["froesche_dauer_s"]) / 17.0, anwenden.bind(arbeit / 16.0, p, 3.0))
		else:
			anwenden(arbeit, o, weit)
	if nr == von - 1 and von >= int(zahlen()["russdiamant"]["ab_kette"]) and Spiel.bin_gastgeber() and Spiel.frei("russdiamant") and _diamant == null and _diamant_pause <= 0.0 and randf() < DIAMANT_CHANCE:
		_diamant_pause = float(Spiel.bal.roh["funde"]["alle_s"])
		_diamant_faellt.rpc(_letzter)

var _letzter := Vector3.ZERO

## Verteilt Arbeit auf die Platten. Nur der Gastgeber.
func anwenden(arbeit: float, o: Vector3, weit: float) -> void:
	var pl := platten()
	gewirkt += arbeit
	# Zuerst bricht die nächste Platte ihr angefangenes Stück ab, damit jeder Knall etwas zerlegt. Der Rest verteilt sich.
	var k0 := pl.naechste(o, weit)
	if k0 >= 0:
		var stueck := minf(arbeit, pl.bis_schub(k0))
		pl.arbeiten(k0, stueck, 0.0, o)
		arbeit -= stueck
	if arbeit <= 0.0:
		return
	var teile := Pupsschlote.verteilen(arbeit, o, weit, pl.orte(), pl.bedarf())
	for k in teile.size():
		if teile[k] > 0.0:
			pl.arbeiten(k, teile[k], 0.0, o)

# ---------- So sieht ein Knall aus ----------

func knall_zeigen(o: Vector3, weit: float, wucht: float, nr: int, ist_rums := false) -> void:
	welt.volk.ducken(o, weit)
	if nr == 0 and not ist_rums:
		Klang.spiele("gas_faengt", o)
	if not ist_rums:
		Klang.spiele("knall_%d" % mini(nr / 2 + (1 if wucht > 1.0 else 0), 4), o, pow(0.94, nr), clampf(0.7 + 0.3 * wucht, 0.0, 1.3)) # jeder tiefer
	var boden := welt.gelaende.hoehe(o.x, o.z)
	welt.schichtwelt.schlote.aufblitzen(Vector3(o.x, boden + 1.2, o.z), weit * (0.8 if not ist_rums else 1.0))
	welt.effekte.zeigen("feuerball" if not ist_rums else "feuerball_gross", Vector3(o.x, boden + 0.9, o.z))
	welt.effekte.zeigen("knallring", Vector3(o.x, boden + 0.35, o.z))
	for k in 3:
		var a := randf() * TAU
		var p := Vector3(o.x + sin(a) * weit * 0.45, boden + 0.4, o.z + cos(a) * weit * 0.45)
		welt.effekte.zeigen("russ", p)
		if k == 0 or ist_rums:
			welt.effekte.zeigen("staub", p + Vector3.UP * 0.5)
	welt.effekte.zeigen("glutregen", Vector3(o.x, boden + 1.0, o.z))
	platten().hochwerfen(o, weit, wucht)
	welt.fusselfeld.stossen(Vector3(o.x, boden, o.z), weit * 1.1, Vector3.UP * 12.0 * wucht)
	if _hell <= 0.0 or not Einstellungen.hole("wackeln"):
		if Einstellungen.hole("wackeln"):
			_hell = 1.0 / HELL_JE_S
			for l in _licht:
				if l.light_energy <= 0.01:
					l.position = Vector3(o.x, boden + 2.5, o.z)
					l.light_energy = 3.0 + 2.0 * wucht
					break
	var d := welt.ich.ort.distance_to(o)
	var nah := clampf(1.0 - d / (weit * 3.5), 0.0, 1.0)
	welt.ich.wackeln((0.45 + 0.5 * wucht) * nah)
	if nah > 0.0:
		Knallbild.welle(o, wucht * (0.4 + 0.6 * nah))
	for s: Spieler in welt.spieler.values():
		if s.ort.distance_to(o) < weit + 1.5 and s.im_nabel():
			_qualm[s.id] = 6.0
	if d < weit + 2.0:
		_wegwerfen(o, weit, wucht)

## Jeder Knall wirft einen durch die Luft, niemand nimmt Schaden.
func _wegwerfen(o: Vector3, weit: float, wucht: float) -> void:
	var ich := welt.ich
	Knallbild.russig(clampf(1.2 - ich.ort.distance_to(o) / (weit + 2.0), 0.25, 1.0))
	if ich.gebunden or ich.sitzt or not ich.im_nabel():
		return
	var weg := (ich.ort - o) * Vector3(1, 0, 1)
	weg = weg.normalized() if weg.length() > 0.2 else ich.blick() * Vector3(-1, 0, -1)
	var f := clampf(1.25 - ich.ort.distance_to(o) / (weit + 2.0), 0.3, 1.0) * minf(1.15, 0.6 + 0.4 * wucht)
	var wurf := float(zahlen()["knall"]["wirft_spieler_m"]) * f
	var hoch := 7.5 * sqrt(f)                      # Flugzeit etwa eine Sekunde
	ich.schleudern(weg * wurf / (2.0 * hoch / Spieler.FALL) + Vector3.UP * hoch)
	ich.kopfstoss(Vector3(0, -1.6, 0))

func _qualmen(dt: float) -> void:
	_qualm_uhr -= dt
	var los := _qualm_uhr <= 0.0
	if los:
		_qualm_uhr = 0.28
	for id: int in _qualm.keys():
		_qualm[id] -= dt
		var s: Spieler = welt.spieler.get(id)
		if s == null or _qualm[id] <= 0.0:
			_qualm.erase(id)
		elif los and not s.lokal:
			welt.effekte.zeigen("qualm", s.ort + Vector3.UP * (1.95 + welt.gelaende.versatz(s.ort.x, s.ort.z)))
		elif los: # der eigene Qualm steigt am oberen Bildrand vorbei
			welt.effekte.zeigen("qualm", s.auge() + s.blick() * 0.75 + Vector3.UP * (0.62 + welt.gelaende.versatz(s.ort.x, s.ort.z)))

# ---------- Knallfrösche ----------

func _froesche_bauen() -> void:
	var st := SurfaceTool.new() # gefalteter Papierfrosch
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nase := Vector3(0, 0.05, -0.2)
	var ruecken := Vector3(0, 0.15, 0.02)
	var hl := Vector3(-0.13, 0.0, 0.14)
	var hr := Vector3(0.13, 0.0, 0.14)
	var vl := Vector3(-0.11, 0.0, -0.08)
	var vr := Vector3(0.11, 0.0, -0.08)
	var po := Vector3(0, 0.08, 0.16)
	for f: Array in [[nase, vl, ruecken], [nase, ruecken, vr], [vl, hl, ruecken], [vr, ruecken, hr], [hl, po, ruecken], [hr, ruecken, po], [vl, Vector3(-0.2, 0, 0.02), hl], [vr, hr, Vector3(0.2, 0, 0.02)]]:
		for p: Vector3 in f:
			st.add_vertex(p)
	st.generate_normals()
	_frosch = MultiMesh.new()
	_frosch.transform_format = MultiMesh.TRANSFORM_3D
	_frosch.use_colors = true
	_frosch.mesh = st.commit()
	_frosch.instance_count = 100
	_frosch.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _frosch
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.9
	mi.material_override = m
	mi.custom_aabb = AABB(Vector3(-22, -116, -22), Vector3(44, 30, 44))
	add_child(mi)

func _froesche_los(o: Vector3, n: int, dauer: float) -> void:
	Klang.spiele("froesche", o)
	var farben := [Color("d8492c"), Color("f2c14e"), Color("4fa3a5"), Color("e9d9b8")]
	for k in mini(n, 100):
		if _froesche.size() >= 100:
			_froesche.pop_front()
		var a := randf() * TAU
		var ab := sqrt(randf()) * 2.4
		_froesche.append([o + Vector3(sin(a) * ab, randf_range(-0.4, 0.8), cos(a) * ab), Vector3(sin(a) * (1.5 + ab * 2.4), randf_range(3.0, 7.0), cos(a) * (1.5 + ab * 2.4)), a, 0.0, randf_range(0.4, dauer), farben[k % 4]])

func _froesche_huepfen(dt: float) -> void:
	_frosch_uhr -= dt
	var i := 0
	while i < _froesche.size():
		var f: Array = _froesche[i]
		f[3] += dt
		f[1].y -= 16.0 * dt
		f[0] += f[1] * dt
		var h := welt.gelaende.hoehe(f[0].x, f[0].z)
		if f[0].y < h:
			f[0].y = h
			var a := randf() * TAU
			f[1] = Vector3(sin(a) * randf_range(0.5, 3.0), randf_range(2.0, 4.6), cos(a) * randf_range(0.5, 3.0))
			f[2] = atan2(-f[1].x, -f[1].z)
		if f[3] >= f[4]:
			if _frosch_uhr <= 0.0: # nicht jeder einzeln, sonst wird daraus Brei
				_frosch_uhr = 0.09
				welt.effekte.zeigen("glutregen", f[0])
				if welt.ich.ort.distance_to(f[0]) < 3.0 and welt.ich.am_boden and not welt.ich.sitzt and not welt.ich.gebunden:
					welt.ich.schleudern(Vector3(randf_range(-2, 2), 4.0, randf_range(-2, 2)))
			_froesche.remove_at(i)
			continue
		_frosch.set_instance_transform(i, Transform3D(Basis(Vector3.UP, f[2]) * Basis(Vector3.RIGHT, f[1].y * 0.08) * Basis().scaled(Vector3.ONE * 1.15), f[0] + Vector3.UP * welt.gelaende.versatz(f[0].x, f[0].z)))
		_frosch.set_instance_color(i, f[5])
		i += 1
	_frosch.visible_instance_count = _froesche.size()

# ---------- Rußdiamant ----------

@rpc("authority", "call_local", "reliable")
func _diamant_faellt(o: Vector3) -> void:
	if _diamant:
		_diamant.queue_free()
	_diamant = Modelle.laden("russdiamant")
	var ap := _diamant.find_child("AnimationPlayer", true, false) as AnimationPlayer
	ap.get_animation("schweben").loop_mode = Animation.LOOP_LINEAR
	ap.play("schweben")
	var l := OmniLight3D.new()
	l.light_color = Color("d9ecff")
	l.omni_range = 6.0
	l.light_energy = 1.6
	_diamant.add_child(l)
	add_child(_diamant)
	_diamant_ort = o + Vector3.UP * 7.0
	welt.hinweis.emit("Ein Rußdiamant fällt aus der Wolke!")
	Klang.spiele_flach("fund", 1.3)

func _diamant_liegt(dt: float) -> void:
	if _diamant == null:
		return
	var h := welt.gelaende.hoehe(_diamant_ort.x, _diamant_ort.z) + 0.9
	_diamant_ort.y = maxf(h, _diamant_ort.y - 3.2 * dt)
	_diamant.position = _diamant_ort + Vector3.UP * welt.gelaende.versatz(_diamant_ort.x, _diamant_ort.z)
	_diamant.rotation.y += dt * 0.8
	if (welt.ich.ort + Vector3.UP).distance_to(_diamant_ort) < 2.6 or welt.ich.saugen.an and welt.ich.auge().distance_to(_diamant_ort) < 6.0 and welt.ich.blick().dot((_diamant_ort - welt.ich.auge()).normalized()) > 0.9:
		_diamant_nehmen.rpc()

@rpc("any_peer", "call_local", "reliable")
func _diamant_nehmen() -> void:
	if _diamant == null:
		return
	welt.effekte.zeigen("funken", _diamant_ort)
	_diamant.queue_free()
	_diamant = null
	if Spiel.bin_gastgeber():
		welt.schichtwelt.funde.ueberspringen()
		Spiel.bonus_geben(Fundstuecke.wert(float(zahlen()["russdiamant"]["fund_mal"])), "russdiamant")

func _exit_tree() -> void:
	Klang.schleife("gas_sickert", 0.0)
