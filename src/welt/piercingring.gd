class_name Piercingring
extends Node3D
## Schicht 13: der Ring, an dem man kopfüber läuft. Hält Rostplatten, Schwingungsbäuche, Gravur, Rostregen, Ereignisse und das Läuten
## zusammen. Alle Netzaufrufe dieser Schicht stehen hier und in den beiden Teilen darunter. Der Gastgeber verteilt die Arbeit.

const KNABBERN := 0.4                 # so viel von dem, was Helfer schaffen, holen sie vom Ring statt vom Boden
const KNABBERN_SEIL := 0.7            # mit der Kletterseilschaft
const HAELT_S := 0.5                  # so lange gilt eine Gabel nach ihrer letzten Meldung
const WELLE_TEMPO := 26.0 / 12.0      # rad/s, so läuft ein Schlag nach beiden Seiten durch das Metall, wie in ringmetall.gdshader
const WELLE_AUS := 4.0
const KARTE := Vector2i(256, 64)      # wo der Ring blank ist: rundherum, rund um das Rohr
const BLANK_S := 0.5                  # so schnell kommt unter einer abgefallenen Platte das Silber heraus
const FEGEN_S := 0.2
const REGEN_S := 0.5                  # so oft bekommt der übrige Ring seinen Teil
const REGEN_AB_S := 20.0              # so lange muss der Ring am Stück klingen
const NACHBARN_M := 5.0               # so nah teilen sich Felsen die Arbeit
const KETTE := 9                      # Milben in der Seilschaft

class Gabel:
	var bis := 0.0                    # klingt bis zu dieser Uhrzeit
	var seit := 0.0                   # und das schon so lange am Stück
	var k := -1
	var bauch := -1
	var gier := 0.0
	var tief := false
	var kraft := 0.0                  # Arbeit je Sekunde, geglättet

var welt: Welt
var rost: Rostplatten
var ereignisse := Ringereignisse.new()
var laeuten := Laeuten.new()
var baeuche := PackedInt32Array()     # Platten, auf denen die Bäuche gerade sitzen
var _im_bauch: Array[PackedInt32Array] = [] # und alle Platten darin
var gabeln: Dictionary = {}           # Spieler -> Gabel
var nachregen := 0.0                  # so lange rieselt es noch von selbst
var _uhr := 0.0
var _wandern := 0.0
var _regen_uhr := 0.0
var _regen := 0.0                     # Arbeit, die noch über den Ring verteilt wird
var _regen_kraft := 0.0
var _knabber := 0.0                   # Flocken, die Helfer gerade abtragen
var _knabbert := -1                   # von dieser Platte
var _fegen := 0.0
var _saat := 0
var _bild: Node3D                     # dreht sich mit dem Riesenrad
var _metall: ShaderMaterial
var _boden: ShaderMaterial
var _punkte: Array[PackedInt32Array] = [] # Platte -> Bildpunkte der Karte darunter
var _karte := PackedByteArray()
var _textur: ImageTexture
var _sauber := PackedFloat32Array()   # Platte -> so blank ist es darunter schon
var _silber := -1.0                   # so hell leuchtet der Ring gerade
var _leuchtet := 0.0                  # die Gravur, wenn ein Buchstabe frei wird
var _blass := 0.0
var _schrift := PackedInt32Array()    # Buchstabe -> Platte darüber
var _gelesen := 0                     # Buchstaben, die gerade zu sehen sind
var _welle := -1.0
var _welle_ab := 0.0
var _flugrost_los := false             # nur beim Gastgeber
var _kette: Array[Node3D] = []
var _hepp := 0.0
var _schweif: GPUParticles3D
var _gesichert: Dictionary = {}       # Profil -> Lage am Ring aus dem Spielstand

func aufbauen(w: Welt, d: Dictionary) -> void:
	welt = w
	name = "Piercingring"
	rost = w.schichtwelt.brocken as Rostplatten
	_gesichert = d.get("spieler", {})
	add_child(ereignisse)
	ereignisse.aufbauen(w, self, d.get("ereignisse", {}))
	rost.stellen()
	_bauen()
	add_child(laeuten)
	laeuten.aufbauen(w, self, d.get("laeuten", {}))

