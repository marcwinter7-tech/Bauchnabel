class_name Moor
extends Node3D
## Schicht 12: das Glitzermoor. Hält Trockenkarte, Tanzfläche, Discokugeln, Ereignisse und die Bühnenkugel zusammen.
## Alles, was über das Netz geht, läuft über diesen Knoten. Der Gastgeber entscheidet, die Lichtpunkte rechnet jeder selbst.

const SINKT_M := 0.9                  # so tief steht man in nassem Moor
const NASS_MAL := 0.85                # und so schnell läuft man darin
const BOGEN_MITTE := -50.0            # Mitte des rostigen Rings, sein Scheitel liegt bei -36. Wie piercingring.ring in den Zahlen (geprüft in tests/alle)
const BOGEN_R := 12.0
const BOGEN_DICK := 2.0
const PULT := Vector2(1.2, 0.0)       # das Mischpult steht auf dem Scheitel des Bogens
const PULT_HALB := Vector2(1.0, 0.38)
const PULT_HOCH := 0.74
const BUEHNE := Vector2(0.0, -6.8)    # darunter liegt die Bühnenkugel, darauf wird vorgetanzt
const BUEHNE_FREI := 4.4
const ABGLEICH_S := 15.0

var welt: Welt
var karte := Trockenkarte.new()
var flaeche := Tanzflaeche.new()
var kugeln := Discokugeln.new()
var ereignisse := Moorereignisse.new()
var ball := Buehnenkugel.new()
var stampfer := 0                     # nur zum Messen
var bombe_wartet := 0.0               # Pause der eigenen Glitzerbombe
var _letzter: Dictionary = {}         # Spieler -> Zeit des letzten Stampfers
var _schritt: Dictionary = {}         # Spieler -> [Schlag, Ort], für den Lichtbogen
var _gesichert: Dictionary = {}       # Profil -> Ort der Kugel aus dem Spielstand
var _bogenbild: Node3D
var _pult: Node3D
var _pultteile: Array[Node3D] = []
var _blitz: MeshInstance3D
var _blitz_s := 0.0
var _abgleich := 0.0
var _klar := 0.0
var _klar_uhr := 0.0
var _stoss_pause := 0.0
var _war_nass := false

func aufbauen(w: Welt, d: Dictionary) -> void:
	welt = w
	name = "Moor"
	karte.auspacken(str(d.get("karte", "")))
	for a: Array in d.get("kugeln", []):
		_gesichert[str(a[0])] = Vector3(a[1], a[2], a[3])
	add_child(flaeche)
	flaeche.aufbauen(w, karte)
	add_child(kugeln)
	kugeln.aufbauen(w, karte)
	_bogen_bauen()
	add_child(ereignisse)
	ereignisse.aufbauen(w, d.get("ereignisse", {}))
	add_child(ball)
	ball.aufbauen(w, d.get("ball", {}))
	welt.takt.im_takt_bewegt.connect(_im_takt)
	_klar = karte.anteil()
	Look.moor_hell(0.0) # der letzte Durchbruch hat alles hell gemacht

func packen() -> Dictionary:
	return {"karte": karte.packen(), "kugeln": kugeln.packen() + _nicht_da(), "ereignisse": ereignisse.packen(), "ball": ball.packen()}

## Kugeln von Mitspielern, die gerade nicht dabei sind, bleiben gemerkt.
func _nicht_da() -> Array:
	return _gesichert.keys().map(func(p: String) -> Array: return [p, _gesichert[p].x, _gesichert[p].y, _gesichert[p].z])

## Für einen Mitspieler, der gerade dazukommt
func welt_packen() -> Dictionary:
	var l := []
	for wer: int in kugeln.liste:
		if not kugeln.liste[wer].laser:
			l.append([wer, kugeln.liste[wer].ort])
	return {"karte": karte.packen(), "kugeln": l}

func welt_auspacken(d: Dictionary) -> void:
	karte.auspacken(str(d["karte"]))
	for a: Array in d["kugeln"]:
		kugeln.haengen(a[0], a[1], a[1], true)

