class_name Finger
extends Node3D
## Einmal je Schicht kratzt sich Bruno: Es wird dunkel, ein riesiger Finger kommt und zieht eine Furche durchs Tal.
## In der Kaugummihöhle kommt er durchs Abflussloch, bleibt kleben, zieht einen langen Strang nach oben und schüttelt ihn ab.
## Im Schlammsee rührt er stattdessen um wie in einer Tasse Kakao: Alles dreht sich mit, drei Inseln brechen auf.

const KOMMT_S := 6.0
const KRATZT_S := 3.4
const GEHT_S := 3.0
const DICK := 3.0
const RUEHRT_S := 9.0             # im See
const RUNDEN := 2.5
const AUFBRECHEN := 3
const KLEBT_S := 7.0              # in der Höhle: kleben, ziehen, schütteln
const FALLEN := 3                 # so viele Klumpen reißt er dabei los
const HAELT_S := 7.5              # bei den Schloten: einen zuhalten, zurückzucken, Luft zufächeln
const TIPPT_S := 15.0             # Salzkristalle: Er tippt die größte Säule an, noch einmal, und spielt dann drei Töne
const TIPPER := [[1.6, 0], [4.6, 0], [8.4, 1], [10.6, 2], [12.8, 0]]
const LOSE := 60                  # so viele Teile liegen danach in der Furche

var welt: Welt
var vorbei := false
var zweimal := false
var _t := -1.0
var _bild: Node3D
var _letzte := -99.0
var _winkel := 0.0
var _licht_alt := 1.0

func laeuft() -> bool:
	return _t >= 0.0

func starten() -> void:
	if vorbei and not Nachwirkung.hat(Spiel.stand, "kribbeln"): # beim Mitspieler steht vorbei noch vom ersten Mal
		return
	vorbei = true
	_t = 0.0
	_letzte = -99.0
	_winkel = 0.5
	if _bild == null:
		_bild = Modelle.laden("finger")
		if _bild == null:
			_bild = _formen()
		add_child(_bild)
	_bild.visible = true
	_licht_alt = welt.kulisse.sonne().light_energy
	Klang.spiele_flach("finger_kommt")
	_nr = 3 if _schlote() else 0
	_pfiff = 0
	if _salz():
		_saeulen = _groesste()
		_getippt = 0
	var schmal := 0.5 if _salz() else 0.62 if _schlote() or _hoehle() else 1.0 # er muss durchs Abflussloch
	_bild.scale = Vector3(schmal, 1.0, schmal)
	_klammer_zeigen()
	welt.hinweis.emit("Ganz langsam kommt etwas von oben …" if _salz() else "Bruno sucht etwas in der Hosentasche … und im Nabel." if welt.schichtwelt.thema.fundgrube else "Bruno rührt um. Festhalten!" if _see() else "Etwas kommt durch die Luke …" if _schlote() else "Etwas kommt durch das Abflussloch …" if _hoehle() else "Achtung, Bruno kratzt sich!")

func _see() -> Schlammsee:
	return welt.schichtwelt.see

func _schlote() -> Schlote:
	return welt.schichtwelt.schlote

func _salz() -> Kristalle:
	return welt.schichtwelt.brocken as Kristalle

func _hoehle() -> Hoehle:
	return welt.schichtwelt.hoehle

func _dauer() -> float:
	return TIPPT_S if _salz() else HAELT_S if _schlote() else RUEHRT_S if _see() else KLEBT_S if _hoehle() else KRATZT_S

func _formen() -> Node3D:
	var n := Node3D.new()
	var haut := Look.material("haut")
	# Fingerkuppe nach unten, der Rest verschwindet im Himmel
	var profil: Array = []
	for k in 14:
		var a := k / 13.0 * PI * 0.5
		profil.append(Vector2(sin(a) * DICK, DICK - cos(a) * DICK))
	profil.append_array([Vector2(DICK * 0.97, 9.0), Vector2(DICK * 1.12, 12.0), Vector2(DICK * 1.02, 15.0), Vector2(DICK * 1.15, 40.0), Vector2(DICK * 1.2, 90.0)])
	profil.reverse()
	Formen.teil(n, Fangtrichter._drehen(profil, 40), haut, Vector3.ZERO)
	var nagel := SphereMesh.new()
	nagel.radius = 1.0; nagel.height = 2.0
	var mi := Formen.teil(n, nagel, Look.stoff("Rosa"), Vector3(0, 3.4, -DICK * 0.72), Vector3(0.12, 0, 0))
	mi.scale = Vector3(2.0, 2.9, 1.0)
	return n

