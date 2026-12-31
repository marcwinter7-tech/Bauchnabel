class_name Ueberraschung
extends Node3D
## Alle drei Minuten steckt eine bunte Kugel irgendwo, gern hoch oben. Darin ist ein Spielzeug, das eine Minute lang für alle wirkt.

const SPIELZEUG := {
	"maul": ["Riesenmaul", "Der Sauger schluckt gefrorene Klumpen und Felsen am Stück"],
	"flummi": ["Flummischuhe", "Jeder Schritt ein Sprung, jeder Aufprall zerschlägt Gefrorenes"],
	"nase": ["Goldnase", "Goldfusseln kommen zehnmal so oft"],
	"uhr": ["Ewige Spieluhr", "Der Mühlenschwung bleibt voll"],
	"zwilling": ["Zwillingsdüse", "Doppelte Saugkraft"],
}
const OEFFNEN_S := 1.2
const NAH := 2.5

static var aktiv := ""                # welches Spielzeug gerade wirkt

var welt: Welt
var rest := 0.0                       # so lange wirkt es noch
var _bis := 0.0                       # bis zur nächsten Kugel
var _bleibt := 0.0
var _art := ""
var _ort := Vector3.INF
var _fall := 0.0
var _halt := -1                       # Klumpen, auf dem sie sitzt
var _kugel: Node3D
var _ap: AnimationPlayer
var _auf := -1.0
var _uhr := 0.0

static func hat(art: String) -> bool:
	return aktiv == art

func _zahlen() -> Dictionary:
	return Kaugummi.zahlen(Spiel.bal)["ueberraschung"]

func auspacken(d: Dictionary) -> void:
	aktiv = ""
	_bis = float(d.get("bis", 45.0))
	if d.get("aktiv", "") != "" and SPIELZEUG.has(d["aktiv"]) and float(d.get("rest", 0.0)) > 0.0:
		wirken(d["aktiv"], float(d["rest"]))

func packen() -> Dictionary:
	return {"bis": snappedf(minf(_bis, 20.0) if da() else _bis, 0.1), "aktiv": aktiv, "rest": snappedf(rest, 0.1)}

func da() -> bool:
	return _ort != Vector3.INF

func _exit_tree() -> void:
	aktiv = ""

func _process(dt: float) -> void:
	_uhr += dt
	if aktiv != "":
		rest -= dt
		if aktiv == "uhr" and Spiel.bin_gastgeber():
			Spiel.muehlenwerk.schwung = 1.0
			Spiel.muehlenwerk.seit_treffer = 0.0
		if rest <= 0.0:
			aktiv = ""
			Klang.spiele_flach("kugel_klack", 0.7)
	if _auf >= 0.0:
		_oeffnen(dt)
		return
	if Spiel.bin_gastgeber() and Spiel.frei("ueberraschung") and not Spiel.stand.unten_offen():
		_planen(dt)
	if da():
		_zeigen(dt)

# ---------- Wo und wann ----------

func _planen(dt: float) -> void:
	if da():
		_bleibt -= dt
		if _bleibt <= 0.0: # nie verloren: Sie wandert an eine andere Stelle
			_legen()
		return
	_bis -= dt
	if _bis <= 0.0 and aktiv == "":
		_legen()

func _legen() -> void:
	_bleibt = float(_zahlen()["bleibt_s"])
	var kl := welt.schichtwelt.brocken as Klumpen
	var wo := Vector3.INF
	var halt := -1
	if kl:
		var hoch: Array[int] = []
		for k in kl.liste.size():
			if kl.liste[k].rest > 0.0 and kl.liste[k].wo == Klumpen.HAENGT:
				hoch.append(k)
		if not hoch.is_empty():
			halt = hoch[randi() % hoch.size()]
			wo = kl.ort(halt)
	if halt < 0:
		var a := randf() * TAU
		var r := randf_range(6.0, 14.0)
		wo = Vector3(sin(a) * r, 0, cos(a) * r)
		wo.y = welt.gelaende.hoehe(wo.x, wo.z)
	welt.schichtwelt.kugel_legen.rpc(SPIELZEUG.keys()[randi() % SPIELZEUG.size()], wo, halt)

