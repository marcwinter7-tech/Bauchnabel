class_name TafelKnopf
extends Node2D
## Ein Knopf auf der Tafel: Kreidezeichnung, loser Knopf mit Nadel oder angenäht mit Garn.
## Zeichnet sich in Tafelmaß (100 = eine Einheit), Regeln und Preise kommen aus Kaeufe.

const E := 100.0
const GR := {"neu": 0.75, "zahl": 0.79, "verhalten": 0.71, "wahl": 0.71}
const NAHT_S := 0.4
const LOCH := 0.885
static var _t: Dictionary = {}

var id := ""
var u: Dictionary
var art := "neu"
var garn := Color.WHITE
var status := Kaeufe.Status.VERSTECKT
var stufe := 0
var stufen := 1               # Grenze, bis zu der der normale Preis gilt
var mehrfach := false        # Stufenknopf
var ueber := 0               # Überstufen: angenäht über die Grenze hinaus
var hoechst := 0             # so viele Stufen hatte er schon einmal, vor dem Großen Nieser
var wartet_auf_nieser := false
var alt_preis_text := ""     # beim Sonderangebot der durchgestrichene normale Preis
var getauscht := false       # Wahlgruppe: gekauft, aber die andere Hälfte ist eingesteckt
var preis_text := ""
var anteil := 0.0            # wie viel vom Preis schon da ist
var halten := false          # Spieler hält gerade gedrückt
var naht := 0.0              # 0 bis 1, Fortschritt der vier Stiche
var auswahl := 0.0
var gewaehlt := false
var da := 1.0                # Einblenden neuer Knöpfe
var wartet := 0.0            # auf die Antwort des Gastgebers
var tempo := 1.0
var _bild: Texture2D
var _kreide: Texture2D
var _fest := 1.0             # Zeit seit dem letzten Festziehen
var _schuettel := 0.0
var _festziehen_in := -1.0   # Rückkauf: die Nähte schnalzen der Reihe nach fest
var _lose := 0.0             # 0 = sitzt, 1 = nach dem Nieser abgefallen
var _faellt_in := -1.0
var _uhr := 0.0
var _stich := 0
var _saat := 0.0

signal fertig_genaeht(k: TafelKnopf)
signal stich_gesetzt(k: TafelKnopf, nr: int)
signal aufgetrennt(k: TafelKnopf)
signal abgerissen(k: TafelKnopf)

static func bild(name: String) -> Texture2D:
	if not _t.has(name):
		_t[name] = load("res://assets/tafel/%s.png" % name)
	return _t[name]

func einrichten(upgrade: Dictionary, garnfarbe: Color) -> void:
	u = upgrade
	id = u["id"]
	garn = garnfarbe
	art = "wahl" if u.has("wahlgruppe") else str(u["art"])
	_bild = bild("knoepfe/" + id)
	_kreide = bild("kreide/" + id)
	_saat = float(hash(id) % 1000) / 1000.0
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func radius() -> float:
	return float(GR[art])

func ist_kaufbar() -> bool:
	return status == Kaeufe.Status.KAUFBAR

## Der Nieser hat alle Stufen abgerissen, der Knopf liegt nur noch da.
func ist_abgefallen() -> bool:
	return hoechst > 0 and stufe == 0

## Gleich nach dem Nieser: sitzt noch einen Augenblick, dann reißt der Faden.
func haengt_noch() -> bool:
	return _faellt_in >= 0.0 and ist_abgefallen()

## Diese Stufe gab es schon einmal, sie kostet nur noch einen Bruchteil.
func ist_rueckkauf() -> bool:
	return stufe < hoechst

## Die nächste Stufe liegt über der Grenze und kostet das Vierfache.
func wird_ueberstufe() -> bool:
	return mehrfach and int(u.get("stufen_je_schicht", 0)) > 0 and stufe >= stufen