## Was gerade am Bildrand steht, "" = nichts
func aufforderung(s: Spieler) -> String:
	var t := ball.aufforderung()
	if t != "" or not s.im_nabel():
		return t
	if ereignisse.hand_nah(s.ort):
		return "E halten: An der Hand ziehen"
	if steckt(s) and s.steuerung.laufen.length_squared() < 0.1 and s.tempo.length() < 0.5 and karte.anteil() < 0.05 and s.werkzeug != "discokugel":
		return "Leertaste: herausploppen"
	if s.werkzeug == "discokugel":
		var k: Discokugeln.Kugel = kugeln.liste.get(s.id)
		if k == null or k.laser:
			return "Linke Maustaste: Kugel aufhängen"
		if not s.kugelwerfer.an and k.hell < 0.9 and Spiel.stand.anteil(Spiel.bal) < 0.4:
			return "Auf die Kugel zielen und die linke Maustaste halten"
	return ""

func laeuft() -> bool:
	return ereignisse.laeuft() or ball.laeuft()

# ---------- Boden ----------

## Schicht 13 ist ein Piercingring. Hier sieht man nur seinen rostigen Scheitel aus dem Schlamm ragen.
func _bogen_bauen() -> void:
	_bogenbild = Modelle.laden("rostbogen") # sein Ursprung ist der Scheitel
	add_child(_bogenbild)
	_pult = Modelle.laden("mischpult")
	_pult.rotation.y = PI # vorn ist die Bühne, darauf tanzt die Milbe
	add_child(_pult)
	for n: String in ["Regler_%s", "Dreher_%s", "Lampe_%s", "Teller_%s"]:
		for k in 8:
			var t := _pult.find_child(n % ("LR"[k % 2] if n.begins_with("Teller") else str(k + 1)), true, false) as Node3D
			if t and not t in _pultteile:
				_pultteile.append(t)

## Die Regler wandern langsam, die Platten drehen sich, die Lämpchen hüpfen im Takt.
func _pult_spielen() -> void:
	var t := Time.get_ticks_msec() * 0.001
	var schlag := Klang.takt.schlag() if Klang.takt.laeuft() else t * 2.0
	_pult.position = Vector3(PULT.x, bogen_hoehe(PULT.x, PULT.y) - 0.01 + welt.gelaende.luft, PULT.y)
	for k in _pultteile.size():
		var p := _pultteile[k]
		var n := String(p.name)
		if n.begins_with("Regler"):
			p.position.z = -0.12 + 0.075 * sin(t * (0.5 + 0.13 * k) + k * 1.9)
			p.position.y = 0.74 + 0.2027 * p.position.z
		elif n.begins_with("Dreher"):
			p.rotation.y = 1.3 * sin(t * (0.4 + 0.07 * k) + k)
		elif n.begins_with("Teller"):
			p.rotation.y = -t * 3.5
		else:
			p.scale = Vector3.ONE * (1.45 if posmod(floori(schlag), 5) == int(n.right(1)) - 1 else 1.0)

static func bogen_hoehe(x: float, z: float) -> float:
	if absf(z) >= BOGEN_DICK:
		return -INF
	var r := BOGEN_R + sqrt(BOGEN_DICK * BOGEN_DICK - z * z)
	return BOGEN_MITTE + sqrt(r * r - x * x) if absf(x) < r else -INF

## Hier darf kein Klumpen stehen: auf dem Bogen und auf der Bühne davor
static func freier_platz(x: float, z: float) -> bool:
	return absf(z) < BOGEN_DICK + 1.6 and absf(x) < 8.4 or Vector2(x, z).distance_to(BUEHNE) < BUEHNE_FREI or Vector2(x, z).distance_to(Moorereignisse.HAND_ORT) < 2.6 or Buehnenkugel.frei_halten(x, z)

func nass(x: float, z: float) -> float:
	return 1.0 - smoothstep(0.25, 0.55, karte.trocken(x, z))

func standhoehe(x: float, z: float) -> float:
	var m := welt.schichtwelt.masse
	var h := maxf(welt.gelaende.hoehe(x, z) - SINKT_M * nass(x, z), m.boden[m._punkt(x, z)])
	if absf(x - PULT.x) < PULT_HALB.x and absf(z - PULT.y) < PULT_HALB.y:
		return bogen_hoehe(x, PULT.y) + PULT_HOCH
	return maxf(welt.schichtwelt.brocken.standhoehe(x, z, h), bogen_hoehe(x, z))

