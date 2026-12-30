class_name Parade
extends Node3D
## Ende von Schicht 20. Sieben Planeten bleiben übrig. Man zieht sie mit dem Lasso auf eine Linie, dann genügt ein Schubs.
## Der Gastgeber zählt, die Bewegung ab dem Schubs läuft bei allen nach derselben Uhr.

enum P { WARTET, SAMMELN, STILL, BEREIT, ROLLT, GEGEN, FALTE, SCHLITZ, FERTIG }
const N := 7
const ABSTAND := 8.6
const GROSS := [2.9, 2.6, 3.1, 2.5, 2.9, 2.7, 3.0]
const ZIEHT_M_S := 5.5
const HILFE_M_S := 3.0
const STILL_S := 4.0
const VON_SELBST_S := 40.0
const KLACK_S := 0.95
const HINAUS_S := 5.0
const FALTE_S := 7.0
const SCHLITZ_S := 6.5
const HIMMEL_R := 79.0

var welt: Welt
var raum: Sternenraum
var phase := P.WARTET
var uhr := 0.0
var wartet := 0.0                     # seit Beginn des Sammelns
var sitzt := PackedByteArray()        # rastet auf seinem Platz
var _bilder: Array[Node3D] = []
var _haut: Array[MeshInstance3D] = []
var _orte := PackedVector3Array()
var _zieher: Dictionary = {}          # [Spieler, Planet] -> bis wann
var _linie: MeshInstance3D
var _abgleich := 0.0
var _blick := 0.0
var _seil: Dictionary = {}
var _zeit := 0.0
var schnell := false                  # nach einem Nieser geht es von selbst

func aufbauen(w: Welt, r: Sternenraum, d: Dictionary) -> void:
	welt = w
	raum = r
	name = "Parade"
	sitzt.resize(N)
	for k in N:
		_orte.append(Vector3.ZERO)
	if bool(d.get("fertig", false)) or Spiel.stand.schicht_nr == 20 and Spiel.stand.unten_offen():
		phase = P.FERTIG
		_bilder_bauen()
		_endstand()
	elif d.has("orte"):
		phase = P.SAMMELN
		wartet = float(d.get("wartet", 0.0))
		_bilder_bauen()
		var l: Array = d["orte"]
		for k in mini(N, l.size()):
			_orte[k] = Vector3(l[k][0], l[k][1], l[k][2])
			sitzt[k] = int(l[k][3])
		if sitzende() == N:
			_weiter(P.STILL)

func packen() -> Dictionary:
	if phase == P.WARTET:
		return {}
	if phase >= P.ROLLT:
		return {"fertig": true} if phase == P.FERTIG else _lagen(true)
	return _lagen(false)

func _lagen(alle: bool) -> Dictionary:
	var l := []
	for k in N:
		var o := platz(k) if alle else _orte[k]
		l.append([snappedf(o.x, 0.1), snappedf(o.y, 0.1), snappedf(o.z, 0.1), 1 if alle else sitzt[k]])
	return {"orte": l, "wartet": snappedf(wartet, 0.1)}

func auspacken(d: Dictionary) -> void:
	if not d.has("orte") or phase != P.WARTET:
		return
	phase = P.SAMMELN
	wartet = float(d.get("wartet", 0.0))
	_bilder_bauen()
	for k in mini(N, d["orte"].size()):
		var o: Array = d["orte"][k]
		_orte[k] = Vector3(o[0], o[1], o[2])
		sitzt[k] = int(o[3])
	if sitzende() == N:
		_weiter(P.STILL)

func laeuft() -> bool:
	return phase != P.WARTET and phase != P.FERTIG

func kino() -> bool:
	return phase >= P.ROLLT and phase < P.FERTIG

func still() -> float:
	return 1.0 if phase in [P.STILL, P.BEREIT, P.ROLLT, P.GEGEN] else 0.6 if phase in [P.FALTE, P.SCHLITZ] else 0.0

static func achse() -> Vector3:
	return Sternenraum.SONNE.normalized()

static func quer() -> Vector3:
	return (Vector3.UP - achse() * achse().y).normalized()

static func platz(k: int) -> Vector3:
	return Gelaende.ALL_MITTE + quer() * 21.0 + achse() * (-30.0 + ABSTAND * k)