func auffrischen() -> bool:
	## Liest den Spielstand. Gibt true zurück, wenn der Knopf gerade neu aufgetaucht ist.
	var alt := status
	status = Kaeufe.status(Spiel.bal, Spiel.stand, id)
	var war := stufe
	stufe = Kaeufe.stufe(Spiel.stand, id)
	mehrfach = not Kaeufe.ist_einmalig(u)
	stufen = Kaeufe.hoechststufe(Spiel.bal, Spiel.stand, id) if mehrfach else 1
	if mehrfach and int(u.get("stufen_je_schicht", 0)) == 0:
		stufen = int(u["stufen"])
	ueber = maxi(0, stufe - stufen)
	hoechst = int(Spiel.stand.hoechst.get(id, 0)) if mehrfach else 0
	if stufe > war or not ist_abgefallen():
		_lose = 0.0
	elif _faellt_in < 0.0:
		_lose = 1.0
	# Was der nächste Nieser bringt, zeigt sich vorher als Rätsel
	wartet_auf_nieser = status == Kaeufe.Status.VERSTECKT and int(u.get("nach_nieser", 0)) == Spiel.stand.nieser + 1 and int(u["schicht"]) <= Spiel.stand.tiefste \
		and Riese.offen(Riese.nach_nieser(Spiel.bal, Spiel.stand.nieser + 1)) # was erst bei einem verschlossenen Riesen herausfliegt, sieht man nicht
	if wartet_auf_nieser:
		status = Kaeufe.Status.RAETSEL
	var gruppe: String = u.get("wahlgruppe", "")
	getauscht = false
	if gruppe != "" and status == Kaeufe.Status.FERTIG:
		getauscht = Kaeufe.gewaehlt(Spiel.bal, Spiel.stand, Spiel.profil, gruppe) != id
	var p := Kaeufe.preis(Spiel.bal, Spiel.stand, id)
	preis_text = Zahlen.geld(p)
	var normal := maxf(1.0, roundf(float(u["preis"]) * Spiel.bal.koop_preis(Spiel.stand.spielerzahl_preis)))
	alt_preis_text = Zahlen.geld(normal) if not mehrfach and p < normal * 0.95 else ""
	anteil = clampf(Spiel.stand.geld / maxf(p, 1.0), 0.0, 1.0)
	visible = status != Kaeufe.Status.VERSTECKT
	queue_redraw()
	return visible and alt == Kaeufe.Status.VERSTECKT

func auftauchen(verzug: float) -> void:
	da = -verzug

## Der Kauf ist gebucht (von mir oder einem Mitspieler).
func festziehen() -> void:
	naht = 0.0
	wartet = 0.0
	_stich = 0
	_fest = 0.0
	queue_redraw()

## Beim Rückkauf aller Stufen auf einmal
func festziehen_nach(verzug: float) -> void:
	_festziehen_in = verzug

## Direkt nach dem Nieser: hängt noch einen Moment, dann reißt der Faden.
func abfallen_nach(verzug: float) -> void:
	_lose = 0.0
	_faellt_in = verzug

func schuetteln() -> void:
	_schuettel = 1.0

func _process(dt: float) -> void:
	if not visible:
		return
	_uhr += dt
	var bewegt := ist_kaufbar() or _fest < 1.0 or _schuettel > 0.0 or da < 1.0
	if _festziehen_in >= 0.0:
		_festziehen_in -= dt
		if _festziehen_in < 0.0:
			festziehen()
	if _faellt_in >= 0.0:
		_faellt_in -= dt
		bewegt = true
		if _faellt_in < 0.0:
			_schuettel = 0.6
			abgerissen.emit(self)
	elif _lose < 1.0 and ist_abgefallen():
		_lose = minf(1.0, _lose + dt / 0.55)
		bewegt = true
	if da < 1.0:
		da = minf(1.0, da + dt / 0.45)
	_fest = minf(1.0, _fest + dt / 0.7)
	_schuettel = maxf(0.0, _schuettel - dt * 3.0)
	var ziel := 1.0 if gewaehlt else 0.0
	if not is_equal_approx(auswahl, ziel):
		auswahl = move_toward(auswahl, ziel, dt * 7.0)
		bewegt = true
	if wartet > 0.0:
		wartet -= dt
		if wartet <= 0.0:
			aufgetrennt.emit(self)
	elif halten and ist_kaufbar() and _fest > 0.35:
		naht = minf(1.0, naht + dt * tempo / NAHT_S)
		var n := int(naht * 4.0 + 0.001)
		if n > _stich:
			_stich = n
			stich_gesetzt.emit(self, n)
		if naht >= 1.0:
			wartet = 1.5
			fertig_genaeht.emit(self)
	elif naht > 0.0:
		if _stich > 0 and not halten:
			_stich = 0
			aufgetrennt.emit(self)
		naht = maxf(0.0, naht - dt * 3.5)
		bewegt = true
	if bewegt or naht > 0.0:
		queue_redraw()

