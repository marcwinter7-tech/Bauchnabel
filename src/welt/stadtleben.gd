class_name Stadtleben
extends Node3D
## Was in der Kleinstadt immer da ist: die Ballons mit den Bewohnern, die Straßenbahn der Postmilben, die Kirchturmuhr,
## der Fusselstern und das Gesetz des Milbenstaats.

const BALLONS := 200
const BAHN_R := 15.7
const BAHN_HOCH := 2.6                 # die Strecke steht auf Stützen, so fährt sie über Flaum und Haustüren hinweg
const BAHN_M_S := 5.0
const DREHT_NOCH_S := 0.5
const SCHLAG_S := 1.15
const WAHL_S := 45.0
const WAHL_ORT := Vector2(-4.0, 3.4)
const GESETZ_NAME := {"arbeit": "Mehr Arbeit", "kinder": "Mehr Kinder", "feste": "Mehr Feste"}
const ZEITUNG := {"arbeit": "Empörung! Jetzt müssen alle Helme tragen.", "kinder": "Empörung! Überall kleine Milben an der Hand.", "feste": "Empörung! Schon wieder Girlanden."}

var welt: Welt
var uhr := 0.0                         # Sekunden seit dem letzten vollen Schlag
var stunde := 0.0
var selbst_frei := true                # einmal je vier Minuten zählt ein selbst gedrehter Schlag
var gesetz := ""
var wahl_in := 30.0
var wahl_uhr := -1.0                   # läuft gerade, Sekunden
var schlaege := 0                      # nur zum Messen
var stern := 0.0
var ballons: MultiMeshInstance3D
var _dreher: Dictionary = {}
var _stimmen: Dictionary = {}          # Spieler -> Gesetz
var _meine := -1
var _senden := 0.0
var _ballonstoff: ShaderMaterial
var _tram: Node3D
var _gleis: MeshInstance3D
var _weg := 0.0
var _klingel := 6.0
var _stern: Node3D
var _sternlicht: OmniLight3D
var _urne: Node3D
var _milben: Array[Node3D] = []

func aufbauen(w: Welt, d: Dictionary) -> void:
	welt = w
	name = "Stadtleben"
	uhr = float(d.get("uhr", 0.0))
	stunde = clampf(float(d.get("stunde", 3.0)), 0.0, 12.0)
	selbst_frei = d.get("selbst", true)
	gesetz = str(d.get("gesetz", ""))
	wahl_in = float(d.get("wahl", wahl_in))
	stern = 1.0 if d.get("stern", false) else 0.0
	_ballons_bauen()

func packen() -> Dictionary:
	return {"uhr": snappedf(uhr, 1.0), "stunde": snappedf(stunde, 0.01), "selbst": selbst_frei, "gesetz": gesetz, "wahl": snappedf(wahl_in, 1.0), "stern": stern > 0.0}

# ---------- Ballons ----------

func _ballons_bauen() -> void:
	Stadtnetz.stoff()
	_ballonstoff = (Look._mat["stadtkram"] as ShaderMaterial).duplicate()
	_ballonstoff.set_shader_parameter("boden_folgen", false)
	_ballonstoff.set_shader_parameter("schweben", 1.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = Stadtnetz.netz("Ballon")
	mm.instance_count = BALLONS
	var z := RandomNumberGenerator.new()
	z.seed = 200
	var stoffe := [Color("c2502f"), Color("2f7f86"), Color("e2b04c"), Color("e9dcc3"), Color("8a5aa0"), Color("7f9d5e")]
	for k in BALLONS:
		var a := k * 2.39996
		var r := lerpf(5.5, 15.2, sqrt(z.randf()))
		var y := lerpf(-41.5, -29.0, z.randf())
		mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, z.randf() * TAU).scaled(Vector3.ONE * z.randf_range(1.1, 2.0)), Vector3(sin(a) * r, y, cos(a) * r)))
		mm.set_instance_color(k, (stoffe[k % 6] as Color).srgb_to_linear())
		mm.set_instance_custom_data(k, Color(0, 0, 0.6, z.randf()))
	var mi := MultiMeshInstance3D.new()
	ballons = mi
	mi.name = "Ballons"
	mi.multimesh = mm
	mi.material_override = _ballonstoff
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-18, -46, -18), Vector3(36, 24, 36))
	add_child(mi)

