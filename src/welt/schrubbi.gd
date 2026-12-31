class_name Schrubbi
extends Node3D
## Schrubbi und Schrubbine: Blechdosen mit einem Auge, die neben euch her putzen. Der Gastgeber rechnet, wohin sie laufen,
## alle anderen sehen nur Ort und Zustand. Das Geld folgt allein aus Helfer.rate(), nie aus der Bewegung.

const SENDEN_S := 0.1
const SAUG_WEITE := 3.4
const PUTZT_S := 2.6
const NAH := 2.6
const WETTRENNEN_S := 260.0
const RENNSTRECKE := 13.0
const SPRUCH_S := 40.0
const STAPEL_S := 60.0                # so viel Arbeit trägt einer höchstens mit sich herum

enum Z { SUCHT, PUTZT, BRINGT, GIBT, FREUT, KIPPT, LIEGT, STEHT_AUF, GENIESST, WARTET, RENNT, STRUDEL, SCHNUEFFELT, ZEIGT }

const TANZ := {Z.PUTZT: "saugen", Z.GIBT: "abgeben", Z.FREUT: "freuen", Z.KIPPT: "umkippen", Z.LIEGT: "umgekippt", Z.STEHT_AUF: "aufstehen", Z.GENIESST: "streicheln", Z.STRUDEL: "umgekippt", Z.SCHNUEFFELT: "schnueffeln"}

const SPRUECHE := ["Blubb. Eklig. Schön.", "Das war MEIN Batzen.", "Ich hatte mal einen Deckel.", "Hier war ich schon. Glaube ich.", "Früher waren Erbsen in mir.",
	"Bürste links. Bürste rechts. Bürste hinten.", "Mein Auge tränt. Das ist Öl.", "Wer hat hier so rumgekrümelt?", "Ordnung ist das halbe Blech.", "Nicht drängeln, Fusseln!",
	"Ich summe nicht. Das ist der Motor.", "Haltbar bis: siehe Deckel.", "Bruno hat gezuckt. Ich auch.", "Noch acht Milliarden, dann Pause.", "Ich rieche Käse. Ich habe keine Nase."]
const SPRUECHE_SIE := ["Fertig. Nächster.", "Die Schleife bleibt sauber.", "Schrubbi hat etwas übersehen.", "Ich bremse nicht. Ich glänze.", "Aus dem Weg, Klümpchen!",
	"Früher war ich Pfirsiche.", "Das nennt der gebürstet?", "Schneller ist auch gründlich.", "Ich zähle mit. Ich führe.", "Schöner Nabel. Schlecht gepflegt."]
const SAGT := {"kippt": ["Hilfe! Die Decke ist unten!", "Ich mache Pause. Unfreiwillig."], "danke": ["Danke! Jetzt aber schnell!", "Du hast was gut bei mir!"],
	"genug": ["Dann eben allein. Hmpf.", "Geschafft. Hat keiner gesehen."], "kraulen": ["Ooooh. Da. Genau da.", "Mehr. Bitte. Mehr.", "Ich schnurre nicht."],
	"kiste": ["Guck mal! Eine Kiste! Meine Kiste!", "Ich habe eine Nase. Sie ist aus Papier.", "Schnüffel. Schnüffel. GOLD!"],
	"sieg": ["ERSTER!", "Und das mit drei Beinen!"], "verloren": ["Ich hatte Gegenwind.", "Ich wollte nur nett sein."]}

class Robo:
	var nr := 0
	var ort := Vector3.INF
	var gier := 0.0
	var zustand := Z.SUCHT
	var uhr := 0.0
	var ziel := Vector3.ZERO
	var schub := 0.0                  # Sekunden doppeltes Tempo
	var kippt_in := 120.0
	var fussel := 0.0                 # Arbeit, die noch nicht abgegeben ist
	var gefressen := 0.0              # davon schon als sichtbare Teile verschwunden, in Fusseln
	var stueck := 0
	var takt := 0.0
	var renntempo := 1.0
	var jubel := 0.0
	var kratzt_in := 5.0              # Eiskratzer: bis zum nächsten Klumpen
	var klumpen := -1
	var schnueffelt_in := 45.0        # Spürnase: bis zur nächsten Kiste
	var traegt := false
	var kiste: Node3D
	# nur Bild
	var bild: Node3D
	var ap: AnimationPlayer
	var mund: Node3D
	var licht: OmniLight3D
	var zettel: Zettel
	var soll := Vector3.INF
	var soll_gier := 0.0
	var gezeigt := -1
	var spruch_in := 6.0
	var letzter := -1
	var wippt := Feder.new(120.0, 9.0)
	var ansicht := Vector3.INF
	var schaut := INF                 # wohin er zu sehen schaut: dreht sich weich nach und legt sich in die Kurve
	var neigt := 0.0

