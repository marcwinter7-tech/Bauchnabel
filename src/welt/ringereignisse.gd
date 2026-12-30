class_name Ringereignisse
extends Node3D
## Was am Piercingring von selbst passiert: das kleine Schloss, das Riesenrad, der Magnetsturm und Rockos falscher Ton.
## Nie zwei zugleich, der Gastgeber entscheidet und nennt den Anfang, den Rest spielt jeder Rechner selbst ab.

enum E {NICHTS, RAD, STURM, FALSCH}
enum S {NEIN, ROSTIG, POLIERT}

const ANFANG_S := [300.0, 170.0]      # erster Magnetsturm, erster falscher Ton
const SCHLOSS_W := -1.75              # hängt seitlich in Augenhöhe, nach dem Riesenrad fast am Scheitel
const SCHLOSS_NAH := 3.4
const POLIEREN_S := 2.5
const WENIG_PLATTEN := 10             # so wenige sind noch zu erreichen: Dann dreht er sich früher
const GRIFF := 0.52                   # so weit neben dem Scheitel greift der Finger zu
const STIMMEN_S := 3.0                # so lange muss jemand die Gabel halten, bis der falsche Ton richtig ist
const STURM_HEBT := 0.6               # Anteil der Zeit, in der alles am Ring hängt, danach wandert es zum Trichter
const STURM_TEILE := 260

var welt: Welt
var piercing: Piercingring
var art := E.NICHTS
var uhr := 0.0
var rad_war := false
var schloss := S.NEIN
var sturm_in: float = ANFANG_S[0]
var falsch_in: float = ANFANG_S[1]
var gestimmt := 0                     # nur zum Messen
var _stimmt := 0.0
var _poliert := 0.0
var _bild: Node3D
var _finger: Node3D
var _takt := 0.0

func aufbauen(w: Welt, p: Piercingring, d: Dictionary) -> void:
	welt = w
	piercing = p
	name = "Ringereignisse"
	rad_war = d.get("rad", false)
	schloss = int(d.get("schloss", S.NEIN)) as S
	sturm_in = float(d.get("sturm", sturm_in))
	falsch_in = float(d.get("falsch", falsch_in))
	if rad_war:
		p.rost.dreh = _winkel()
	if schloss != S.NEIN:
		_schloss_bauen()
	welt.takt.bassdrop.connect(_bassdrop)

func packen() -> Dictionary: # mitten in der Drehung gespeichert zählt sie als geschehen
	return {"rad": rad_war, "schloss": schloss, "sturm": snappedf(sturm_in, 1.0), "falsch": snappedf(falsch_in, 1.0)}

func laeuft() -> bool:
	return art != E.NICHTS

func dreht() -> bool:
	return art == E.RAD

func falsch() -> bool:
	return art == E.FALSCH

static func _zahlen() -> Dictionary:
	return Piercing.zahlen(Spiel.bal)

static func _winkel() -> float:
	return deg_to_rad(float(_zahlen()["riesenrad"]["winkel_grad"]))

func _dauer() -> float:
	match art:
		E.RAD: return float(_zahlen()["riesenrad"]["dauer_s"])
		E.STURM: return float(_zahlen()["magnetsturm"]["dauer_s"])
	return float(_zahlen()["falscher_ton"]["dauer_s"])

func _process(dt: float) -> void:
	_schloss_zeigen(dt)
	if Spiel.bin_gastgeber() and Spiel.laeuft and not Spiel.stand.unten_offen():
		sturm_in -= dt
		falsch_in -= dt
		if welt.schichtwelt.ruhig() and not welt.kitzel.lacht() and not welt.anfall.laeuft:
			_auswaehlen()
	if art == E.NICHTS:
		return
	var vor := uhr
	uhr += dt
	match art:
		E.RAD: _drehen(vor)
		E.STURM: _stuermen(dt)
		E.FALSCH: _schnarchen(dt)

