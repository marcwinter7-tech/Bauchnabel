class_name Lichtwerk
extends Node3D
## Schicht 9: alle Laserpointer und ihre Strahlen. Jeder rechnet die Strahlen selbst, zehnmal je Sekunde, dazwischen laufen sie weich.
## Die Arbeit im Kristall rechnet nur der Gastgeber. Spiegel stehen in spiegelwerk.gd, die Regeln in logik/salzkristalle.gd.

const TAKT := 0.1
const ARBEIT_S := 0.2
const NAH := 2.2                      # so nah nimmt E den Ständer auf
const MUENDUNG := Vector3(0, 1.1, 0.42)
const VERWAIST_S := 60.0
const TOENE := ["ffd9a0", "bfe0ff", "ffbfd8", "c4f5cd"]  # jeder Spieler hat seinen eigenen Lichtton
const AKKORD_S := 2.0

class Pointer:
	var wer := 1                      # Spieler, 0 = gerade nicht da
	var profil := "gastgeber"
	var an := false
	var ort := Vector3.ZERO
	var hin := Vector3.FORWARD
	var bild: Node3D                  # steht auf dem Ständer. Leer = in der Hand
	var allein := 0.0                 # so lange ist sein Besitzer schon weg
	var lauf: Salzkristalle.Lauf

var welt: Welt
var spiegel: Spiegelwerk
var milben: Leuchtmilben
var hand: Dictionary = {}             # Spieler -> Pointer
var staender: Dictionary = {}         # Profil -> Pointer
var tonbuch := Salzkristalle.Tonbuch.new()
var klingt := PackedByteArray([0, 0, 0, 0, 0, 0, 0])
var dunkel := false                   # Durchbruch: Batterie leer
var im_licht := 0                     # Kristalle, die gerade getroffen werden
var messung := {"zeit": 0.0, "an": 0.0, "staender": 0.0, "treffer": 0.0}  # für den automatischen Spieler
var ziele := {}                       # Kristall -> Spieler, deren Licht dort eintritt
var _z: Dictionary
var _netz: Array[MultiMeshInstance3D]
var _stuecke: Dictionary = {}         # Schlüssel -> [von, nach, Farbe, Kraft, Flackern, Kraft jetzt]
var _uhr := 0.0
var _arbeit_uhr := 0.0
var _sende_uhr := 0.0
var _war_an := false
var _akkord: Dictionary = {}          # Kristall -> Zeit
var _zeit := 0.0
var _anstoss: Dictionary = {}

func kristalle() -> Kristalle:
	return welt.schichtwelt.brocken as Kristalle

func aufbauen(w: Welt, d: Dictionary) -> void:
	welt = w
	name = "Lichtwerk"
	_z = Salzkristalle.zahlen(Spiel.bal)
	tonbuch.braucht = int(_z["ton"]["treffer"])
	tonbuch.fenster = float(_z["ton"]["fenster_s"])
	_netz = Look.strahlen_bauen(self, Salzkristalle.ALLE)
	spiegel = Spiegelwerk.new()
	spiegel.name = "Spiegelwerk"
	add_child(spiegel)
	spiegel.aufbauen(self, d.get("spiegel", []))
	milben = Leuchtmilben.new()
	add_child(milben)
	milben.aufbauen(self)
	for a: Array in d.get("staender", []):
		_hinstellen(str(a[0]), 1 if a[0] == "gastgeber" else 0, _v(a[1]), _v(a[2]))
	kristalle().zersprungen.connect(_zersprungen)

static func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])

static func _l(v: Vector3) -> Array:
	return [snappedf(v.x, 0.001), snappedf(v.y, 0.001), snappedf(v.z, 0.001)]

func packen() -> Dictionary:
	var l := []
	for p: String in staender:
		var s: Pointer = staender[p]
		l.append([p, _l(s.ort), _l(s.hin)])
	return {"staender": l, "spiegel": spiegel.packen()}

func auspacken(d: Dictionary) -> void:
	for p: String in staender.keys():
		_weg(p)
	for a: Array in d["staender"]:
		_hinstellen(a[0], _spieler_zu(a[0]), _v(a[1]), _v(a[2]))
	spiegel.auspacken(d["spiegel"])

func _spieler_zu(profil: String) -> int:
	for id: int in welt.spieler:
		if Spiel.profil_von(id) == profil:
			return id
	return 0

static func ton(id: int) -> Color:
	return Color(TOENE[maxi(0, Netz.mitspieler.find(id)) % TOENE.size()])

# ---------- In der Hand ----------

