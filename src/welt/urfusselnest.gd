class_name Urfusselnest
extends Node3D
## Schicht 10: Der Urfussel in der Mitte seines Nests, der Ring unter ihm und alles, was er tut.
## Drei Akte, die nur am Fortschritt hängen. Der Gastgeber entscheidet, hier steht der Ablauf. Regeln: logik/urnest.gd

const GRUND := -140.0
const RUHIG_S := 6.0                  # so viel Pause mindestens zwischen zwei Ereignissen
const TRAUM_ALLE_S := 300.0
const GAEHNT_ALLE_S := 300.0
const ROLLT_ALLE_S := 48.0
const WACKELT_S := 3.0                # Ansage vor dem Rollen
const RUNDE_S := 11.0
const BAHN_R := 4.2                   # er rollt im Kreis um die Mitte
const RING_LIEGT := Vector3(0.24, 0.0, 0.10) # leicht schräg, ein Bogen schaut heraus
const SCHATTEN_AB := 0.45             # Bruno tastet hoch oben nach dem Ring

enum E {NICHTS, AUGE, EINROLLEN, AUFROLLEN, TRAUM, GAEHNEN, WACKELN, ROLLEN, NIESEN}

var welt: Welt
var fell: Fell
var figur := Urfussel.new()
var junge := Fusseljunge.new()
var tau := Tauziehen.new()
var ring: Node3D
var akt := 0                          # der Akt, den man sieht. Holt den Fortschritt Schritt für Schritt ein
var tut := E.NICHTS
var uhr := 0.0
var geniest := false
var schatten_war := false
var gold: OmniLight3D
var ring_hoch := Feder.new(40.0, 5.0)
var ring_lage := Vector3.ZERO         # beim Tauziehen rutscht er ein Stück heraus
var _bis := 0.0
var _pause := 12.0
var _traum := 90.0
var _gaehnt := 70.0
var _rollt := 25.0
var _klebt: Dictionary = {}           # Spieler -> Winkel, unter dem er an der Kugel klebt

func aufbauen(w: Welt, f: Fell, d: Dictionary) -> void:
	welt = w
	fell = f
	add_child(figur)
	figur.aufbauen(w)
	fell.figur = figur
	ring = Modelle.laden("ehering")
	(ring.find_child("Kollision", true, false) as Node3D).visible = false
	add_child(ring)
	gold = OmniLight3D.new()
	gold.light_color = Color("ffc877")
	gold.omni_range = 17.0
	gold.omni_attenuation = 1.2
	gold.light_specular = 0.6
	add_child(gold)
	akt = int(d.get("akt", 0))
	geniest = d.get("geniest", false)
	schatten_war = d.get("schatten", false)
	junge.name = "Junge"
	add_child(junge)
	junge.aufbauen(w, self, d.get("junge", {}))
	tau.name = "Tauziehen"
	add_child(tau)
	tau.aufbauen(w, self, int(d.get("zuege", 0)))
	figur.ort = Vector3(0, GRUND, 0)
	figur.gross_soll = Urnest.groesse(Spiel.bal, anteil())
	figur.gross = figur.gross_soll
	figur.ruhe(["schlafen", "rollen", "stehen", "schlottern"][akt], 0.0)
	fell.zeigt_krusten = akt >= Urnest.EINGEROLLT
	if akt >= Urnest.KLEIN: # so gespeichert: Das Fell hat er längst abgelegt
		figur.pelz = 0.0
		fell.ablegen(true)
	_ring_stellen(0.0)

func packen() -> Dictionary:
	return {"akt": akt, "geniest": geniest, "schatten": schatten_war, "zuege": tau.geschafft, "junge": junge.packen()}

func anteil() -> float:
	return Urnest.fortschritt(Spiel.bal, Spiel.stand)

func stimme() -> float:
	return Urnest.tonhoehe(Spiel.bal, anteil())

func beschaeftigt() -> bool:
	return tut != E.NICHTS or tau.laeuft()