## Hier stößt der siebte an
static func anstoss() -> Vector3:
	var o := platz(6) - Gelaende.ALL_MITTE
	var b := o.dot(achse())
	return Gelaende.ALL_MITTE + o + achse() * (-b + sqrt(b * b - o.length_squared() + pow(HIMMEL_R - 2.6, 2.0)))

func _bilder_bauen() -> void:
	var sorten := ["keks", "kaugummi", "muenzen", "schlamm", "salz", "glitzer", "bruno"]
	for k in N:
		var n := Node3D.new()
		add_child(n)
		var m := Planeten._haut(sorten[k], 5 if k == 6 else 4, 0.13 * k)
		m.set_instance_shader_parameter("gross", GROSS[k])
		n.add_child(m)
		_haut.append(m)
		if SternPlatzhalter.HAEUTE[sorten[k]].has("ring"):
			var ring := SternPlatzhalter.ringfeld(Color(str(SternPlatzhalter.HAEUTE[sorten[k]]["ring"])), k)
			ring.rotation = Vector3(0.4, 0, 0.3)
			n.add_child(ring)
		if k == 6: # der mit dem Haar
			var haar := SternPlatzhalter.seil(Color("3a2012"))
			haar.top_level = false
			n.add_child(haar)
			haar.set_meta("haar", true)
		n.scale = Vector3.ONE * GROSS[k]
		n.basis = Basis.from_euler(Vector3(0.2 * k, k, 0)).scaled(Vector3.ONE * GROSS[k])
		_bilder.append(n)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	WolkenPlatzhalter._band_dazu(st, PackedVector3Array([platz(0) - achse() * 4.0, platz(6) + achse() * 4.0]), 0.06, 0.0, 1.0, false)
	_linie = MeshInstance3D.new()
	_linie.mesh = st.commit()
	_linie.material_override = SternPlatzhalter.leuchtstoff(Color(0.65, 0.78, 1.0, 0.4), 1.0, true)
	_linie.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_linie)

## Geht von selbst auf, wenn man das Ende schon kennt
func von_selbst() -> void:
	schnell = true
	if phase == P.WARTET and Spiel.bin_gastgeber():
		_beginnen()

func _beginnen() -> void:
	var saat := PackedVector3Array()
	var frei := []
	for k in raum.planeten.liste.size():
		if raum.planeten.liste[k].frei:
			frei.append(k)
	frei.shuffle()
	for k in N: # wo gerade ein echter Planet steht, wird er zu einem der sieben
		saat.append(raum.planeten.ort(frei[k]) if k < frei.size() else Gelaende.ALL_MITTE + Vector3(sin(k * 2.4), 0.5 * sin(k * 1.3) + 0.3, cos(k * 2.4)).normalized() * 34.0)
	_los.rpc(saat, PackedInt32Array(frei.slice(0, N)))

@rpc("authority", "call_local", "reliable")
func _los(saat: PackedVector3Array, weg: PackedInt32Array) -> void:
	if phase != P.WARTET or saat.size() != N:
		return
	phase = P.SAMMELN
	uhr = 0.0
	wartet = 0.0
	_bilder_bauen()
	_orte = saat.duplicate()
	sitzt.fill(0)
	raum.planeten.beiseite(weg)
	Klang.spiele_flach("sternbild_0", 0.7)
	welt.einblendung.emit("Die Planetenparade", "Sieben bleiben. Zieht sie in eine Reihe.")

func im_blick(s: Spieler) -> int:
	if phase != P.SAMMELN:
		return -1
	var best := INF
	var aus := -1
	for k in N:
		var d := _orte[k] - s.auge()
		var w := d.angle_to(s.blick())
		if sitzt[k] == 0 and d.length() < 45.0 and w < 0.12 + GROSS[k] / d.length() and w < best:
			best = w
			aus = k
	return aus

var _sende := 0.0

func ziehen(k: int) -> void:
	_sende -= get_process_delta_time()
	if _sende <= 0.0:
		_sende = 0.12
		_zieht.rpc(k)

@rpc("any_peer", "call_local", "unreliable")
func _zieht(k: int) -> void:
	if k >= 0 and k < N:
		_zieher[Vector2i(welt._absender(), k)] = _zeit + 0.35