func _auswaehlen() -> void:
	var da := Spiel.stand.anteil(Spiel.bal)
	if schloss == S.NEIN and da >= float(_zahlen()["schloss_ab"]):
		_schloss_da.rpc()
	elif not rad_war and (da >= float(_zahlen()["riesenrad_ab"]) or piercing.rost.erreichbare().size() < WENIG_PLATTEN):
		_starten.rpc(E.RAD)
	elif Spiel.ist_bereit():
		return
	elif sturm_in <= 0.0:
		sturm_in = float(_zahlen()["magnetsturm"]["alle_s"])
		_starten.rpc(E.STURM)
	elif falsch_in <= 0.0:
		falsch_in = float(_zahlen()["falscher_ton"]["alle_s"])
		_starten.rpc(E.FALSCH)

@rpc("authority", "call_local", "reliable")
func _starten(was: E) -> void:
	art = was
	uhr = 0.0
	match was:
		E.RAD:
			rad_war = true
			Klang.spiele_flach("riesenrad")
			welt.hinweis.emit("Rocko dreht im Schlaf an seinem Piercing. Festhalten!" if Spiel.frei("magnetschuhe") else "Rocko dreht im Schlaf an seinem Piercing!")
			if _finger == null:
				_finger = Modelle.laden("finger")
				add_child(_finger)
			_finger.visible = true
		E.STURM:
			Klang.spiele_flach("schuh_loest", 0.5)
			welt.hinweis.emit("Rockos Bassverstärker geht an. Der Rost stellt sich auf!")
		E.FALSCH:
			_stimmt = 0.0
			welt.hinweis.emit("Rocko schnarcht einen halben Ton daneben. Haltet die Stimmgabel dagegen!" if Spiel.frei("stimmgabel") else "Rocko schnarcht einen halben Ton daneben. Schrecklich!")

# ---------- Riesenrad ----------

## So weit hat sich der Ring nach t (0 bis 1) gedreht. Der Finger greift zweimal zu.
static func rad_bahn(t: float) -> float:
	return (smoothstep(0.08, 0.46, t) + smoothstep(0.58, 0.96, t)) * 0.5

func _drehen(vor: float) -> void:
	var t := clampf(uhr / _dauer(), 0.0, 1.0)
	var alt := rad_bahn(clampf(vor / _dauer(), 0.0, 1.0)) * _winkel()
	var neu := rad_bahn(t) * _winkel()
	piercing.rost.dreh = neu
	piercing.rost.stellen()
	var ich := welt.ich
	if ich.ring.an:
		ich.ring.mitfahren(neu - alt)
		ich.wackeln(0.12)
		if vor < 2.0 and uhr >= 2.0:
			Klang.spiele_flach("milben_achterbahn", 1.0, 0.8)
	elif neu - alt > 0.0001 and ich.am_boden and ich.im_nabel() and Ringlauf.standhoehe(ich.ort.x, ich.ort.z, ich.ort.y) > ich.ort.y - 0.3: # ohne Schuhe rutscht man ab, weich in den Staub
		ich.schleudern(Vector3(2.0, 3.0, 5.0 if ich.ort.z >= 0.0 else -5.0))
		welt.hinweis.emit("Ohne Magnetschuhe hält man sich da nicht.")
	# Der Finger geht zweimal mit und hebt dazwischen ab
	var halb := 0 if t < 0.52 else 1
	var weg := rad_bahn(t) * 2.0 - halb
	var w := lerpf(-GRIFF, GRIFF, weg)
	var ab := maxf(1.0 - smoothstep(0.0, 0.07, t), maxf(smoothstep(0.46, 0.52, t) * (1.0 - smoothstep(0.52, 0.58, t)), smoothstep(0.96, 1.0, t)))
	if halb == 0 and t > 0.46 or t > 0.96:
		w = GRIFF
	_finger.position = Piercing.punkt(Spiel.bal, w, 0.0, 0.1 + 26.0 * ab * ab) + Vector3.UP * welt.gelaende.luft
	_finger.rotation = Vector3(0, 0, -w * 0.5)
	if uhr >= _dauer():
		_finger.visible = false
		art = E.NICHTS
		piercing.rost.stellen()
		piercing.neu_verteilen()
		welt.hinweis.emit("Jetzt liegt oben, was vorher im Staub steckte: ein Drittel voller Rost.")