func packen() -> Dictionary:
	var wer := {}
	for s: Spieler in welt.spieler.values():
		if s.ring.an:
			var o := ringort(s)
			wer[Spiel.profil_von(s.id)] = [snappedf(o.x, 0.001), snappedf(o.y, 0.001), snappedf(s.gier, 0.01), snappedf(s.nick, 0.01)]
	return {"ereignisse": ereignisse.packen(), "laeuten": laeuten.packen(), "spieler": wer, "nachregen": snappedf(nachregen, 1.0)}

## Für einen Mitspieler, der gerade dazukommt
func welt_packen() -> Dictionary:
	return {"baeuche": baeuche, "saat": _saat, "ereignisse": ereignisse.packen(), "laeuten": laeuten.packen()}

func welt_auspacken(d: Dictionary) -> void:
	_baeuche_setzen(d["baeuche"], int(d["saat"]))

func laeuft() -> bool:
	return ereignisse.laeuft() or laeuten.laeuft()

# ---------- Der Ring ----------

## Der Stoff des Rings malt Rost, Silber und Gravur selbst. Wo er blank ist, sagt ihm eine kleine Karte.
func _bauen() -> void:
	_bild = Look.ring_bauen(self, Vector3.ZERO)
	_metall = Look.material("ringmetall")
	_boden = Look.material("rost_boden")
	Look.ring_schein_bauen(self)
	var platten := Piercing.platten()
	_punkte.resize(platten.size())
	for y in KARTE.y:
		var a := (y + 0.5) * TAU / KARTE.y
		var nah: Array[Vector2] = [] # je Platte: Winkel um den Ring und Abstand um das Rohr zum Quadrat
		for p: Vector2 in platten:
			nah.append(Vector2(p.x, pow(angle_difference(p.y, a) * Piercing.rohr(Spiel.bal), 2.0)))
		var weit := Piercing.gross(Spiel.bal) + Piercing.rohr(Spiel.bal) * cos(a)
		for x in KARTE.x:
			var w := (x + 0.5) * TAU / KARTE.x
			var best := INF
			var wer := 0
			var i := floori(float(x) * Piercing.ABSCHNITTE / KARTE.x)
			for e: int in [i, (i + 1) % Piercing.ABSCHNITTE]: # nur die beiden Abschnitte links und rechts
				for r in Piercing.REIHEN:
					var k := e * Piercing.REIHEN + r
					var d := pow(angle_difference(nah[k].x, w) * weit, 2.0) + nah[k].y
					if d < best:
						best = d
						wer = k
			_punkte[wer].append(y * KARTE.x + x)
	_karte.resize(KARTE.x * KARTE.y)
	_sauber.resize(platten.size())
	for k in platten.size():
		if not rost.sitzt(k):
			_sauber[k] = 0.999 # der Rest kommt im ersten Bild
	_textur = ImageTexture.create_from_image(Image.create_from_data(KARTE.x, KARTE.y, false, Image.FORMAT_R8, _karte))
	Look.ring_karte_setzen(_textur)
	Look.ring_muster(PackedVector4Array())
	Look.boden_figuren(PackedVector4Array())
	_boden.set_shader_parameter("stern", 0.0)
	_blank_werden(1.0)
	_drehen_zeigen()

## Unter jeder abgefallenen Platte kommt das Silber heraus, und der Ring wird Stück für Stück die Lampe der Schicht.
func _blank_werden(dt: float) -> void:
	var neu := false
	for k in _sauber.size():
		if _sauber[k] < 1.0 and not rost.sitzt(k):
			_sauber[k] = minf(1.0, _sauber[k] + dt / BLANK_S)
			var wert := roundi(_sauber[k] * 255.0)
			for q in _punkte[k]:
				_karte[q] = wert
			neu = true
	if neu:
		_textur.update(Image.create_from_data(KARTE.x, KARTE.y, false, Image.FORMAT_R8, _karte))
	var soll := rost.sauber()
	if absf(soll - _silber) > 0.004 or _silber < 0.0:
		_silber = lerpf(_silber, soll, minf(1.0, dt)) if _silber >= 0.0 else soll
		Look.ring_silber(_silber)

