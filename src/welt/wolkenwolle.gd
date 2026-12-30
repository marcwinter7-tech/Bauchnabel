class_name Wolkenwolle
extends Node3D
## Schicht 19: die Wolkenwolle. Hält Himmel, Blitze, Regen, Ereignisse und den Amboss zusammen und sagt, worauf man hier steht.
## Alles, was über das Netz geht, läuft über diesen Knoten. Der Gastgeber entscheidet.

const FALL_GRENZE := 11.0             # Ankunft: so schnell fällt man höchstens
const ANKUNFT_AB := -29.0
const TIEF_AB := -112.0               # ab hier wird es weiß
const TIEF_BIS := -130.0              # und hier geht es oben wieder los
const WURZELN := 6
const WACHSEN_S := 0.5
const VERGEHEN_S := 1.0
const BLITZ_ABSTAND_S := 0.5          # höchstens zwei neue je Sekunde im Blickfeld
const SCHAUER := 3
const FOLGEN := 3                     # so viele zufriedene Wölkchen schweben einem nach

var welt: Welt
var blick := Himmelsblick.new()
var ereignisse := Himmelsereignisse.new()
var amboss := Amboss.new()
var berge: Gewitterberge
var faellt := false                   # die Ankunft läuft
var blitze_gezeigt := 0               # nur zum Messen
var _wurzeln: Array = []              # [Bild, Stoff, Alter]
var _wartende: Array = []             # [von, nach, breit]
var _blitz_pause := 0.0
var _schauer: Array = []              # [Bild, Stoff, Restzeit, Dauer]
var _folger: Array[Node3D] = []
var _hagel: Array = []                # [Bild, Tempo, Restzeit]
var _vorhang: ColorRect
var _weiss := 0.0                     # Watte im Visier oder Blau des Abgrunds
var _gerettet := 0.0
var _watte: Array[MeshInstance3D] = []
var _watte_t := -1.0
var _uhr := 0.0

func aufbauen(w: Welt, d: Dictionary) -> void:
	welt = w
	name = "Wolkenwolle"
	berge = w.schichtwelt.brocken as Gewitterberge
	blick.aufbauen(w)
	add_child(blick)
	for k in WURZELN:
		var m := MeshInstance3D.new()
		var s := WolkenPlatzhalter.flugstoff(Color(0.58, 0.76, 1.0, 0.9))
		m.material_override = s
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		add_child(m)
		_wurzeln.append([m, s, 99.0])
	for k in SCHAUER:
		var m := MeshInstance3D.new()
		var s := WolkenPlatzhalter.flugstoff(Color(1.0, 0.90, 0.72, 0.34), true)
		m.mesh = regennetz(40, 1.0, k)
		m.material_override = s
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		add_child(m)
		_schauer.append([m, s, 0.0, 1.0])
	var ebene := CanvasLayer.new()
	ebene.layer = 1 # unter der Anzeige
	add_child(ebene)
	_vorhang = ColorRect.new()
	_vorhang.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vorhang.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vorhang.visible = false
	ebene.add_child(_vorhang)
	ereignisse.aufbauen(w, d.get("ereignisse", {}))
	add_child(ereignisse)
	amboss.aufbauen(w, d.get("amboss", {}))
	add_child(amboss)
	berge.zufrieden.connect(_zufrieden)

func packen() -> Dictionary:
	return {"ereignisse": ereignisse.packen(), "amboss": amboss.packen()}

func laeuft() -> bool:
	return ereignisse.laeuft() or amboss.laeuft()

## Senkrechte Bänder in einem Zylinder, 1 m breit und 1 m hoch
static func regennetz(anzahl: int, breit: float, saat: int) -> ArrayMesh:
	var z := RandomNumberGenerator.new()
	z.seed = saat
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in anzahl:
		var a := z.randf() * TAU
		var r := 0.5 * sqrt(z.randf())
		var o := Vector3(sin(a), 0, cos(a)) * r
		var quer := Vector3(cos(a * 3.0), 0, sin(a * 3.0)) * 0.006 * breit
		var ecken := [o - quer, o + quer, o - quer + Vector3.UP, o + quer + Vector3.UP]
		var f := Color(z.randf(), z.randf(), 0, 1)
		for e: int in [0, 1, 2, 1, 3, 2]:
			st.set_color(f)
			st.set_uv(Vector2(e % 2, 1.0 - e / 2))
			st.add_vertex(ecken[e])
	return st.commit()

