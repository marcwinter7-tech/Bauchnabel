class_name GrosseMotte
extends Node3D
## Das Ende des Festivals: Alle Lichter gehen aus. Die Große Motte sitzt mit dem Mond auf dem Bühnendach. Hunderte halten ein Licht hoch,
## sie kommt herunter und tanzt eine Runde hinter dem Licht her. Dann hängt der Mond wieder, und von unten summt eine Melodie.

enum P {WARTET, KETTEN, FLIEGT, SITZT, TANZ, LANDET, MOND, SUMMEN, OFFEN, WEG}

const KETTEN_S := 6.5
const FLUG_S := 8.0
const LANDET_S := 4.5
const MOND_S := 7.0
const SUMMEN_S := 10.0
const DREHT_S := 3.6                  # so lange dreht sich die Wiese, bevor sie aufgeht
const OFFEN_S := 8.2
const NOCH_S := 0.6                   # so lange gilt eine Meldung "ich leuchte"
const MITMACHEN_S := 9.0               # so lange leuchtet einer allein, dann leuchten die Milben für alle anderen mit
const TEMPO := 7.0
const KREIS_M := 8.5
const VON_SELBST_S := 45.0            # niemand hält ein Licht hoch: Die Milben fangen allein an
const TIEF := 30.0
const DACH := Vector3(0, 8.0, 0)      # über der Bühne
const DAVOR := Vector3(0, 2.6, 7.0)

var welt: Welt
var phase := P.WARTET
var uhr := 0.0
var runde := 0.0
var _bild: Node3D
var _leib: MeshInstance3D
var _mond: Node3D
var _mondlicht: OmniLight3D
var _halten: Dictionary = {}          # Spieler -> [Restzeit, wohin er leuchtet]
var _seit := 0.0                      # so lange hält schon jemand ein Licht hoch
var _ziel := Vector3.ZERO
var _tempo := Vector3.ZERO
var _winkel := 0.0
var _sende := 0.0
var _staub := 0.0
var _auf := false
var _ton := 0
var _ton_uhr := 0.0

func aufbauen(w: Welt, _d: Dictionary) -> void:
	welt = w
	name = "GrosseMotte"
	if Spiel.stand.unten_offen():
		phase = P.WEG
	if Spiel.stand.rocko.get("mond", false): # sie hat ihn zurückgegeben und wohnt jetzt auf dem Dach
		_bauen()
		_an_den_haken()
		_bild.position = _buehne() + DACH + Vector3(0, 0, -0.6)
		_bild.rotation.y = PI

func packen() -> Dictionary:
	return {}

func laeuft() -> bool:
	return phase != P.WARTET and phase != P.WEG

func _zahlen() -> Dictionary:
	return Festival.zahlen(Spiel.bal)["grosse_motte"]

func _platz() -> Festplatz:
	return welt.schichtwelt.festplatz

func _buehne() -> Vector3:
	return _platz()._buehne.position

func _bauen() -> void:
	if _bild:
		return
	_bild = FestivalPlatzhalter.bau("grosse_motte")
	add_child(_bild)
	_leib = _bild.find_child("Leib", true, false)
	_mond = FestivalPlatzhalter.bau("mond")
	add_child(_mond)
	_mondlicht = OmniLight3D.new()
	_mondlicht.light_color = Color(0.93, 0.93, 0.80)
	_mondlicht.omni_range = 22.0
	_mondlicht.light_energy = 0.0
	_mond.add_child(_mondlicht)

func _flattern(tempo: float) -> void:
	if _leib and _leib.has_method("set_instance_shader_parameter"):
		_leib.set_instance_shader_parameter("werte", Vector4(tempo, 0.6, 1.0, 0.12))

func _weiter(p: P) -> void:
	phase = p
	uhr = 0.0