func _drehen_zeigen() -> void:
	_bild.position = Piercing.mitte(Spiel.bal) + Vector3.UP * welt.gelaende.luft
	_bild.basis = Basis(Vector3.FORWARD, rost.dreh)

func blank(w: float, v: float) -> bool:
	return rost.rost_hoehe(w, v) < 0.03

## Hier halten keine Schuhe mehr, etwa wenn der Boden als Bühne hinabfährt.
func ohne_halt() -> bool:
	return laeuten.sinkt()

## Ein Schritt mit Magnetschuhen: ein Ton des Rings, je näher am Scheitel, desto höher
func klack(o: Vector3, w: float, v: float, laut: float) -> void:
	Klang.spiele("schuh_klack_%d" % clampi(roundi((cos(w) + 1.0) * 3.5), 0, 7), o, 1.0, laut)
	if not blank(w, v):
		Klang.spiele("rost_schritt", o, 1.0, laut * 0.5)

## Ort eines Spielers am Ring, so als hätte er sich nie gedreht: w, v, Rost unter den Füßen
func ringort(s: Spieler) -> Vector3:
	var l := Piercing.lage(Spiel.bal, s.ort)
	return Vector3(wrapf(l[0] - rost.dreh, -PI, PI), l[1], l[2])

func ringlage(s: Spieler) -> Quaternion:
	return Quaternion(Vector3.FORWARD, rost.dreh).inverse() * s.ring.lage.get_rotation_quaternion()

# ---------- Stimmgabel ----------

func bauch_bei(k: int) -> int:
	if not rost.am_ring(k) or baeuche.is_empty():
		return -1
	return Piercing.in_bauch(rost.ort(k), rost.orte(baeuche))

func gabel_melden(k: int, arbeit: float, prisma: bool, gier: float, tief: bool) -> void:
	_gabel.rpc(k, arbeit, prisma, gier, tief)

@rpc("any_peer", "call_local", "reliable")
func _gabel(k: int, arbeit: float, prisma: bool, gier: float, tief: bool) -> void:
	if k < -1 or k >= rost.liste.size() or not is_finite(arbeit) or arbeit < 0.0 or not is_finite(gier) or not Spiel.frei("stimmgabel"):
		return
	var wer := welt._absender()
	if not gabeln.has(wer):
		gabeln[wer] = Gabel.new()
	var g: Gabel = gabeln[wer]
	if _uhr > g.bis:
		g.seit = 0.0
		if wer != welt.ich.id and k >= 0:
			Klang.spiele("gabel_pling", rost.ort(k), 1.0, 0.7)
	g.bis = _uhr + HAELT_S
	g.k = k
	g.gier = gier
	g.tief = tief
	var vorher := g.bauch
	g.bauch = bauch_bei(k) if k >= 0 else -1
	if g.bauch >= 0 and g.bauch != vorher:
		Klang.spiele("ring_antwort_%d" % (g.bauch % 8), rost.ort(k), 1.0, 0.8)
	if k < 0:
		return
	for q in _ziele(g):
		rost.surren(q)
	if Spiel.bin_gastgeber():
		arbeit = minf(arbeit, Spiel.wert("loesekraft") * 6.0)
		g.kraft = lerpf(g.kraft, arbeit / Stimmgabel.MELDEN_S, 0.2) if g.kraft > 0.0 else arbeit / Stimmgabel.MELDEN_S
		var von: Vector3 = welt.spieler[wer].ort if welt.spieler.has(wer) else Vector3.ZERO
		if prisma and Umbau.hat(Spiel.stand, "klangprisma"):
			_springen(g, arbeit, von)
		else:
			_arbeiten(g, arbeit, von)