## Bahn der Fingerspitze quer durchs Tal, neben dem Knoten vorbei
func _bahn(f: float) -> Vector2:
	if _salz():
		return Vector2(sin(_winkel + f), cos(_winkel + f)) * 4.0
	if _schlote():
		var m := _schlote().muendung[_nr]
		return Vector2(m.x, m.z)
	if _hoehle():
		return Vector2.ZERO
	if _see():
		return Vector2(8.0, 0).rotated(_winkel + f * RUNDEN * TAU)
	return Vector2(lerpf(-15.0, 15.0, f), 9.0 - 3.0 * sin(f * PI)).rotated(_winkel)

## In der Fundgrube findet er die Magnete spannend. Seitdem klebt ihm eine Büroklammer am Nagel, für immer.
func _klammer_zeigen() -> void:
	if not Spiel.stand.klammer or _bild == null or _bild.has_node("Klammer"):
		return
	var k := Fundstuecke.modell("bueroklammer")
	k.name = "Klammer"
	k.scale = Vector3.ONE * 3.4
	k.position = Vector3(0.3, 3.4, -3.5)
	k.rotation = Vector3(0.12, 0.0, 0.5)
	_bild.add_child(k)

func _process(dt: float) -> void:
	if _t < 0.0:
		return
	if welt.schichtwelt.thema.fundgrube and not Spiel.stand.klammer and _t > KOMMT_S + KRATZT_S * 0.75:
		Spiel.stand.klammer = true
		_klammer_zeigen()
		Klang.spiele_flach("schwarm_pling", 0.8)
		Klang.spiele_flach("haken_trifft", 0.8)
		welt.hinweis.emit("Klack. Jetzt klebt ihm eine Büroklammer am Nagel.")
	_t += dt
	var m := welt.schichtwelt.masse
	var dunkel := smoothstep(0.0, 3.0, _t) * (1.0 - smoothstep(KOMMT_S + _dauer(), KOMMT_S + _dauer() + GEHT_S, _t))
	welt.kulisse.sonne().light_energy = _licht_alt * (1.0 - 0.6 * dunkel)
	var f := clampf((_t - KOMMT_S) / _dauer(), 0.0, 1.0)
	var p := _bahn(f)
	var h := welt.gelaende.hoehe(p.x, p.y) - 1.6
	var hoch := 70.0 * pow(1.0 - clampf(_t / KOMMT_S, 0.0, 1.0), 2.0)
	if _t > KOMMT_S + _dauer():
		hoch = 80.0 * pow((_t - KOMMT_S - _dauer()) / GEHT_S, 2.0)
	_bild.position = Vector3(p.x, h + hoch, p.y)
	var richtung := (_bahn(minf(1.0, f + 0.02)) - _bahn(maxf(0.0, f - 0.02))).normalized()
	_bild.rotation = Vector3(0, atan2(-richtung.x, -richtung.y), 0)
	if not _hoehle() and not _schlote() and not _salz():
		_bild.rotate_object_local(Vector3.RIGHT, 0.45 * smoothstep(0.0, 1.0, _t / KOMMT_S))
	if _salz():
		_tippen(f, hoch)
	elif _schlote():
		_zuhalten(f, hoch)
	elif _hoehle():
		_kleben(f, h)
	elif _see():
		_ruehren(f, p, dt)
	elif f > 0.0 and f < 1.0:
		welt.ich.wackeln(0.55)
		if p.distance_to(Vector2(_letzte, _letzte)) > 0.0 and Engine.get_process_frames() % 2 == 0:
			# schiebt auf, was im Weg liegt: vor sich her und zur Seite
			var weg := m.nehmen(p.x, p.y, 14.0, 2.6)
			for s: float in [-1.0, 1.0]:
				var q := p + richtung.orthogonal() * s * 4.2 + richtung * 1.5
				if Masse.liegt_drin(q.x, q.y):
					m.schuetten(q.x, q.y, weg * 0.5, 1.8)
				else:
					m.schuetten(p.x + richtung.x * 3.0, p.y + richtung.y * 3.0, weg * 0.5, 2.0)
			if randf() < 0.3:
				welt.effekte.zeigen("staub", Vector3(p.x, h + 2.0, p.y))
		var d := Vector2(welt.ich.ort.x, welt.ich.ort.z) - p
		if d.length() < DICK + 1.2 and welt.ich.am_boden: # sanft zur Seite, ohne Schaden
			welt.ich.schleudern(Vector3(d.normalized().x * 7.0, 4.0, d.normalized().y * 7.0))
	if _t >= KOMMT_S and _t - dt < KOMMT_S:
		if not _salz():
			Klang.spiele_flach("finger_kratzt")
	if _t >= KOMMT_S + _dauer() and _t - dt < KOMMT_S + _dauer() and Spiel.bin_gastgeber():
		if _see():
			_aufbrechen()
		elif _schlote() or _salz():
			pass
		elif _hoehle():
			pass # die Klumpen fallen schon beim Schütteln
		else:
			_furche_fuellen()
	if _t > KOMMT_S + _dauer() + GEHT_S:
		_t = -1.0
		_bild.visible = false
		welt.kulisse.sonne().light_energy = _licht_alt