func jubeln(o: Vector3) -> void:
	Klang.spiele("ballons_jubeln", o + Vector3.UP * 10.0)

# ---------- Jedes Bild ----------

func _process(dt: float) -> void:
	_bahn_fahren(dt)
	_uhr_schritt(dt)
	_stern_schritt(dt)
	_wahl_schritt(dt)
	if Engine.get_process_frames() % 6 == 0:
		_zeiger_stellen()

# ---------- Postmilben ----------

func _bahn_fahren(dt: float) -> void:
	if not Spiel.frei("postmilben"):
		return
	if _tram == null:
		_tram_bauen()
	_weg += dt * BAHN_M_S
	var y := welt.schichtwelt.thema.frisch + BAHN_HOCH
	for k in _tram.get_child_count():
		var a := (_weg - k * 2.7) / BAHN_R
		var w := _tram.get_child(k) as Node3D
		w.position = Vector3(sin(a) * BAHN_R, y, cos(a) * BAHN_R)
		w.rotation.y = a + PI * 0.5
	var vorn := (_tram.get_child(0) as Node3D).position
	var nah := clampf(1.0 - welt.ich.ort.distance_to(vorn) / 20.0, 0.0, 1.0)
	Klang.schleife("strassenbahn", 0.55 * nah)
	_klingel -= dt
	if _klingel <= 0.0:
		_klingel = 17.0
		if nah > 0.0:
			Klang.spiele("strassenbahn_klingel", vorn)

func _tram_bauen() -> void:
	var P := RockoPlatzhalter
	_tram = Node3D.new()
	add_child(_tram)
	for k in 2:
		var n := Node3D.new()
		_tram.add_child(n)
		P.teil(n, P.kasten(1.05, 0.5, 2.4), "Koralle", Vector3(0, 0.5, 0))
		P.teil(n, P.kasten(1.0, 0.12, 2.3), "Creme", Vector3(0, 1.36, 0))
		P.teil(n, P.kasten(1.07, 0.07, 2.42), "Creme", Vector3(0, 0.62, 0))
		for q in 6:
			P.teil(n, P.kasten(0.07, 0.62, 0.07), "Creme", Vector3(-0.48 + 0.96 * (q % 2), 1.02, -1.1 + 1.1 * (q / 2)))
		for q in 4:
			P.teil(n, P.rolle(0.17, 0.17, 0.12), "Messing", Vector3(-0.4 + 0.8 * (q % 2), 0.17, -0.75 + 1.5 * (q / 2)), Vector3(0, 0, PI * 0.5))
		for q in 2:
			var m := Moorereignisse.tanzmilbe(false)
			m.scale = Vector3.ONE * 0.75
			m.position = Vector3(0, 0.72, -0.55 + 1.1 * q)
			n.add_child(m)
			_milben.append(m)
	P.teil(_tram.get_child(0), P.kugel(0.14), "Messing", Vector3(0, 1.52, 1.0), Vector3.ZERO, Vector3.ONE, "Glocke")
	_gleis = P.teil(self, P.reif(BAHN_R, 0.05), "Messing", Vector3(0, welt.schichtwelt.thema.frisch + BAHN_HOCH, 0))
	(_gleis.mesh as TorusMesh).rings = 96
	for q in 18:
		var a := q * TAU / 18.0
		P.teil(self, P.rolle(0.07, 0.09, BAHN_HOCH + 5.0, 8), "Petrol", Vector3(sin(a) * BAHN_R, welt.schichtwelt.thema.frisch + BAHN_HOCH * 0.5 - 2.5, cos(a) * BAHN_R))

