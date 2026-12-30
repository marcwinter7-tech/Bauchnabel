class_name Nachhall
extends Node3D
## Die beiden Knöpfe nach dem neunten Nieser, sie gelten in jeder Schicht: die Dachlawine (ein Schuss auf einen First, und alles
## darüber rutscht) und die Echoantwort (C lange halten: Der Riese antwortet im Schlaf).

const LAWINE_S := 2.0                  # so viel Arbeit steckt in einer Dachlawine, in Sekunden Lösekraft
const RUFT_S := 1.2
const ANTWORT_S := 2.6
const BEBEN_R := 14.0

var welt: Welt
var echo_wartet := 0.0
var gerufen := 0                       # nur zum Messen
var gerutscht := 0
var _rutscht: Dictionary = {}          # Straße oder Feld -> Sekunden, bis es wieder geht
var _haelt := 0.0
var _antwort := -1.0

func aufbauen() -> void:
	name = "Nachhall"

func _process(dt: float) -> void:
	echo_wartet = maxf(0.0, echo_wartet - dt)
	for k: String in _rutscht.keys():
		_rutscht[k] -= dt
		if _rutscht[k] <= 0.0:
			_rutscht.erase(k)
	_rufen(dt)
	if _antwort >= 0.0:
		_antwort += dt
		if _antwort > ANTWORT_S:
			_antwort = -1.0
			_beben()

# ---------- Echoantwort ----------

func _rufen(dt: float) -> void:
	var st := welt.ich.steuerung
	if not Spiel.frei("echoantwort") or not st.blasen or not welt.ich.im_nabel():
		_haelt = 0.0
		return
	var vorher := _haelt
	_haelt += dt
	if vorher < RUFT_S and _haelt >= RUFT_S and echo_wartet <= 0.0 and welt.kitzel.regel.pause > 0.0:
		_ruf.rpc()

@rpc("any_peer", "call_local", "reliable")
func _ruf() -> void:
	if echo_wartet > 0.0 or not Spiel.frei("echoantwort"):
		return
	echo_wartet = float(Kleinstadt.zahlen(Spiel.bal)["echoantwort"]["alle_s"])
	gerufen += 1
	_antwort = 0.0
	Klang.spiele_flach("echoantwort_0")
	welt.hinweis.emit("„Hallooo?“ … „… lo …“")

func _beben() -> void:
	Klang.spiele_flach("riese3_grunzt")
	welt.ich.wackeln(0.7)
	var sw := welt.schichtwelt
	if sw == null:
		return
	var o := welt.ich.ort
	welt.fusselfeld.stossen(o, BEBEN_R, Vector3.UP * 5.0)
	for b in sw.brocken.liste: # alles Halbgelöste zittert
		if b.arbeit > 0.05 and b.rest > 0.0:
			b.neig.stoss(Vector3(randf_range(-2, 2), 2.0, randf_range(-2, 2)))
			sw.masse.lockern(b.x, b.z, 2.5, 0.8)

# ---------- Dachlawine ----------

## Der eigene Schuss: Trifft er gleich einen First, meldet das den Rutsch.
func geschossen(ort: Vector3, tempo: Vector3) -> void:
	var sw := welt.schichtwelt
	if sw == null or not Spiel.frei("dachlawine"):
		return
	var p := ort
	var v := tempo
	for k in 45:
		v.y -= Fusselfeld.SCHWERKRAFT * 0.03
		p += v * 0.03
		if sw.kleinstadt:
			var br := sw.brocken as Haeuser
			for i in br.liste.size():
				var b := br.liste[i]
				if b.frei and br.stufen_weg(b) == 0 and Vector2(p.x - b.x, p.z - b.z).length() < b.radius and absf(p.y - br.oben(b) + b.radius * 0.4) < b.radius * 0.7:
					_treffer("s%d" % br.strasse[i], p)
					return
		if p.y < welt.gelaende.hoehe(p.x, p.z):
			if not sw.kleinstadt:
				_treffer("f%d_%d" % [roundi(p.x / 8.0), roundi(p.z / 8.0)], p)
			return

func _treffer(wo: String, p: Vector3) -> void:
	if not _rutscht.has(wo):
		_rutsch.rpc(wo, p)

@rpc("any_peer", "call_local", "reliable")
func _rutsch(wo: String, p: Vector3) -> void:
	var sw := welt.schichtwelt
	if sw == null or not Spiel.frei("dachlawine") or not p.is_finite() or _rutscht.has(wo):
		return
	_rutscht[wo] = float(Kleinstadt.zahlen(Spiel.bal)["dachlawine"]["je_strasse_s"])
	gerutscht += 1
	Klang.spiele("dachlawine", p)
	var wer := welt._absender()
	var kraft := float(Spiel.werte(Spiel.profil_von(wer))["loesekraft"]) * float(Spiel.bal.roh["rechenmodell"]["loese_je_kraft"])
	if sw.kleinstadt:
		var br := sw.brocken as Haeuser
		var ziele := PackedInt32Array()
		var fehlt := PackedFloat64Array()
		for i in br.liste.size():
			if br.strasse[i] == int(wo.trim_prefix("s")) and br.liste[i].frei:
				ziele.append(i)
				fehlt.append(br.fehlt(i))
				br.liste[i].neig.stoss(Vector3.UP * 3.0)
				welt.effekte.zeigen("staub", br.ort(i) + Vector3.UP * br.liste[i].radius)
		if Spiel.bin_gastgeber() and not ziele.is_empty():
			var teile := Kleinstadt.kraft_teilen(kraft * LAWINE_S, ziele, fehlt, br.naechstes(p, ziele))
			for i: int in teile:
				br.arbeiten_mit(i, teile[i], p, "")
	else:
		sw.masse.lockern(p.x, p.z, 5.0, 2.0)
		welt.effekte.zeigen("staub", p)

func aufforderung() -> String:
	return "C halten: In die Falten rufen" if Spiel.frei("echoantwort") and echo_wartet <= 0.0 and welt.ich.im_nabel() and welt.kitzel.regel.pause > 10.0 and _haelt <= 0.0 and gerufen == 0 else ""