# ---------- Boden und Luft ----------

## Steht oder fliegt jemand unter der Wolkendecke?
static func im_himmel(o: Vector3) -> bool:
	return o.y < Gelaende.DECKE + 2.0

## Oberkante unter (oder knapp über) diesen Füßen: Insel, Bänke, Kuppen der Gewitter, Regenbogen, Wasser
func standhoehe(x: float, z: float, y: float) -> float:
	var h := welt.gelaende.hoehe(x, z)
	if y > Gelaende.DECKE + 6.0:
		return h
	var bank := Himmelsblick.bank_hoehe(x, z)
	if bank <= y + 1.2:
		h = maxf(h, bank)
	h = maxf(h, berge.kuppe(x, z, y))
	h = maxf(h, ereignisse.standhoehe(x, z, y))
	return maxf(h, amboss.standhoehe())

## Mit jedem Schritt gibt die Wolle nach. Nur ein Gefühl für die Kamera, die Füße bleiben, wo sie sind.
func gelandet(s: Spieler, wucht: float) -> void:
	Klang.spiele("watte_schritt", s.ort, 0.8, 1.0)
	welt.effekte.zeigen("flusen", s.ort + Vector3.UP * 0.2)
	if wucht > 6.0:
		s.kopfstoss(Vector3(0, -minf(wucht * 0.14, 2.2), 0))

## Alle fallen durch das Loch. Die Arme gehen von selbst auf.
func ankommen() -> void:
	var ich := welt.ich
	if not ich.im_nabel():
		return
	ich.sitzt = false
	ich.gebunden = false
	var flach := Vector2(ich.ort.x, ich.ort.z).limit_length(8.0)
	ich.ort = Vector3(flach.x, ANKUNFT_AB, flach.y)
	ich.tempo = Vector3.ZERO
	ich.tritt._alt = INF
	ich.am_boden = false
	ich.nick = -0.5
	faellt = true
	_weiss = 1.0

func _ankunft(dt: float) -> void:
	var ich := welt.ich
	if not ich.im_nabel():
		faellt = false
		return
	ich.tempo.y = maxf(ich.tempo.y, -FALL_GRENZE)
	Klang.schleife("wind_flug", 0.7)
	if ich.am_boden:
		faellt = false
		_watte_vors_visier()
		Klang.spiele_flach("landen", 0.7, 0.5)
		if Spiel.bin_gastgeber():
			ereignisse.schaf_vorbei.rpc(randi())

## Drei Flusen kleben auf dem Visier und werden weggewischt.
func _watte_vors_visier() -> void:
	for m in _watte:
		m.queue_free()
	_watte.clear()
	for k in 5:
		var m := WolkenPlatzhalter.woelkchen("WatteNah%d" % (k % 3), true)
		welt.ich.kamera.add_child(m)
		m.position = Vector3([-0.16, 0.10, -0.03, 0.2, -0.24][k], [0.03, 0.06, -0.07, -0.05, -0.09][k], -0.24)
		m.scale = Vector3.ONE * [0.15, 0.13, 0.16, 0.10, 0.09][k]
		m.rotation = Vector3(k, k * 2.0, 0)
		_watte.append(m)
	_watte_t = 0.0

func _watte_wischen(dt: float) -> void:
	_watte_t += dt
	for k in _watte.size():
		var t := clampf((_watte_t - 1.0 - 0.22 * k) / 0.7, 0.0, 1.0)
		_watte[k].position += Vector3(1.0, 0.35 - 0.2 * k, 0) * t * dt * 1.5
		_watte[k].rotation.z += dt * t * 5.0
	if _watte_t > 3.2:
		_watte_t = -1.0
		for m in _watte:
			m.queue_free()
		_watte.clear()

