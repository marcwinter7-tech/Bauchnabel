class_name Glattrasur
extends RefCounted
## Regeln der Glattrasur: welche Felder des Bauchs glatt sind, was sie bringen und was nach einem Nieser nachwächst.
## Keine Anzeige. Zahlen in balancing.json, Block "glattrasur". Der Zustand steht in Spielstand.glattrasur.

const FELD := 0.5                     # Meter
const ECKE := Vector2(-36.0, 10.0)    # x und z der ersten Ecke
const BREIT := 144
const TIEF := 72
const M2 := FELD * FELD

const ZAEHLT := 1                     # hier wachsen Haare oder Fell, das Feld bringt Geld
const SCHAUM := 2
const GLATT := 4
const GEHT := 8                       # begehbare Haut, nur hier haften Schaum und Glätte

var felder := PackedByteArray()
var gesamt := 0                       # Felder, die zählen
var glatt := 0                        # davon glatt
var runde := 0                        # davon in dieser Runde geglättet
var schaum := 0                       # Felder, auf denen gerade Schaum liegt
var offen := 0                        # geglättet, aber noch nicht zu einem Röllchen geworden
var offen_wert := 0.0                 # dasselbe nach Geld: Eine trockene Bahn zahlt weniger als eine durch den Schaum

func _init() -> void:
	felder.resize(BREIT * TIEF)

static func zahlen(bal: Balancing) -> Dictionary:
	return bal.roh["glattrasur"]

# ---------- Felder ----------

static func mitte(i: int) -> Vector2:
	return ECKE + Vector2(i % BREIT + 0.5, i / BREIT + 0.5) * FELD

## Nummer des Feldes unter einem Punkt, -1 = außerhalb
static func feld_bei(x: float, z: float) -> int:
	var a := floori((x - ECKE.x) / FELD)
	var b := floori((z - ECKE.y) / FELD)
	return b * BREIT + a if a >= 0 and b >= 0 and a < BREIT and b < TIEF else -1

func hat(x: float, z: float, was: int) -> bool:
	var i := feld_bei(x, z)
	return i >= 0 and felder[i] & was != 0

## Alle Felder, deren Mitte in der Form liegt. form(Punkt) -> Deckung 0 bis 1
static func felder_in(rahmen: Rect2, form: Callable) -> PackedInt32Array:
	var aus := PackedInt32Array()
	var a := Vector2i(((rahmen.position - ECKE) / FELD).floor()).clamp(Vector2i.ZERO, Vector2i(BREIT, TIEF))
	var b := Vector2i(((rahmen.end - ECKE) / FELD).ceil()).clamp(Vector2i.ZERO, Vector2i(BREIT, TIEF))
	for z in range(a.y, b.y):
		for x in range(a.x, b.x):
			var i := z * BREIT + x
			if form.call(mitte(i)) >= 0.5:
				aus.append(i)
	return aus

func zaehlen() -> void:
	gesamt = 0
	glatt = 0
	schaum = 0
	for f in felder:
		if f & SCHAUM:
			schaum += 1
		if f & ZAEHLT:
			gesamt += 1
			if f & GLATT:
				glatt += 1

## Schaum haftet nur, wo noch etwas zu rasieren ist.
func schaeumen(liste: PackedInt32Array) -> void:
	for i in liste:
		if felder[i] & (GEHT | GLATT | SCHAUM) == GEHT:
			felder[i] |= SCHAUM
			schaum += 1

## Macht Felder glatt und sagt, wie viele davon neu sind und zählen. Zweimal über dieselbe Stelle bringt nichts.
## trocken = so viel zahlt ein Feld ohne Schaum
func glaetten(liste: PackedInt32Array, trocken: float) -> int:
	var neu := 0
	for i in liste:
		var f := felder[i]
		if not f & GEHT or f & GLATT:
			continue
		if f & SCHAUM:
			schaum -= 1
		felder[i] = (f | GLATT) & ~SCHAUM
		if f & ZAEHLT:
			neu += 1
			offen_wert += 1.0 if f & SCHAUM else trocken
	glatt += neu
	runde += neu
	offen += neu
	return neu

func anteil() -> float:
	return float(glatt) / maxf(1.0, gesamt)

func fertig(z: Dictionary) -> bool:
	return gesamt > 0 and runde > 0 and anteil() >= float(z["fertig_ab"]) - 0.000001

func flaeche_m2() -> float:
	return gesamt * M2

# ---------- Geld ----------

static func roellchen_felder(z: Dictionary) -> int:
	return int(roundf(float(z["roellchen_m2"]) / M2))

func _wert_felder(z: Dictionary, beste: float, n: float) -> float:
	return beste * float(z["sekunden_wert"]) * n / maxf(1.0, gesamt)

## Welche Röllchen jetzt fertig gerollt sind: Anzahl und was jedes wert ist. Der Wert steht fest, sobald es entsteht.
func abrollen(z: Dictionary, beste: float) -> Array:
	var je := roellchen_felder(z)
	var n := offen / je
	if n == 0:
		return [0, 0.0]
	var teil := offen_wert * n * je / offen
	offen -= n * je
	offen_wert -= teil
	return [n, _wert_felder(z, beste, teil / n)]