# ---------- Zeichnen ----------

func _draw() -> void:
	if da <= 0.0:
		return
	var r := radius() * E
	var ein := smoothstep(0.0, 1.0, da)
	if ist_kaufbar():
		r *= 1.08
	var schub := Vector2(sin(_schuettel * 26.0) * 7.0 * _schuettel, 0.0)
	var haengt := haengt_noch()
	var gekauft := stufe > 0 or haengt
	var ab := ist_abgefallen() and not haengt
	var leuchtet := ist_kaufbar() and not haengt
	var gr := r * (1.0 + 0.07 * auswahl) * lerpf(0.8, 1.0, ein)
	match status:
		Kaeufe.Status.RAETSEL:
			draw_arc(schub, gr * 0.96, 0.0, TAU, 60, Color(1, 0.96, 0.88, 0.32 * ein), 2.2, true)
			var f := bild("fussel_raetsel")
			_bild_malen(f, schub + Vector2(6, 11), gr * 0.86, _saat * TAU, Color(0, 0, 0, 0.4 * ein), Vector2.ONE)
			_bild_malen(f, schub, gr * 0.86, _saat * TAU, Color(1, 1, 1, ein), Vector2.ONE)
			if wartet_auf_nieser:
				tropfen_malen(self, schub, gr * 0.42, ein)
			return
	if not gekauft and not getauscht and not ab and status == Kaeufe.Status.ZU_TEUER:
		_bild_malen(_kreide, schub, gr * 1.06, 0.0, Color(1.0, 0.97, 0.9, (0.74 + 0.26 * auswahl) * ein), Vector2.ONE)
		_fortschritt(schub, gr * 1.13, ein)
		_stufenring(schub, gr, ein)
		return
	# Der Knopf selbst: lose liegt er etwas höher, angenäht drückt er sich in den Filz
	var lose := (1.0 - naht) if not gekauft else 0.0
	if gekauft and ist_kaufbar():
		lose = 0.0
	if getauscht:
		lose = 0.6
	var quetsch := Vector2.ONE
	var blitz := 0.0
	if _fest < 1.0:
		var w := exp(-_fest * 5.0) * cos(_fest * 19.0)
		quetsch = Vector2(1.0 + 0.16 * w, 1.0 - 0.16 * w)
		blitz = maxf(0.0, 1.0 - _fest * 2.6)
	elif naht > 0.0:
		var ruck := absf(sin(naht * PI * 4.0))
		quetsch = Vector2.ONE * (1.0 - 0.035 * ruck)
	var hoehe := lose * (9.0 + 3.0 * sin(_uhr * 2.4 + _saat * 9.0)) + 5.0 * auswahl
	var kipp := lose * 0.05 * sin(_uhr * 1.7 + _saat * 20.0)
	var ort := schub + Vector2(-0.45, -0.7) * hoehe
	var liegt := 0.0
	if ab:   # abgerissen: verrutscht und schief, beim Annähen rückt er wieder gerade
		liegt = (1.0 - pow(1.0 - _lose, 3.0)) * (1.0 - smoothstep(0.0, 0.3, naht))
		var seite := 1.0 if _saat > 0.5 else -1.0
		kipp += seite * (0.5 + 0.25 * _saat) * liegt
		ort += Vector2(seite * 17.0, 24.0) * liegt
		_reste_malen(schub, ort, kipp, gr, ein * liegt)
	if leuchtet:
		var ring := Color(0.5, 0.95, 0.74) if ab else Color(1.0, 0.86, 0.45)
		draw_arc(schub, gr * 1.1, 0.0, TAU, 56, Color(ring, (0.55 + 0.45 * _puls()) * ein), 9.0, true)
	if blitz > 0.0:
		_bild_malen(bild("schein"), schub, gr * (2.0 + 0.9 * _fest), 0.0, Color(1.2, 1.0, 0.6, blitz * ein), Vector2.ONE)
	_bild_malen(bild("schatten_" + art), ort + Vector2(5, 9) + Vector2(1.15, 1.7) * hoehe * 0.9, gr * 1.44, kipp, Color(0.02, 0.0, 0.02, 0.8 * ein), quetsch)
	var toene := Color(1.1, 1.08, 1.04, ein) if leuchtet else Color(0.84, 0.82, 0.84, ein)
	if ab and not ist_kaufbar():
		toene = Color(0.66, 0.63, 0.66, ein)
	if getauscht:
		toene = Color(0.62, 0.6, 0.62, ein)
	toene = toene.lerp(Color(1.9, 1.75, 1.45, ein), blitz * 0.7)
	toene = Color(toene.r * (1.0 + 0.12 * auswahl), toene.g * (1.0 + 0.12 * auswahl), toene.b * (1.0 + 0.12 * auswahl), toene.a)
	_bild_malen(_bild, ort, gr * 1.06, kipp, toene, quetsch)
	# Stiche über den Rand
	var genaeht := 4.0 if gekauft and not getauscht else naht * 4.0
	for i in 4:
		var teil := clampf(genaeht - i, 0.0, 1.0)
		if teil > 0.02:
			_stich_malen(ort, gr, i, teil, _garnfarbe(), quetsch)
	_stufenring(schub, gr, ein)
	if leuchtet and wartet <= 0.0 and (not ab or naht > 0.0):
		_nadel_malen(ort, gr, ein)
	if blitz > 0.0:
		var a := 1.0 - _fest
		var weit := gr * (1.02 + 0.7 * ease(_fest, 0.35))
		draw_arc(schub, weit, 0.0, TAU, 64, Color(1.0, 0.86, 0.55, a * a * 0.22), 26.0 * a + 2.0, true)
		draw_arc(schub, weit, 0.0, TAU, 64, Color(1.0, 0.95, 0.78, a * 0.75), 3.5 * a + 0.8, true)