# ---------- Kirchturmuhr ----------

func _alle_s() -> float:
	return float(Kleinstadt.zahlen(Spiel.bal)["kirchturmuhr"]["alle_s"])

@rpc("any_peer", "call_local", "unreliable_ordered")
func dreht() -> void:
	_dreher[welt._absender()] = DREHT_NOCH_S

@rpc("authority", "call_remote", "unreliable_ordered")
func _uhr_stand(s: float, u: float) -> void:
	stunde = s
	uhr = u

func _uhr_schritt(dt: float) -> void:
	if not Spiel.frei("kirchturmuhr"):
		return
	uhr += dt
	for wer: int in _dreher.keys():
		_dreher[wer] -= dt
		if _dreher[wer] <= 0.0:
			_dreher.erase(wer)
	Klang.schleife("zeiger_dreht", 0.7 if not _dreher.is_empty() and welt.schichtwelt.kleinstadt.an_der_uhr(welt.ich.ort) else 0.0)
	if not Spiel.bin_gastgeber() or Spiel.stand.unten_offen() or welt.schichtwelt.kleinstadt.flug.laeuft():
		return
	if not _dreher.is_empty() and selbst_frei:
		var a := Kleinstadt.zeiger_drehen(stunde, dt, _dreher.size())
		stunde = a[0]
		if a[1]:
			selbst_frei = false
			_schlaegt.rpc(12, true)
	if uhr >= _alle_s():
		uhr = 0.0
		selbst_frei = true
		_schlaegt.rpc(3, false)
	_senden += dt
	if Netz.verbunden and _senden > 0.2:
		_senden = 0.0
		_uhr_stand.rpc(stunde, uhr)

@rpc("authority", "call_local", "reliable")
func _schlaegt(n: int, selbst: bool) -> void:
	selbst_frei = not selbst # der Mitspieler erfährt es nur hier
	schlaege += 1
	if welt.ich.im_nabel():
		welt.hinweis.emit("Zwölf! Jeder Schlag kitzelt." if selbst else "Es schlägt. Der Riese zuckt im Schlaf.")
	for k in n:
		get_tree().create_timer(0.1 + k * SCHLAG_S, false).timeout.connect(_ein_schlag.bind(k, selbst))

func _ein_schlag(k: int, selbst: bool) -> void:
	if not is_inside_tree() or welt.schichtwelt.kleinstadt.flug.laeuft():
		return
	var o := Vector3(0, welt.schichtwelt.kleinstadt.rathaus_y() + 10.0, 0)
	Klang.spiele("turmuhr_schlag", o)
	if selbst and Spiel.bin_gastgeber() and Spiel.frei("kitzelrausch"):
		welt.kitzel.regel.dazu(welt.kitzel.zahlen(), Kleinstadt.SCHLAG_KITZEL)
	if k == 0 or not selbst:
		welt.ich.wackeln(0.5)
		welt.fusselfeld.stossen(Vector3(0, welt.gelaende.hoehe(0, 0), 0), 18.0, Vector3.UP * 5.5)

func _zeiger_stellen() -> void:
	var r := welt.schichtwelt.kleinstadt.flug.haus
	if r == null:
		return
	var h := stunde if not _dreher.is_empty() or selbst_frei else 0.0
	(r.find_child("Stunde", true, false) as Node3D).rotation.z = -h / 12.0 * TAU
	(r.find_child("Minute", true, false) as Node3D).rotation.z = -fmod(h, 1.0) * TAU

# ---------- Fusselstern ----------

func _stern_schritt(dt: float) -> void:
	if Kaeufe.stufe(Spiel.stand, "fusselstern") < 1:
		return
	if _stern == null:
		_stern_bauen()
		if stern < 1.0:
			Klang.spiele_flach("stern_entsteht")
			welt.hinweis.emit("Ein Fusselstern! Er leuchtet über der ganzen Stadt.")
	stern = move_toward(stern, 1.0, dt / 6.0)
	_stern.scale = Vector3.ONE * (0.2 + 1.0 * stern) * (1.0 + 0.04 * sin(Time.get_ticks_msec() * 0.002))
	_stern.rotation.y += dt * 0.2
	_sternlicht.light_energy = 3.2 * stern
	Klang.schleife("stern", 0.35 * clampf(1.0 - welt.ich.ort.distance_to(_stern.position) / 26.0, 0.0, 1.0))