func benutzen() -> bool:
	if phase == P.BEREIT and _nah(welt.ich):
		_schubs_anfragen.rpc_id(1)
		return true
	return false

func _nah(s: Spieler) -> bool:
	return s.ort.distance_to(platz(0)) < 13.0

@rpc("any_peer", "call_local", "reliable")
func _schubs_anfragen() -> void:
	if Spiel.bin_gastgeber() and phase == P.BEREIT:
		_schubs.rpc()

@rpc("authority", "call_local", "reliable")
func _schubs() -> void:
	if phase == P.BEREIT:
		_weiter(P.ROLLT)
		_blick = 0.0
		welt.schichtwelt.alle_absteigen()
		if welt.ich.im_nabel():
			welt.ich.oben = Basis.IDENTITY
			welt.ich.fuehren(_kamera)

func aufforderung(s: Spieler) -> String:
	match phase:
		P.SAMMELN:
			if not s.lasso.in_der_hand():
				return "2: Lasso nehmen und die sieben in eine Reihe ziehen"
			return "Linke Taste halten: Auf die Linie ziehen" if im_blick(s) >= 0 else "Planeten auf der Linie: %d von 7" % sitzende()
		P.BEREIT:
			return "E: Ein Schubs" if _nah(s) else "Fliegt zum ersten Planeten"
	return ""

func ziel() -> String:
	match phase:
		P.SAMMELN:
			return "Planetenparade: %d von 7 stehen in der Reihe" % sitzende()
		P.STILL, P.BEREIT:
			return "Fliegt zum ersten Planeten und gebt ihm einen Schubs"
	return ""

func sitzende() -> int:
	return Array(sitzt).count(1)

func _weiter(p: P) -> void:
	phase = p
	uhr = 0.0

func _process(dt: float) -> void:
	_zeit += dt
	uhr += dt
	match phase:
		P.WARTET:
			if Spiel.bin_gastgeber() and Spiel.laeuft and Spiel.ist_bereit() and Spiel.stand.schicht_nr == 20 and not Spiel.stand.unten_offen() and not Nieser.ist_alt(Spiel.stand, 20) and not welt.kitzel.lacht() and not welt.traeume.laeuft() and not raum.ereignisse.laeuft():
				_beginnen()
			return
		P.SAMMELN:
			_sammeln(dt)
		P.STILL:
			if uhr >= STILL_S:
				_weiter(P.BEREIT)
		P.BEREIT:
			if Spiel.bin_gastgeber() and uhr > (0.3 if schnell else VON_SELBST_S):
				_schubs.rpc()
		P.ROLLT:
			_rollen(dt)
		P.GEGEN:
			_gegen()
		P.FALTE:
			_falten(dt)
		P.SCHLITZ:
			_schlitz()
	_stellen(dt)

func _sammeln(dt: float) -> void:
	wartet += dt * (60.0 if schnell else 1.0)
	var hilft := Sternstaub.parade_hilfe(Spiel.bal, wartet)
	for q: Vector2i in _zieher.keys():
		if _zieher[q] < _zeit:
			_zieher.erase(q)
	if Netz.verbunden and not Spiel.bin_gastgeber():
		return
	for k in N:
		if sitzt[k] == 1:
			continue
		var ziehen_n := _zieher.keys().filter(func(q: Vector2i) -> bool: return q.y == k).size()
		var v := ZIEHT_M_S * ziehen_n
		if hilft > 0 and wartet > float(Sternstaub.zahlen(Spiel.bal)["parade"]["hilfe_nach_s"]):
			v = maxf(v, HILFE_M_S if k < hilft + 1 else 0.6)
		if hilft >= N or schnell:
			v = 24.0
		_orte[k] = _orte[k].move_toward(platz(k), v * dt * clampf(_orte[k].distance_to(platz(k)) * 0.8, 0.35, 1.0))
		if _orte[k].distance_to(platz(k)) < 0.25:
			_rastet.rpc(k)
	_abgleich += dt
	if Netz.verbunden and _abgleich > 0.12:
		_abgleich = 0.0
		_lage.rpc(_orte, wartet)

@rpc("authority", "call_remote", "unreliable_ordered")
func _lage(o: PackedVector3Array, w: float) -> void:
	if o.size() == N:
		_orte = o
		wartet = w

