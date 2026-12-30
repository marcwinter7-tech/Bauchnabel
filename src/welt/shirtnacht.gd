class_name Shirtnacht
extends Node3D
## T-Shirt-Nacht: Etwa alle 20 Minuten zieht Bruno im Schlaf das Shirt herunter. 90 Sekunden ist es dunkel,
## Goldfusseln leuchten und kommen dreimal so oft, Gefrorenes schimmert blau. Gilt ab Schicht 5 im ganzen Spiel.

const WARNT_S := 7.0
const WEICH_S := 2.4
const STOFF_HOCH := 34.0              # so hoch über dem Bauch zieht der Stoff hinweg
const REGNET_S := 1.6                 # im Lager: alle paar Sekunden eine leuchtende Goldfussel

var welt: Welt
var bis := 600.0
var _t := -1.0
var _n := 0.0
var _stoff: MeshInstance3D
var _sonne := 1.0
var _umgebung := Vector3.ONE          # Himmel, Umgebungslicht, Belichtung vor der Nacht
var _schatz := 0.0
var _dauernd := false

func laeuft() -> bool:
	return _t >= 0.0

func dunkel() -> float:
	return _n

func _zahlen() -> Dictionary:
	return Kaugummi.zahlen(Spiel.bal)["tshirt_nacht"]

func aufbauen() -> void:
	name = "Shirtnacht"
	bis = float(Spiel.stand.nacht_in)

func _verhindert(auch_bereit := true) -> bool:
	var sw := welt.schichtwelt
	return welt.anfall.laeuft or welt.kitzel.lacht() or (auch_bereit and Spiel.ist_bereit()) or Spiel.stand.unten_offen() or (sw != null and ((sw.finger and sw.finger.laeuft()) or (sw.regen and sw.regen.laeuft())))

## Nachwirkung "Stille Nacht": Es bleibt die ganze Runde dunkel, dafür leuchtet jeder Fund.
func _immer(dt: float) -> bool:
	if not Nachwirkung.hat(Spiel.stand, "stille_nacht"):
		return false
	if _t >= 0.0: # die normale Nacht geht über in die lange
		return false
	if not _dauernd:
		_dauernd = true
		_merken()
	if _n < 1.0 or (welt.schichtwelt and welt.schichtwelt.hoehle and welt.schichtwelt.hoehle.nacht < 1.0):
		_n = minf(1.0, _n + dt / WEICH_S)
		_abdunkeln()
	return true

func _process(dt: float) -> void:
	if _immer(dt):
		return
	if _t < 0.0:
		if Spiel.laeuft and Spiel.bin_gastgeber() and Spiel.stand.tiefste >= 5 and not Riese.bei_groesstem(): # der dritte Riese träumt stattdessen
			bis -= dt
			Spiel.stand.nacht_in = maxf(bis, 5.0)
			if bis <= 0.0 and not _verhindert():
				bis = float(_zahlen()["alle_s"])
				_los.rpc()
		return
	_t += dt
	var dauer := float(_zahlen()["dauer_s"])
	var soll := smoothstep(WARNT_S, WARNT_S + WEICH_S, _t) * (1.0 - smoothstep(WARNT_S + dauer, WARNT_S + dauer + WEICH_S, _t))
	if soll != _n:
		_n = soll
		_abdunkeln()
	_stoff_ziehen(dauer)
	if _t - dt < WARNT_S and _t >= WARNT_S:
		Spiel.wunsch_setzen({"gold_haeufig": float(_zahlen()["goldfussel_mal"])}, dauer, "%s, Gold kommt dreimal so oft. Noch" % ("Ledernacht" if Riese.bei_rocko() else "T-Shirt-Nacht"))
		if welt.schichtwelt:
			welt.schichtwelt.decke.gold_neu()
	if _t - dt < WARNT_S + dauer and _t >= WARNT_S + dauer:
		Klang.spiele_flach("shirt_geht")
		if welt.schichtwelt:
			welt.schichtwelt.decke.gold_neu.call_deferred()
	if Spiel.bin_gastgeber() and _n > 0.5 and not welt.schichtwelt:
		_schatz -= dt
		if _schatz <= 0.0:
			_schatz = REGNET_S
			welt.gold_fallen()
	if _t > WARNT_S + dauer + WEICH_S + 0.5:
		_t = -1.0
		_stoff.visible = false

@rpc("authority", "call_local", "reliable")
func _los() -> void:
	_t = 0.0
	_merken()
	if _stoff == null:
		_stoff = _stoff_bauen()
		add_child(_stoff)
	Klang.spiele_flach("reissverschluss" if Riese.bei_rocko() else "shirt_kommt")
	welt.hinweis.emit("Rocko zieht im Schlaf seine Jacke zu. Gleich wird es dunkel …" if Riese.bei_rocko() else "Bruno zieht sein Shirt herunter. Gleich wird es dunkel …")
	welt.ich.wackeln(0.4)

## Bei Rockos Ankunft ist es auch ohne Nacht dunkel, solange die Jacke zu ist.
func verdunkeln(n: float) -> void:
	if _n <= 0.0 and n > 0.0:
		_merken()
	_n = n
	_abdunkeln()

func _merken() -> void:
	_sonne = welt.kulisse.sonne().light_energy
	var u: Environment = welt.kulisse.umgebung()
	_umgebung = Vector3(u.background_energy_multiplier, u.ambient_light_energy, u.tonemap_exposure)

func _abdunkeln() -> void:
	welt.kulisse.sonne().light_energy = _sonne * lerpf(1.0, 0.04, _n)
	var u: Environment = welt.kulisse.umgebung()
	u.background_energy_multiplier = _umgebung.x * lerpf(1.0, 0.16, _n)
	u.ambient_light_energy = _umgebung.y * lerpf(1.0, 0.35, _n)
	var h := welt.schichtwelt.hoehle if welt.schichtwelt else null
	if h:
		h.nacht = _n
		Look.hoehle_nacht(_n, h.licht, h.laternen)
	elif welt.schichtwelt and welt.schichtwelt.thema.boxen:
		Look.raum_dunkel(welt.schichtwelt.thema.nr, _n, welt.schichtwelt.raum.lichter())

## Ein Tuch, so groß wie der Himmel: Es kommt von der Brust her über den Bauch und legt sich darüber.
func _stoff_bauen() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(420, 300)
	p.subdivide_width = 60
	p.subdivide_depth = 44
	mi.mesh = p
	mi.material_override = stoff()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-300, -40, -300), Vector3(600, 80, 600))
	return mi

static var _tuch: ShaderMaterial

static func stoff() -> ShaderMaterial:
	if _tuch == null:
		_tuch = ShaderMaterial.new()
		_tuch.shader = load("res://src/welt/shirt.gdshader")
	return _tuch

func _stoff_ziehen(dauer: float) -> void:
	var kommt := smoothstep(1.5, WARNT_S + WEICH_S, _t)
	var geht := smoothstep(WARNT_S + dauer - 0.5, WARNT_S + dauer + WEICH_S + 0.5, _t)
	if welt.kulisse.buehne: # bei Rocko fällt die Lederjacke zu
		_stoff.visible = false
		welt.kulisse.buehne.jacke(1.0 - kommt * (1.0 - geht))
		return
	_stoff.visible = kommt > 0.0 and geht < 1.0 and not (welt.schichtwelt and welt.ich.ort.y < -40.0)
	_stoff.position = Vector3(0, STOFF_HOCH, lerpf(-330.0, 10.0, kommt) - 340.0 * geht)
	stoff().set_shader_parameter("weht", 1.0 - kommt * (1.0 - geht) * 0.75)