func hindernis_weg(p: Vector3, r: float) -> Vector3:
	return figur.hindernis_weg(p, r) if akt < Urnest.KLEIN else p

func _process(dt: float) -> void:
	uhr += dt
	figur.gross_soll = Urnest.groesse(Spiel.bal, anteil())
	if Spiel.bin_gastgeber() and Spiel.laeuft and not Spiel.stand.unten_offen():
		_entscheiden(dt)
	_ablauf(dt)
	_ring_stellen(dt)
	_anschauen()
	var nah := clampf(1.0 - welt.ich.ort.distance_to(figur.ort) / 34.0, 0.0, 1.0)
	Klang.schleife("ur_atmet", nah * (0.8 if akt < Urnest.KLEIN else 0.0), stimme())
	Klang.schleife("ur_schnurrt", nah * 0.7 if akt == Urnest.EINGEROLLT and tut == E.NICHTS and _krusten_uebrig() <= 1 else 0.0, stimme())
	Klang.schleife("ur_rollt", nah if tut == E.ROLLEN else 0.0, stimme() * 1.1)
	Klang.schleife("ring_glueht", nah * 0.4 * smoothstep(0.1, 0.5, anteil()))

func _krusten_uebrig() -> int:
	var n := 0
	for k in range(Urnest.FELL, mini(Urnest.AM_LEIB, fell.liste.size())):
		n += 1 if fell.liste[k].rest > 0.0 else 0
	return n

# ---------- Was als Nächstes geschieht (nur Gastgeber) ----------

func _entscheiden(dt: float) -> void:
	if beschaeftigt():
		return
	_pause -= dt
	var p := anteil()
	if akt < Urnest.akt(Spiel.bal, p): # auch wenn der Fortschritt springt: jeder Übergang der Reihe nach
		if akt == Urnest.SCHLAEFT:
			_los.rpc(E.AUGE, randi())
		elif akt == Urnest.EINGEROLLT:
			_los.rpc(E.AUFROLLEN, randi())
		elif tau.geschafft >= 3:
			_klein_werden.rpc()
		elif tau.kann():
			tau.beginnen.rpc()
		return
	if _pause > 0.0 or not _jemand_da() or not welt.schichtwelt.ruhig():
		return
	match akt:
		Urnest.SCHLAEFT:
			_traum -= dt
			if _traum <= 0.0:
				_traum = TRAUM_ALLE_S
				_los.rpc(E.TRAUM, randi())
		Urnest.EINGEROLLT:
			_gaehnt -= dt
			_rollt -= dt
			if _gaehnt <= 0.0:
				_gaehnt = GAEHNT_ALLE_S
				_los.rpc(E.GAEHNEN, randi())
			elif _rollt <= 0.0:
				_rollt = ROLLT_ALLE_S
				_los.rpc(E.WACKELN, randi())
		Urnest.STEHT:
			if Urnest.tauziehen_faellig(Spiel.bal, p, tau.geschafft) and tau.kann():
				tau.beginnen.rpc()
			elif not geniest and p > 0.385:
				_los.rpc(E.NIESEN, randi())
			elif not schatten_war and p > SCHATTEN_AB:
				_schatten.rpc()

func _jemand_da() -> bool:
	return welt.spieler.values().any(func(s: Spieler) -> bool: return s.ort.y < GRUND + 20.0)

# ---------- Ablauf bei allen ----------