## Vom Laserpointer in jedem Bild: Hier fängt der Strahl an, dorthin geht er.
func halten(an: bool, ort: Vector3, hin: Vector3) -> void:
	var p := _hand(welt.ich.id)
	p.an = an and not dunkel
	p.ort = ort
	p.hin = hin
	if Netz.verbunden and (p.an != _war_an or p.an and _sende_uhr <= 0.0):
		_sende_uhr = TAKT
		if p.an:
			_zeigt.rpc(ort, hin)
		else:
			_aus.rpc()
	if p.an != _war_an:
		_war_an = p.an
		_uhr = 0.0

func _hand(id: int) -> Pointer:
	if not hand.has(id):
		var p := Pointer.new()
		p.wer = id
		p.profil = Spiel.profil_von(id)
		hand[id] = p
	return hand[id]

@rpc("any_peer", "call_remote", "unreliable_ordered")
func _zeigt(ort: Vector3, hin: Vector3) -> void:
	if ort.is_finite() and hin.is_finite() and hin.length_squared() > 0.5 and Spiel.frei("laser"):
		var p := _hand(multiplayer.get_remote_sender_id())
		p.an = true
		p.ort = ort
		p.hin = hin.normalized()
		p.allein = 0.0

@rpc("any_peer", "call_remote", "reliable")
func _aus() -> void:
	_hand(multiplayer.get_remote_sender_id()).an = false

# ---------- Auf dem Ständer ----------

func mein_staender() -> Pointer:
	return staender.get(Spiel.profil)

func staender_nah(p: Vector3) -> bool:
	var s := mein_staender()
	return s != null and Vector2(s.ort.x - p.x, s.ort.z - p.z).length() < NAH and absf(s.ort.y - 1.1 - p.y) < 2.5

func abstellen(fuss: Vector3, hin: Vector3) -> void:
	_stellen.rpc(fuss, hin)

func aufheben() -> void:
	_aufheben.rpc()

@rpc("any_peer", "call_local", "reliable")
func _stellen(fuss: Vector3, hin: Vector3) -> void:
	if fuss.is_finite() and hin.is_finite() and hin.length_squared() > 0.5 and Spiel.frei("laser"):
		var wer := welt._absender()
		_hinstellen(Spiel.profil_von(wer), wer, fuss + Vector3.UP * MUENDUNG.y, hin.normalized())
		_hand(wer).an = false
		Klang.spiele("spiegel_setzt", fuss, 0.85)

@rpc("any_peer", "call_local", "reliable")
func _aufheben() -> void:
	_weg(Spiel.profil_von(welt._absender()))

@rpc("authority", "call_local", "reliable")
func _zurueck(profil: String) -> void:
	_weg(profil)
	if profil == Spiel.profil:
		welt.hinweis.emit("Der Laserpointer ist zurück in deiner Tasche.")

func _hinstellen(profil: String, wer: int, ort: Vector3, hin: Vector3) -> void:
	_weg(profil)
	var s := Pointer.new()
	s.profil = profil
	s.wer = wer
	s.an = true
	s.ort = ort
	s.hin = hin
	s.bild = Modelle.laden("laserpointer_welt")
	add_child(s.bild)
	s.bild.position = ort - Vector3.UP * MUENDUNG.y
	s.bild.rotation.y = atan2(hin.x, hin.z)
	(s.bild.find_child("Pointer", true, false) as Node3D).rotation.x = -asin(clampf(hin.y, -1.0, 1.0))
	var ap := s.bild.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap:
		ap.play("hinstellen")
	_aufsatz(s)
	staender[profil] = s

func _aufsatz(s: Pointer) -> void:
	var w := Kaeufe.gewaehlt(Spiel.bal, Spiel.stand, s.profil, "laser")
	for a: String in ["prisma", "brennglas"]:
		(s.bild.find_child("kauf_" + a, true, false) as Node3D).visible = w == a

func _weg(profil: String) -> void:
	if staender.has(profil):
		(staender[profil] as Pointer).bild.queue_free()
		staender.erase(profil)

func mitspieler_weg(id: int) -> void:
	hand.erase(id)
	spiegel.mitspieler_weg(id)

## E: den eigenen Ständer aufnehmen oder den Pointer hier abstellen. false = hier gibt es nichts zu tun
func benutzen() -> bool:
	if staender_nah(welt.ich.ort):
		aufheben()
		Klang.spiele_flach("aufheben")
		welt.ich.werkzeug_waehlen(2)
		return true
	return welt.ich.laser.abstellen()

# ---------- Rechnen ----------