# ---------- Magnetsturm ----------

## Alles Lose hebt sich an den Ring und stellt sich auf wie ein Igel, wandert zum Trichter hinüber und fällt dort auf einen Haufen.
func _stuermen(dt: float) -> void:
	Klang.schleife("magnetsturm", 0.7 if welt.ich.im_nabel() else 0.15)
	var t := uhr / _dauer()
	var feld := welt.fusselfeld
	var f := welt.schichtwelt.trichter.liste[0]
	var ziel := Vector3(f.x, welt.gelaende.hoehe(f.x, f.z) + 4.0, f.z)
	_takt -= dt
	var masse := welt.schichtwelt.masse
	var teile := feld.im_kegel(Vector3(0, welt.gelaende.hoehe(0, 0), 0), Vector3.UP, 26.0, -1.0)
	for q in mini(teile.size(), STURM_TEILE):
		var i := teile[q]
		var o := feld.ort_von(i)
		var soll := Vector3.ZERO
		if t < STURM_HEBT:
			var l := Piercing.lage(Spiel.bal, o)
			soll = -Piercing.normale(l[0], l[1]) * clampf((float(l[2]) - 0.35) * 2.5, -4.0, 6.0)
		elif t < 0.93:
			var d := ziel + Vector3(sin(i), 0, cos(i)) * 1.4 - o
			soll = d.normalized() * minf(7.0, d.length() * 2.0)
		else:
			continue
		feld.zupfen(i, (soll - feld.tempo_von(i)) * minf(1.0, dt * 5.0) + Vector3.UP * Fusselfeld.SCHWERKRAFT * dt)
	if _takt <= 0.0 and t > 0.3 and t < 0.93: # auch der Staub wandert mit
		_takt = 0.2
		for k in 3:
			var a := randf() * TAU
			var r := (masse.rand - 2.0) * sqrt(randf())
			var p := Vector2(sin(a) * r, cos(a) * r)
			if p.distance_to(Vector2(f.x, f.z)) > 6.0:
				var b := randf() * TAU
				masse.schuetten(f.x + sin(b) * 3.6, f.z + cos(b) * 3.6, masse.nehmen(p.x, p.y, 3.0, 1.5), 1.6)
				welt.effekte.zeigen("staub", Vector3(p.x, masse.hoehe(p.x, p.y) + 0.3, p.y))
	if uhr >= _dauer():
		Klang.schleife("magnetsturm", 0.0)
		art = E.NICHTS

# ---------- Der falsche Ton ----------

func _schnarchen(dt: float) -> void:
	var haelt := false
	for g: Piercingring.Gabel in piercing.gabeln.values():
		haelt = haelt or piercing.klingt(g)
	_stimmt = minf(STIMMEN_S, _stimmt + dt) if haelt else maxf(0.0, _stimmt - dt * 0.5)
	Klang.schleife("schnarch_falsch", 0.8 if welt.ich.im_nabel() else 0.3, lerpf(1.0, 0.944, _stimmt / STIMMEN_S))
	if _stimmt >= STIMMEN_S and Spiel.bin_gastgeber():
		_richtig.rpc()
	elif uhr >= _dauer():
		_schnarchen_ende()

func _schnarchen_ende() -> void:
	Klang.schleife("schnarch_falsch", 0.0)
	art = E.NICHTS

@rpc("authority", "call_local", "reliable")
func _richtig() -> void:
	if art != E.FALSCH:
		return
	_schnarchen_ende()
	gestimmt += 1
	Klang.spiele_flach("schnarch_richtig")
	welt.hinweis.emit("Ahhh. Jetzt schnarcht er richtig.")
	if Spiel.bin_gastgeber():
		Spiel.bonus_geben(Spiel.fund_einnahmen() * 10.0)