func _process(dt: float) -> void:
	uhr += dt
	for wer: int in _halten.keys():
		_halten[wer][0] -= dt
		if _halten[wer][0] <= 0.0:
			_halten.erase(wer)
	match phase:
		P.WARTET:
			if Spiel.bin_gastgeber() and Spiel.laeuft and Spiel.ist_bereit() and not Spiel.stand.unten_offen() and not Nieser.ist_alt(Spiel.stand, 15) and not welt.kitzel.lacht() and not _platz().ereignisse.laeuft() and not welt.takt.droppt():
				_beginnt.rpc()
		P.KETTEN: _ketten()
		P.FLIEGT: _fliegen(dt)
		P.SITZT: _sitzen(dt)
		P.TANZ: _tanzen(dt)
		P.LANDET: _landen(dt)
		P.MOND: _mond_haengen(dt)
		P.SUMMEN: _summen()
		P.OFFEN: _drehen(dt)
	if phase > P.WARTET and phase < P.MOND and _mond:
		_mond.position = _bild.to_global(Vector3(0, -2.3, 0.2)) if phase != P.SITZT else _bild.to_global(Vector3(0, -0.4, -1.9))
	if _mondlicht:
		var soll := 0.0 if phase < P.FLIEGT and phase != P.WARTET else 0.5 if phase == P.SITZT else 1.4 if phase < P.MOND else 3.2
		_mondlicht.light_energy = move_toward(_mondlicht.light_energy, soll, dt * 1.5)
	Klang.schleife("motte_gross_fliegt", 0.9 if phase in [P.FLIEGT, P.TANZ, P.LANDET, P.OFFEN] and _bild and _bild.visible else 0.0)

# ---------- Es wird dunkel ----------

@rpc("authority", "call_local", "reliable")
func _beginnt() -> void:
	if phase != P.WARTET:
		return
	_weiter(P.KETTEN)
	_bauen()
	_bild.visible = false
	_mond.visible = false
	Klang.spiele_flach("ketten_aus")
	welt.hinweis.emit("Eine Lichterkette nach der anderen geht aus. Es wird sehr ruhig.")

func _ketten() -> void:
	_platz().aus = smoothstep(0.0, KETTEN_S - 1.0, uhr)
	welt.takt.stumm = uhr > 1.5
	if uhr >= KETTEN_S:
		_weiter(P.FLIEGT)
		_bild.visible = true
		_mond.visible = true
		_flattern(0.17)
		_bild.position = _buehne() + Vector3(0, 30, 24)
		welt.hinweis.emit("Ein Wind von oben. Etwas Großes, Weiches fliegt über eure Köpfe.")

func _schweben(ziel: Vector3, dt: float, weich := 1.6, schnell := 12.0) -> void:
	_tempo = _tempo.lerp(((ziel - _bild.position) * 1.4).limit_length(schnell), 1.0 - exp(-dt * weich))
	_bild.position += _tempo * dt
	if Vector2(_tempo.x, _tempo.z).length() > 0.7:
		_bild.rotation.y = lerp_angle(_bild.rotation.y, atan2(-_tempo.x, -_tempo.z), 1.0 - exp(-dt * 2.5))
	_bild.rotation.x = lerpf(_bild.rotation.x, clampf(-_tempo.y * 0.04, -0.4, 0.4), 1.0 - exp(-dt * 2.0))

func _fliegen(dt: float) -> void:
	var t := uhr / FLUG_S
	var a := t * TAU * 0.9
	var ziel := _buehne() + DACH
	if t < 0.75:
		ziel = Vector3(sin(a) * 9.0, _buehne().y + lerpf(17.0, 10.0, t), cos(a) * 9.0)
	_schweben(ziel, dt, 2.4, 13.0)
	if uhr >= FLUG_S:
		_weiter(P.SITZT)
		_flattern(0.03)
		Klang.spiele("motte_gross_gurrt", _bild.position)
		welt.einblendung.emit("Die Große Motte", "Sie hat den Mond genommen. Sie findet ihn nur so schön.")

# ---------- Alle Lichter hoch ----------

