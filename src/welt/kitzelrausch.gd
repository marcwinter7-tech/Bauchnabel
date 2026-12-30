class_name Kitzelrausch
extends Node3D
## Bruno lacht: Der Bauch hüpft, alles Lose schwebt, der See spritzt in Fontänen, Geld zählt dreifach.
## Dazu die Kicherpunkte: drei glühende Stellen, die sich dreimal so schnell kitzeln lassen.

const HA_JE_ZUG := 5
const HA_S := 0.36                    # muss zum Klang bruno_lacht passen (werkzeuge/klang/kitzel.py)
const ZUG_S := 2.7
const SENDEN_S := 0.3
const PUNKTE := 3
const PUNKT_R := 1.35
const SCHWER_S := 22.0                # so lange hört man ihn danach schnaufen

var welt: Welt
var regel := Kitzel.new()
var schweben := 0.0                   # 0 bis 1
var _feder_s := 0.0                   # gestrichene Zeit seit dem letzten Schritt
var _punkt_s := 0.0
var _sende := 0.0
const BRAUT_PAUSE := 0.6              # Brautstrauß: So viel kürzer schnauft Bruno danach
var _puffer := Vector2.ZERO
var _t := -1.0                        # Zeit im Rausch, unter 0 = keiner
var _traum := 0.0                     # so lang ist der Rausch, den eine Torte ausgelöst hat. 0 = gekitzelt
var _hub := Feder.new(34.0, 4.5)
var _uhr := 0.0
var _punkte: Array[Node3D] = []
var _orte: Array[Vector3] = []
var _saat := -1
var _schicht := -1
var _schnauft := 0.0
var _fontaene := 0.0

func aufbauen() -> void:
	name = "Kitzelrausch"
	regel.aus_daten(Spiel.stand.kitzel)

func _anfall() -> Dictionary:
	return Urnest.zahlen(Spiel.bal)["lachanfall"]

## So lange kann noch ein Lachanfall daraus werden.
func fenster() -> float:
	return regel.fenster if not lacht() else 0.0

func zahlen() -> Dictionary:
	return Spiel.bal.roh["kitzelrausch"]

## Mit "Längeres Lachen" dauert es zehn Sekunden länger.
func dauer() -> float:
	if _traum > 0.0:
		return _traum
	return maxf(float(zahlen()["dauer_s"]), Spiel.wert("rausch_dauer_s")) * (2.0 if Andenken.hat(Spiel.stand, "brautstrauss") else 1.0)

## So nennen ihn die Einblendungen
func _wer() -> String:
	return "Rocko" if Riese.bei_rocko() else "Bruno"

func lacht() -> bool:
	return _t >= 0.0

func streichen(dt: float, punkt: int) -> void:
	if punkt >= 0:
		_puffer.y += dt
	else:
		_puffer.x += dt

func punkt_bei(p: Vector3) -> int:
	for k in _orte.size():
		if p.distance_to(_orte[k]) < PUNKT_R:
			return k
	return -1

func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	_uhr += dt
	if not Spiel.frei("kitzelrausch"):
		return
	_sende += dt
	if Spiel.bin_gastgeber():
		_feder_s += _puffer.x
		_punkt_s += _puffer.y
		_puffer = Vector2.ZERO
		regel.schritt(zahlen(), dt, _feder_s, _punkt_s, Spiel.muehlenwerk.schwung >= 0.99, 2.0 if Nachwirkung.hat(Spiel.stand, "kribbeln") else 1.0, welt.volk.chor.fuellt(), float(_anfall()["fenster_s"]) if Spiel.frei("lachanfall") else 0.0)
		_feder_s = 0.0
		_punkt_s = 0.0
		Spiel.stand.kitzel = regel.als_daten()
		if Netz.verbunden and _sende > SENDEN_S:
			_sende = 0.0
			_stand.rpc(regel.anzeige, regel.pause, regel.saat, regel.fenster)
	elif _sende > SENDEN_S:
		_sende = 0.0
		if _puffer != Vector2.ZERO:
			_gestrichen.rpc_id(1, _puffer.x, _puffer.y)
			_puffer = Vector2.ZERO
	_punkte_zeigen(dt)
	zugabe_uhr = maxf(0.0, zugabe_uhr - dt)
	if zugabe_uhr > 0.0 and welt.ich.steuerung.kitzeln_neu:
		_zugabe_rufen.rpc()
	elif welt.ich.steuerung.kitzeln_neu:
		if regel.voll(zahlen()):
			_ausloesen.rpc_id(1)
		elif regel.pause > 0.0 and not lacht():
			welt.hinweis.emit(_wer() + " ist noch außer Atem: %d Sekunden" % ceili(regel.pause))
	if _t >= 0.0:
		_lachen(dt)
	elif schweben > 0.0:
		schweben = move_toward(schweben, 0.0, dt * 1.4)
		_schweben_zeigen(dt)
	if _schnauft > 0.0:
		_schnauft -= dt
		welt.gelaende.atem_hub = 0.3 + 0.32 * minf(1.0, _schnauft / 6.0)
		welt.gelaende.atem_phase += dt * TAU / 5.0 * 0.9