## Ganz glatt: der Rest löst sich von selbst und wird mitbezahlt, dazu der Abschluss für alles, was diese Runde dran war.
func abschliessen(z: Dictionary, beste: float) -> float:
	var rest := gesamt - glatt
	runde += rest
	for f in felder:
		if f & (ZAEHLT | GLATT) == ZAEHLT:
			offen_wert += 1.0 if f & SCHAUM else float(z["trocken_wert_mal"])
	var lohn := _wert_felder(z, beste, offen_wert) + beste * float(z["sekunden_abschluss"]) * runde / maxf(1.0, gesamt)
	offen = 0
	offen_wert = 0.0
	glatt = gesamt
	return lohn

# ---------- Spielstand ----------

## Ein Bit je Feld, klein gepackt als Text
static func packen(von: PackedByteArray, was: int) -> String:
	var b := PackedByteArray()
	b.resize((von.size() + 7) / 8)
	var leer := true
	for i in von.size():
		if von[i] & was:
			b[i >> 3] |= 1 << (i & 7)
			leer = false
	return "" if leer else Marshalls.raw_to_base64(b.compress(FileAccess.COMPRESSION_DEFLATE))

static func auspacken(auf: PackedByteArray, text: String, was: int) -> void:
	if text == "":
		return
	var b := Marshalls.base64_to_raw(text).decompress((auf.size() + 7) / 8, FileAccess.COMPRESSION_DEFLATE)
	if b.size() != (auf.size() + 7) / 8:
		return
	for i in auf.size():
		if b[i >> 3] & (1 << (i & 7)):
			auf[i] |= was

func als_daten() -> Dictionary:
	return {"glatt": packen(felder, GLATT), "schaum": packen(felder, SCHAUM), "zaehlt": packen(felder, ZAEHLT), "runde": runde, "offen": offen, "offen_wert": snappedf(offen_wert, 0.01)}

## Was glatt ist, aus dem Stand. Was zählt, sagt vorher die Welt.
func aus_daten(d: Dictionary) -> void:
	auspacken(felder, str(d.get("glatt", "")), GLATT)
	auspacken(felder, str(d.get("schaum", "")), SCHAUM)
	runde = int(d.get("runde", 0))
	offen = int(d.get("offen", 0))
	offen_wert = float(d.get("offen_wert", offen))
	zaehlen()

# ---------- Der Große Nieser ----------

## Vor dem Nieser: Röllchen, die noch liegen oder im Tank stecken, werden gutgeschrieben.
static func gutschreiben(stand: Spielstand) -> float:
	var summe := 0.0
	for r: Array in stand.glattrasur.get("liegt", []):
		summe += float(r[2])
	for p: String in stand.spieler:
		var bleibt := []
		for t: Array in stand.spieler[p]["tank"]:
			if int(t[3]) == Tank.ROELLCHEN:
				summe += float(t[1])
			else:
				bleibt.append(t)
		stand.spieler[p]["tank"] = bleibt # mit der Zweiten Tasche kommt der Tank durch den Nieser, die Röllchen sind dann schon bezahlt
	stand.glattrasur.erase("liegt")
	stand.geld += summe
	stand.verdient += summe
	return summe

## Glatt bleibt glatt, nur auf einem Teil wachsen neue Haare in Inseln. "kahl" merkt sich für die ganze Runde, wo nichts steht.
static func neue_runde(bal: Balancing, stand: Spielstand) -> void:
	var g := stand.glattrasur
	for weg: String in ["schaum", "runde", "offen", "offen_wert", "abschluss", "geld", "fein", "liegt", "kahl"]:
		g.erase(weg)
	if str(g.get("glatt", "")) == "":
		return
	var f := PackedByteArray()
	f.resize(BREIT * TIEF)
	auspacken(f, g["glatt"], GLATT)
	auspacken(f, str(g.get("zaehlt", "")), ZAEHLT)
	for i in inseln(f, float(zahlen(bal)["nachwuchs"]), 4711 + stand.nieser):
		f[i] &= ~GLATT
	g["glatt"] = packen(f, GLATT)
	g["kahl"] = g["glatt"]

## Zusammenhängende Flecken, die zusammen den Anteil der glatten Fläche ausmachen: 6 bis 8, bei wenig glatter Haut weniger.
static func inseln(f: PackedByteArray, teil: float, saat: int) -> PackedInt32Array:
	var da := PackedInt32Array()
	var alle := 0
	for i in f.size():
		if f[i] & ZAEHLT:
			alle += 1
			if f[i] & GLATT:
				da.append(i)
	if da.is_empty():
		return da
	var z := RandomNumberGenerator.new()
	z.seed = saat
	var keime: Array[Vector2] = []
	for k in clampi(roundi(z.randi_range(6, 8) * float(da.size()) / alle), 1, 8):
		var bester := Vector2.ZERO
		var weit := -1.0
		for versuch in 12: # weit auseinander, damit man über den ganzen Bauch kommt
			var p := mitte(da[z.randi() % da.size()])
			var d := INF
			for q in keime:
				d = minf(d, p.distance_to(q))
			if d > weit:
				weit = d
				bester = p
		keime.append(bester)
	var rand := PackedFloat32Array()
	for k in keime.size():
		rand.append(z.randf() * TAU)
	var reihe: Array[Vector2] = []           # Abstand mit welligem Rand, Feld
	for i in da:
		var p := mitte(i)
		var d := INF
		for k in keime.size():
			var v := p - keime[k]
			d = minf(d, v.length() * (1.0 + 0.16 * sin(v.angle() * 3.0 + rand[k]) + 0.08 * sin(v.angle() * 7.0 - rand[k])))
		reihe.append(Vector2(d, i))
	reihe.sort()
	var aus := PackedInt32Array()
	for k in roundi(da.size() * teil):
		aus.append(int(reihe[k].y))
	return aus