@rpc("authority", "call_local", "reliable")
func _rastet(k: int) -> void:
	if k < 0 or k >= N or phase != P.SAMMELN or sitzt[k] == 1:
		return
	sitzt[k] = 1
	_orte[k] = platz(k)
	Klang.spiele_flach("parade_ton_%d" % (sitzende() - 1))
	Klang.spiele("lasso_legt_sich", platz(k))
	welt.effekte.zeigen("funken", platz(k))
	if sitzende() == N:
		_weiter(P.STILL)

## Wo jeder gerade ist, wenn die Reihe rollt
func _rollen(_dt: float) -> void:
	var war := uhr - get_process_delta_time()
	for k in N - 1:
		var an := KLACK_S * k
		var luecke: float = ABSTAND - GROSS[k] - GROSS[k + 1]
		var t := clampf((uhr - an) / KLACK_S, 0.0, 1.0)
		_orte[k] = platz(k) + achse() * luecke * (t * t * 0.4 + t * 0.6 if k == 0 else t)
		if war < an + KLACK_S and uhr >= an + KLACK_S:
			Klang.spiele_flach("klack_%d" % k)
			welt.effekte.zeigen("funken", platz(k + 1) - achse() * GROSS[k + 1])
	var los := KLACK_S * (N - 1)
	var u := clampf((uhr - los) / HINAUS_S, 0.0, 1.0)
	_orte[6] = platz(6).lerp(anstoss(), 1.0 - pow(1.0 - u, 1.25))
	if u >= 1.0:
		_weiter(P.GEGEN)
		Klang.spiele_flach("pock")
		raum.schaukelt = 2.2

func _gegen() -> void:
	_orte[6] = anstoss() + achse() * 0.5 * sin(clampf(uhr / 0.8, 0.0, 1.0) * PI)
	if uhr > 0.35:
		_weiter(P.FALTE)
		Klang.spiele_flach("himmel_faltet")

func _falten(_dt: float) -> void:
	var t := clampf(uhr / FALTE_S, 0.0, 1.0)
	raum.stoff = maxf(raum.stoff, smoothstep(0.03, 0.55, t))
	raum.faden = maxf(raum.faden, smoothstep(0.10, 0.6, t))
	raum.schaukelt = maxf(raum.schaukelt, lerpf(2.2, 0.8, t))
	var o := (anstoss() - Gelaende.ALL_MITTE).normalized()
	for m: ShaderMaterial in [raum.himmel, raum.sterne]:
		m.set_shader_parameter("falte_ort", o)
		m.set_shader_parameter("falte", lerpf(0.02, 3.3, t))
	raum.himmel.set_shader_parameter("falte_kraft", 1.0 - 0.6 * t)
	_orte[6] = anstoss().lerp(ruhe(), smoothstep(0.1, 1.0, t))
	if t >= 1.0:
		for m: ShaderMaterial in [raum.himmel, raum.sterne]:
			m.set_shader_parameter("falte", -1.0)
		_weiter(P.SCHLITZ)

## Dort bleibt er liegen, auf dem Himmel
static func ruhe() -> Vector3:
	var o := (anstoss() - Gelaende.ALL_MITTE).normalized().rotated(achse().cross(Vector3.UP).normalized(), -0.16)
	return Gelaende.ALL_MITTE + o * (HIMMEL_R - 3.4)

func _schlitz() -> void:
	raum.himmel.set_shader_parameter("offen", smoothstep(0.4, 4.0, uhr))
	if uhr >= SCHLITZ_S:
		_weiter(P.FERTIG)
		_endstand()
		if welt.ich.gefuehrt == _kamera:
			welt.ich.loslassen()
			welt.ich.blicke_zu(Gelaende.ALL_MITTE + Sternenraum.SCHLITZ.normalized() * 60.0)
		if Spiel.bin_gastgeber():
			welt.durchbruch()

func _endstand() -> void:
	raum.stoff = 1.0
	raum.faden = 0.75
	raum.himmel.set_shader_parameter("offen", 1.0)
	for k in N - 1:
		_orte[k] = platz(k) + achse() * (ABSTAND - GROSS[k] - GROSS[k + 1])
	_orte[6] = ruhe()
	if _linie:
		_linie.visible = false