@rpc("any_peer", "call_remote", "reliable")
func _gestrichen(feder: float, punkt: float) -> void:
	if Spiel.bin_gastgeber() and is_finite(feder) and is_finite(punkt):
		_feder_s += clampf(feder, 0.0, SENDEN_S * 2.0)
		_punkt_s += clampf(punkt, 0.0, SENDEN_S * 2.0) if Spiel.frei("kicherpunkte") else 0.0

@rpc("authority", "call_remote", "unreliable_ordered")
func _stand(anzeige: float, pause: float, saat: int, fenster_: float) -> void:
	regel.fenster = fenster_
	regel.anzeige = anzeige
	regel.pause = pause
	regel.saat = saat

## Nicht mitten in Nieser, Finger oder Durchbruch: dann bleibt die Anzeige voll.
func verhindert() -> bool:
	var sw := welt.schichtwelt
	return welt.anfall.laeuft or welt.nacht.laeuft() or Spiel.stand.unten_offen() or (sw != null and ((sw.finger and sw.finger.laeuft()) or (sw.regen and sw.regen.laeuft()) or (sw.stoepsel and sw.stoepsel.strudelt()) or (sw.orgel and sw.orgel.laeuft()) or (sw.schnitt and sw.schnitt.laeuft())))

@rpc("any_peer", "call_local", "reliable")
func _ausloesen() -> void:
	if Spiel.bin_gastgeber() and not verhindert() and regel.starten(zahlen(), Spiel.frei("kicherpunkte")):
		if Andenken.hat(Spiel.stand, "brautstrauss"): # zwei Räusche mehr je Runde
			regel.pause *= BRAUT_PAUSE
		_los.rpc(regel.pause, regel.saat, regel.doppelt)

@rpc("authority", "call_local", "reliable")
func _los(pause: float, saat: int, doppelt: bool) -> void:
	regel.doppelt = doppelt
	_traum = 0.0
	regel.fenster = 0.0
	regel.anzeige = 0.0
	regel.pause = pause
	regel.saat = saat
	_beginnen(doppelt)
	welt.einblendung.emit("Lachanfall!" if doppelt else _wer() + " lacht!", ("Er kann nicht mehr. Alles zählt %d-fach" if doppelt else "Alles schwebt und zählt %d-fach") % roundi(_geld_mal(doppelt)))

func _geld_mal(doppelt: bool) -> float:
	return float(zahlen()["geld_mal"]) * (float(_anfall()["staerke_mal"]) if doppelt else 1.0)

## Brunos Dank: Der Riese träumt von der Torte und lacht im Schlaf. Anzeige und Verschnaufpause bleiben, wie sie sind.
@rpc("authority", "call_local", "reliable")
func traeumen(lang: float) -> void:
	if lacht():
		return
	regel.doppelt = false
	_traum = lang
	_beginnen(false)
	welt.einblendung.emit(_wer() + " träumt von Torte!", "Er lacht im Schlaf. Alles zählt %d-fach" % roundi(_geld_mal(false)))

