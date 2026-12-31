class_name Zimmer
extends Node3D
## Schicht 17, Brunos Schlafzimmer: hält zusammen, was es nur hier gibt. Hülle, Ereignisse, Kissen, Erinnerungen und den Auszug.
## Möbel sind die Brocken der Schicht (moebel.gd), der Beutel hängt am Spieler (lochbeutel.gd).

const SCHILD := Vector2(-1.75, -2.4)
const STAUBKOERNER := 200
const PRESSE_S := 3.0                    # so oft klappt am Trichter höchstens eine Kette auf

var welt: Welt
var raum := Schlafraum.new()
var ereignisse := Zimmerereignisse.new()
var kissen := Kissenschlacht.new()
var erinnerungen := Erinnerungen.new()
var auszug := Auszug.new()
var _buegel: Array = []                  # [Bild, Ort, Zeit]
var _presse := 0.0
var _pakete: Array = []                  # [Bild, Ort, Zeit]
var _leer_s := 0.0                       # so lange passt fast nichts in den Tank
var _staub: Node3D

func aufbauen(w: Welt, d: Dictionary) -> void:
	welt = w
	name = "Zimmer"
	add_child(raum)
	raum.aufbauen(w)
	for n: Node3D in [ereignisse, kissen, erinnerungen, auszug]:
		add_child(n)
	ereignisse.aufbauen(w, d.get("ereignisse", {}))
	kissen.aufbauen(w)
	erinnerungen.aufbauen(w)
	auszug.aufbauen(w)
	_unterm_bett()

func packen() -> Dictionary:
	return {"ereignisse": ereignisse.packen()}

func auspacken(d: Dictionary) -> void:
	ereignisse.auspacken(d["ereignisse"])

func laeuft() -> bool:
	return ereignisse.laeuft() or auszug.laeuft()

func moebel() -> Moebel:
	return welt.schichtwelt.brocken as Moebel

func boden() -> float:
	return -welt.schichtwelt.thema.tiefe

## Wie leer es schon ist, 0 bis 1. Danach richten sich Hall und Klavier.
func leere() -> float:
	return clampf(Spiel.stand.anteil(Spiel.bal), 0.0, 1.0)

func hindernis_weg(p: Vector3, r: float) -> Vector3:
	return raum.hindernis_weg(p, r)

func aufforderung() -> String:
	for n: Node in [auszug, ereignisse, erinnerungen, kissen]:
		var t: String = n.aufforderung()
		if t != "":
			return t
	return ""

## E: true = hier gab es etwas zu tun
func benutzen(neu: bool) -> bool:
	return auszug.benutzen() or ereignisse.benutzen(neu) or neu and (erinnerungen.benutzen() or kissen.benutzen())

@rpc("authority", "call_remote", "unreliable_ordered")
func falten_stand(ks: PackedInt32Array, werte: PackedFloat32Array) -> void:
	var l := moebel().liste
	for q in mini(ks.size(), werte.size()):
		if ks[q] >= 0 and ks[q] < l.size() and l[ks[q]].rest > 0.0:
			l[ks[q]].arbeit = werte[q]

## Ein großes Stück ist ganz im Loch verschwunden.
func geschluckt(o: Vector3) -> void:
	welt.schichtwelt.beutelwerk.ruelpsen(o)

## Zum Schluss segelt ein einzelner Bügel nach.
func buegel(o: Vector3, k: int) -> void:
	geschluckt(o)
	if _buegel.size() > 5:
		return
	var n := Node3D.new()
	add_child(n)
	for s: float in [-1.0, 1.0]:
		RockoPlatzhalter.teil(n, RockoPlatzhalter.rolle(0.035, 0.035, 0.62, 8), "HolzHell", Vector3(0.27 * s, -0.08, 0), Vector3(0, 0, (PI * 0.5 - 0.35) * -s))
	RockoPlatzhalter.teil(n, RockoPlatzhalter.rolle(0.03, 0.03, 1.06, 8), "HolzHell", Vector3(0, -0.19, 0), Vector3(0, 0, PI * 0.5))
	RockoPlatzhalter.teil(n, RockoPlatzhalter.reif(0.09, 0.02), "Stahl", Vector3(0, 0.12, 0), Vector3(PI * 0.5, 0, 0))
	Klang.spiele("buegel_segelt", o + Vector3.UP * 2.6)
	_buegel.append([n, o + Vector3.UP * 2.6, 0.7 * (k % 3)])