var welt: Welt
var liste: Array[Robo] = []
var seile: Dictionary = {}            # Nummer -> [wo er am Seil zieht, wohin er schaut]
var _sende := 0.0
var _schicht := -1
var _rennen_in := 90.0
var _rennt := false
var _start_uhr := 0.0

func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	var anzahl := int(Spiel.wert("roboter")) if Spiel.laeuft else 0
	while liste.size() < mini(anzahl, 2):
		_dazu()
	if liste.is_empty():
		return
	if anzahl == 0:
		_alle_weg()
		return
	if _schicht != Spiel.stand.schicht_nr or (welt.schichtwelt != null) != (_schicht >= 2):
		_schicht = Spiel.stand.schicht_nr if welt.schichtwelt or Spiel.stand.schicht_nr < 2 else -1
		_rennt = false
		for r in liste:
			_hinstellen(r)
	if Spiel.bin_gastgeber():
		_rennen_planen(dt)
		for r in liste:
			_rechnen(r, dt)
		_sende += dt
		if Netz.verbunden and _sende > SENDEN_S:
			_sende = 0.0
			for r in liste:
				_lage.rpc(r.nr, r.ort, r.gier, r.zustand, r.schub > 0.0, r.traegt)
	var laut := 0.0
	for r in liste:
		_zeigen(r, dt)
		if r.zustand in [Z.PUTZT, Z.SUCHT, Z.BRINGT, Z.RENNT]:
			laut = maxf(laut, clampf(1.0 - r.ort.distance_to(welt.ich.ort) / 14.0, 0.0, 1.0) * (1.0 if r.zustand == Z.PUTZT else 0.45))
	Klang.schleife("buersten", laut * laut, 1.0)

func _dazu() -> void:
	var r := Robo.new()
	r.nr = liste.size()
	r.kippt_in = float(_zahlen()["klemmt_alle_s"]) * (0.6 + 0.35 * r.nr)
	r.bild = Modelle.laden("schrubbi")
	add_child(r.bild)
	for n in r.bild.find_children("kauf_*", "", true, false):
		(n as Node3D).visible = Kaeufe.stufe(Spiel.stand, n.name.trim_prefix("kauf_")) > 0
	(r.bild.find_child("Schleife", true, false) as Node3D).visible = r.nr == 1
	if r.nr == 1:
		_umfaerben(r.bild)
	r.ap = r.bild.find_child("AnimationPlayer", true, false)
	for a: String in ["ruhe", "laufen", "schwimmen", "saugen", "umgekippt", "reden"]:
		r.ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	r.kiste = r.bild.find_child("Kiste", true, false)
	r.mund = r.bild.find_child("Muendung", true, false)
	r.licht = OmniLight3D.new()
	r.licht.light_color = Color("ffb455")
	r.licht.omni_range = 4.5
	r.licht.light_energy = 1.3
	r.licht.position = Vector3(0, 0.5, -0.8)
	r.bild.add_child(r.licht)
	r.zettel = Zettel.new()
	add_child(r.zettel)
	liste.append(r)
	_hinstellen(r)
	Klang.spiele("schrubbi_freut", r.ort)
	welt.effekte.zeigen("funken", r.ort + Vector3.UP)

static func _umfaerben(n: Node3D) -> void:
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			if m.get_surface_override_material(i) == Look.stoff("SchrubbiDose"):
				m.set_surface_override_material(i, Look.stoff("SchrubbineDose"))

func _alle_weg() -> void: # nach einem Nieser ist er erst wieder da, wenn man ihn zurückkauft
	for r in liste:
		r.bild.queue_free()
		r.zettel.queue_free()
		welt.fusselfeld.muendungen.erase(-1 - r.nr)
	liste.clear()
	Klang.schleife("buersten", 0.0)

func _zahlen() -> Dictionary:
	return Schlamm.zahlen(Spiel.bal)["schrubbi"]

# ---------- Wo er hinkann ----------

func _im_nabel() -> bool:
	return welt.schichtwelt != null