func _beginnen(doppelt: bool) -> void:
	_nochmal = false
	_ist_zugabe = false
	zugabe_uhr = 0.0
	_t = 0.0
	var z := zahlen()
	var mal := float(_anfall()["staerke_mal"]) if doppelt else 1.0
	Spiel.wunsch_setzen({"preis": float(z["geld_mal"]) * mal, "saugkraft": float(z["saug_mal"]) * mal}, dauer(), "Lachanfall! Alles zählt sechsfach, noch" if doppelt else _wer() + " lacht! Alles zählt dreifach, noch")
	_hicks = HICKS_S
	if not Riese.bei_rocko(): # Rocko lacht als Schleife, siehe _lachen
		Klang.spiele_flach("bruno_lacht", 1.12 if doppelt else 1.0)
	welt.gelacht.emit()
	welt._knurr_soll = 0.5
	welt.ich.wackeln(1.0)
	for p in _punkte:
		(p.get_meta("ap") as AnimationPlayer).play("kichern")

var _nochmal := false                 # Lachgas wirkt einmal je Rausch

## Lachgas: Wer im Rausch Gas zündet, lässt ihn von vorn beginnen.
@rpc("authority", "call_local", "reliable")
func nochmal() -> void:
	if _nochmal or not lacht():
		return
	_nochmal = true
	_t = 0.0
	Spiel.wunsch_verlaengern(_wer() + " lacht!", dauer())
	Klang.lachgas = true
	Klang.spiele_flach("bruno_lacht")
	welt.einblendung.emit("Lachgas!", "Der Kitzelrausch beginnt von vorn")
	welt.ich.wackeln(1.2)

# ---------- Zugabe: Am Ende rufen alle, und manchmal lacht er noch einmal los ----------

var zugabe_uhr := 0.0                 # so lange leuchtet die Taste noch
var zugabe_erbeten := false
var _ist_zugabe := false              # eine Zugabe löst keine zweite aus

func _lang() -> float:
	return dauer() * (float(Boxengraben.zahlen(Spiel.bal)["zugabe"]["dauer_mal"]) if _ist_zugabe else 1.0)

@rpc("any_peer", "call_local", "reliable")
func _zugabe_rufen() -> void:
	if zugabe_erbeten or not Spiel.frei("zugabe"):
		return
	zugabe_erbeten = true
	zugabe_uhr = 0.0
	Klang.spiele_flach("zugabe")
	Klang.spiele_flach("milben_zugabe")
	welt.einblendung.emit("ZUGABE!", "Alle Milben rufen mit")
	if Spiel.bin_gastgeber():
		var ja := randf() < float(Boxengraben.zahlen(Spiel.bal)["zugabe"]["chance"])
		await get_tree().create_timer(1.7, false).timeout
		if not lacht() and not verhindert():
			_zugabe_antwort.rpc(ja)

@rpc("authority", "call_local", "reliable")
func _zugabe_antwort(ja: bool) -> void:
	if lacht(): # ein neuer Rausch geht vor
		return
	if not ja:
		Klang.spiele_flach("rocko_nee" if Riese.bei_rocko() else "bruno_erschoepft")
		welt.hinweis.emit("„... nee ...“")
		return
	_ist_zugabe = true
	_nochmal = true
	_t = 0.0
	_schnauft = 0.0
	Klang.spiele_flach("rocko_nochmal" if Riese.bei_rocko() else "bruno_lacht")
	var z := zahlen()
	Spiel.wunsch_setzen({"preis": float(z["geld_mal"]), "saugkraft": float(z["saug_mal"])}, _lang(), _wer() + " lacht! Alles zählt dreifach, noch")
	welt.gelacht.emit()
	welt.einblendung.emit("Zugabe!", "%s lacht noch einmal los" % _wer())
	welt.ich.wackeln(1.0)

## Beim Lachanfall bekommt er Schluckauf: Ein Hicks, und der ganze Bauch springt.
const HICKS_S := 3.4
var _hicks := 0.0