## Wer ins Blau fällt, landet weich wieder ganz oben.
func _abgrund(dt: float) -> void:
	var ich := welt.ich
	_gerettet = maxf(0.0, _gerettet - dt)
	if faellt or amboss.gespiegelt():
		return
	if ich.ort.y < TIEF_BIS:
		var b := Himmelsblick.BAENKE[0]
		for q in Himmelsblick.BAENKE:
			if q.y > b.y:
				b = q
		ich.ort = Vector3(b.x, b.y + 13.0, b.z)
		ich.tempo = Vector3(0, -4, 0)
		ich.tritt._alt = INF
		ich.blicke_zu(Vector3(0, -86, 0))
		_gerettet = 1.0
		Klang.spiele_flach("traum_schweben", 1.2, 0.5)
	if ich.im_nabel() and ich.ort.y < TIEF_AB:
		Klang.schleife("wind_flug", 1.0, 1.1)

func _process(dt: float) -> void:
	_uhr += dt
	var ich := welt.ich
	if ich == null:
		return
	if faellt:
		_ankunft(dt)
	if _watte_t >= 0.0:
		_watte_wischen(dt)
	_abgrund(dt)
	_weiss = move_toward(_weiss, 0.0, dt * 1.1)
	var tief := smoothstep(TIEF_AB, TIEF_BIS + 2.0, ich.ort.y) if ich.im_nabel() and not amboss.gespiegelt() else 0.0
	var deckt := maxf(maxf(_weiss, tief), maxf(_gerettet, amboss.schleier()))
	_vorhang.visible = deckt > 0.003
	_vorhang.color = Color(Color("dbe8f6").lerp(Color("05070f"), amboss.nacht()), deckt)
	_blitze_wachsen(dt)
	_schauer_fallen(dt)
	_hagel_fallen(dt)
	_folgen(dt)
	_klingen()

func _klingen() -> void:
	var ich := welt.ich
	var da := im_himmel(ich.ort) and ich.im_nabel()
	var still := amboss.still()
	Klang.schleife("wind_weit", 0.5 * (1.0 - still) if da else 0.0)
	var nah := 0.0
	if da and laune_grollt():
		var k := berge.naechster(ich.ort)
		if k >= 0:
			nah = 1.0 - smoothstep(4.0, 26.0, berge.ort(k).distance_to(ich.ort))
	Klang.schleife("gewitter_grummelt", 0.45 * nah * (1.0 - still))
	if not Klang.takt.laeuft() and bool(Spiel.stand.himmel.get("geflogen", false)) and not faellt: # die Musik kommt mit dem ersten Flug und bleibt
		Klang.takt.starte(19)
		Klang.takt.gewertet = false
	if Klang.takt.laeuft():
		Klang.takt.klar(1.0 if da else 0.35)
		var oben := smoothstep(-84.0, -62.0, ich.ort.y)
		var geflogen := 1.0 if bool(Spiel.stand.himmel.get("geflogen", false)) and not ich.flug.erstes_mal() else 0.0
		var laut := geflogen * (1.0 - still)
		Klang.takt.spuren([laut, laut, laut * (oben if ich.flug.an else 0.3 * oben), laut * smoothstep(0.35, 0.6, Spiel.stand.anteil(Spiel.bal))])

func laune_grollt() -> bool:
	return not amboss.laeuft()

# ---------- Blitze ----------

## Ein Blitz fährt aus der Gabel in eine Kette von Wolken. Danach arbeitet die Kraft dort von allein.
func blitz_los(von: Vector3, kette: PackedInt32Array) -> void:
	_blitz.rpc(von, kette)