func _trichter() -> Vector3:
	return welt.fusselfeld.trichter[1 if _im_nabel() and welt.fusselfeld.trichter.size() > 1 else 0]

func _hoehe(x: float, z: float) -> float:
	var h := welt.gelaende.hoehe(x, z)
	if _im_nabel() and welt.schichtwelt.see and welt.schichtwelt.see.masse.im_schlamm(x, z):
		h -= 0.4
	return h

func _schwimmt(p: Vector3) -> bool:
	return _im_nabel() and welt.schichtwelt.see != null and welt.schichtwelt.see.masse.im_schlamm(p.x, p.z)

func _erlaubt(p: Vector3) -> Vector3:
	if _im_nabel():
		var v := Vector2(p.x, p.z).limit_length(Masse.rand - 1.2)
		p = Vector3(v.x, p.y, v.y)
	else:
		p = welt.gelaende.begrenzen(p, 1.5)
	return welt.hindernisse_weg(p, 0.5)

func _hinstellen(r: Robo) -> void:
	var t := _trichter()
	var p := _erlaubt(Vector3(t.x, 0, t.z) + Vector3(-3.0 + 1.6 * r.nr, 0, 3.2))
	r.ort = Vector3(p.x, _hoehe(p.x, p.z), p.z)
	r.ansicht = r.ort
	r.soll = r.ort
	_wechsel(r, Z.SUCHT)

func _wechsel(r: Robo, z: Z) -> void:
	r.zustand = z
	r.uhr = 0.0
	r.takt = 0.0
	if z == Z.SUCHT:
		_ziel_suchen(r)
	elif z == Z.BRINGT:
		r.ziel = _trichter()

## Er putzt gern in eurer Nähe, aber nicht vor euren Füßen.
func _ziel_suchen(r: Robo) -> void:
	r.stueck = 0
	r.klumpen = _klumpen_suchen(r)
	if r.klumpen >= 0:
		return
	var beste := -INF
	r.ziel = r.ort
	for k in 10:
		var p := Vector3.ZERO
		if _im_nabel():
			var a := randf() * TAU
			var q := (Masse.rand - 2.5) * sqrt(randf())
			p = Vector3(sin(a) * q, 0, cos(a) * q)
		else:
			var i := randi() % maxi(1, welt.nester.liste.size())
			p = (welt.nester.ort(i) if not welt.nester.liste.is_empty() else welt.muehle.ruhe) + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5))
		p = _erlaubt(p)
		p.y = _hoehe(p.x, p.z)
		var teile := welt.fusselfeld.im_kegel(p + Vector3.UP * 0.4, Vector3.UP, SAUG_WEITE, -1.0).size()
		var zu_mir := absf(Vector2(p.x - welt.ich.ort.x, p.z - welt.ich.ort.z).length() - 7.0)
		var punkte := minf(teile, 12.0) - zu_mir * 0.35 - p.distance_to(r.ort) * 0.15 - absf(p.y - r.ort.y) * 0.4
		if punkte > beste:
			beste = punkte
			r.ziel = p

## Mit dem Eiskratzer geht er an Klumpen, die am Boden liegen: anfrieren, kratzen, ein Stück fällt ab.
func _klumpen_suchen(r: Robo) -> int:
	var kl := welt.schichtwelt.brocken as Klumpen if welt.schichtwelt else null
	if kl == null or r.kratzt_in > 0.0 or not Spiel.frei("roboter_loesen"):
		return -1
	var beste := 16.0
	var k := -1
	for i in kl.liste.size():
		var b := kl.liste[i]
		if b.rest > 0.0 and b.hart <= 0.0 and b.wo in [Klumpen.BODEN, Klumpen.GEFALLEN] and kl.ort(i).distance_to(r.ort) < beste:
			beste = kl.ort(i).distance_to(r.ort)
			k = i
	if k >= 0:
		var o := kl.ort(k)
		r.ziel = o + (r.ort - o).normalized() * (kl.groesse(kl.liste[k]) + 0.9)
	return k