func _hicksen(dt: float) -> void:
	_hicks -= dt
	if _hicks > 0.0 or _t > dauer() - 1.2:
		return
	_hicks = HICKS_S * randf_range(0.75, 1.15)
	Klang.spiele_flach("bruno_ha%d" % (1 + randi() % 3), 1.6, 1.2)
	_hub.stoss(Vector3(0, 7.0, 0))
	var ich := welt.ich
	ich.kopfstoss(Vector3(0, 2.4, 0))
	ich.wackeln(0.8)
	if ich.am_boden and not ich.gebunden and not ich.sitzt and not ich.schlitten.an:
		ich.schleudern(ich.tempo + Vector3.UP * 8.5)
		ich.geschleudert = false
	if welt.schichtwelt:
		var feld := welt.fusselfeld
		for i in feld.im_kegel(ich.ort, Vector3.UP, 9.0, -1.0): # alles Lose hopst mit
			if feld._z[i] != Fusselfeld.Z.DECKE:
				feld.zupfen(i, Vector3(randf_range(-1, 1), randf_range(3.0, 6.0), randf_range(-1, 1)))

func _lachen(dt: float) -> void:
	if regel.doppelt:
		_hicksen(dt)
	var vorher := _t
	_t += dt
	var lang := _lang()
	_schunkeln(dt)
	schweben = minf(1.0, schweben + dt * 1.2) if _t < lang - 0.8 else maxf(0.0, schweben - dt * 1.3)
	welt._knurr_soll = 0.5 if _t < lang - 1.0 else 0.0
	if Riese.bei_rocko():
		Klang.schleife("rocko_lacht", schweben)
	# Jedes "Ha" ist ein Stoß in den Bauch
	var takt := fmod(_t, ZUG_S)
	if _t < lang - 1.0 and takt < HA_JE_ZUG * HA_S and int(fmod(vorher, ZUG_S) / HA_S) != int(takt / HA_S) or vorher == 0.0:
		_hub.stoss(Vector3(0, 3.4, 0))
		var ich := welt.ich
		ich.kopfstoss(Vector3(randf_range(-0.6, 0.6), 1.5, 0))
		ich.wackeln(0.42)
		if ich.am_boden and not ich.gebunden and not ich.sitzt and int(takt / HA_S) == 0: # der erste Lacher wirft einen hoch
			ich.schleudern(ich.tempo + Vector3.UP * 5.6)
			ich.geschleudert = false
		for k in 3:
			var a := randf() * TAU
			var o := ich.ort + Vector3(sin(a), 0, cos(a)) * randf_range(3.0, 11.0)
			if welt.schichtwelt == null or Masse.liegt_drin(o.x, o.z):
				o.y = welt.gelaende.hoehe(o.x, o.z) + 0.3
				welt.effekte.zeigen("schlammspritzer" if welt.schichtwelt and welt.schichtwelt.see else "staub", o)
	var see := welt.schichtwelt.see if welt.schichtwelt else null
	if see:
		see.beben = schweben
		_fontaene -= dt
		if _fontaene <= 0.0:
			_fontaene = 0.55
			var a := randf() * TAU
			var r := randf_range(4.0, 15.0)
			_fontaene_los(Vector3(sin(a) * r, see.masse.spiegel, cos(a) * r), see)
	_schweben_zeigen(dt)
	if _t >= lang:
		_t = -1.0
		Klang.lachgas = false
		if Spiel.frei("zugabe") and not _ist_zugabe:
			zugabe_uhr = float(Boxengraben.zahlen(Spiel.bal)["zugabe"]["knopf_s"])
			zugabe_erbeten = false
		welt._knurr_soll = 0.0
		_schnauft = SCHWER_S
		if welt.schichtwelt and welt.schichtwelt.kathedrale:
			welt.schichtwelt.kathedrale.weinen()
		welt.ich.schunkeln = 0.0
		Klang.schleife("schunkeln", 0.0)
		Klang.schleife("rocko_lacht", 0.0)
		Klang.spiele_flach("rocko_schnarcht" if Riese.bei_rocko() else "bruno_erschoepft")
		if _traum <= 0.0:
			welt.hinweis.emit("%s schnappt nach Luft. In %d Minuten ist er wieder kitzlig." % ["Rocko" if Riese.bei_rocko() else "Bruno", roundi(regel.pause / 60.0)])
		if see:
			see.beben = 0.0

## Schunkelkitzel: Der Bauch schaukelt im Takt, alles Lose schwappt zum Trichter, die Hälfte der eigenen Leistung fällt dazu hinein.
var _schunkel_menge := 0.0
var _schunkel_seite := 0