## Er stupst die größte Säule an. "Diiing." Er mag es. Noch einmal, dann ein kleines Lied aus drei Tönen, und er geht zufrieden.
var _saeulen: Array[int] = []
var _getippt := 0

func _groesste() -> Array[int]:
	var ks := _salz()
	var l: Array[int] = []
	for k in ks.liste.size():
		if ks.raum.hoch[k] > 2.0:
			l.append(k)
	l.sort_custom(func(a: int, b: int) -> bool: return ks.raum.hoch[a] > ks.raum.hoch[b])
	var aus: Array[int] = []
	for k in l: # drei verschiedene Farben, damit es ein Lied wird
		if aus.size() < 3 and aus.all(func(q: int) -> bool: return ks.farbe_nr(q) != ks.farbe_nr(k)):
			aus.append(k)
	return aus

## Hier steht die Fingerkuppe, bevor sie die Säule berührt
func _neben(k: int) -> Vector3:
	var ks := _salz()
	var m := ks.raum.mitte[k]
	var innen := Vector3(-m.x, 0, -m.z)
	innen = innen.normalized() if innen.length() > 1.0 else Vector3.RIGHT
	return m + innen * (ks.raum.dick[k] + DICK * 0.5 + 0.15) + Vector3.UP * maxf(2.0, ks.raum.hoch[k] * 0.55)

func _tippen(f: float, hoch: float) -> void:
	if _saeulen.is_empty():
		return
	var t := f * TIPPT_S
	var i := 0
	while i < TIPPER.size() - 1 and t > float(TIPPER[i][0]) + 0.9:
		i += 1
	var nah: int = _saeulen[mini(int(TIPPER[i][1]), _saeulen.size() - 1)]
	var o := _neben(nah)
	if i > 0: # zur nächsten Säule in einem ruhigen Bogen obenherum
		var alt := _neben(_saeulen[mini(int(TIPPER[i - 1][1]), _saeulen.size() - 1)])
		var weg := smoothstep(float(TIPPER[i - 1][0]) + 0.9, float(TIPPER[i][0]) - 0.45, t)
		o = alt.lerp(o, weg) + Vector3.UP * sin(weg * PI) * clampf(alt.distance_to(o) * 0.6, 0.0, 9.0)
	# Der Stupser: ausholen, antippen, zurückfedern
	var zu := t - float(TIPPER[i][0])
	var hin := _salz().raum.mitte[nah] - o
	hin.y = 0.0
	hin = hin.normalized()
	o -= hin * (0.7 * smoothstep(-0.9, -0.3, zu) * (1.0 - smoothstep(-0.16, 0.0, zu)) + 0.5 * smoothstep(0.02, 0.5, zu) * (1.0 - smoothstep(0.5, 0.9, zu)) * float(f < 1.0))
	if f > 0.0 and _getippt <= i and zu >= 0.0:
		_getippt = i + 1
		var ks := _salz()
		ks.klingen(nah, 1.0)
		if i == 0: # Diiing
			Klang.spiele("salz_ton_%d" % ks.farbe_nr(nah), ks.ort_oben(nah), 0.5, 1.0)
		welt.ich.wackeln(0.25)
		welt.effekte.zeigen("eisstaub", o + hin * DICK * 0.5)
	_bild.position = o + Vector3.UP * hoch
	_bild.rotation = Vector3(0, atan2(hin.x, hin.z), 0)
	_bild.rotate_object_local(Vector3.RIGHT, 0.12 * sin(t * 1.3))