func alle() -> Array[Pointer]:
	var l: Array[Pointer] = []
	for id: int in hand:
		if (hand[id] as Pointer).an and not staender.has((hand[id] as Pointer).profil):
			l.append(hand[id])
	for p: String in staender:
		l.append(staender[p])
	return l

func _process(dt: float) -> void:
	_zeit += dt
	_uhr -= dt
	_sende_uhr -= dt
	if _uhr <= 0.0:
		_uhr = TAKT
		_rechnen()
	_zeichnen(dt)
	_singen()
	_anstossen()
	if Spiel.laeuft and Spiel.bin_gastgeber() and not Spiel.stand.unten_offen():
		_arbeit_uhr += dt
		if _arbeit_uhr >= ARBEIT_S:
			_arbeiten(_arbeit_uhr)
			_arbeit_uhr = 0.0
	_verwaist(dt)

func _rechnen() -> void:
	var k := kristalle()
	var r := k.strahlraum()
	r.spiegel = spiegel.liste()
	var visiere := {}
	for id: int in welt.spieler: # Wer sich in einen Strahl stellt, wird mit dem Visier zum Spiegel
		var s: Spieler = welt.spieler[id]
		if s.im_nabel():
			var v := Salzkristalle.Spiegel.new()
			v.id = -10 - id
			v.mitte = s.auge() + s.blick() * 0.25
			v.normale = s.blick()
			v.radius = 0.34
			visiere[id] = r.spiegel.size()
			r.spiegel.append(v)
	ziele = {}
	var muehle := false
	var ps := alle()
	for p in ps:
		p.lauf = Salzkristalle.strahlen(r, _quellen(p, int(visiere.get(p.wer, -1)) if p.bild == null else -1), float(_z["laser"]["reichweite_m"]), _teilungen(p))
		muehle = muehle or p.lauf.muehle
		for q: int in p.lauf.treffer:
			if not ziele.has(q):
				ziele[q] = []
			ziele[q].append(p.wer)
	im_licht = ziele.size()
	if muehle:
		Spiel.muehlenwerk.licht_s = 0.5
	spiegel.beschienen(ps)
	milben.beschienen(ps)
	klingt = tonbuch.klingt(_zeit) if Spiel.frei("glaston") else PackedByteArray([0, 0, 0, 0, 0, 0, 0])
	for q in k.liste.size():
		var zwei: bool = ziele.has(q) and (ziele[q] as Array).size() > 1
		k.licht_soll[q] = 1.0 if ziele.has(q) else (0.5 if klingt[k.farbe_nr(q)] else 0.0)
		k.weiss[q] = int(zwei)
		if zwei and _zeit - float(_akkord.get(q, -99.0)) > AKKORD_S * 4.0: # zwei Pointer in einem Kristall: ein Akkord
			for h: float in [1.0, 1.25, 1.5]:
				Klang.spiele("salz_ton_%d" % k.farbe_nr(q), k.ort_oben(q), h, 0.5)
			k.ring(q)
		if zwei:
			_akkord[q] = _zeit
	_ziele_zeigen(ps)
	_lichter(ps)

func _teilungen(p: Pointer) -> int:
	if Kaeufe.gewaehlt(Spiel.bal, Spiel.stand, p.profil, "laser") == "brennglas":
		return 0
	return int(_z["laser"]["teilungen"] if Spiel.frei("spiegel") else _z["laser"]["teilungen_ohne_spiegel"])

func _quellen(p: Pointer, visier: int) -> Array:
	if Kaeufe.gewaehlt(Spiel.bal, Spiel.stand, p.profil, "laser") != "prisma":
		return [[_anfang(p), p.hin, -1, visier]]
	var l := Salzkristalle.faecher(_anfang(p), p.hin, int(_z["prisma"]["strahlen"]))
	for q: Array in l:
		q.append(visier)
	return l

## Auf dem Ständer kommt das Licht vorn aus dem Pointer, nicht aus seiner Mitte.
func _anfang(p: Pointer) -> Vector3:
	return p.ort + p.hin * MUENDUNG.z if p.bild else p.ort