func _schunkeln(dt: float) -> void:
	var sw := welt.schichtwelt
	if sw == null or not Spiel.frei("schunkeln") or Spiel.stand.unten_offen():
		return
	var schlag := Klang.takt.schlag() if Klang.takt.laeuft() else _t * 1.6
	var an := smoothstep(0.0, 1.5, _t) * (1.0 - smoothstep(_lang() - 1.5, _lang(), _t))
	welt.ich.schunkeln = deg_to_rad(Glitzermoor.neigung(Spiel.bal, schlag, not Einstellungen.hole("wackeln"))) * an if welt.ich.im_nabel() else 0.0
	Klang.schleife("schunkeln", 0.6 * an if welt.ich.im_nabel() else 0.0)
	if int(floorf(schlag)) != _schunkel_seite:
		_schunkel_seite = int(floorf(schlag))
		for k in range(1, welt.fusselfeld.trichter.size()):
			var o := welt.fusselfeld.trichter[k]
			var von := o + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 5.0
			welt.fusselfeld.stossen(von, 5.0, (o - von) * 0.8 + Vector3.UP * 4.0)
			sw.trichter.getroffen(k - 1, 40.0)
			welt.effekte.zeigen("glitzer", o)
	if not Spiel.bin_gastgeber():
		return
	var l := Spiel.eigene_leistung()
	_schunkel_menge += dt
	if _schunkel_menge >= 0.5 and l[0] > 0.0:
		var menge := Glitzermoor.schunkel_menge(Spiel.bal, l[0], _schunkel_menge)
		Spiel.helfer_buchen(menge, menge * l[1] / l[0], Spiel.stand.schicht_nr)
		_schunkel_menge = 0.0

# ---------- Glitzerpresse ----------

const LADUNG_S := 8.0                 # so viele Sekunden liegen mindestens zwischen zwei Ladungen eines Spielers
var _ladung: Dictionary = {}          # Spieler -> Spielzeit

## Ein gepresstes Stück ist in der Mühle angekommen: Konfetti! Je Ladung zählt nur das erste.
func gepresst(ort: Vector3) -> void:
	if Spiel.frei("glitzerpresse") and Spiel.stand.spielzeit - float(_ladung.get(0, -99.0)) > LADUNG_S:
		_ladung[0] = Spiel.stand.spielzeit
		_konfetti.rpc(ort)

@rpc("any_peer", "call_local", "reliable")
func _konfetti(ort: Vector3) -> void:
	if not ort.is_finite():
		return
	Klang.spiele("konfetti", ort)
	for k in 3:
		welt.effekte.zeigen("glitzer", ort + Vector3.UP * (0.5 + k * 1.1))
	var wer := welt._absender()
	if Spiel.bin_gastgeber() and Spiel.frei("glitzerpresse") and Spiel.stand.spielzeit - float(_ladung.get(wer, -99.0)) > LADUNG_S * 0.8:
		_ladung[wer] = Spiel.stand.spielzeit
		regel.dazu(zahlen(), float(Glitzermoor.zahlen(Spiel.bal)["presse"]["kitzel_je_ladung"]))

func _fontaene_los(o: Vector3, see: Schlammsee) -> void:
	if see.masse.im_schlamm(o.x, o.z):
		welt.effekte.zeigen("fontaene", o)
		Klang.spiele("schlamm_eintauchen", o, 0.7, 0.8)

func _schweben_zeigen(dt: float) -> void:
	_hub.ziel = Vector3.UP * schweben
	welt.fusselfeld.schweben(maxf(0.0, _hub.schritt(dt).y) if schweben > 0.0 else 0.0, _uhr)

@rpc("any_peer", "call_local", "unreliable")
func _kichert(p: Vector3) -> void:
	Klang.spiele("bruno_kichert", p, 0.95 + 0.0015 * regel.anzeige)
	welt.ich.wackeln(0.16)
	var k := punkt_bei(p)
	if k >= 0:
		(_punkte[k].get_meta("ap") as AnimationPlayer).stop()
		(_punkte[k].get_meta("ap") as AnimationPlayer).play("kichern")

func kichern(p: Vector3) -> void:
	_kichert.rpc(p)