## Steht dieser Spieler gerade bis zur Hüfte darin?
func steckt(s: Spieler) -> bool:
	return s.im_nabel() and s.ort.y < welt.gelaende.hoehe(s.ort.x, s.ort.z) - SINKT_M * 0.4

func tempo_mal(s: Spieler) -> float:
	return NASS_MAL if steckt(s) else 1.0

## Umschalt mit Spiegelstiefeln: gleiten, wohin man will
func gleitet(s: Spieler) -> bool:
	return Spiel.frei("spiegelstiefel") and s.steuerung.rutschen and s.im_nabel() and s.am_boden and s.steuerung.laufen.length_squared() > 0.1

func gleittempo() -> float:
	return float(Glitzermoor.zahlen(Spiel.bal)["stiefel"]["tempo_m_s"])

## Wie klar die Musik klingt: erst dumpf durch den Schlamm, mit jedem trockenen Stück heller
func klar() -> float:
	return 0.12 + 0.88 * smoothstep(0.0, 0.8, _klar)

@rpc("authority", "call_remote", "reliable")
func trocken_stand(ks: PackedInt32Array, werte: PackedFloat32Array) -> void:
	var br := welt.schichtwelt.brocken
	for q in mini(ks.size(), werte.size()):
		if ks[q] >= 0 and ks[q] < br.liste.size():
			br.liste[ks[q]].arbeit = werte[q]

@rpc("authority", "call_remote", "reliable")
func _karte_setzen(t: String) -> void:
	karte.auspacken(t)

# ---------- Discokugel ----------

func kugel_werfen(von: Vector3, ort: Vector3) -> void:
	_geworfen.rpc(von, ort)

@rpc("any_peer", "call_local", "reliable")
func _geworfen(von: Vector3, ort: Vector3) -> void:
	if von.is_finite() and ort.is_finite() and Spiel.frei("discokugel"):
		_gesichert.erase(Spiel.profil_von(welt._absender()))
		kugeln.haengen(welt._absender(), von, kugeln.platz(ort))

@rpc("authority", "call_local", "reliable")
func _aufgehaengt(wer: int, ort: Vector3) -> void:
	kugeln.haengen(wer, ort, ort, true)

func kugel_holen() -> void:
	_geholt.rpc()

@rpc("any_peer", "call_local", "reliable")
func _geholt() -> void:
	kugeln.wegnehmen(welt._absender())
	if welt._absender() == welt.ich.id:
		Klang.spiele_flach("kugel_klappt", 1.2, 0.7)

func leuchten(wer: int, mal: float) -> void:
	_angeleuchtet.rpc(wer, mal)

@rpc("any_peer", "call_local", "unreliable")
func _angeleuchtet(wer: int, mal: float) -> void:
	if is_finite(mal):
		kugeln.anleuchten(wer, clampf(mal, 1.0, 1.5))

func anstossen(wer: int) -> void:
	if wer != 0 and _stoss_pause <= 0.0:
		_stoss_pause = 0.35
		_angestossen.rpc(wer)

@rpc("any_peer", "call_local", "reliable")
func _angestossen(wer: int) -> void:
	kugeln.anstossen(wer)

## Eine vergessene Kugel kommt dorthin, wo noch viel liegt.
func umhaengen(wer: int, ort: Vector3) -> void:
	_umgehaengt.rpc(wer, ort)

@rpc("authority", "call_local", "reliable")
func _umgehaengt(wer: int, ort: Vector3) -> void:
	if not kugeln.liste.has(wer):
		return
	kugeln.haengen(wer, kugeln.liste[wer].ort, ort)
	if wer == welt.ich.id:
		welt.hinweis.emit("Die Roadies hängen deine Kugel um: Dort liegt noch mehr." if Spiel.frei("roadies") else "Deine Kugel schwingt sich zum nächsten Klumpen.")
	if Spiel.frei("roadies"):
		Klang.spiele("roadies", ort)

# ---------- Glitzerbombe ----------