func aufforderung() -> String:
	if phase == P.SITZT and uhr > 2.0:
		return "E halten: Licht hochhalten"
	if phase == P.TANZ:
		var t := clampi(roundi(absf(runde) / TAU * 100.0), 0, 100)
		return "Leuchte sie an und führe sie einmal im Kreis über die Wiese (E oder Mottenlampe).  %d %%" % t
	return ""

func benutzen(st: Steuerung) -> bool:
	return st.benutzen and phase in [P.SITZT, P.TANZ]

@rpc("any_peer", "call_local", "unreliable_ordered")
func leuchtet(wohin: Vector3) -> void:
	if wohin.is_finite():
		_halten[welt._absender()] = [NOCH_S, wohin]

func _ich_leuchte() -> void:
	var ich := welt.ich
	if ich and ich.im_nabel() and (ich.steuerung.benutzen or Mottenzug.leuchtet(ich)):
		_sende -= get_process_delta_time()
		if _sende <= 0.0:
			_sende = 0.1
			leuchtet.rpc(_platz().zug._lichtfleck(ich))

func _sitzen(dt: float) -> void:
	_schweben(_buehne() + DACH, dt, 3.0)
	_bild.rotation.y = lerp_angle(_bild.rotation.y, PI, 1.0 - exp(-dt * 2.0)) # sie sieht hinunter auf die Wiese
	_ich_leuchte()
	var halten := _halten.size()
	if uhr > VON_SELBST_S or _seit > MITMACHEN_S: # wer gerade nicht mitmacht, hält die anderen nicht auf
		halten = welt.spieler.size()
	_seit = _seit + dt if halten > 0 else maxf(0.0, _seit - dt)
	var viele := Festival.lichter(halten, welt.spieler.size(), _seit)
	var soll := clampf(viele / Festival.VIELE_LICHTER, 0.0, 1.0)
	_platz().licht_hoch = move_toward(_platz().licht_hoch, soll, dt * 0.3)
	_ton_uhr -= dt
	if halten > 0 and _ton_uhr <= 0.0 and _ton < 8:
		_ton_uhr = 0.6
		Klang.spiele_flach("licht_hoch_%d" % _ton)
		_ton += 1
	if Spiel.bin_gastgeber() and _platz().licht_hoch > 0.97 or Spiel.bin_gastgeber() and uhr > VON_SELBST_S * 2.0:
		_kommt.rpc()

@rpc("authority", "call_local", "reliable")
func _kommt() -> void:
	if phase != P.SITZT:
		return
	_weiter(P.TANZ)
	_flattern(0.17)
	runde = 0.0
	_ziel = _buehne() + Vector3(0, 6, 8)
	_winkel = _von_mitte(_bild.position)
	Klang.spiele("motte_gross_gurrt", _bild.position)
	Klang.spiele_flach("menge_ooh")
	welt.hinweis.emit("So viele Monde! Sie kommt herunter.")

func _von_mitte(p: Vector3) -> float:
	return atan2(p.x, p.z)

# ---------- Der Tanz ----------