@rpc("authority", "call_local", "reliable")
func _los(was: int, saat: int) -> void:
	tut = was as E
	uhr = 0.0
	_pause = RUHIG_S
	var o := figur.ort + Vector3.UP * figur.gross * 0.5
	match tut:
		E.AUGE:
			_bis = figur.tut("auge_auf", 0.4, "schlafen") + 0.8
			Klang.spiele("ur_brummt", o, stimme())
			welt.ich.wackeln(0.35)
		E.EINROLLEN:
			_bis = figur.tut("einrollen", 0.3, "rollen")
			Klang.spiele("ur_seufzt", o, stimme())
		E.AUFROLLEN:
			_bis = figur.tut("aufrollen", 0.3, "stehen") + 0.6
			Klang.spiele("ur_quiek", o, stimme())
		E.TRAUM:
			_bis = 11.0
			figur.ruhe("traeumen")
			Klang.spiele("ur_brummt", o, stimme() * 1.15, 0.7)
			welt.hinweis.emit("Er träumt. Seine Pfoten laufen im Schlaf, und das ganze Nest läuft mit.")
		E.GAEHNEN:
			_bis = figur.tut("gaehnen", 0.4)
			Klang.spiele("ur_gaehnt", o, stimme())
			welt.hinweis.emit("Er gähnt!")
		E.WACKELN:
			_bis = WACKELT_S
			Klang.spiele("ur_brummt", o, stimme() * 1.2)
			if Spiel.stand.spielzeit > 0.0 and saat % 3 == 0:
				welt.hinweis.emit("Er wackelt. Gleich rollt er los!")
		E.ROLLEN:
			_bis = RUNDE_S
		E.NIESEN:
			geniest = true
			_bis = figur.tut("niesen", 0.2) + 0.5

func _ablauf(dt: float) -> void:
	if tut == E.NICHTS:
		return
	var vorher := uhr - dt
	var o := figur.ort
	match tut:
		E.TRAUM: # das ganze Nest rollt mit wie ein Laufrad
			if int(uhr * 5.0) != int(vorher * 5.0):
				for k in 3:
					var a := uhr * 0.55 + k * TAU / 3.0
					var p := Vector3(sin(a) * 11.5, 0, cos(a) * 11.5)
					p.y = welt.gelaende.hoehe(p.x, p.z)
					welt.fusselfeld.stossen(p, 3.4, Vector3(cos(a), 0.7, -sin(a)) * 8.0)
				welt.ich.wackeln(0.12)
		E.GAEHNEN: # erst ein warmer Sog, dann ein Windstoß
			var weit := uhr / _bis
			if int(uhr * 8.0) != int(vorher * 8.0) and weit > 0.2:
				var hinein := weit < 0.62
				for k in 8:
					var a := k * TAU / 8.0 + uhr
					var p := Vector3(sin(a), 0, cos(a)) * (10.5 if hinein else 7.5)
					p.y = welt.gelaende.hoehe(p.x, p.z)
					welt.fusselfeld.stossen(p, 3.8, Vector3(p.x, 0, p.z).normalized() * (-5.0 if hinein else 9.0) + Vector3.UP * 3.0)
		E.WACKELN:
			figur._feder.stoss(Vector3(sin(uhr * 7.0), 0, cos(uhr * 5.0)) * dt * 26.0)
		E.ROLLEN:
			_rollen(dt)
		E.NIESEN: # ein winziges Hatschi aus diesem großen Körper
			if uhr >= _bis * 0.55 and vorher < _bis * 0.55:
				Klang.spiele("ur_hatschi", o + Vector3.UP * figur.gross * 0.7, 1.0)
				welt.effekte.zeigen("flusen", figur.augen())
				welt.fusselfeld.stossen(o + Vector3(sin(figur.gier), 0, cos(figur.gier)) * (figur.radius() + 2.0), 4.0, Vector3.UP * 8.0)
	if uhr < _bis:
		return
	var war := tut
	tut = E.NICHTS
	uhr = 0.0
	match war:
		E.AUGE:
			_los(E.EINROLLEN, 0)
		E.EINROLLEN:
			akt = Urnest.EINGEROLLT
			fell.zeigt_krusten = true
			_krusten_zeigen()
		E.AUFROLLEN:
			akt = Urnest.STEHT
			figur.rollt = 0.0
			welt.hinweis.emit("Zum ersten Mal sieht man ihn ganz. Er hält den Ring fest und zittert ein bisschen.")
		E.TRAUM:
			figur.ruhe("schlafen")
		E.WACKELN:
			_los(E.ROLLEN, 0)
		E.ROLLEN:
			figur.ort = Vector3(0, GRUND, 0)
			for wer: int in _klebt.keys():
				_abwerfen(wer)