## Klingt gerade noch eine andere Gabel in einem anderen Bauch?
func akkord(g: Gabel) -> bool:
	for q: Gabel in gabeln.values():
		if q != g and _uhr <= q.bis and q.bauch >= 0 and g.bauch >= 0 and q.bauch != g.bauch:
			return true
	return false

## Platten oder Felsen, die sich die Arbeit dieser Gabel teilen
func _ziele(g: Gabel) -> PackedInt32Array:
	if not rost.am_ring(g.k): # Felsen haben keine Bäuche, da hilft der Nachbar
		var aus := PackedInt32Array([g.k])
		for q in rost.felsen():
			if q != g.k and aus.size() < 3 and rost.ort(q).distance_to(rost.ort(g.k)) < NACHBARN_M:
				aus.append(q)
		return aus
	var n := Piercing.reicht(Spiel.bal, g.bauch, akkord(g))
	if n == 1:
		return PackedInt32Array([g.k])
	var da := rost.erreichbare()
	var aus := PackedInt32Array()
	for i in Piercing.naechste(rost.ort(baeuche[g.bauch]), rost.orte(da), n):
		aus.append(da[i])
	return aus

func _arbeiten(g: Gabel, arbeit: float, von: Vector3) -> void:
	var t := Piercing.regen_teilen(Spiel.bal, arbeit, Spiel.frei("rostregen") and not rost.erreichbare().is_empty())
	rost.verteilen(_ziele(g), t.x, von)
	_regen += t.y

## Klangprisma: Der Ton trifft viermal, jedes Mal eine Fläche weiter und einen Ton höher.
func _springen(g: Gabel, arbeit: float, von: Vector3) -> void:
	var je := Piercing.prisma_teil(Spiel.bal, arbeit)
	_arbeiten(g, je, von)
	var da := rost.erreichbare()
	da.append_array(rost.felsen())
	var weg := PackedInt32Array([g.k])
	var o := rost.ort(g.k)
	for hops in int(Piercing.zahlen(Spiel.bal)["umbau"]["treffer"]) - 1:
		var best := INF
		var naechste := g.k
		for k in da:
			var d := rost.ort(k).distance_to(o)
			if d > 2.5 and d < best and k not in weg:
				best = d
				naechste = k
		weg.append(naechste)
		o = rost.ort(naechste)
		rost.verteilen(PackedInt32Array([naechste]), je, von)
	_prisma_zeigen.rpc(weg)

var _prisma_uhr := 0.0

@rpc("authority", "call_local", "unreliable")
func _prisma_zeigen(weg: PackedInt32Array) -> void:
	if _uhr < _prisma_uhr:
		return
	_prisma_uhr = _uhr + 1.0
	for i in weg.size():
		if weg[i] >= 0 and weg[i] < rost.liste.size():
			var o := rost.ort(weg[i])
			get_tree().create_timer(0.14 * i, false).timeout.connect(func() -> void:
				Klang.spiele("klang_prisma_%d" % mini(i, 3), o, 1.0, 0.7)
				welt.effekte.zeigen("glitzer", o))
			rost.surren(weg[i])

@rpc("authority", "call_remote", "reliable")
func rost_stand(ks: PackedInt32Array, werte: PackedFloat32Array) -> void:
	rost.stand_setzen(ks, werte)

# ---------- Bäuche ----------

func _baeuche_waehlen() -> void:
	_wandern = float(Piercing.zahlen(Spiel.bal)["gabel"]["wandert_nach_s"])
	var da := rost.erreichbare()
	var aus := PackedInt32Array()
	var saat := randi() & 0xffff
	for i in Piercing.baeuche(Spiel.bal, rost.orte(da), saat):
		aus.append(da[i])
	_baeuche_setzen.rpc(aus, saat)