## G im Moor: erst die Glitzerbombe, solange sie nachfüllt, das alte Knisterpulver. true = geworfen
func bombe_werfen(sp: Spieler) -> bool:
	if not Spiel.frei("glitzerbombe") or bombe_wartet > 0.0 or not sp.im_nabel():
		return false
	bombe_wartet = float(Glitzermoor.zahlen(Spiel.bal)["bombe"]["pause_s"])
	sp.ansicht.rueckstoss(Vector3(0, -0.5, -0.9), Vector3(-0.5, 0, 0))
	sp.ansicht.bombe()
	get_tree().create_timer(Ansicht.WURF_LOS_S).timeout.connect(_bombe_los.bind(sp))
	return true

func _bombe_los(sp: Spieler) -> void:
	if is_inside_tree() and is_instance_valid(sp):
		_bombe.rpc(sp.auge() + sp.blick() * 0.6, sp.blick() * 13.0 + Vector3.UP * 3.0 + sp.tempo * 0.5)

@rpc("any_peer", "call_local", "reliable")
func _bombe(von: Vector3, tempo: Vector3) -> void:
	if von.is_finite() and tempo.is_finite() and Spiel.frei("glitzerbombe"):
		kugeln.bombe(von, tempo.limit_length(30.0))

# ---------- Tanzen ----------

## Jemand ist im Takt gesprungen oder gelandet. Der Gastgeber macht daraus einen Stampfer.
func _im_takt(wer: int, _gelandet: bool) -> void:
	var s: Spieler = welt.spieler.get(wer)
	if not Spiel.bin_gastgeber() or s == null or not s.im_nabel() or Spiel.stand.unten_offen() or welt.schichtwelt == null or welt.schichtwelt.moor != self:
		return
	var o := s.ort
	if not karte.traegt(o.x, o.z) or o.y > standhoehe(o.x, o.z) + 3.0:
		return
	var jetzt := Klang.takt.seit_s()
	if not Glitzermoor.stampfer_erlaubt(Spiel.bal, float(_letzter.get(wer, -9.0)), jetzt, Klang.takt.schlag_s()):
		return
	_letzter[wer] = jetzt
	var nr := roundi(Klang.takt.schlag())
	_schritt[wer] = [nr, o]
	var mit := Vector3.INF
	for q: int in _schritt:
		if q != wer and Glitzermoor.bogen(o, nr, _schritt[q][1], _schritt[q][0]):
			mit = _schritt[q][1]
	var br := welt.schichtwelt.brocken as Moorklumpen
	var ziele := br.im_kreis(o, Glitzermoor.stampfer_radius(Spiel.bal, mit != Vector3.INF), true)
	var kraft := kugeln.kraft_von(wer)
	var arbeit := Glitzermoor.stampfer_arbeit(Spiel.bal, kraft, nr == welt.takt._drop)
	for k in ziele:
		br.arbeiten(k, arbeit / ziele.size(), kraft, o)
	stampfer += 1
	_gestampft.rpc(o, mit, ziele)

@rpc("authority", "call_local", "unreliable")
func _gestampft(o: Vector3, mit: Vector3, ziele: PackedInt32Array) -> void:
	Klang.spiele("stampfer", o)
	welt.effekte.zeigen("glitzer", o + Vector3.UP * 0.2)
	for k in flaeche.plaetze.size():
		if flaeche.plaetze[k].distance_to(Vector2(o.x, o.z)) < Glitzermoor.stampfer_radius(Spiel.bal, mit != Vector3.INF):
			flaeche.leuchten(k, 0.2)
	var br := welt.schichtwelt.brocken
	for k in ziele:
		if k >= 0 and k < br.liste.size():
			br.liste[k].neig.stoss(Vector3.UP * 1.6)
	if mit != Vector3.INF:
		_lichtbogen(o, mit)