@rpc("authority", "call_local", "reliable")
func _kratzen(nr: int, k: int) -> void:
	var kl := welt.schichtwelt.brocken as Klumpen if welt.schichtwelt else null
	if kl == null or nr >= liste.size() or k < 0 or k >= kl.liste.size():
		return
	var o := kl.ort(k)
	Klang.spiele("frost_start", liste[nr].ort, 1.5, 0.6)
	for i in 3:
		await get_tree().create_timer(0.45, false).timeout
		if not is_instance_valid(kl) or not kl.is_inside_tree():
			return
		Klang.spiele("splitter", o, randf_range(1.5, 1.8), 0.3)
		welt.effekte.zeigen("eisstaub", o + (liste[nr].ort - o).normalized() * kl.groesse(kl.liste[k]) if nr < liste.size() else o)
	if Spiel.bin_gastgeber() and kl.liste[k].rest > 0.0:
		kl._arbeit_dazu(k, float(Kaugummi.zahlen(Spiel.bal)["eiskratzer"]["arbeit_anteil"]), liste[nr].ort if nr < liste.size() else o)

# ---------- Gastgeber: was er tut ----------

func _rechnen(r: Robo, dt: float) -> void:
	r.uhr += dt
	r.schub = maxf(0.0, r.schub - dt)
	r.jubel = maxf(0.0, r.jubel - dt)
	r.kratzt_in -= dt
	var arbeitet := not Spiel.stand.unten_offen() and not welt.anfall.laeuft
	if arbeitet:
		var je_s := Milben.roboteranteil(Spiel.bal, Spiel.werte(), Spiel.stand.milben, welt.spieler.size()) / liste.size() * (float(_zahlen()["schubs_tempo_mal"]) if r.schub > 0.0 else 1.0)
		r.fussel = minf(r.fussel + je_s * dt, je_s * STAPEL_S)
	if welt.schichtwelt and welt.schichtwelt.stoepsel and welt.schichtwelt.stoepsel.strudelt():
		_kreiseln(r, dt)
		return
	if seile.has(r.nr) and not r.zustand in [Z.KIPPT, Z.LIEGT]: # Hau ruck: Er hilft an einem freien Seil
		if _gehe(r, seile[r.nr][0], dt, 0.5, 2.2):
			_drehen(r, seile[r.nr][1] - r.ort, dt)
			r.jubel = 0.2
		r.uhr = 0.0
		return
	r.kippt_in -= dt
	if r.kippt_in <= 0.0 and r.zustand in [Z.SUCHT, Z.BRINGT] and not _rennt:
		r.kippt_in = float(_zahlen()["klemmt_alle_s"]) * randf_range(0.85, 1.2)
		_wechsel(r, Z.KIPPT)
		_sag.rpc(r.nr, "kippt", randi())
	r.schnueffelt_in -= dt
	if r.nr == 0 and r.schnueffelt_in <= 0.0 and r.zustand == Z.SUCHT and not _rennt and _im_nabel() and arbeitet and Spiel.frei("roboter_funde"):
		r.schnueffelt_in = float(Fundgrube.zahlen(Spiel.bal)["spuernase"]["alle_s"])
		_wechsel(r, Z.SCHNUEFFELT)
	match r.zustand:
		Z.SCHNUEFFELT:
			r.gier += sin(r.uhr * 3.0) * dt * 1.2
			if r.uhr > 1.7:
				r.traegt = true
				_wechsel(r, Z.ZEIGT)
				_gefunden.rpc(r.nr, randi())
		Z.ZEIGT: # erst zeigt er sie dem Nächsten, dann bringt er sie weg
			if _gehe(r, _naechster(r.ort), dt, 2.4, 1.5) or r.uhr > 7.0:
				r.jubel += dt * 2.0
				_drehen(r, _naechster(r.ort) - r.ort, dt)
				if r.jubel > 1.4 or r.uhr > 7.0:
					_wechsel(r, Z.BRINGT)
		Z.SUCHT:
			if _gehe(r, r.ziel, dt, 0.6) or r.uhr > 9.0:
				if r.klumpen >= 0:
					_kratzen.rpc(r.nr, r.klumpen)
					r.kratzt_in = float(Kaugummi.zahlen(Spiel.bal)["eiskratzer"]["alle_s"])
				_wechsel(r, Z.PUTZT)
		Z.PUTZT:
			_putzen(r, dt)
			if r.uhr > PUTZT_S or r.stueck >= int(_zahlen()["paket_flocken"]):
				_wechsel(r, Z.BRINGT)
		Z.BRINGT:
			if _gehe(r, r.ziel, dt, 3.0) or r.uhr > 14.0:
				_wechsel(r, Z.GIBT)
				_abgeben.rpc(r.nr, randi())
		Z.GIBT:
			_drehen(r, _trichter() - r.ort, dt)
			if r.uhr > 0.6:
				_gutschreiben(r)
				if r.traegt:
					r.traegt = false
					Spiel.fund_auszahlen(Fundstuecke.wert(), welt.schichtwelt.funde.art_ziehen() if welt.schichtwelt else "hemdknopf")
				_wechsel(r, Z.FREUT if randf() < 0.3 else Z.SUCHT)
		Z.FREUT, Z.STEHT_AUF, Z.GENIESST:
			if r.uhr > {Z.FREUT: 1.0, Z.STEHT_AUF: 0.8, Z.GENIESST: 1.6}[r.zustand]:
				_wechsel(r, Z.SUCHT)
		Z.KIPPT:
			if r.uhr > 0.8:
				_wechsel(r, Z.LIEGT)
		Z.LIEGT:
			if r.uhr > float(_zahlen()["klemmt_hoechstens_s"]):
				_wechsel(r, Z.STEHT_AUF)
				_sag.rpc(r.nr, "genug", randi())
		Z.WARTET:
			if not _rennt:
				_wechsel(r, Z.SUCHT)
			elif _gehe(r, r.ziel, dt, 0.5):
				_drehen(r, _trichter() - r.ort, dt)
		Z.RENNT:
			if _gehe(r, _trichter(), dt, 3.0, r.renntempo * (1.35 if r.jubel > 0.0 else 1.0)):
				_im_ziel(r)
		Z.STRUDEL:
			_wechsel(r, Z.SUCHT)