## Kraft je Pointer, verteilt auf alles, was er trifft. Nur beim Gastgeber.
func _arbeiten(dt: float) -> void:
	var k := kristalle()
	messung["zeit"] += dt
	messung["treffer"] += im_licht * dt
	messung["an"] += dt * float(alle().size() > 0)
	messung["staender"] += dt * float(staender.size() > 0)
	for p in alle():
		if p.lauf == null or p.lauf.treffer.is_empty():
			continue
		var kraft := kraft_von(p.profil) * dt * (float(_z["laser"]["staender_kraft_mal"]) if p.bild else 1.0)
		var weit := PackedFloat32Array()
		for q: int in p.lauf.treffer:
			weit.append(fmod(k.liste[q].arbeit * Salzkristalle.SCHUEBE, 1.0))
		var prisma := Kaeufe.gewaehlt(Spiel.bal, Spiel.stand, p.profil, "laser") == "prisma"
		var arbeit := Salzkristalle.verteilen(kraft, p.lauf.treffer.keys(), 0.0 if prisma else float(_z["laser"]["anteil_vorn"]), weit)
		if Spiel.frei("glaston"):
			arbeit = Salzkristalle.mitschwingen(arbeit, klingt, k.raum, float(_z["ton"]["anteil_gleiche_farbe"]))
		_verteilen(arbeit, p.ort)

func _verteilen(arbeit: Dictionary, von: Vector3) -> void:
	var k := kristalle()
	for q: int in arbeit:
		k.belichten(q, arbeit[q], von)

## Sense und Peitsche: einmalige Arbeit an einem Kristall
func arbeit_melden(k: int, arbeit: float) -> void:
	_arbeit.rpc_id(1, k, arbeit)

@rpc("any_peer", "call_local", "reliable")
func _arbeit(k: int, arbeit: float) -> void:
	var s: Spieler = welt.spieler.get(welt._absender())
	if Spiel.bin_gastgeber() and s and k >= 0 and k < kristalle().liste.size() and arbeit > 0.0 and is_finite(arbeit):
		kristalle().belichten(k, minf(arbeit, kraft_von(Spiel.profil_von(s.id)) * 8.0), s.ort)

static func kraft_von(profil: String) -> float:
	return float(Spiel.werte(profil)["loesekraft"]) * float(Spiel.bal.roh["rechenmodell"]["loese_je_kraft"])

## Wer mit abgestelltem Pointer aus der Schicht geht, bekommt ihn nach einer Minute zurück.
func _verwaist(dt: float) -> void:
	if not Spiel.bin_gastgeber():
		return
	for p: String in staender.keys():
		var s: Pointer = staender[p]
		var b: Spieler = welt.spieler.get(_spieler_zu(p))
		s.wer = b.id if b else 0
		s.allein = 0.0 if b and b.im_nabel() else s.allein + dt
		if s.allein > VERWAIST_S:
			_zurueck.rpc(p)

# ---------- Zeigen ----------

func _farbe(f: int, wer: int) -> Color:
	return ton(wer) if f < 0 else Kristalle.farbe_von(f).lerp(ton(wer), 0.18)

func _ziele_zeigen(ps: Array[Pointer]) -> void:
	for e: Array in _stuecke.values():
		e[3] = 0.0
	for i in ps.size():
		var p := ps[i]
		var stark := 0.62 if p.bild else 1.0
		var brenn := Kaeufe.gewaehlt(Spiel.bal, Spiel.stand, p.profil, "laser") == "brennglas"
		for s: Array in p.lauf.stuecke:
			var schluessel := (hash(p.profil) & 0xffff) << 32 | int(s[5])
			var kraft := float(s[3]) * stark * (1.5 if brenn else 1.0)
			var war: Array = _stuecke.get(schluessel, [])
			if war.is_empty() or (war[1] as Vector3).distance_to(s[1]) > 3.0 and int(s[5]) > 7:
				# ein neuer Strahl wächst aus seinem Anfang heraus
				_stuecke[schluessel] = [s[0], (s[0] as Vector3).lerp(s[1], 0.25), _farbe(s[2], p.wer), kraft, 0.0, float(war[5]) * 0.4 if not war.is_empty() else 0.0, s[0], s[1]]
			else:
				war[2] = _farbe(s[2], p.wer)
				war[3] = kraft
				war[6] = s[0]
				war[7] = s[1]

func _zeichnen(dt: float) -> void:
	var f := 1.0 - exp(-dt * 20.0)
	var l := []
	var eigene := (hash(Spiel.profil) & 0xffff) << 32
	var ich: Pointer = hand.get(welt.ich.id)
	for schluessel: int in _stuecke.keys():
		var e: Array = _stuecke[schluessel]
		e[5] = move_toward(e[5], e[3], dt * 7.0)
		if e[5] <= 0.01 and e[3] <= 0.0:
			_stuecke.erase(schluessel)
			continue
		e[0] = (e[0] as Vector3).lerp(e[6], f)
		e[1] = (e[1] as Vector3).lerp(e[7], f)
		var erstes := schluessel & 0xffffffff
		if ich and ich.an and schluessel - erstes == eigene and erstes <= 7: # der eigene Strahl klebt an der Hand
			e[0] = ich.ort
		if e[5] > 0.01:
			l.append([e[0], e[1], e[2], e[5], e[4]])
	Look.strahlen_setzen(_netz, l)