func _krusten_zeigen() -> void:
	for k in range(Urnest.FELL, mini(Urnest.AM_LEIB, fell.liste.size())):
		fell.liste[k].neig.stoss(Vector3.UP * 6.0)
	Klang.spiele("kruste_hebt", figur.ort + Vector3.UP * 5.0, 0.7)
	welt.hinweis.emit("Er rollt sich ein. Sieben Krusten schützen ihn, jede kennt ihr schon.")

## Einmal im Kreis durch den Kessel. Wer im Weg steht, klebt eine Runde an ihm.
func _rollen(dt: float) -> void:
	var t := clampf(uhr / RUNDE_S, 0.0, 1.0)
	var w := smoothstep(0.0, 1.0, t) * TAU
	var weit := BAHN_R * smoothstep(0.0, 0.16, t) * smoothstep(1.0, 0.84, t)
	var neu := Vector3(sin(w) * weit, GRUND, cos(w) * weit)
	var weg := neu - figur.ort
	figur.ort = neu
	if weg.length() > 0.0001:
		figur.gier = lerp_angle(figur.gier, atan2(weg.x, weg.z), 1.0 - exp(-dt * 6.0))
	var r := figur.gross * Urfussel.ROLL_R
	figur.rollt += weg.length() / r
	if int(uhr * 4.0) != int((uhr - dt) * 4.0):
		welt.fusselfeld.stossen(neu, r + 1.2, weg.normalized() * 6.0 + Vector3.UP * 5.0)
		welt.ich.wackeln(0.14)
	var ich := welt.ich
	if not _klebt.has(ich.id) and not ich.sitzt and not ich.gebunden and t < 0.8:
		var d := ich.ort - neu
		if Vector2(d.x, d.z).length() < r + 0.7 and d.y < r and d.dot(weg) > 0.0:
			_kleben.rpc()
	for wer: int in _klebt.keys():
		_klebt[wer] += weg.length() / r
		var s: Spieler = welt.spieler.get(wer)
		if s == null:
			_klebt.erase(wer)
		elif s.lokal:
			var a: float = _klebt[wer]
			var vorn := Vector3(sin(figur.gier), 0, cos(figur.gier))
			var seite := vorn.cross(Vector3.UP)
			# über den Rücken und an der Seite wieder herunter, nie unter ihm durch
			s.ort = neu + seite * cos(a * 0.5) * (r + 0.4) + Vector3.UP * (r * 0.5 + absf(sin(a * 0.5)) * (r * 1.4))
			s._hoehe_weich = s.ort.y
			if a > TAU:
				_abwerfen(wer)

@rpc("any_peer", "call_local", "reliable")
func _kleben() -> void:
	var wer := welt._absender()
	var s: Spieler = welt.spieler.get(wer)
	if s == null or tut != E.ROLLEN:
		return
	_klebt[wer] = 0.0
	Klang.spiele("junges_plopp", s.ort, 0.6)
	if s.lokal:
		s.sitzt = true
		s.kopfstoss(Vector3(0, -2.5, 0))
		welt.hinweis.emit("Ihr klebt an ihm! Von hier kommt man überall heran.")

func _abwerfen(wer: int) -> void:
	_klebt.erase(wer)
	var s: Spieler = welt.spieler.get(wer)
	if s and s.lokal:
		s.sitzt = false
		s.ort += (s.ort - figur.ort).normalized() * 0.8
		s.schleudern(((s.ort - figur.ort) * Vector3(1, 0, 1)).normalized() * 5.0 + Vector3.UP * 3.0)

## Das Finale hält das Nest an, dann rechnet hier niemand mehr die Dauergeräusche.
func _notification(was: int) -> void:
	if was == NOTIFICATION_DISABLED:
		_verstummen()