@rpc("authority", "call_local", "reliable")
func _baeuche_setzen(ks: PackedInt32Array, saat: int) -> void:
	baeuche = PackedInt32Array()
	for k in ks:
		if rost.am_ring(k):
			baeuche.append(k)
	_saat = saat
	_blass = 0.0
	for g: Gabel in gabeln.values():
		g.bauch = -1
	_im_bauch.clear()
	for k in baeuche:
		var drin := PackedInt32Array()
		for q in rost.ring.size():
			if rost.ort_metall(q).distance_to(rost.ort_metall(k)) < Piercing.BAUCH_M:
				drin.append(q)
		_im_bauch.append(drin)

## Loser Rost ordnet sich in jedem Bauch zu einer Klangfigur, und die Platten darin zittern. Klingt dort eine Gabel, springt alles an.
func _muster_zeigen(dt: float) -> void:
	_blass = minf(1.0, _blass + dt / 0.8)
	var klingt := {}
	var unten := PackedVector4Array()
	for g: Gabel in gabeln.values():
		if _uhr <= g.bis:
			klingt[g.bauch] = true
			if g.k >= 0 and (g.tief or not rost.am_ring(g.k)): # auch der Staub am Boden tanzt mit
				var o := rost.ort(g.k)
				unten.append(Vector4(o.x, o.z, (g.k + _saat) % 8, minf(1.0, g.seit * 0.8)))
	var schlag := exp(-Klang.takt.phase() * 2.5)
	var figuren := PackedVector4Array()
	for q in baeuche.size():
		var p := rost.ring[baeuche[q]]
		var an := klingt.has(q)
		figuren.append(Vector4(fposmod(p.x / TAU, 1.0), fposmod(p.y / TAU, 1.0), (q + _saat) % 8, (1.0 if an else 0.55 + 0.15 * schlag) * _blass))
		for k: int in _im_bauch[q]:
			if rost.sitzt(k):
				rost.surren(k, (0.75 if an else 0.22 + 0.2 * schlag) * _blass)
	Look.ring_muster(figuren)
	Look.boden_figuren(unten)

# ---------- Jedes Bild ----------

func klingt(g: Gabel) -> bool:
	return _uhr <= g.bis

## Nach dem Riesenrad sitzen andere Platten oben: Die Bäuche ziehen um.
func neu_verteilen() -> void:
	_wandern = 0.0
	rost.geaendert = true

func _process(dt: float) -> void:
	_uhr += dt
	if rost.geaendert:
		rost.geaendert = false
		_gravur_pruefen()
	_blank_werden(dt)
	_drehen_zeigen()
	_muster_zeigen(dt)
	_toenen(dt)
	_wellen(dt)
	_fegen -= dt
	if _fegen <= 0.0:
		_fegen = FEGEN_S
		_boden_wandert()
	if _flugrost_los:
		_flugrost_fallen()
	_seilschaft(dt)
	_wieder_da()
	if not Spiel.bin_gastgeber() or Spiel.stand.unten_offen() or laeuten.laeuft():
		return
	_wandern -= dt
	if _wandern <= 0.0 and not ereignisse.dreht() or not baeuche.is_empty() and not rost.erreichbare().is_empty() and Array(baeuche).all(func(k: int) -> bool: return not rost.liste[k].frei):
		_baeuche_waehlen()
	_regnen(dt)

## Der Ring brummt, erst scheppernd, mit jeder freien Platte reiner. Jeder Buchstabe gibt der Musik einen Ton dazu.
func _toenen(dt: float) -> void:
	var s := rost.sauber()
	Klang.takt.ring(s)
	Klang.takt.buchstaben = buchstaben_frei().size()
	var nah := clampf(1.0 - absf(float(Piercing.lage(Spiel.bal, welt.ich.auge())[2])) / 12.0, 0.0, 1.0) if welt.ich.im_nabel() else 0.0
	Klang.schleife("rost_rieselt", 0.6 * nah if nachregen > 0.0 or _regen > 0.0 else 0.0)
	Klang.schleife("fresser_brummt", 0.5 * welt.ich.saugen.anlauf * (0.3 + 0.7 * welt.ich.saugen.fuellung()) if Spiel.frei("rostfresser") else 0.0, 1.25 - 0.55 * welt.ich.saugen.fuellung())