func _buegel_segeln(dt: float) -> void:
	for a: Array in _buegel.duplicate():
		a[2] += dt
		var t: float = a[2]
		a[1].y -= dt * 0.75
		var o: Vector3 = a[1] + Vector3(sin(t * 2.4) * 0.8, 0.12 * cos(t * 4.8), 0)
		var n: Node3D = a[0]
		n.position = o + Vector3.UP * welt.gelaende.versatz(o.x, o.z)
		n.rotation = Vector3(0.2, t * 0.3, 0.55 * cos(t * 2.4))
		if o.y < welt.gelaende.hoehe(o.x, o.z) + 0.2:
			n.scale *= 1.0 - minf(1.0, dt * 5.0)
			if n.scale.x < 0.05:
				n.queue_free()
				_buegel.erase(a)

# ---------- Unter dem Bett ----------

## Das Schild und die winzigen blauen Fusseln aus Stunde 1. Sichtbar, sobald das Bett darüber weg ist, wörtlich gemeint.
func _unterm_bett() -> void:
	var P := RockoPlatzhalter
	_staub = Node3D.new()
	add_child(_staub)
	_staub.position = Vector3(SCHILD.x, boden(), SCHILD.y)
	P.teil(_staub, P.kasten(0.12, 1.5, 0.12), "HolzHell", Vector3(0, 0.75, 0))
	P.teil(_staub, P.kasten(2.3, 1.15, 0.08), "Pappe", Vector3(0, 1.65, 0.06), Vector3(0, 0, 0.03))
	var l := schrift(Schlafzimmer.schild(Spiel.stand.daneben), 2.1, 30)
	l.position = Vector3(0, 1.65, 0.12)
	_staub.add_child(l)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Fusselfeld.knubbel(3)
	mm.instance_count = STAUBKOERNER if Spiel.stand.daneben < 0.0 else mini(STAUBKOERNER, int(minf(Spiel.stand.daneben, STAUBKOERNER)))
	var z := RandomNumberGenerator.new()
	z.seed = 1
	for k in mm.instance_count:
		mm.set_instance_transform(k, Transform3D(Basis.from_euler(Vector3(z.randf(), z.randf(), z.randf()) * TAU).scaled(Vector3.ONE * z.randf_range(0.03, 0.06)), Vector3(z.randf_range(-4.4, -0.6), 0.10, z.randf_range(-3.6, 3.4))))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var s := StandardMaterial3D.new()
	s.albedo_color = Color("5f97cf")
	s.roughness = 1.0
	mi.material_override = s
	_staub.add_child(mi)

static func schrift(t: String, breit: float, gross: int, farbe := Color("3a2c22")) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font = load("res://assets/schriften/Nunito.ttf")
	l.font_size = gross * 2
	l.pixel_size = 0.0025
	l.outline_size = 0
	l.modulate = farbe
	l.width = breit / l.pixel_size
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.shaded = true
	l.double_sided = false
	return l

# ---------- Möbelpresse ----------

## Am Trichter klappt ein Paket auf und stößt das nächste an, das wieder das nächste. Nur zu sehen, das Geld steckt im Preis.
func getroffen(o: Vector3) -> void:
	if not Spiel.frei("moebelpresse") or _presse > 0.0:
		return
	_presse = PRESSE_S
	for k in 4:
		var n := Node3D.new()
		add_child(n)
		for q in 2:
			RockoPlatzhalter.teil(n, RockoPlatzhalter.kasten(1.2, 0.07, 0.8), "Pappe", Vector3(0, 0.05 + 0.08 * q, 0))
		RockoPlatzhalter.teil(n, RockoPlatzhalter.kasten(0.14, 0.02, 0.82), "Klebeband", Vector3(0, 0.18, 0))
		var a := k * 1.7
		_pakete.append([n, o + Vector3(sin(a), 0, cos(a)) * (1.7 + 0.5 * k), -0.28 * k])