func _naechster(o: Vector3) -> Vector3:
	var best := welt.ich.ort
	for s: Spieler in welt.spieler.values():
		if s.ort.distance_to(o) < best.distance_to(o):
			best = s.ort
	return best

@rpc("authority", "call_local", "reliable")
func _gefunden(nr: int, saat: int) -> void:
	if nr >= liste.size():
		return
	var r := liste[nr]
	Klang.spiele("fund", r.ort)
	welt.effekte.zeigen("funken", r.ort + Vector3.UP)
	r.wippt.stoss(Vector3(0, 5.0, 0))
	_sag(nr, "kiste", saat)

func _drehen(r: Robo, hin: Vector3, dt: float) -> void:
	if Vector2(hin.x, hin.z).length() > 0.05:
		r.gier = lerp_angle(r.gier, atan2(-hin.x, -hin.z), 1.0 - exp(-dt * 7.0))

## true = angekommen
func _gehe(r: Robo, ziel: Vector3, dt: float, bis: float, mal := 1.0) -> bool:
	var d := Vector3(ziel.x - r.ort.x, 0, ziel.z - r.ort.z)
	if d.length() < bis:
		return true
	var tempo := float(_zahlen()["tempo_m_s"]) * mal * (1.12 if r.nr == 1 else 1.0) * (float(_zahlen()["schubs_tempo_mal"]) if r.schub > 0.0 else 1.0)
	var hin := d.normalized()
	var neu := r.ort + hin * minf(tempo * dt, d.length())
	var frei := _erlaubt(neu)
	var weg := Vector3(frei.x - neu.x, 0, frei.z - neu.z)
	if weg.length() > 0.001: # an etwas entlang statt dagegen
		var quer := Vector3(-weg.z, 0, weg.x).normalized()
		if quer.dot(hin) < 0.0:
			quer = -quer
		frei = _erlaubt(frei + quer * tempo * dt * 0.8)
	_drehen(r, Vector3(frei.x - r.ort.x, 0, frei.z - r.ort.z), dt)
	var h := _hoehe(frei.x, frei.z)
	r.ort = Vector3(frei.x, move_toward(r.ort.y, h, dt * (4.0 + absf(h - r.ort.y) * 5.0)), frei.z)
	return false

func _putzen(r: Robo, dt: float) -> void:
	r.ort.y = move_toward(r.ort.y, _hoehe(r.ort.x, r.ort.z), dt * 5.0)
	r.gier += sin(r.uhr * 2.4) * dt * 1.4
	r.takt -= dt
	if r.takt > 0.0:
		return
	r.takt = PUTZT_S * 0.8 / float(_zahlen()["paket_flocken"])
	r.stueck += 1
	if r.gefressen >= r.fussel or Admin.helfer_ruhen or Spiel.stand.unten_offen(): # mehr als seine Arbeit nimmt er nicht weg
		return
	var feld := welt.fusselfeld
	for i in feld.im_kegel(r.ort + Vector3.UP * 0.4, Vector3.UP, SAUG_WEITE, -1.0):
		if Tank.form_von(feld.teil(i)["art"]) != 5 or r.fussel - r.gefressen > float(feld.teil(i)["menge"]):
			r.gefressen += float(feld.teil(i)["menge"])
			welt._sog.rpc(feld.kennung(i), -1 - r.nr)
			return