func legen(art: String, wo: Vector3, halt: int) -> void:
	_art = art
	_ort = wo
	_halt = halt
	_fall = 0.0
	if _kugel == null:
		_kugel = Modelle.laden("ueberraschungskugel")
		_ap = _kugel.find_child("AnimationPlayer", true, false)
		add_child(_kugel)
		var l := OmniLight3D.new()
		l.light_color = Color("ffd0f0")
		l.omni_range = 5.0
		l.light_energy = 1.2
		_kugel.add_child(l)
	_ap.play("RESET") if _ap.has_animation("RESET") else _ap.stop()
	_ap.play("drehen")
	_ap.seek(0.0, true)
	_ap.pause()
	for a: String in SPIELZEUG:
		(_kugel.find_child("Spiel_" + a, true, false) as Node3D).visible = a == art
	(_kugel.find_child("Spiel_" + art, true, false) as Node3D).position = Vector3(0, -0.12, 0)
	_kugel.visible = true
	Klang.spiele("kugel_klack", wo, 1.2)
	welt.effekte.zeigen("funken", wo + Vector3.UP)
	welt.hinweis.emit("Irgendwo steckt eine bunte Kugel" + (", hoch oben." if halt >= 0 else "."))

func _zeigen(dt: float) -> void:
	var kl := welt.schichtwelt.brocken as Klumpen
	if _halt >= 0 and kl and kl.liste[_halt].rest > 0.0:
		_ort = kl.ort(_halt) + Vector3.UP * (kl.groesse(kl.liste[_halt]) * 0.9 * kl.liste[_halt].sorte.dicke + 0.35)
	else:
		_halt = -1
		var boden := welt.gelaende.hoehe(_ort.x, _ort.z) + 0.45
		_fall = _fall + 12.0 * dt if _ort.y > boden else 0.0
		_ort.y = maxf(boden, _ort.y - _fall * dt)
	_kugel.position = _ort + Vector3.UP * (welt.gelaende.versatz(_ort.x, _ort.z) + 0.05 * sin(_uhr * 2.0))
	_kugel.rotation = Vector3(0.12 * sin(_uhr * 1.7), _uhr * 0.6, 0.1 * sin(_uhr * 1.3))
	var ich := welt.ich
	var d := _ort - ich.auge()
	if (ich.ort + Vector3.UP * 0.8).distance_to(_ort) < NAH or (ich.saugen.an and d.length() < 6.0 and ich.blick().dot(d.normalized()) > 0.94):
		welt.schichtwelt.kugel_nehmen.rpc_id(1)

# ---------- Aufmachen ----------

func genommen() -> void:
	if not da() or _auf >= 0.0:
		return
	_auf = 0.0
	_ap.play("drehen")
	_ap.queue("aufspringen")
	Klang.spiele("kugel_klack", _ort)

func _oeffnen(dt: float) -> void:
	var war := _auf
	_auf += dt
	if war < 0.8 and _auf >= 0.8:
		Klang.spiele("kugel_auf", _ort)
		welt.effekte.zeigen("funken", _ort + Vector3.UP * 0.5)
	var s := _kugel.find_child("Spiel_" + _art, true, false) as Node3D
	if _auf > OEFFNEN_S: # aufgesprungen, jetzt schwebt das Spielzeug heraus, zeigt sich und fliegt zu einem hin
		var hoch := smoothstep(0.0, 0.35, _auf - OEFFNEN_S)
		var hin := smoothstep(0.3, 0.6, _auf - OEFFNEN_S)
		s.position = Vector3(0, 0.3 + 0.7 * hoch, 0)
		s.rotation.y += dt * 5.0 * hoch
		s.global_position = s.global_position.lerp(welt.ich.ort + Vector3.UP * (1.0 + welt.gelaende.versatz(_ort.x, _ort.z)), hin * hin)
		s.scale = Vector3.ONE * lerpf(1.0, 0.1, hin * hin)
		for teil: String in ["Oben", "Unten"]:
			(_kugel.find_child(teil, true, false) as Node3D).scale = Vector3.ONE * lerpf(1.0, 0.02, smoothstep(0.15, 0.5, _auf - OEFFNEN_S))
	if _auf < OEFFNEN_S + 0.6:
		return
	_auf = -1.0
	_kugel.visible = false
	_ort = Vector3.INF
	_bis = float(_zahlen()["alle_s"])
	wirken(_art, float(_zahlen()["dauer_s"]))
	welt.einblendung.emit(SPIELZEUG[_art][0], SPIELZEUG[_art][1])

func wirken(art: String, dauer: float) -> void:
	aktiv = art
	rest = dauer
	var was := {}
	match art:
		"zwilling":
			was = {"saugkraft": float(_zahlen()["zwilling_saug_mal"])}
		"nase":
			was = {"gold_haeufig": float(_zahlen()["goldnase_mal"])}
	Spiel.wunsch_setzen(was, dauer, "%s wirkt noch" % SPIELZEUG[art][0])