@rpc("any_peer", "call_local", "reliable")
func _blitz(von: Vector3, kette: PackedInt32Array) -> void:
	if not von.is_finite() or kette.is_empty() or kette.size() > 8:
		return
	Klang.spiele("blitz_los", von)
	var a := von
	for k in kette:
		if k < 0 or k >= berge.liste.size():
			return
		var b := berge.ort(k)
		blitz_zeigen(a, b + (a - b).limit_length(berge.groesse(berge.liste[k]) * 0.3), 0.30)
		(berge.liste[k] as Gewitterberge.Turm).geladen = 90.0
		a = b

func blitz_zeigen(a: Vector3, b: Vector3, breit := 0.22) -> void:
	if _wartende.size() < 8:
		_wartende.append([a, b, breit])

func _blitze_wachsen(dt: float) -> void:
	_blitz_pause -= dt
	if _blitz_pause <= 0.0 and not _wartende.is_empty():
		var w: Array = _wartende.pop_front()
		var frei: Array = _wurzeln[0]
		for q: Array in _wurzeln:
			if q[2] > frei[2]:
				frei = q
		(frei[0] as MeshInstance3D).mesh = WolkenPlatzhalter.wurzel(w[0], w[1], blitze_gezeigt + 7, w[2], 7)
		frei[2] = 0.0
		blitze_gezeigt += 1
		_blitz_pause = BLITZ_ABSTAND_S
	for q: Array in _wurzeln:
		q[2] += dt
		var m: MeshInstance3D = q[0]
		m.visible = q[2] < WACHSEN_S + VERGEHEN_S
		if m.visible:
			(q[1] as ShaderMaterial).set_shader_parameter("waechst", q[2] / WACHSEN_S * 1.1)
			(q[1] as ShaderMaterial).set_shader_parameter("glut", 1.0 - smoothstep(WACHSEN_S, WACHSEN_S + VERGEHEN_S, q[2]))

## Einem Mitspieler einen Blitz zuwerfen
func zuwerfen(an: int, wuerfe: int) -> void:
	_zugeworfen.rpc(an, wuerfe)

@rpc("any_peer", "call_local", "reliable")
func _zugeworfen(an: int, wuerfe: int) -> void:
	var a: Spieler = welt.spieler.get(welt._absender())
	var b: Spieler = welt.spieler.get(an)
	if a == null or b == null or a == b:
		return
	blitz_zeigen(a.muendung()["ort"], b.auge() - Vector3.UP * 0.4, 0.14)
	Klang.spiele("blitz_wurf_%d" % Wolken.wurfton(wuerfe), b.ort)
	if b == welt.ich and not b.blitzgabel.fangen(wuerfe + 1):
		welt.hinweis.emit("Bssst! Dir stehen die Haare zu Berge.")
		b.wackeln(0.3)

@rpc("any_peer", "call_remote", "unreliable")
func gefangen_zeigen(k: int) -> void:
	var s: Spieler = welt.spieler.get(welt._absender())
	if s and k >= 0 and k < berge.liste.size():
		blitz_zeigen(berge.ort(k), s.muendung()["ort"], 0.10)
		Klang.spiele("blitz_faengt", s.ort)

# ---------- Ein Schub ----------

func schub_zeigen(k: int, o: Vector3, _ziel: Vector2, schub: int, letzter: bool, eis: bool) -> void:
	Klang.spiele("gewitter_schub_%d" % clampi(schub - 1, 0, 3), o)
	if letzter:
		Klang.spiele("gewitter_seufzt", o)
	for q in 3:
		welt.effekte.zeigen("flusen", o + Vector3(randf_range(-2, 2), randf_range(-2, 2), randf_range(-2, 2)))
	var g := berge.groesse(berge.liste[k])
	if eis:
		_hageln(o, g, k)
	else:
		regnen(o - Vector3.UP * 1.0, g * 1.5, 12.0, 2.6 + 0.4 * schub)