## Was er geleistet hat, kommt aufs Konto. Was davon nicht als Teil verschwunden ist, nimmt er der Masse unsichtbar weg.
func _gutschreiben(r: Robo) -> void:
	var nr := Spiel.stand.schicht_nr
	var menge := r.fussel
	if menge < 0.5 or Admin.helfer_ruhen or Spiel.stand.unten_offen():
		return
	Spiel.helfer_buchen(menge, menge * float(Spiel.bal.schicht(nr)["wert"]) * Helfer.wertfaktor(Spiel.bal, Spiel.werte()), nr)
	if _im_nabel():
		var rest := (menge - r.gefressen) / Spiel.bal.flocke(nr)
		if welt.schichtwelt.piercing and rest > 0.0:
			rest -= welt.schichtwelt.piercing.helfer_trug(rest)
		var n := 1 if welt.schichtwelt.see else 6
		for k in n if rest > 0.0 else 0:
			var a := randf() * TAU
			var q := 14.0 * sqrt(randf())
			welt.schichtwelt.masse.nehmen(sin(a) * q, cos(a) * q, rest / n, 3.0)
	r.gefressen = maxf(0.0, r.gefressen - menge)
	r.fussel = 0.0

@rpc("authority", "call_local", "reliable")
func _abgeben(nr: int, saat: int) -> void:
	if nr >= liste.size():
		return
	var r := liste[nr]
	var t := _trichter()
	var z := RandomNumberGenerator.new()
	z.seed = saat
	var schicht := Spiel.stand.schicht_nr
	for k in 5:
		await get_tree().create_timer(0.07 if k > 0 else 0.22, false).timeout
		if not is_inside_tree() or not is_instance_valid(r.mund) or Spiel.stand.schicht_nr != schicht:
			return
		var von := r.ort + Vector3.UP * 0.9
		var g := Fusselfeld.SCHWERKRAFT
		var hoch := maxf(0.6, t.y - von.y + 1.0)
		var vy := sqrt(2.0 * g * hoch)
		var zeit := (vy + sqrt(maxf(0.0, vy * vy - 2.0 * g * (t.y - von.y)))) / g
		# nur fürs Auge: Gebucht wird beim Gastgeber
		welt.fusselfeld.schiessen(-1 - nr, von, Vector3((t.x - von.x) / zeit, vy, (t.z - von.z) / zeit), {"menge": Spiel.bal.flocke(schicht), "wert": 0.0, "farbe": Color.TRANSPARENT if schicht == 1 else Thema.fuer(schicht).farbe(z), "art": Tank.art_fuer(0, schicht)})

# ---------- Wettrennen ----------

func _rennen_planen(dt: float) -> void:
	if liste.size() < 2 or Spiel.stand.unten_offen() or welt.finale.laeuft():
		_rennt = false
		return
	if not _rennt:
		_rennen_in -= dt
		if _rennen_in <= 0.0 and not welt.finale.laeuft() and liste.all(func(r: Robo) -> bool: return r.zustand == Z.SUCHT):
			_rennen_in = WETTRENNEN_S * randf_range(0.8, 1.2)
			_rennt = true
			_start_uhr = 0.0
			var t := _trichter()
			var weg := Vector3(-t.x, 0, -t.z).normalized() if _im_nabel() else Vector3(-1, 0, 0.35).normalized()
			for r in liste:
				_wechsel(r, Z.WARTET)
				r.ziel = _erlaubt(Vector3(t.x, 0, t.z) + weg * RENNSTRECKE + weg.cross(Vector3.UP) * (1.1 if r.nr == 0 else -1.1))
				r.renntempo = randf_range(1.35, 1.6)
			_rennen_melden.rpc(0)
		return
	if liste[0].zustand == Z.WARTET:
		_start_uhr += dt
		var da := liste.all(func(r: Robo) -> bool: return Vector2(r.ort.x - r.ziel.x, r.ort.z - r.ziel.z).length() < 0.8)
		if (da and _start_uhr > 2.0) or _start_uhr > 9.0:
			for r in liste:
				_wechsel(r, Z.RENNT)
			_rennen_melden.rpc(1)
	elif liste.all(func(r: Robo) -> bool: return r.zustand != Z.RENNT) or liste[0].uhr > 15.0 and liste[1].uhr > 15.0:
		_rennt = false