## Gerissene Fäden: kurze Enden in den Löchern des Knopfs und im Filz, wo er saß.
func _reste_malen(sitz: Vector2, ort: Vector2, kipp: float, gr: float, ein: float) -> void:
	for i in 4:
		var l := _loch(i) * gr
		var zufall := fmod(_saat * 7.3 + i * 0.37, 1.0) - 0.5
		for enden: Array in [[sitz + l * 1.26, l.angle() + 2.6 + zufall, 17.0], [sitz + l * 1.24, l.angle() - 0.5 + zufall * 2.0, 21.0]]:
			_faserende(enden[0], enden[1], enden[2], zufall, ein)
	draw_arc(sitz, gr * 0.98, 0.0, TAU, 48, Color(1.0, 0.95, 0.85, 0.3 * ein), 3.0, true)
	for i in 4:
		var l := (_loch(i) * gr).rotated(kipp)
		_faserende(ort + l, l.angle() + 0.6 - i * 0.35, 25.0, 0.4 - 0.25 * i, ein)

func _faserende(von: Vector2, winkel: float, lang: float, bogen: float, ein: float) -> void:
	var p := PackedVector2Array()
	for k in 7:
		var q := k / 6.0
		p.append(von + Vector2.from_angle(winkel + bogen * 2.2 * q) * lang * q)
	var s := PackedVector2Array()
	for x in p:
		s.append(x + Vector2(2, 4))
	draw_polyline(s, Color(0, 0, 0, 0.35 * ein), 6.0, true)
	draw_polyline(p, Color(0.93, 0.86, 0.72, ein), 5.0, true)
	for d: float in [-0.5, 0.45]:   # aufgedröselte Spitze
		draw_line(p[5], p[6] + Vector2.from_angle(winkel + bogen * 2.2 + d) * 9.0, Color(0.93, 0.86, 0.72, 0.85 * ein), 2.0, true)

## Nieserzeichen: ein glänzender Tropfen
static func tropfen_malen(auf: CanvasItem, ort: Vector2, gr: float, ein: float) -> void:
	var p := PackedVector2Array()
	for k in 33:
		var w := TAU * k / 32.0
		var spitz := pow(maxf(0.0, cos(w)), 6.0)
		p.append(Vector2(sin(w) * (1.0 - 0.75 * spitz), -cos(w) - 0.7 * spitz + 0.2) * gr * 0.72)
	var s := PackedVector2Array()
	var innen := PackedVector2Array()
	for x in p:
		s.append(ort + x + Vector2(0.06, 0.13) * gr)
		innen.append(ort + x * 0.8 + Vector2(0.0, 0.03) * gr)
	var aussen := PackedVector2Array()
	for x in p:
		aussen.append(ort + x)
	auf.draw_colored_polygon(s, Color(0, 0, 0, 0.4 * ein))
	auf.draw_colored_polygon(aussen, Color(0.93, 0.98, 0.84, ein))
	auf.draw_colored_polygon(innen, Color(0.55, 0.78, 0.36, ein))
	auf.draw_circle(ort + Vector2(-0.2, 0.05) * gr, gr * 0.13, Color(1, 1, 1, 0.9 * ein))