func regnen(oben: Vector3, breit: float, hoch: float, dauer: float) -> void:
	var frei: Array = _schauer[0]
	for q: Array in _schauer:
		if q[2] < frei[2]:
			frei = q
	var m: MeshInstance3D = frei[0]
	m.position = oben - Vector3.UP * hoch
	m.scale = Vector3(breit * 2.0, hoch, breit * 2.0)
	frei[2] = dauer
	frei[3] = dauer
	Klang.spiele("rieseln", oben, 1.5, 0.4)

func _schauer_fallen(dt: float) -> void:
	for q: Array in _schauer:
		q[2] = maxf(0.0, q[2] - dt)
		(q[0] as MeshInstance3D).visible = q[2] > 0.0
		if q[2] > 0.0:
			(q[1] as ShaderMaterial).set_shader_parameter("glut", minf(1.0, minf((q[3] - q[2]) * 3.0, q[2] * 1.2)))

## Eiswolke: Körner, groß wie Fußbälle. Sie zerspringen beim Aufkommen, die saugfertigen Stücke kommen aus dem Schub.
func _hageln(o: Vector3, g: float, saat: int) -> void:
	var z := RandomNumberGenerator.new()
	z.seed = saat
	for k in 9:
		var m := MeshInstance3D.new()
		m.mesh = RockoPlatzhalter.kugel(0.24)
		m.material_override = Look.stoff("Glas")
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		m.position = o + Vector3(z.randf_range(-g, g), z.randf_range(-1, 2), z.randf_range(-g, g))
		_hagel.append([m, Vector3(z.randf_range(-1, 1), z.randf_range(-3, 1), z.randf_range(-1, 1)), 4.0])

func _hagel_fallen(dt: float) -> void:
	for q: Array in _hagel.duplicate():
		var m: MeshInstance3D = q[0]
		q[1].y -= 13.0 * dt
		q[2] -= dt
		m.position += q[1] * dt
		var h := standhoehe(m.position.x, m.position.z, m.position.y + 0.5)
		if m.position.y < h + 0.2 or q[2] <= 0.0:
			if q[2] > 0.0:
				Klang.spiele("hagel", m.position)
				welt.effekte.zeigen("eisstaub", m.position)
			m.queue_free()
			_hagel.erase(q)

## Zum Schluss bleibt ein kleines, zufriedenes Wölkchen und schwebt dem nach, der am nächsten war.
func _zufrieden(_k: int, o: Vector3) -> void:
	if o.distance_to(welt.ich.ort) > 45.0:
		return
	var m := WolkenPlatzhalter.woelkchen("BallenNah1")
	add_child(m)
	m.position = o
	m.scale = Vector3.ONE * 0.9
	_folger.append(m)
	if _folger.size() > FOLGEN:
		(_folger.pop_front() as Node3D).queue_free()

func _folgen(dt: float) -> void:
	var ich := welt.ich
	for k in _folger.size():
		var m := _folger[k]
		m.visible = ich.im_nabel()
		var a := ich.gier + PI + (k - 1) * 0.6
		var ziel := ich.ort + Vector3(-sin(a) * 4.5, 2.6 + 0.5 * k + 0.25 * sin(_uhr * 1.3 + k * 2.0), -cos(a) * 4.5)
		m.position = m.position.lerp(ziel, 1.0 - exp(-dt * 0.9))
		m.rotation.y += dt * 0.2

## Was gerade am Bildrand steht, "" = nichts
func aufforderung(s: Spieler) -> String:
	if not s.im_nabel():
		return ""
	var t := amboss.aufforderung(s)
	if t == "":
		t = ereignisse.aufforderung(s)
	if t == "" and s.werkzeug == "blitzgabel" and not s.sitzt:
		t = s.blitzgabel.aufforderung()
	return t

func welt_packen() -> Dictionary:
	return {"amboss": amboss.packen()}

func welt_auspacken(d: Dictionary) -> void:
	amboss.auspacken(d["amboss"])

func _exit_tree() -> void:
	for n: String in ["wind_weit", "gewitter_grummelt", "blitz_im_glas"]:
		Klang.schleife(n, 0.0)
	for m in _watte:
		if is_instance_valid(m):
			m.queue_free()