## Rostregen: Der verteilte Teil kommt am übrigen Ring an, auch noch eine Minute, nachdem ihr aufgehört habt.
func _regnen(dt: float) -> void:
	var haelt := Spiel.frei("rostregen")
	var klingt := false
	for g: Gabel in gabeln.values():
		if _uhr <= g.bis:
			g.seit += dt
			klingt = true
			if g.seit >= REGEN_AB_S and haelt:
				nachregen = float(Piercing.zahlen(Spiel.bal)["rostregen"]["haelt_s"])
				_regen_kraft = Piercing.regen_teilen(Spiel.bal, g.kraft, true).y
	if not klingt and nachregen > 0.0:
		nachregen -= dt
		_regen += _regen_kraft * dt
	_regen_uhr -= dt
	if _regen_uhr > 0.0 or _regen <= 0.0:
		return
	_regen_uhr = REGEN_S
	var da := rost.erreichbare()
	if da.is_empty():
		da = rost.felsen()
	rost.verteilen(da, _regen, Vector3.ZERO)
	_regen = 0.0

## Was Roboter und Milben schaffen, knabbern sie zum Teil vom Ring: eine Platte nach der anderen, die am weitesten gelöste zuerst.
## Gibt zurück, wie viele Flocken dafür nicht vom Boden kommen. Nur beim Gastgeber.
func helfer_trug(stuecke: float) -> float:
	if laeuten.laeuft() or ereignisse.dreht():
		return 0.0
	var teil := stuecke * (KNABBERN_SEIL if Spiel.frei("seilschaft") else KNABBERN)
	_knabber += teil
	if _knabbert < 0 or not rost.liste[_knabbert].frei:
		_knabbert = -1
		for k in rost.erreichbare():
			if _knabbert < 0 or rost.liste[k].arbeit > rost.liste[_knabbert].arbeit:
				_knabbert = k
	if _knabbert < 0:
		return 0.0
	if rost.abknabbern(_knabbert, _knabber):
		_knabber = 0.0
	return teil

## Tiefer Ton: Alles Lose rutscht dorthin, wohin man schaut. Ziehen zwei, gilt die Mitte.
func _boden_wandert() -> void:
	var z: Dictionary = Piercing.zahlen(Spiel.bal)["tiefer_ton"]
	var hin := Vector3.ZERO
	var orte: Array[Vector3] = []
	for wer: int in gabeln:
		var g: Gabel = gabeln[wer]
		if g.tief and _uhr <= g.bis and welt.spieler.has(wer):
			hin += Vector3(sin(g.gier), 0, cos(g.gier))
			orte.append(welt.spieler[wer].ort)
	if orte.is_empty() or hin.length_squared() < 0.01:
		return
	hin = hin.normalized()
	var weit := float(z["radius_m"])
	var tempo := float(z["zug_m_s"])
	var feld := welt.fusselfeld
	var m := welt.schichtwelt.masse
	for o in orte:
		o.y = welt.gelaende.hoehe(o.x, o.z)
		for i in feld.im_kegel(o, Vector3.UP, weit, -1.0):
			feld.zupfen(i, hin * maxf(0.0, tempo * 1.3 - feld.tempo_von(i).dot(hin)) + Vector3.UP * randf() * 0.5)
		for k in 7:
			var a := randf() * TAU
			var r := weit * sqrt(randf())
			var p := o + Vector3(sin(a) * r, 0, cos(a) * r)
			var q := p + hin * 1.5
			if Masse.liegt_drin(p.x, p.z) and Masse.liegt_drin(q.x * 1.05, q.z * 1.05):
				m.schuetten(q.x, q.z, m.nehmen(p.x, p.z, 2.5, 1.3), 1.3)

# ---------- Gravur ----------