# ---------- Das Schloss ----------

@rpc("authority", "call_local", "reliable")
func _schloss_da() -> void:
	if schloss == S.NEIN:
		schloss = S.ROSTIG
		_schloss_bauen()
		Klang.spiele("glocke_klein", _schloss_ort(), 0.7, 0.6)
		welt.hinweis.emit("Da hängt etwas Kleines am Ring. Ein Schloss?")

func _schloss_bauen() -> void:
	_bild = RockoPlatzhalter.modell("schloss")
	_bild.scale = Vector3.ONE * 1.5
	add_child(_bild)
	_schloss_farbe()

func _schloss_farbe() -> void:
	for mi: MeshInstance3D in _bild.find_children("*", "MeshInstance3D", true, false):
		mi.material_overlay = null if schloss == S.POLIERT else _rosthauch()

static var _hauch: StandardMaterial3D

static func _rosthauch() -> StandardMaterial3D:
	if _hauch == null:
		_hauch = StandardMaterial3D.new()
		_hauch.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_hauch.albedo_color = Color(0.33, 0.15, 0.07, 0.78)
		_hauch.roughness = 0.9
	return _hauch

func _schloss_ort() -> Vector3:
	return Piercing.punkt(Spiel.bal, SCHLOSS_W + piercing.rost.dreh, PI * 0.5, 0.25)

func _schloss_nah() -> bool:
	return schloss == S.ROSTIG and welt.ich.auge().distance_to(_schloss_ort()) < SCHLOSS_NAH

func _schloss_zeigen(dt: float) -> void:
	if _bild == null:
		return
	_bild.position = _schloss_ort() + Vector3.UP * (welt.gelaende.luft - 0.3)
	_bild.rotation = Vector3(0, 0, 0.12 * sin(uhr * 1.7) + (0.25 * sin(_poliert * 24.0) if _poliert > 0.0 else 0.0))
	if not (welt.ich.steuerung.benutzen and _schloss_nah()):
		_poliert = maxf(0.0, _poliert - dt)

@rpc("any_peer", "call_local", "reliable")
func _blank_gerieben() -> void:
	if schloss != S.ROSTIG:
		return
	schloss = S.POLIERT
	_poliert = 0.0
	_schloss_farbe()
	Klang.spiele("glocke_klein", _schloss_ort(), 1.3)
	welt.effekte.zeigen("glitzer", _schloss_ort())
	welt.hinweis.emit("„R + Gitarre“ steht darauf, mit einem Herz. Das bleibt hier hängen.")
	if Spiel.bin_gastgeber():
		welt.schichtwelt.funde.ueberspringen()
		Spiel.bonus_geben(Fundstuecke.wert())

# ---------- Tasten ----------

func benutzen(st: Steuerung) -> bool:
	if not st.benutzen or not _schloss_nah():
		return false
	var vor := _poliert
	_poliert += get_process_delta_time()
	if fmod(vor, 0.5) > fmod(_poliert, 0.5):
		Klang.spiele("rost_schritt", _schloss_ort(), 1.4, 0.6)
	if _poliert >= POLIEREN_S:
		_blank_gerieben.rpc()
	return true

func aufforderung() -> String:
	if _schloss_nah():
		return "E halten: Schloss polieren" if _poliert <= 0.0 else "Polieren …  %d %%" % roundi(100.0 * minf(1.0, _poliert / POLIEREN_S))
	return ""

## Der Bassdrop geht hier als tiefer Schlag durch das Metall.
func _bassdrop() -> void:
	for k in piercing.rost.ring.size():
		if piercing.rost.sitzt(k):
			piercing.rost.surren(k, 0.7)
	if welt.ich.ring.an:
		welt.ich.wackeln(0.7)

func _exit_tree() -> void:
	for n: String in ["magnetsturm", "schnarch_falsch"]:
		Klang.schleife(n, 0.0)