## Er drückt einen Schlot zu. Die anderen vier pfeifen doppelt so hoch, dann rutscht er ab, zuckt zurück und wedelt sich Luft zu.
var _nr := 0
var _pfiff := 0

func _zuhalten(f: float, hoch: float) -> void:
	var s := _schlote()
	var m := s.muendung[_nr]
	var t := f * HAELT_S
	var haelt := t > 0.0 and t < 4.6
	s.haelt_zu = _nr if haelt else -1
	# durch die Luke in der Mitte herein und schräg hinüber
	var schraeg := clampf(hoch / 30.0, 0.0, 1.0)
	var o := Vector3(m.x * (1.0 - schraeg), m.y - 0.35 + hoch, m.z * (1.0 - schraeg))
	_bild.rotation = Vector3(0, atan2(m.x, m.z), 0)
	if haelt:
		var druck := smoothstep(0.0, 4.4, t)
		o += Vector3(sin(t * 47.0), 0.0, cos(t * 53.0)) * 0.07 * druck + Vector3.UP * (0.12 * druck * absf(sin(t * 9.0)) - 0.25 * smoothstep(0.0, 0.2, t))
		if _pfiff < 5 and t > 0.5 + _pfiff * 0.82:
			if _pfiff != _nr:
				s.pfeifen(_pfiff)
			_pfiff += 1
	elif t > 0.0:
		if _pfiff < 9: # plopp
			_pfiff = 9
			Klang.spiele("schlot_puff_%d" % _nr, m, 0.8)
			welt.effekte.zeigen("russ", m + Vector3.UP)
			welt.effekte.zeigen("staub", m + Vector3.UP)
			if welt.ich.ort.distance_to(m) < 9.0:
				welt.ich.wackeln(0.8)
		var u := t - 4.6
		o.y += 4.6 * (1.0 - exp(-u * 9.0)) + 0.4 * sin(u * 4.0)
		var faechelt := smoothstep(0.35, 0.7, u) * (1.0 - smoothstep(2.4, 2.9, u))
		_bild.rotation.z = 0.32 * sin(u * 17.0) * faechelt
		if faechelt > 0.4 and Engine.get_process_frames() % 6 == 0:
			welt.effekte.zeigen("gaswoelkchen", m + Vector3.UP * 1.5)
			if welt.ich.am_boden and welt.ich.ort.distance_to(m) < 8.0:
				welt.fusselfeld.stossen(welt.ich.ort, 4.0, Vector3(3.0 * sin(u * 17.0), 1.0, 0))
	_bild.position = o

## Er tippt auf, klebt fest, zieht und wackelt. Der Strang wird länger und dünner, bis er reißt.
var _strang: MeshInstance3D
var _geschuettelt := false

func _kleben(f: float, unten: float) -> void:
	if f <= 0.0:
		_geschuettelt = false
		return
	var zieht := smoothstep(0.18, 0.62, f)
	var ruettelt := smoothstep(0.62, 0.7, f) * (1.0 - smoothstep(0.95, 1.0, f))
	var hoch := 7.5 * zieht + sin(f * 130.0) * 0.35 * ruettelt
	if f < 1.0:
		_bild.position.y = unten + hoch
		_bild.position.x = sin(f * 97.0) * 0.5 * ruettelt
	if _strang == null:
		_strang = MeshInstance3D.new()
		_strang.material_override = Look.material("kaugummi_faden")
		add_child(_strang)
	_strang.visible = f < 0.94 and zieht > 0.02
	if _strang.visible and Engine.get_process_frames() % 2 == 0:
		_strang.mesh = Look.faden_netz(Vector3(0, unten + 0.6, 0), Vector3(_bild.position.x, unten + hoch + 0.9, 0), lerpf(2.6, 1.1, zieht), 0.0, lerpf(0.8, 0.22, zieht), 7)
		_strang.set_instance_shader_parameter("schwingen", ruettelt)
	welt.ich.wackeln(0.25 + 0.45 * ruettelt)
	var weg := Vector2(welt.ich.ort.x, welt.ich.ort.z)
	if f < 0.3 and weg.length() < 3.4 and welt.ich.am_boden:
		welt.ich.schleudern(Vector3(weg.normalized().x * 7.0, 5.0, weg.normalized().y * 7.0))
	if f > 0.68 and not _geschuettelt:
		_geschuettelt = true
		Klang.spiele("faden_dehnt", Vector3(0, unten + 5.0, 0), 0.5)
		if Spiel.bin_gastgeber():
			welt.schichtwelt.klumpen_fallen.rpc(_wackelige())
	if f >= 0.94 and f < 0.96:
		Klang.spiele("faden_reisst", Vector3(0, unten + 5.0, 0), 0.7)
		welt.effekte.zeigen("kaugummi", Vector3(0, unten + 4.0, 0))