## Nummern der Buchstaben, die für immer frei sind
static func buchstaben_frei() -> Array:
	return Piercing.freie(int(Spiel.stand.rocko.get("gravur", 0)))

func _gravur_pruefen() -> void:
	if _schrift.is_empty():
		_schrift = Piercing.buchstabenplatten(Spiel.bal)
	var maske := int(Spiel.stand.rocko.get("gravur", 0))
	var neu := maske
	for q in _schrift.size():
		if not rost.sitzt(_schrift[q]):
			neu |= 1 << q
			if _gelesen & 1 << q == 0:
				_gelesen |= 1 << q
				if _uhr > 1.0:
					_leuchtet = 1.0
					Klang.spiele("buchstabe_%d" % q, rost.ort(_schrift[q]))
					if Spiel.frei("gravur"):
						welt.hinweis.emit("Ein Buchstabe ist frei:  %s" % Piercing.spruch(Spiel.bal, Piercing.freie(neu)))
	if neu != maske and Spiel.bin_gastgeber():
		Spiel.rocko_merken("gravur", neu)

# ---------- Zu sehen ----------

## Ein Schlag läuft als heller Reif durch das Metall.
func anschlagen(o: Vector3, _staerke: float) -> void:
	_welle = 0.0
	_welle_ab = float(Piercing.lage(Spiel.bal, o)[0])
	for k in rost.ring.size():
		if rost.sitzt(k):
			rost.surren(k, 0.8)
	if Spiel.bin_gastgeber() and rost.schoen:
		_flugrost_los = true
		rost.alles_faellt = true

## Hat der Ring schon einmal geläutet, genügt ein Schlag: Der Rost fällt dort, wo die Welle gerade ankommt. Was noch im Boden steckt, fällt ab, sobald es auftaucht.
func _flugrost_fallen() -> void:
	for k in rost.erreichbare():
		if _welle < 0.0 or _welle * WELLE_TEMPO > PI or absf(angle_difference(_welle_ab, rost.ring[k].x + rost.dreh)) < _welle * WELLE_TEMPO:
			rost.arbeiten(k, rost.noetig(k), 0.0, Vector3.ZERO)

func _wellen(dt: float) -> void:
	_leuchtet = maxf(0.0, _leuchtet - dt / 3.0)
	_metall.set_shader_parameter("gravur_licht", _leuchtet)
	_metall.set_shader_parameter("welle", _welle)
	_metall.set_shader_parameter("welle_ort", fposmod((_welle_ab - rost.dreh) / TAU, 1.0))
	_metall.set_shader_parameter("beben", exp(-_welle * 0.8) if _welle >= 0.0 else 0.0)
	Look.ring_schwung(0.5 * sin(_welle * 5.0) * exp(-_welle) if _welle >= 0.0 else 0.0)
	if _welle < 0.0:
		return
	if _welle > WELLE_AUS:
		_welle = -1.0
		return
	var vor := _welle
	_welle += dt
	if vor * WELLE_TEMPO > PI:
		return
	for s: float in [-1.0, 1.0]:
		var w := _welle_ab + s * _welle * WELLE_TEMPO
		if int(vor * 14.0) != int(_welle * 14.0):
			welt.effekte.zeigen("glitzer", Piercing.punkt(Spiel.bal, w, randf() * TAU, 0.3))