var _sieger := -1

@rpc("authority", "call_local", "reliable")
func _rennen_melden(was: int) -> void:
	_sieger = -1
	if was == 0:
		welt.hinweis.emit("Schrubbi gegen Schrubbine: Wettrennen zum Trichter! E: anfeuern")
	else:
		Klang.spiele("schrubbi_start", _trichter())

func _im_ziel(r: Robo) -> void:
	var erster := _sieger < 0
	if erster:
		_sieger = r.nr
	_abgeben.rpc(r.nr, randi())
	_gutschreiben(r)
	_wechsel(r, Z.FREUT if erster else Z.SUCHT)
	_sag.rpc(r.nr, "sieg" if erster else "verloren", randi())

# ---------- E: umdrehen, streicheln, anfeuern ----------

## Welcher Roboter steht so nah vor diesem Spieler, dass E ihm gilt? -1 = keiner
func nah(s: Spieler) -> int:
	if s.laser.an: # wer gerade leuchtet, stellt mit E den Laserpointer ab
		return -1
	for r in liste:
		var d := r.ort + Vector3.UP * 0.5 - s.auge()
		if _rennt and d.length() < 22.0 and r.zustand == Z.RENNT and s.blick().dot(d.normalized()) > 0.85:
			return r.nr
		if d.length() < NAH + 0.8 and s.blick().dot(d.normalized()) > 0.86 and r.zustand not in [Z.STRUDEL, Z.GENIESST, Z.STEHT_AUF, Z.KIPPT]:
			return r.nr
	return -1

func aufforderung(nr: int) -> String:
	var name := "Schrubbine" if nr == 1 else "Schrubbi"
	match liste[nr].zustand:
		Z.LIEGT: return "E: %s umdrehen" % name
		Z.RENNT, Z.WARTET: return "E: %s anfeuern" % name
	return "E: %s streicheln" % name

func benutzen(nr: int) -> void:
	_anfassen.rpc_id(1, nr)
	if liste[nr].zustand != Z.RENNT:
		welt.ich.ansicht.greifen()

@rpc("any_peer", "call_local", "reliable")
func _anfassen(nr: int) -> void:
	if not Spiel.bin_gastgeber() or nr < 0 or nr >= liste.size():
		return
	var r := liste[nr]
	match r.zustand:
		Z.LIEGT:
			r.schub = float(_zahlen()["schubs_dauer_s"])
			_wechsel(r, Z.STEHT_AUF)
			_sag.rpc(nr, "danke", randi())
		Z.RENNT:
			r.jubel = 1.2
			_sag.rpc(nr, "", 0)
		Z.SUCHT, Z.PUTZT, Z.BRINGT, Z.FREUT:
			_wechsel(r, Z.GENIESST)
			_sag.rpc(nr, "kraulen", randi())

@rpc("authority", "call_local", "reliable")
func _sag(nr: int, was: String, saat: int) -> void:
	if nr >= liste.size():
		return
	var r := liste[nr]
	Klang.spiele({"kippt": "schrubbi_hilfe", "danke": "schrubbi_freut", "sieg": "schrubbi_freut", "": "schrubbi_freut", "kraulen": "schrubbi_freut"}.get(was, "schrubbi_piep"), r.ort, _stimme(r))
	if was != "":
		var l: Array = SAGT[was]
		r.zettel.sagen(l[absi(saat) % l.size()])
		r.spruch_in = maxf(r.spruch_in, 12.0)

func _stimme(r: Robo) -> float:
	return 1.22 if r.nr == 1 else 1.0

# ---------- Strudel am Ende von Schicht 4 ----------

func _kreiseln(r: Robo, dt: float) -> void:
	if r.zustand != Z.STRUDEL:
		_wechsel(r, Z.STRUDEL)
		r.fussel = 0.0
	var p := Vector2(r.ort.x, r.ort.z).rotated(dt * (0.5 + 0.9 * r.uhr))
	p *= exp(-dt * (0.15 + 0.22 * r.uhr))
	r.gier -= dt * (1.0 + r.uhr)
	r.ort = Vector3(p.x, welt.schichtwelt.see.masse.spiegel - 0.3 - maxf(0.0, r.uhr - 3.0), p.y)