func _stern_bauen() -> void:
	_stern = sternform(1.0)
	_stern.position = Vector3(3.0, -31.0, 2.0)
	add_child(_stern)
	_sternlicht = OmniLight3D.new()
	_sternlicht.light_color = Color("ffd9a0")
	_sternlicht.omni_range = 34.0
	_sternlicht.omni_attenuation = 0.7
	_stern.add_child(_sternlicht)

static func sternform(r: float) -> Node3D:
	var n := Node3D.new()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("fff0c4")
	m.emission_enabled = true
	m.emission = Color("ffd070")
	m.emission_energy_multiplier = 3.0
	RockoPlatzhalter.eigen(n, RockoPlatzhalter.kugel(0.55 * r), m)
	for k in 12: # Zacken aus Fusseln
		var y := 1.0 - (k + 0.5) / 6.0
		var a := k * 2.39996
		var hin := Vector3(sin(a) * sqrt(1.0 - y * y), y, cos(a) * sqrt(1.0 - y * y))
		var z := RockoPlatzhalter.eigen(n, RockoPlatzhalter.rolle(0.24 * r, 0.0, 0.75 * r, 12), m, hin * 0.75 * r)
		z.quaternion = Quaternion(Vector3.UP, hin)
	return n

# ---------- Milbenstaat ----------

func _wahl_schritt(dt: float) -> void:
	if not Spiel.frei("milbenstaat"):
		return
	if _urne == null:
		_urne_bauen()
	_urne.position.y = welt.gelaende.hoehe(WAHL_ORT.x, WAHL_ORT.y)
	if wahl_uhr >= 0.0:
		wahl_uhr += dt
	if not Spiel.bin_gastgeber() or Spiel.stand.unten_offen():
		return
	if wahl_uhr < 0.0:
		wahl_in -= dt
		if wahl_in <= 0.0 and welt.schichtwelt.ruhig():
			wahl_in = float(Kleinstadt.zahlen(Spiel.bal)["milbenstaat"]["wahl_alle_s"])
			_wahl_beginnt.rpc()
	elif wahl_uhr > WAHL_S or _stimmen.size() >= welt.spieler.size() and wahl_uhr > 6.0:
		_gewaehlt.rpc(Kleinstadt.gewaehlt(_stimmen, Kleinstadt.GESETZE[randi() % 3]))

@rpc("authority", "call_local", "reliable")
func _wahl_beginnt() -> void:
	wahl_uhr = 0.0
	_stimmen.clear()
	_meine = -1
	Klang.spiele_flach("lautsprecher_0", 1.0, 0.6)
	welt.hinweis.emit("Der Milbenstaat wählt! Die Urne steht vor dem Rathaus.")

@rpc("any_peer", "call_local", "reliable")
func _stimme(g: String) -> void:
	if wahl_uhr >= 0.0 and g in Kleinstadt.GESETZE:
		_stimmen[welt._absender()] = g

@rpc("authority", "call_local", "reliable")
func _gewaehlt(g: String) -> void:
	wahl_uhr = -1.0
	gesetz = g
	welt.hinweis.emit("%s! Die Zeitung schreibt: „%s“" % [GESETZ_NAME.get(g, g), ZEITUNG.get(g, "")])
	Klang.spiele_flach("milben_hey", 1.0, 0.6)
	_gesetz_zeigen()