## Kletterseilschaft: eine Kette aus Milben vom Ring zum ersten Trichter
func _seilschaft(dt: float) -> void:
	if not Spiel.frei("seilschaft") or laeuten.laeuft() or welt.schichtwelt.trichter.liste.is_empty():
		for m in _kette:
			m.visible = false
		return
	if _kette.is_empty():
		for k in KETTE:
			var m := Modelle.laden("milbe")
			for n: String in ["Hut_*", "Koffer", "Klammer", "Zunge"]:
				for h: Node3D in m.find_children(n, "Node3D", true, false):
					h.visible = false
			var seilzeug := Modelle.laden("kletterseil").find_child("Koerper", true, false) as Node3D
			for t: Node3D in seilzeug.get_children():
				t.owner = null
				t.reparent(m.find_child("Koerper", true, false), false)
			var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
			ap.play("haengen_reichen")
			ap.speed_scale = 0.0 # läuft im Takt der Musik, siehe unten
			add_child(m)
			_kette.append(m)
		_seil = Seil.new()
		_seil.dicke = 0.05
		add_child(_seil)
	var t := welt.schichtwelt.trichter.liste[0]
	var unten := Vector3(t.x, welt.gelaende.hoehe(t.x, t.z) + 3.4, t.z)
	var w := 0.75 if t.x > 0.0 else -0.75
	var oben_ := Piercing.punkt(Spiel.bal, w, PI * 0.5 if t.z > 0.0 else -PI * 0.5, 0.1)
	_seil.visible = true
	_seil.spannen(oben_, unten, 0.6, dt)
	var schlag := Klang.takt.schlag()
	for k in _kette.size():
		var f := (k + 0.6) / _kette.size()
		var p := oben_.lerp(unten, f) + Vector3.DOWN * sin(f * PI) * 1.3
		var hieb := exp(-fposmod(schlag - k * 0.15, 1.0) * 5.0)
		_kette[k].visible = true
		_kette[k].position = p + Vector3.UP * (welt.gelaende.luft - 0.55 + 0.12 * hieb)
		_kette[k].rotation = Vector3(0, atan2(-t.x, -t.z), 0.1 * hieb)
		(_kette[k].find_child("AnimationPlayer", true, false) as AnimationPlayer).seek(fposmod((schlag - k * 0.15) * 0.5, 1.0), true)
	_hepp -= dt
	if _hepp <= 0.0:
		_hepp = 3.0
		Klang.spiele("seilschaft_hepp" if randf() < 0.8 else "seilschaft_kichern", _kette[KETTE / 2].position, 1.0, 0.45)

var _seil: Seil

## Wer kopfüber gespeichert hat, hängt nach dem Laden wieder dort.
func _wieder_da() -> void:
	if _gesichert.is_empty() or welt.ich == null or not Spiel.laeuft:
		return
	var a: Array = _gesichert.get(Spiel.profil, [])
	_gesichert.clear()
	if a.size() == 4 and Spiel.frei("magnetschuhe") and not Spiel.stand.unten_offen():
		var s := welt.ich
		s.gier = 0.0
		s.nick = 0.0
		s.ring.haften(float(a[0]) + rost.dreh, float(a[1]), false)
		s.gier = float(a[2])
		s.nick = float(a[3])

# ---------- Tasten und Hinweise ----------

func benutzen(st: Steuerung) -> bool:
	return laeuten.benutzen(st) or ereignisse.benutzen(st)

## Was gerade am Bildrand steht, "" = nichts
func aufforderung(s: Spieler) -> String:
	var t := laeuten.aufforderung()
	if t == "":
		t = ereignisse.aufforderung()
	if t != "" or not s.im_nabel():
		return t
	if s.werkzeug in ["stimmgabel", "klangprisma"]:
		var g := s.gabel
		if g.an and g.ziel >= 0:
			return "%s  %d %%" % ["Der ganze Ring schwingt mit!" if g.bauch >= 0 else "Es surrt …", roundi(rost.liste[g.ziel].arbeit * 100.0)]
		if g.ziel >= 0 and Spiel.stand.anteil(Spiel.bal) < 0.15:
			return "Linke Maustaste halten: Stimmgabel ansetzen"
	return ""

func _exit_tree() -> void:
	_metall.set_shader_parameter("welle", -1.0) # die nächste Welt fängt mit einem ruhigen Ring an
	Klang.takt.ring(0.0)
	Klang.takt.buchstaben = 0
	for n: String in ["rost_rieselt", "rost_surrt", "gabel_ton", "gabel_tief", "gabel_hoch", "fresser_brummt"]:
		Klang.schleife(n, 0.0)