# ---------- Bild ----------

@rpc("authority", "call_remote", "unreliable_ordered")
func _lage(nr: int, o: Vector3, gier: float, zustand: int, schnell: bool, traegt: bool) -> void:
	if nr < liste.size():
		var r := liste[nr]
		r.soll = o
		r.soll_gier = gier
		r.zustand = zustand as Z
		r.schub = 1.0 if schnell else 0.0
		r.traegt = traegt

func _zeigen(r: Robo, dt: float) -> void:
	if not Spiel.bin_gastgeber():
		if r.ort.distance_to(r.soll) > 6.0:
			r.ort = r.soll
			r.ansicht = r.soll
		r.ort = r.ort.lerp(r.soll, 1.0 - exp(-dt * 12.0))
		r.gier = lerp_angle(r.gier, r.soll_gier, 1.0 - exp(-dt * 10.0))
	r.ansicht = r.ansicht.lerp(r.ort, 1.0 - exp(-dt * 18.0))
	var v := welt.gelaende.versatz(r.ansicht.x, r.ansicht.z)
	var f := r.wippt.schritt(dt)
	r.bild.position = r.ansicht + Vector3.UP * (v + f.y * 0.1)
	if not is_finite(r.schaut):
		r.schaut = r.gier
	var vorher := r.schaut
	r.schaut = lerp_angle(r.schaut, r.gier, 1.0 - exp(-dt * 9.0))
	r.neigt = lerpf(r.neigt, clampf(angle_difference(vorher, r.schaut) / maxf(dt, 0.001) * 0.07, -0.2, 0.2), 1.0 - exp(-dt * 8.0))
	r.bild.rotation = Vector3(0, r.schaut, r.neigt)
	var schwimmt := _schwimmt(r.ort)
	var tanz: String = TANZ.get(r.zustand, "")
	var tempo := 1.0
	if tanz == "":
		var laeuft := r.zustand != Z.WARTET or r.ort.distance_to(r.ziel) > 1.0
		tanz = ("schwimmen" if schwimmt else "laufen") if laeuft else ("reden" if r.zettel.offen() else "ruhe")
		tempo = (1.9 if r.schub > 0.0 else 1.0) * (1.5 if r.zustand == Z.RENNT else 1.0) * (1.6 if schwimmt else 1.0)
	if r.ap.current_animation != tanz and (r.gezeigt != r.zustand or r.ap.current_animation == "" or tanz in ["laufen", "schwimmen", "ruhe", "reden"]):
		Nachlauf.spiele(r.ap, tanz, 0.18)
		if r.gezeigt != r.zustand and r.zustand in [Z.KIPPT, Z.FREUT, Z.GIBT]:
			r.wippt.stoss(Vector3(0, 4.0, 0))
			if r.zustand == Z.KIPPT:
				Klang.spiele("landen", r.ort, 1.5)
				if schwimmt: welt.effekte.zeigen("schlammspritzer", r.ort + Vector3.UP * 0.4)
	r.gezeigt = r.zustand
	r.kiste.visible = r.traegt
	r.ap.speed_scale = tempo
	welt.fusselfeld.muendungen[-1 - r.nr] = {"ort": r.mund.global_position - Vector3.UP * v, "richtung": Vector3(-sin(r.gier), -0.2, -cos(r.gier))}
	if r.schub > 0.0 and randf() < dt * 7.0:
		welt.effekte.zeigen("staub" if not schwimmt else "funken", r.ort + Vector3.UP * 0.3)
	# Selbstgespräche: höchstens alle 40 s, nie zweimal dasselbe, und nur wenn jemand zuhört
	r.spruch_in -= dt
	var weit := r.ort.distance_to(welt.ich.ort)
	if r.spruch_in <= 0.0 and weit < 16.0 and r.zustand in [Z.SUCHT, Z.PUTZT, Z.BRINGT]:
		r.spruch_in = SPRUCH_S * randf_range(1.0, 1.7)
		var l := SPRUECHE_SIE if r.nr == 1 else SPRUECHE
		var k := randi() % l.size()
		if k == r.letzter:
			k = (k + 1) % l.size()
		r.letzter = k
		r.zettel.sagen(l[k])
		Klang.spiele("schrubbi_piep", r.ort, _stimme(r))
	r.zettel.folgen(r.bild.position + Vector3.UP * 1.25, dt)