func _lichtbogen(a: Vector3, b: Vector3) -> void:
	if _blitz == null:
		_blitz = MeshInstance3D.new()
		_blitz.mesh = ImmediateMesh.new()
		_blitz.material_override = Discokugeln.fleckstoff().duplicate()
		(_blitz.material_override as StandardMaterial3D).albedo_texture = null
		_blitz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_blitz)
	var m := _blitz.mesh as ImmediateMesh
	m.clear_surfaces()
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for k in 17:
		var t := k / 16.0
		var p := a.lerp(b, t) + Vector3.UP * (0.3 + 1.3 * sin(t * PI))
		for s: float in [-0.09, 0.09]:
			m.surface_set_color(Color(1.0, 0.7, 1.0, 0.8))
			m.surface_add_vertex(p + Vector3.UP * s)
	m.surface_end()
	_blitz_s = 0.45

# ---------- Jedes Bild ----------

func _process(dt: float) -> void:
	_stoss_pause -= dt
	bombe_wartet = maxf(0.0, bombe_wartet - dt)
	karte.vergehen(dt)
	_bogenbild.position.y = BOGEN_MITTE + BOGEN_R + BOGEN_DICK + welt.gelaende.luft
	if _blitz and _blitz_s > 0.0:
		_blitz_s -= dt
		_blitz.visible = _blitz_s > 0.0
	_pult_spielen()
	_klar_uhr -= dt
	if _klar_uhr <= 0.0:
		_klar_uhr = 2.0
		_klar = karte.anteil()
		Look.material("rostbogen").set_shader_parameter("trocken", smoothstep(0.15, 0.7, karte.trocken(-4.0, 2.6) * 0.25 + karte.trocken(4.0, 2.6) * 0.25 + karte.trocken(-4.0, -2.6) * 0.25 + karte.trocken(4.0, -2.6) * 0.25))
	_spuren_ziehen()
	_eigener(dt)
	if not Spiel.bin_gastgeber():
		return
	for wer: int in welt.spieler:
		var p := Spiel.profil_von(wer)
		if _gesichert.has(p):
			if not kugeln.liste.has(wer):
				_aufgehaengt.rpc(wer, _gesichert[p])
			_gesichert.erase(p)
	_abgleich += dt
	if Netz.verbunden and _abgleich > ABGLEICH_S:
		_abgleich = 0.0
		_karte_setzen.rpc(karte.packen())

## Hinter Spiegelstiefeln bleibt eine leuchtende Spur, die für kurze Zeit trägt und den Boden wirklich etwas trocknet.
func _spuren_ziehen() -> void:
	var z: Dictionary = Glitzermoor.zahlen(Spiel.bal)["stiefel"]
	for s: Spieler in welt.spieler.values():
		if s.gleitet and s.im_nabel():
			karte.spur(s.ort.x, s.ort.z, float(z["spur_m"]), float(z["spur_lebt_s"]))
			karte.trocknen(s.ort.x, s.ort.z, float(z["spur_m"]), 0.02)
			flaeche.leuchten(flaeche.platte_bei(s.ort), 0.6)

func _eigener(dt: float) -> void:
	var ich := welt.ich
	if ich == null:
		return
	var tief := steckt(ich)
	if _war_nass and not tief and not ich.am_boden:
		Klang.spiele("moor_plopp", ich.ort)
	elif tief and not _war_nass:
		Klang.spiele("moor_schritt", ich.ort, 0.8)
	_war_nass = tief
	Klang.schleife("moor_blubbert", 0.35 * (1.0 - _klar) if ich.im_nabel() else 0.0)
	Klang.schleife("gleiten", 0.7 if ich.gleitet else 0.0, 0.8 + 0.02 * ich.tempo.length())
	var nah := 0.0
	for k: Discokugeln.Kugel in kugeln.liste.values():
		nah = maxf(nah, minf(1.0, k.hell) * (1.0 - smoothstep(4.0, 22.0, k.ort.distance_to(ich.ort))))
	Klang.schleife("kugel_dreht", 0.5 * nah)
	Klang.schleife("klumpen_trocknet", 0.4 * nah)
	if ich.saugen.an and ich.im_nabel(): # auch der Saugstrahl stößt sie an
		anstossen(kugeln.im_blick(ich.auge(), ich.blick(), 12.0))

func _exit_tree() -> void:
	for n: String in ["moor_blubbert", "gleiten", "kugel_dreht", "klumpen_trocknet"]:
		Klang.schleife(n, 0.0)