func _puls() -> float:
	return 0.5 + 0.5 * sin(_uhr * 3.4 + _saat * 6.0)

## Goldener Schein, vom Brett unter alle Knöpfe gelegt, damit er keinen Nachbarn überstrahlt.
func glanz_malen(auf: Node2D) -> void:
	if not visible or not ist_kaufbar() or haengt_noch() or da <= 0.0:
		return
	var halb := radius() * E * (2.45 + 0.2 * _puls()) * da
	auf.draw_texture_rect(bild("schein"), Rect2(position - Vector2(halb, halb), Vector2(halb, halb) * 2.0), false, Color(Color(0.75, 1.6, 1.15) if ist_abgefallen() else Color(1.7, 1.35, 0.7), (0.8 + 0.2 * _puls()) * da))

func _garnfarbe() -> Color:
	return Color(1.5, 1.15, 0.45) if stufe >= 10 and stufe % 10 == 0 else Color(1.42, 1.3, 1.08)

func _bild_malen(b: Texture2D, ort: Vector2, halb: float, winkel: float, f: Color, dehnung: Vector2) -> void:
	draw_set_transform(ort, winkel, dehnung)
	draw_texture_rect(b, Rect2(-halb, -halb, halb * 2.0, halb * 2.0), false, f)
	draw_set_transform(Vector2.ZERO)

func _loch(i: int) -> Vector2:
	var f := 1.1 if art == "wahl" else (0.985 if art == "verhalten" else 1.0)
	return Vector2.from_angle(PI * 0.25 + PI * 0.5 * i - PI * 0.5) * LOCH * f

func _stich_malen(ort: Vector2, gr: float, i: int, teil: float, f: Color, dehnung: Vector2) -> void:
	var l := _loch(i) * gr * dehnung
	var aussen := l * (1.24 if art != "wahl" else 1.17)
	var ende := l.lerp(aussen, teil)
	var m := (l * 0.96 + ende) * 0.5
	var lang := l.distance_to(ende) + 5.0
	draw_set_transform(ort + m + Vector2(2.0, 4.0), l.angle())
	draw_texture_rect(bild("stich"), Rect2(-lang * 0.66, -11.5, lang * 1.32, 23.0), false, Color(0, 0, 0, 0.45))
	draw_set_transform(ort + m, l.angle())
	draw_texture_rect(bild("stich"), Rect2(-lang * 0.66, -11.5, lang * 1.32, 23.0), false, f)
	draw_set_transform(Vector2.ZERO)

## Für jede Stufe ein Stich rund um den Knopf, ab 13 Stufen zeigt der Ring den Anteil.
func _stufenring(ort: Vector2, gr: float, ein: float) -> void:
	if stufen <= 1:
		return
	var n := stufen if stufen <= 12 else 10
	var mal := 1.0 if stufen <= 12 else 10.0 / stufen
	var voll := mini(n, int((hoechst if haengt_noch() else stufe) * mal))
	var frueher := mini(n, int(hoechst * mal))
	var bogen := minf(TAU / n, 0.42)
	var start := -PI * 0.5 - bogen * (n - 1) * 0.5 if n < 12 else -PI * 0.5
	for i in n:
		var w := start + bogen * i
		var p := ort + Vector2.from_angle(w) * gr * 1.235
		var lang := minf(bogen * gr * 0.86, 26.0)
		if i < voll:
			draw_set_transform(p + Vector2(1.5, 3.0), w + PI * 0.5)
			draw_texture_rect(bild("stich"), Rect2(-lang * 0.62, -8.5, lang * 1.24, 17.0), false, Color(0, 0, 0, 0.45 * ein))
			draw_set_transform(p, w + PI * 0.5)
			draw_texture_rect(bild("stich"), Rect2(-lang * 0.62, -8.5, lang * 1.24, 17.0), false, Color(1.4, 1.08, 0.42, ein))
		else:
			draw_set_transform(p, w + PI * 0.5)
			if i < frueher:   # gab es schon, wartet auf den Rückkauf
				draw_line(Vector2(-lang * 0.4, 0), Vector2(lang * 0.4, 0), Color(0.62, 0.95, 0.78, 0.9 * ein), 5.0, true)
			else:
				draw_line(Vector2(-lang * 0.34, 0), Vector2(lang * 0.34, 0), Color(1, 0.96, 0.88, 0.5 * ein), 3.4, true)
	draw_set_transform(Vector2.ZERO)