# ---------- Kicherpunkte ----------

func _punkte_zeigen(dt: float) -> void:
	if not Spiel.frei("kicherpunkte") or Spiel.stand.unten_offen():
		return
	if _punkte.is_empty():
		for k in PUNKTE:
			var n := Modelle.laden("kicherpunkt")
			var ap := n.find_child("AnimationPlayer", true, false) as AnimationPlayer
			ap.get_animation("ruhe").loop_mode = Animation.LOOP_LINEAR
			n.set_meta("ap", ap)
			var l := OmniLight3D.new()
			l.light_color = Color("ff8f70")
			l.omni_range = 6.0
			l.position.y = 1.7
			n.add_child(l)
			n.set_meta("licht", l)
			add_child(n)
			_punkte.append(n)
			_orte.append(Vector3.INF)
	if _saat != regel.saat or _schicht != Spiel.stand.schicht_nr:
		_saat = regel.saat
		_schicht = Spiel.stand.schicht_nr
		_verteilen()
	var wach := regel.pause <= 0.0 and _t < 0.0
	for k in PUNKTE:
		var n := _punkte[k]
		var ap := n.get_meta("ap") as AnimationPlayer
		if not ap.is_playing():
			ap.play("ruhe")
		if welt.schichtwelt: # der Boden sinkt, die Punkte bleiben in Greifhöhe
			var o := _orte[k]
			var soll := _greifhoehe(o)
			_orte[k].y = lerpf(o.y, soll, 1.0 - exp(-dt * 0.8))
		n.position = _orte[k] + Vector3.UP * welt.gelaende.versatz(_orte[k].x, _orte[k].z)
		var l := n.get_meta("licht") as OmniLight3D
		l.light_energy = lerpf(l.light_energy, (0.55 + 0.3 * sin(_uhr * 3.0 + k)) if wach else 0.05, minf(1.0, dt * 3.0))

func _greifhoehe(o: Vector3) -> float:
	return welt.gelaende.hoehe(o.x * 0.9, o.z * 0.9) + 1.7

func _verteilen() -> void:
	var z := RandomNumberGenerator.new()
	z.seed = regel.saat * 977 + _schicht
	var ab := z.randf() * TAU
	for k in PUNKTE:
		if welt.schichtwelt:
			var a := ab + (k + z.randf_range(-0.25, 0.25)) * TAU / PUNKTE
			if welt.schichtwelt.thema.boxen: # hinter Bühne und Boxen kommt man schlecht heran, vorn und oben an der Rampe schon
				a = deg_to_rad([-37.0, -11.0, 15.0][k] + z.randf_range(-4.0, 4.0))
			if welt.gelaende.stadt: # an der untersten Stufe, neben Treppen und Trichter
				for versuch in 12:
					var frei := welt.schichtwelt.stadt.wand_frei(a)
					if frei:
						break
					a += 0.17
			var p := Vector3(sin(a), 0, cos(a)) * ((Gelaende.WAND if not welt.gelaende.stadt else 9.45) - 0.1)
			p.y = _greifhoehe(p)
			_orte[k] = p
			var innen := Vector3(-sin(a), 0, -cos(a))
			_punkte[k].basis = Basis(Vector3.UP.cross(innen).normalized(), innen, Vector3.UP.cross(innen).normalized().cross(innen))
		else:
			var p := Vector3.ZERO
			for versuch in 20:
				var w := z.randf_range(-0.9, 0.9)
				var r := z.randf_range(Gelaende.INNEN + 4.0, Gelaende.AUSSEN - 4.0)
				p = Vector3(sin(w) * r, 0, cos(w) * r)
				if welt.gelaende.auf_spielflaeche(p.x, p.z, 2.0) and welt.hindernisse_weg(p, 1.6).distance_to(p) < 0.01 and welt.haarfeld.dichte(p) < 3:
					break
			p.y = welt.gelaende.hoehe(p.x, p.z)
			_orte[k] = p
			_punkte[k].basis = Basis(Quaternion(Vector3.UP, welt.gelaende.normale(p.x, p.z)))
		_punkte[k].visible = true

func _exit_tree() -> void:
	Klang.lachgas = false
