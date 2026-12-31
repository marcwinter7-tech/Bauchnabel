class_name Boot
extends Fahrzeug
## Kronkorken-Boot: paddelt auf dem Schlammsee, schleudert wie ein Teller und rammt Inseln.

const TIEFGANG := 0.35                # weniger Schlamm trägt es nicht

var _schub := 0.0                     # Restsekunden Schub
var _schub_pause := 0.0
var _ramm_pause := 0.0
var _paddel := 0.0
var _takt := 0

func kauf() -> String: return "boot"
func modell() -> String: return "boot"
func anrede() -> String: return "E: Ins Kronkorken-Boot steigen"
func plaetze() -> int: return 2
func breite() -> float: return 1.55
func abstand() -> float: return 0.75
func erklaerung() -> String: return "W und S paddeln, A und D drehen, Umschalt gibt Schub. Rammt eine Insel!"
func passt_hier() -> bool: return welt.schichtwelt.see != null

func _zahlen() -> Dictionary:
	return Schlamm.zahlen(Spiel.bal)["boot"]

func _gebaut() -> void:
	for a: String in ["ruhe", "paddeln"]:
		ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	ap.play("ruhe")

func _tief() -> float:
	return -0.28 # Wasserlinie des Modells

func _traegt(p: Vector3) -> bool:
	var m := welt.schichtwelt.see.masse
	return Masse.liegt_drin(p.x, p.z) and m.spiegel - m.grund(p.x, p.z) > TIEFGANG

func _frei(p: Vector3, luft := 0.4) -> bool:
	return super(p, luft) and _traegt(p) and _traegt(p + Vector3(1.2, 0, 0)) and _traegt(p - Vector3(1.2, 0, 0)) and _traegt(p + Vector3(0, 0, 1.2)) and _traegt(p - Vector3(0, 0, 1.2))

func _hoehe(p: Vector3) -> float:
	return maxf(welt.schichtwelt.see.masse.spiegel, welt.schichtwelt.see.masse.grund(p.x, p.z) + 0.2)

func _fest() -> bool:
	return not _traegt(ort)

func _fahren(dt: float) -> void:
	var st := welt.ich.steuerung
	var z := _zahlen()
	_schub -= dt
	_schub_pause -= dt
	_ramm_pause -= dt
	if st.rutschen and _schub_pause <= 0.0:
		_schub = 0.7
		_schub_pause = float(z["schub_pause_s"])
		_schub_los.rpc()
	var gas := st.laufen.y
	_dreh = move_toward(_dreh, -st.laufen.x * 1.9, dt * 3.4)
	gier = wrapf(gier + _dreh * dt, -PI, PI)
	var hoechst := float(z["schub_m_s"]) if _schub > 0.0 else float(z["tempo_m_s"])
	var neu := _gleiten(dt, 46.0 if _schub > 0.0 else (gas * (11.0 if gas > 0.0 else 7.0)), 0.75, 0.55, hoechst)
	if not _traegt(neu): # Grund berührt: zurück in den Schlamm
		var m := welt.schichtwelt.see.masse
		var n := Vector3(m.grund(neu.x - 0.6, neu.z) - m.grund(neu.x + 0.6, neu.z), 0, m.grund(neu.x, neu.z - 0.6) - m.grund(neu.x, neu.z + 0.6))
		n = n.normalized() if n.length() > 0.01 else -Vector3(neu.x, 0, neu.z).normalized()
		if _traegt(ort):
			neu = _prall(neu, Vector3(ort.x, 0, ort.z) + n * 0.02, -1)
		else:
			neu = ort + n * dt * 5.0
			tempo = n * 3.0
	neu.y = lerpf(ort.y, _hoehe(neu), 1.0 - exp(-dt * 8.0))
	ort = neu
	_lehnen(dt, gas)

func _lehnen(dt: float, gas: float) -> void:
	var u := Time.get_ticks_msec() * 0.001
	var vorn := Vector3(-sin(gier), 0, -cos(gier))
	var quer := tempo.dot(vorn.cross(Vector3.UP))
	var soll := Basis(Vector3.UP, gier) * Basis(Vector3.RIGHT, 0.02 * sin(u * 1.4) + clampf(tempo.dot(vorn) * 0.011 + gas * 0.03, -0.12, 0.2)) * Basis(Vector3.BACK, 0.02 * cos(u * 1.1) + clampf(quer * 0.03, -0.22, 0.22))
	neigung = neigung.orthonormalized().slerp(soll.orthonormalized(), 1.0 - exp(-dt * 7.0))

func _bewegt(dt: float) -> void:
	if not besetzt():
		_lehnen(dt, 0.0)
	var schnell := Vector2(tempo.x, tempo.z).length()
	var paddelt := besetzt() and (schnell > 1.0 or (mein_platz() == 0 and absf(welt.ich.steuerung.laufen.y) > 0.1))
	if ap.current_animation != "rammen" or not ap.is_playing():
		var soll := "paddeln" if paddelt else "ruhe"
		if ap.current_animation != soll:
			Nachlauf.spiele(ap, soll, 0.25)
	ap.speed_scale = clampf(0.6 + schnell * 0.09, 0.6, 1.8) if ap.current_animation == "paddeln" else 1.0
	if ap.current_animation == "paddeln":
		_paddel += dt * ap.speed_scale / 1.2
		if _paddel > 1.0:
			_paddel = 0.0
			Klang.spiele("boot_paddel", ort, 1.0, 0.8)
	if schnell > 5.0 and randf() < dt * schnell:
		var vorn := Vector3(-sin(gier), 0, -cos(gier))
		welt.effekte.zeigen("schlammspritzer", ort + vorn * 1.4 + vorn.cross(Vector3.UP) * randf_range(-1, 1))

@rpc("any_peer", "call_local", "reliable")
func _schub_los() -> void:
	_wippt.stoss(Vector3(0, 2.0, 0))
	Klang.spiele("boot_schub", ort)
	welt.effekte.zeigen("schlammspritzer", ort + Vector3(sin(gier), 0, cos(gier)) * 1.6)

func _getroffen(k: int, wucht: float) -> void:
	if k < 0 or wucht < float(_zahlen()["ramm_ab_m_s"]) * 0.8 or _ramm_pause > 0.0:
		return
	_ramm_pause = float(_zahlen()["ramm_pause_s"])
	var kraft := Spiel.wert("loesekraft") * float(Spiel.bal.roh["rechenmodell"]["loese_je_kraft"])
	welt.schichtwelt.arbeit_melden(k, kraft * float(_zahlen()["ramm_arbeit_s"]), kraft)
	_ramm_melden.rpc()

@rpc("any_peer", "call_local", "reliable")
func _ramm_melden() -> void:
	ap.play("rammen")
	ap.speed_scale = 1.0
	Klang.spiele("boot_rammt", ort)
	if mein_platz() >= 0:
		welt.ich.kopfstoss(Vector3(0, 1.4, 2.0))

func _aufprall(p: Vector3, wucht: float) -> void:
	welt.effekte.zeigen("schlammspritzer", Vector3(p.x, ort.y, p.z))
	Klang.spiele("boot_rammt", p, 1.3, clampf(wucht * 0.06, 0.1, 0.5))