func _tanzen(dt: float) -> void:
	_ich_leuchte()
	var boden := welt.gelaende.hoehe(clampf(_bild.position.x, -14, 14), clampf(_bild.position.z, -14, 14))
	if Spiel.bin_gastgeber():
		var z := _zahlen()
		if uhr > float(z["hilfe_nach_s"]) or welt.spieler.values().all(func(s: Spieler) -> bool: return not s.im_nabel()):
			var a := _winkel + 0.9 * (1.0 if runde >= 0.0 else -1.0) # jetzt führen die Reiter-Milben
			_ziel = Vector3(sin(a) * KREIS_M, 0, cos(a) * KREIS_M)
		elif not _halten.is_empty():
			var summe := Vector3.ZERO
			for h: Array in _halten.values():
				summe += h[1]
			_ziel = summe / _halten.size()
		_ziel.y = welt.gelaende.hoehe(clampf(_ziel.x, -14, 14), clampf(_ziel.z, -14, 14)) + 5.2
		var neu := _von_mitte(_bild.position)
		if Vector2(_bild.position.x, _bild.position.z).length() > 2.5:
			runde = Festival.runde(runde, _winkel, neu)
		_winkel = neu
		_staub -= dt
		if _staub <= 0.0:
			_staub = 0.12
			if Netz.verbunden:
				_stand.rpc(_ziel, runde)
		if absf(runde) >= TAU * 0.97 or uhr > float(z["hoechstens_s"]):
			_landet.rpc()
	_schweben(_ziel, dt, 2.2, TEMPO)
	_bild.position.y = maxf(_bild.position.y, boden + 3.4)
	if fmod(uhr, 0.3) < dt: # Silberstaub
		welt.effekte.zeigen("glitzer", _bild.position + Vector3(randf_range(-3, 3), -1.5, randf_range(-3, 3)), Color(0.85, 0.9, 1.0))
	_platz().licht_hoch = 1.0

@rpc("authority", "call_remote", "unreliable_ordered")
func _stand(ziel: Vector3, r: float) -> void:
	_ziel = ziel
	runde = r

@rpc("authority", "call_local", "reliable")
func _landet() -> void:
	if phase == P.TANZ:
		_weiter(P.LANDET)
		_platz().jubeln(3.0)
		welt.hinweis.emit("Eine ganze Runde! Sie faltet die Flügel und schiebt euch mit dem Kopf den Mond hin.")

func _landen(dt: float) -> void:
	_schweben(_buehne() + DAVOR, dt, 2.6, 9.0)
	if uhr >= LANDET_S:
		_weiter(P.MOND)
		_flattern(0.03)

# ---------- Licht! ----------

func _an_den_haken() -> void:
	_mond.visible = true
	_mond.position = _haken()

func _haken() -> Vector3:
	return (_platz()._buehne.find_child("Haken", true, false) as Node3D).global_position + Vector3.DOWN * 1.9

func _mond_haengen(dt: float) -> void:
	_schweben(_buehne() + DAVOR + Vector3(4.5, 0, 0) * smoothstep(0.0, 2.0, uhr), dt, 3.0, 5.0)
	_bild.rotation.y = lerp_angle(_bild.rotation.y, -0.5, 1.0 - exp(-dt * 2.0))
	var t := smoothstep(0.2, 2.6, uhr)
	_mond.position = (_buehne() + DAVOR + Vector3(0, -0.6, 0.5)).lerp(_haken(), t) + Vector3.UP * sin(t * PI) * 1.2
	if uhr >= 2.6 and uhr - dt < 2.6:
		Klang.spiele_flach("mond_haengt")
		Klang.spiele_flach("menge_jubel_gross")
		welt.takt.stumm = false
		welt.effekte.zeigen("konfetti", _haken())
		welt.effekte.zeigen("konfetti", _buehne() + Vector3(0, 5, 6))
		_platz().jubeln(12.0)
		Spiel.stand.rocko["mond"] = true
		welt.einblendung.emit("Licht!", "Der Mond hängt wieder. Die Große Motte bekommt ein Bändchen.")
	if uhr > 2.6:
		_platz().aus = maxf(0.0, _platz().aus - dt * 1.4)
		_platz().licht_hoch = maxf(0.0, _platz().licht_hoch - dt * 0.25)
	if uhr >= MOND_S:
		_weiter(P.SUMMEN)
		welt.takt.stumm = true
		Klang.spiele_flach("milben_summen_an")
		welt.hinweis.emit("Ruhe kehrt ein. Und dann, ganz leise, von unten: „La la la la, la la la la.“")