## Goldener Faden wächst um die Kreidezeichnung, je näher das Geld am Preis ist.
func _fortschritt(ort: Vector2, r: float, ein: float) -> void:
	if anteil < 0.03 or stufen > 1:
		return
	var n := maxi(2, int(56.0 * anteil))
	draw_arc(ort + Vector2(1, 3), r, -PI * 0.5, -PI * 0.5 + TAU * anteil, n, Color(0, 0, 0, 0.35 * ein), 5.0, true)
	draw_arc(ort, r, -PI * 0.5, -PI * 0.5 + TAU * anteil, n, Color(0.96, 0.73, 0.34, 0.95 * ein), 4.0, true)

func _nadel_malen(ort: Vector2, gr: float, ein: float) -> void:
	var spitze: Vector2
	var winkel: float
	var hoch := 0.0
	var i := mini(int(naht * 4.0), 3)
	var t := naht * 4.0 - i
	var innen := ort + _loch(i) * gr
	var aussen := ort + _loch(i) * gr * 1.24
	var letzter := ort + _loch(maxi(0, i - 1)) * gr * (1.24 if i > 0 else 1.0)
	if naht > 0.0:
		# Stich: aus dem Loch heraus, im Bogen über den Rand, in den Filz, dann zum nächsten Loch
		if t < 0.6:
			var s := t / 0.6
			spitze = innen.lerp(aussen, smoothstep(0.0, 1.0, s))
			hoch = sin(s * PI) * 26.0
		else:
			var s := (t - 0.6) / 0.4
			spitze = aussen.lerp(ort + _loch(mini(i + 1, 3)) * gr, smoothstep(0.0, 1.0, s))
			hoch = sin(s * PI) * 16.0
		winkel = (_loch(i)).angle() + 0.5 + 0.5 * sin(t * PI)
	else:
		innen = ort + _loch(0) * gr
		spitze = innen
		winkel = _loch(0).angle() + 2.35 + 0.07 * sin(_uhr * 2.6 + _saat * 8.0)
		hoch = 3.0 + 2.0 * sin(_uhr * 2.6 + _saat * 8.0)
		letzter = ort + _loch(3) * gr
	# Die Nadelspitze zeigt im Bild nach links, das Öhr nach rechts
	var lang := 124.0
	var richtung := Vector2.from_angle(winkel + PI)
	var spitz2 := spitze + Vector2(0, -hoch)
	var mitte := spitz2 + richtung * lang * 0.5
	var oehr := spitz2 + richtung * lang * 0.94
	var ganz := Color(1, 1, 1, ein)
	# Faden vom letzten Stich durchs Öhr, mit Durchhang
	var faden := PackedVector2Array()
	var bauch := oehr + Vector2(18.0 + 6.0 * sin(_uhr * 2.0 + _saat * 7.0), 46.0 + 5.0 * cos(_uhr * 1.6))
	var von := letzter if naht > 0.0 else oehr + Vector2(34.0 + 5.0 * sin(_uhr * 1.9 + _saat), 74.0)
	for k in 15:
		var q := k / 14.0
		faden.append(oehr.lerp(bauch, q).lerp(bauch.lerp(von, q), q))
	var schatten := PackedVector2Array()
	for p in faden:
		schatten.append(p + Vector2(4, 8))
	draw_polyline(schatten, Color(0, 0, 0, 0.3 * ein), 5.0, true)
	draw_polyline(faden, Color(garn.darkened(0.25), ein), 6.0, true)
	draw_polyline(faden, Color(garn.lightened(0.18), ein), 3.2, true)
	draw_set_transform(mitte + Vector2(5, 9 + hoch), winkel)
	draw_texture_rect(bild("nadel"), Rect2(-lang * 0.525, -14.0, lang * 1.05, 28.0), false, Color(0, 0, 0, 0.4 * ein))
	draw_set_transform(mitte, winkel)
	draw_texture_rect(bild("nadel"), Rect2(-lang * 0.525, -14.0, lang * 1.05, 28.0), false, ganz)
	draw_set_transform(Vector2.ZERO)