## Die hängenden Klumpen, die dem Loch am nächsten sind.
func _wackelige() -> PackedInt32Array:
	var kl := welt.schichtwelt.brocken as Klumpen
	var reihe: Array[int] = []
	for k in kl.liste.size():
		if kl.liste[k].rest > 0.0 and kl.liste[k].wo == Klumpen.HAENGT:
			reihe.append(k)
	reihe.sort_custom(func(a: int, b: int) -> bool: return Vector2(kl.liste[a].x, kl.liste[a].z).length() < Vector2(kl.liste[b].x, kl.liste[b].z).length())
	return PackedInt32Array(reihe.slice(0, FALLEN))

## Der ganze See dreht sich, und wer drin steht, dreht sich mit.
var _spritzt := 0.0

func _ruehren(f: float, p: Vector2, dt: float) -> void:
	var see := _see()
	var kraft := 0.0 if f <= 0.0 else (smoothstep(0.0, 0.25, f) if f < 1.0 else 1.0 - smoothstep(0.0, 1.0, (_t - KOMMT_S - _dauer()) / GEHT_S))
	see.strudel = 0.42 * kraft
	if kraft <= 0.0:
		return
	var ich := welt.ich
	ich.wackeln(0.4 * kraft)
	if ich.im_nabel() and not ich.gebunden and not ich.sitzt:
		var o := Vector2(ich.ort.x, ich.ort.z).rotated(dt * 0.55 * kraft)
		ich.ort.x = o.x
		ich.ort.z = o.y
		ich.gier -= dt * 0.55 * kraft
	if f < 1.0:
		_spritzt -= dt
		if _spritzt <= 0.0:
			_spritzt = 0.14
			welt.effekte.zeigen("schlammspritzer", Vector3(p.x, see.masse.spiegel + 0.3, p.y))
			see.anstossen(Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6)))
		var d := Vector2(ich.ort.x, ich.ort.z) - p
		if d.length() < DICK + 1.0 and ich.am_boden:
			ich.schleudern(Vector3(d.normalized().x * 7.0, 4.0, d.normalized().y * 7.0))

func _aufbrechen() -> void:
	var b := welt.schichtwelt.brocken
	var n := 0
	for k in b.liste.size():
		if b.liste[k].frei and b.liste[k].rest > 0.0 and n < AUFBRECHEN:
			n += 1
			var fels := b.voll * Spiel.bal.flocke(4) * b._haerte(b.liste[k])
			b.arbeiten(k, fels, fels, b.ort(k) + Vector3.FORWARD)

func _furche_fuellen() -> void:
	welt.schichtwelt.furche.rpc(welt.fusselfeld.kennungen_holen(LOSE))

## In der Furche liegen danach lose Ballen offen da.
func furche(basis: int) -> void:
	var z := RandomNumberGenerator.new()
	z.seed = 99
	var t := welt.schichtwelt.thema
	var flocke := Spiel.bal.flocke(t.nr)
	var wert := float(Spiel.bal.schicht(t.nr)["wert"])
	for k in LOSE:
		var p := _bahn(z.randf()) + Vector2(z.randfn(0, 1.0), z.randfn(0, 1.0))
		var menge := flocke * 12.0
		var o := Vector3(p.x, welt.gelaende.hoehe(p.x, p.y) + 1.0 + z.randf() * 2.0, p.y)
		welt.fusselfeld.anlegen(o, Vector3(z.randf_range(-2, 2), 3, z.randf_range(-2, 2)), menge, menge * wert, t.farbe(z), Tank.art_fuer(0, t.nr), basis + k)