func _stellen(dt: float) -> void:
	if _bilder.is_empty():
		return
	for k in N:
		var n := _bilder[k]
		var war := n.position
		n.position = n.position.lerp(_orte[k], 1.0 if phase >= P.ROLLT or n.position == Vector3.ZERO else 1.0 - exp(-dt * 12.0))
		var weg := n.position - war
		var g: float = GROSS[k]
		if phase >= P.ROLLT and weg.length() > 0.0005 and weg.length() < 6.0: # rollt wirklich
			n.basis = Basis(quer().cross(weg.normalized()).normalized(), weg.length() / g) * n.basis
		elif phase == P.SAMMELN:
			n.basis = Basis(Vector3.UP, dt * 0.12 * (1.0 if k % 2 else -1.0)) * n.basis
		var hebt := 1.0 + (0.012 * sin(_zeit * 0.9) if k == 6 and phase >= P.SCHLITZ else 0.0)
		n.basis = n.basis.orthonormalized().scaled(Vector3.ONE * g * hebt)
		_haut[k].set_instance_shader_parameter("gluht", 0.6 if phase == P.SAMMELN and sitzt[k] == 0 and _zieher.keys().any(func(q: Vector2i) -> bool: return q.y == k) else 0.0)
	var haar := _bilder[6].get_child(_bilder[6].get_child_count() - 1) as MeshInstance3D
	if haar.has_meta("haar"):
		var o := _bilder[6].global_position
		var auf := _bilder[6].global_basis.y.normalized()
		var spitze := o + auf * 5.4 + Vector3(sin(_zeit * 0.8), 0, cos(_zeit * 0.6)) * 0.25 + _bilder[6].global_basis.x.normalized() * 1.1
		Sternenraum._strecke(haar, o + auf * 2.9, spitze, _bilder[6].global_basis.x.normalized() * -0.35, 0.07, 0.0)
	_linie.visible = phase in [P.SAMMELN, P.STILL, P.BEREIT]
	_seile_zeigen()

func _seile_zeigen() -> void:
	for q: Vector2i in _seil.keys():
		if not _zieher.has(q) or phase != P.SAMMELN:
			(_seil[q] as Node3D).queue_free()
			_seil.erase(q)
	if phase != P.SAMMELN:
		return
	for q: Vector2i in _zieher:
		var s: Spieler = welt.spieler.get(q.x)
		if s == null:
			continue
		if not _seil.has(q):
			_seil[q] = SternPlatzhalter.seil()
			add_child(_seil[q])
		var hand := raum._hand(s)
		Sternenraum._strecke(_seil[q], hand, _orte[q.y] + (hand - _orte[q.y]).normalized() * GROSS[q.y], Vector3.DOWN * 0.3, 0.05, 0.4)

func _kamera(dt: float, k: Camera3D) -> void:
	_blick = minf(1.0, _blick + dt / 1.6)
	var auf := smoothstep(0.0, 1.0, _blick)
	var seite := achse().cross(quer())
	var wo := platz(0) - achse() * 8.0 + quer() * 3.4 + seite * 6.5
	var zu := platz(3)
	if phase == P.ROLLT:
		var t := uhr / (KLACK_S * (N - 1) + HINAUS_S)
		wo = wo.lerp(platz(3) + quer() * 4.0 + seite * 9.0, smoothstep(0.0, 0.55, t))
		zu = platz(3).lerp(_orte[6], smoothstep(0.15, 0.6, t))
	else:
		wo = platz(3) + quer() * 4.0 + seite * 9.0
		zu = _orte[6]
		if phase == P.SCHLITZ:
			zu = zu.lerp(Gelaende.ALL_MITTE + Sternenraum.SCHLITZ.normalized() * 78.0, smoothstep(0.2, 3.2, uhr))
	k.global_position = (welt.ich.auge()).lerp(wo, auf)
	var soll := Basis.looking_at((zu - k.global_position).normalized())
	k.global_basis = k.global_basis.orthonormalized().slerp(soll, 1.0 - exp(-dt * lerpf(1.5, 5.0, auf)))
	k.fov = lerpf(k.fov, 62.0 if phase < P.FALTE else 78.0, 1.0 - exp(-dt * 1.2))

func _exit_tree() -> void:
	if welt and is_instance_valid(welt.ich) and welt.ich.gefuehrt == _kamera:
		welt.ich.loslassen()