func _urne_bauen() -> void:
	var P := RockoPlatzhalter
	_urne = Node3D.new()
	add_child(_urne)
	_urne.position = Vector3(WAHL_ORT.x, 0, WAHL_ORT.y)
	_urne.rotation.y = atan2(-WAHL_ORT.x, -WAHL_ORT.y) + PI
	P.teil(_urne, P.kasten(0.9, 0.9, 0.7), "Petrol", Vector3(0, 0.45, 0))
	P.teil(_urne, P.kasten(0.5, 0.05, 0.1), "Kohle", Vector3(0, 0.92, 0))
	P.teil(_urne, P.kasten(0.8, 0.1, 0.55), "Koralle", Vector3(1.0, 0.75, 0), Vector3(0.3, 0, 0))
	P.teil(_urne, P.kasten(0.72, 0.1, 0.48), "Creme", Vector3(1.0, 0.82, 0.02), Vector3(0.3, 0, 0))
	for k in 3:
		P.teil(_urne, P.rolle(0.03, 0.03, 1.8, 8), "Messing", Vector3(-0.9 + 0.9 * k, 0.9, -0.7))
		P.teil(_urne, P.kasten(0.78, 0.42, 0.06), "Creme", Vector3(-0.9 + 0.9 * k, 1.75, -0.7))
		var t := Label3D.new()
		t.text = ["ARBEIT", "KINDER", "FESTE"][k]
		t.font_size = 40
		t.pixel_size = 0.004
		t.modulate = Color("3a2418")
		t.position = Vector3(-0.9 + 0.9 * k, 1.75, -0.66)
		_urne.add_child(t)
	_gesetz_zeigen()

## Helme, Kinder an der Hand oder Girlanden, an der Straßenbahn und an der Urne
func _gesetz_zeigen() -> void:
	for m in _milben:
		for alt in m.find_children("Gesetz*", "", true, false):
			alt.queue_free()
		match gesetz:
			"arbeit": RockoPlatzhalter.teil(m, RockoPlatzhalter.kugel(0.3), "Senf", Vector3(0, 0.95, 0), Vector3.ZERO, Vector3(1, 0.6, 1), "GesetzHelm")
			"kinder":
				var kind := Moorereignisse.tanzmilbe(false)
				kind.name = "GesetzKind"
				kind.scale = Vector3.ONE * 0.45
				kind.position = Vector3(0.45, 0, 0.1)
				m.add_child(kind)
			"feste": RockoPlatzhalter.teil(m, RockoPlatzhalter.reif(0.42, 0.05), "Koralle", Vector3(0, 0.6, 0), Vector3(0.3, 0, 0), Vector3.ONE, "GesetzGirlande")

func _an_der_urne() -> bool:
	return wahl_uhr >= 0.0 and _urne != null and Vector2(welt.ich.ort.x, welt.ich.ort.z).distance_to(WAHL_ORT) < 2.6

# ---------- E ----------

func aufforderung() -> String:
	if _an_der_urne():
		return "E: Wählen" if _meine < 0 else "Deine Stimme: %s  (E: ändern)" % GESETZ_NAME[Kleinstadt.GESETZE[_meine]]
	if Spiel.frei("kirchturmuhr") and welt.schichtwelt.kleinstadt.an_der_uhr(welt.ich.ort):
		return "E halten: Am Zeiger drehen  (%d Uhr)" % maxi(1, int(stunde)) if selbst_frei else "Die Uhr ruht sich aus: %d s" % ceili(_alle_s() - uhr)
	return ""

func benutzen(neu: bool) -> bool:
	if _an_der_urne():
		if neu:
			_meine = (_meine + 1) % 3
			_stimme.rpc(Kleinstadt.GESETZE[_meine])
			Klang.spiele_flach("plopp", 1.2, 0.6)
		return neu
	if welt.ich.steuerung.benutzen and selbst_frei and Spiel.frei("kirchturmuhr") and welt.schichtwelt.kleinstadt.an_der_uhr(welt.ich.ort):
		dreht.rpc_id(1)
		return true
	return false

func _exit_tree() -> void:
	for n: String in ["strassenbahn", "zeiger_dreht", "stern"]:
		Klang.schleife(n, 0.0)