func _summen() -> void:
	Klang.schleife("ohrwurm_fern", smoothstep(0.0, 6.0, uhr))
	_platz().licht_hoch = 0.0
	if uhr > 5.0 and uhr - get_process_delta_time() <= 5.0:
		welt.hinweis.emit("Eine Milbe summt es nach. Dann zwei. Dann alle. Sie sehen sich entsetzt an und können nicht aufhören.")
	if uhr >= SUMMEN_S:
		_oeffnen()

# ---------- Die Wiese dreht sich ----------

func _oeffnen() -> void:
	_weiter(P.OFFEN)
	_auf = false
	_bauen()
	_bild.visible = true
	_flattern(0.12)
	Klang.spiele_flach("boden_schach", 0.6)

func _drehen(dt: float) -> void:
	Klang.schleife("ohrwurm_fern", 1.0)
	var schwung := smoothstep(0.0, DREHT_S, uhr)
	var ich := welt.ich
	_platz().drehen(dt * 0.9 * schwung)
	if fmod(uhr, 0.25) < dt and not _auf:
		var o := Vector3(ich.ort.x, welt.gelaende.hoehe(ich.ort.x, ich.ort.z), ich.ort.z)
		welt.fusselfeld.stossen(o, 6.0, Vector3(o.z, 0, -o.x).normalized() * 3.0 * schwung + Vector3.UP * 0.8)
	if ich.im_nabel() and ich.am_boden:
		ich.gier += dt * 0.5 * schwung
		ich.ort += Vector3(ich.ort.z, 0, -ich.ort.x) * dt * 0.5 * schwung
	if uhr >= DREHT_S and not _auf:
		_auf = true
		var sw := welt.schichtwelt
		welt.ich.wackeln(1.2)
		sw.decke.leeren()
		sw.brocken.abstuerzen()
		sw.masse.mulde(17.5, -sw.thema.tiefe - TIEF)
		sw.raum.tiefer(-sw.thema.tiefe - TIEF - 6.0)
		sw.bild.alles_neu()
		_platz().weg()
		welt.hinweis.emit("Haltet euch an den Beinen der Großen Motte fest! Sie trägt euch hinunter.")
	if _auf and ich.im_nabel(): # sie ist der Fallschirm
		ich.tempo.y = maxf(ich.tempo.y, -7.0)
	_schweben(ich.ort + Vector3.UP * 5.2 if ich.im_nabel() else Vector3(0, _buehne().y + 8.0, 0), dt, 6.0, 30.0)
	if uhr >= OFFEN_S:
		_durch()

func _durch() -> void:
	_weiter(P.WEG)
	welt.takt.stumm = false
	Klang.schleife("ohrwurm_fern", 0.0)
	if Spiel.bin_gastgeber():
		welt.durchbruch()
	if not Riese.geht_tiefer(Spiel.bal, 15): # Schicht 16 gibt es noch nicht: Rocko hustet alle wieder hinaus
		welt.einblendung.emit("La la la la …", "Hier unten beginnt bald die Höhle des Ohrwurms.")
		get_tree().create_timer(4.0, false).timeout.connect(_hinaus)

func _hinaus() -> void:
	_bild.visible = false
	if welt.ich.im_nabel() and welt.ich.ort.y < -welt.schichtwelt.thema.tiefe:
		Klang.spiele_flach("milben_husten", 0.5)
		welt.hinweis.emit("Rocko hustet. Alle fliegen wieder nach oben.")
		welt.ich.ort = Vector3(Gelaende.START.x, 0, Gelaende.START.y)
		welt.ich.ort.y = welt.gelaende.hoehe(welt.ich.ort.x, welt.ich.ort.z) + 7.0
		welt.ich.schleudern(Vector3(0, 2, 0))

## In einer späteren Runde hängt der Mond schon: Die Wiese dreht sich gleich auf.
func von_selbst() -> void:
	if phase == P.WARTET:
		_oeffnen()

func _exit_tree() -> void:
	for n: String in ["motte_gross_fliegt", "ohrwurm_fern"]:
		Klang.schleife(n, 0.0)
	if laeuft():
		welt.takt.stumm = false