func _verstummen() -> void:
	for n: String in ["ur_atmet", "ur_schnurrt", "ur_rollt", "ring_glueht", "ur_stemmt"]:
		Klang.schleife(n, 0.0)

func _exit_tree() -> void:
	_verstummen()
	if welt and is_instance_valid(welt.ich) and _klebt.has(welt.ich.id):
		welt.ich.sitzt = false

# ---------- Ring ----------

func _ring_stellen(dt: float) -> void:
	var f := ring_hoch.schritt(dt)
	var g := welt.gelaende
	var p := figur.ort + ring_lage
	var kugel := akt == Urnest.EINGEROLLT and tut in [E.ROLLEN]
	var t := Basis.from_euler(RING_LIEGT * (1.0 if akt < Urnest.STEHT else 0.35))
	var o := p + Vector3.UP * (0.95 + f.y * 0.1)
	if kugel: # er hält ihn fest, auch beim Rollen
		var r := figur.gross * Urfussel.ROLL_R
		t = Basis(Vector3.UP, figur.gier) * Basis(Vector3.RIGHT, figur.rollt) * Basis(Vector3.UP, -figur.gier) * t
		o = figur.ort + Vector3.UP * r
	ring.transform = ring.transform.interpolate_with(Transform3D(t, o + Vector3.UP * g.versatz(p.x, p.z)), 1.0 if dt <= 0.0 else 1.0 - exp(-dt * 9.0))
	var warm := smoothstep(0.0, 0.55, anteil())
	gold.position = figur.ort + Vector3.UP * (2.2 + figur.gross * 0.25)
	gold.light_energy = lerpf(0.25, 3.4, warm * warm) * (1.0 + 0.06 * sin(uhr * 1.3))

## Er schaut den an, der am nächsten steht.
func _anschauen() -> void:
	var weit := INF
	figur.blick = Vector3.INF
	for s: Spieler in welt.spieler.values():
		var d := s.ort.distance_to(figur.ort)
		if d < weit and d < 26.0:
			weit = d
			figur.blick = s.auge()
	if akt >= Urnest.STEHT and figur.blick != Vector3.INF and not tau.laeuft():
		var hin := figur.blick - figur.ort
		figur.gier = lerp_angle(figur.gier, atan2(hin.x, hin.z), 1.0 - exp(-get_process_delta_time() * 0.9))

# ---------- Hoch oben: Der Finger sucht seit zehn Schichten ----------

@rpc("authority", "call_local", "reliable")
func _schatten() -> void:
	schatten_war = true
	_pause = 12.0
	Klang.spiele_flach("finger_kommt", 0.55, 0.4)
	welt.hinweis.emit("Hoch oben tastet ein Schatten. So tief reicht er nicht herunter.")
	var strahl: SpotLight3D = welt.schichtwelt.raum.lichter()["strahl"]
	var hell := strahl.light_energy
	var tw := create_tween()
	for k in 3:
		tw.tween_property(strahl, "light_energy", hell * 0.15, 1.1).set_trans(Tween.TRANS_SINE)
		tw.tween_property(strahl, "light_energy", hell * 0.8, 1.3).set_trans(Tween.TRANS_SINE)
	tw.tween_property(strahl, "light_energy", hell, 0.8)

# ---------- Das letzte Büschel ----------

@rpc("authority", "call_local", "reliable")
func _klein_werden() -> void:
	akt = Urnest.KLEIN
	fell.ablegen()
	figur.ruhe("schlottern", 0.8)
	Klang.spiele("fell_loest", figur.ort, 0.6)
	Klang.spiele("ur_schlottert", figur.ort + Vector3.UP, 1.0)
	for k in 5:
		welt.effekte.zeigen("flusen", figur.ort + Vector3.UP * (0.6 + k * 0.4))
	create_tween().tween_property(figur, "pelz", 0.0, 2.4).set_trans(Tween.TRANS_SINE)