## Bis zu vier Stellen, an denen das Licht wirklich aufblitzt
func _lichter(ps: Array[Pointer]) -> void:
	var l := []
	for p in ps:
		for s: Array in p.lauf.stuecke:
			if l.size() < 4 and int(s[4]) >= 0 and (l.is_empty() or p.lauf.stuecke.size() < 3 or (s[1] as Vector3).distance_to(l[-1][0]) > 5.0):
				l.append([s[1], float(s[3]) * (0.6 if p.bild else 1.0), _farbe(s[2], p.wer)])
	Look.salz_lichter(l, welt.schichtwelt.kathedrale.nacht if welt.schichtwelt.kathedrale else 0.0)

# ---------- Klingen ----------

var _summt := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0])

## Solange Licht darin ist, singt ein Kristall leise seinen Ton.
func _singen() -> void:
	var k := kristalle()
	var soll := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0])
	var o := welt.ich.ort
	for q: int in ziele:
		if k.raum.hoch[q] > 0.05:
			var f := k.farbe_nr(q)
			soll[f] = maxf(soll[f], clampf(1.15 - k.raum.mitte[q].distance_to(o) / 17.0, 0.0, 1.0) * (0.5 + 0.5 * k.liste[q].arbeit))
	for f in 7:
		_summt[f] = lerpf(_summt[f], soll[f], 0.08)
		Klang.schleife("salz_summt_%d" % f, _summt[f] * 0.55, 1.0)

## Jemand hat einen Kristall angestupst oder getroffen: Er klingt bei allen.
func anklingen(k: int, staerke := 0.8) -> void:
	if k < 0 or _zeit - float(_anstoss.get(k, -9.0)) < 0.35 or kristalle().liste[k].rest <= 0.0:
		return
	_anstoss[k] = _zeit
	_klang.rpc(k, staerke)

@rpc("any_peer", "call_local", "unreliable")
func _klang(k: int, staerke: float) -> void:
	if k >= 0 and k < kristalle().liste.size() and is_finite(staerke):
		kristalle().klingen(k, clampf(staerke, 0.1, 1.0))
		_gehoert(k)

func _zersprungen(k: int, _ort: Vector3) -> void:
	_gehoert(k)

signal ton_gehoert(farbe: int)

## Drei verschiedene Kristalle derselben Farbe kurz nacheinander: Alle dieser Farbe schwingen mit.
func _gehoert(k: int) -> void:
	var f := kristalle().farbe_nr(k)
	ton_gehoert.emit(f)
	if Spiel.bin_gastgeber() and Spiel.frei("glaston") and tonbuch.klang(_zeit, k, f):
		_schwingt.rpc(f)

@rpc("authority", "call_local", "reliable")
func _schwingt(f: int) -> void:
	tonbuch.bis[f] = _zeit + tonbuch.fenster
	var ks := kristalle()
	Klang.spiele_flach("salz_ton_%d" % f, 0.5, 0.8)
	Klang.spiele_flach("salz_ton_%d" % f, 1.0, 0.6)
	var n := 0
	for k in ks.liste.size():
		if ks.farbe_nr(k) == f and ks.raum.hoch[k] > 0.05 and n < 8:
			n += 1
			ks.ring(k)

## Wer im Laufen gegen einen Kristall stößt, bringt ihn zum Klingen.
var _beruehrt := -1

func _anstossen() -> void:
	var s := welt.ich
	var k := kristalle()
	var o := s.ort + s.laufwunsch * 0.35
	if not s.im_nabel() or not k.im_weg(o, 0.42):
		_beruehrt = -1
		return
	var q := Salzkristalle.naechster(k.raum, o)
	if q != _beruehrt and s.laufwunsch.length_squared() > 0.2:
		_beruehrt = q
		anklingen(q, 0.7)

## Ein Schuss fliegt los: Was er trifft, klingt.
func geschossen(ort: Vector3, hin: Vector3) -> void:
	var t := Salzkristalle.trifft(kristalle().raum, ort, hin.normalized(), 22.0)
	if int(t[1]) >= 0:
		var k: int = t[1]
		get_tree().create_timer(float(t[0]) / maxf(hin.length(), 1.0), false).timeout.connect(anklingen.bind(k, 0.75))