func _pakete_klappen(dt: float) -> void:
	_presse = maxf(0.0, _presse - dt)
	for a: Array in _pakete.duplicate():
		var vor: float = a[2]
		a[2] += dt
		var t: float = a[2]
		var n: Node3D = a[0]
		n.visible = t > -0.25
		var o: Vector3 = a[1]
		o.y = welt.gelaende.hoehe(o.x, o.z) + welt.gelaende.versatz(o.x, o.z)
		n.position = o + Vector3.UP * maxf(0.0, sin(clampf(t / 0.5, 0.0, 1.0) * PI)) * 1.3
		var auf := smoothstep(0.0, 0.3, t)
		n.scale = Vector3(1.0, 1.0 + 7.0 * auf, 1.0) * (1.0 - smoothstep(0.75, 1.0, t))
		n.rotation.y = auf * 1.5
		if vor < 0.0 and t >= 0.0:
			Klang.spiele("paket_auf", o)
			welt.effekte.zeigen("staub", o)
		if t > 1.0:
			n.queue_free()
			_pakete.erase(a)

# ---------- Jeder Frame ----------

func _process(dt: float) -> void:
	_buegel_segeln(dt)
	_pakete_klappen(dt)
	var ueber := 1.0 # was im Bett steht, verdeckt das Schild
	for k in 4:
		ueber = minf(ueber, 1.0 - float(moebel().liste.size() > k and moebel().liste[k].frei and k != 0))
	_staub.visible = raum.visible and (ueber > 0.0 or Spiel.stand.stufen.has("staubfaenger"))
	_musik(dt)
	if Spiel.bin_gastgeber() and Spiel.laeuft:
		_retten(dt)

## Brunos Melodie auf einem alten Klavier nebenan, mit immer weniger Tönen, je leerer es wird.
func _musik(_dt: float) -> void:
	var drin := welt.ich.im_nabel()
	if not Klang.takt.laeuft():
		Klang.takt.starte(17)
	var l := leere()
	var da := (1.0 if drin else 0.35) * auszug.musik()
	Klang.takt.spuren([da, da * (1.0 - smoothstep(0.45, 0.8, l)), da * (1.0 - smoothstep(0.2, 0.5, l)), da * float(welt.kitzel.lacht() or ereignisse.dreht_sich())])
	if l > 0.55:
		Klang.schleife("leeres_zimmer", smoothstep(0.55, 1.0, l) * 0.6 * float(drin and raum.visible))

## Schritte hallen, wenn fast nichts mehr dasteht.
func hallt() -> bool:
	return raum.visible and leere() > 0.8 and absf(welt.ich.ort.x) < Hausplan.HALB.x and absf(welt.ich.ort.z) < Hausplan.HALB.y

## Passt nichts in den Tank und das Geld für das Loch fehlt, hilft eine Milbe aus.
func _retten(dt: float) -> void:
	if Spiel.frei("schwarzes_loch"):
		return
	var fehlt := Schlafzimmer.fehlt_fuers_loch(Spiel.bal, Spiel.stand, Spiel.wert("tank") / Spiel.bal.flocke(17))
	_leer_s = _leer_s + dt if fehlt > 0.0 else 0.0
	if _leer_s > Schlafzimmer.SCHENKT_NACH_S:
		_leer_s = 0.0
		Spiel.bonus_geben(fehlt)
		_geschenkt.rpc()

@rpc("authority", "call_local", "reliable")
func _geschenkt() -> void:
	Klang.spiele_flach("milben_hey", 1.1, 0.7)
	welt.hinweis.emit("Eine Milbe drückt euch etwas in die Hand. „Für das Loch. Sagt nichts.“")

func _exit_tree() -> void:
	Klang.takt.stopp()
	Klang.schleife("leeres_zimmer", 0.0)
