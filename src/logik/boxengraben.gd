class_name Boxengraben
extends RefCounted
## Rechenregeln des Boxengrabens (Schicht 14): Form der Schlucht, Plätze der Türme und der befreiten Boxen, Druckwelle, Schubfeld,
## Taktmühle, Lautstärkeregler. Zahlen stehen in balancing.json, Block "boxengraben".
##
## Die Schlucht läuft entlang z. Links (x < 0) steht die Bühne, rechts das Absperrgitter mit den Fans.

const HALB := 7.0                     # halbe Breite der Schlucht
const RAND := 6.5                     # weiter außen liegt nichts: Dort steigt das Raster des Staubs schon zur Wand hoch
const ENDE := 15.4                    # so weit läuft sie nach vorn und hinten
const BUEHNE := -71.8                 # Höhe der Bühne
const TRIBUENE := -72.4               # Höhe der Fläche hinter dem Gitter
const RAMPE_X := -4.8                 # die Rampe liegt an der Bühnenwand, von hier bis zur Wand
const RAMPE_Z := Vector2(3.6, 14.4)   # unten, oben
const SCHUEBE := 4                    # so oft reißt der Staubmantel
const HOCHSTAND := 0.35               # so weit muss ein Turm herausschauen, damit man ihn erwischt
const FELD_M := 2.0                   # Raster des Schubfelds
const FELD_N := 18                    # Felder je Seite
const FELD_MITTE := 18.0
const FREI_VOR_TRICHTER := 1.0
const LANDUNG := Vector2(-0.6, 2.0)   # hier kommt man an und schaut nach vorn (-z) in die Schlucht
const RUTSCHT_HOECHSTENS := 600       # Teile je Schlag
const WELLE_HOECHSTENS := 400         # Teile je Druckwelle
const FLUG_M := 8.0                   # so weit fliegt es höchstens am Boden

static func zahlen(bal: Balancing) -> Dictionary:
	return bal.roh["boxengraben"]

# ---------- Die Schlucht ----------

static func grund(x: float, z: float) -> float:
	if x <= -HALB:
		return BUEHNE
	if x >= HALB:
		return TRIBUENE
	var tief := -76.0
	if x < RAMPE_X and z > RAMPE_Z.x:
		return lerpf(tief, BUEHNE, clampf((z - RAMPE_Z.x) / (RAMPE_Z.y - RAMPE_Z.x), 0.0, 1.0))
	return tief

static func auf_rampe(x: float, z: float) -> bool:
	return x > -HALB and x < RAMPE_X and z > RAMPE_Z.x

## Der erste Blick bleibt frei: Hier steht anfangs kein Turm und parkt nichts.
static func im_ersten_blick(x: float, z: float) -> bool:
	var weit := LANDUNG.y - z
	return weit > -2.4 and weit < 11.0 and absf(x - LANDUNG.x) < 2.1 + 0.06 * maxf(0.0, weit)

static func in_schlucht(x: float, z: float, luft := 0.0) -> bool:
	return absf(x) < HALB - luft and absf(z) < ENDE - luft

## Oberfläche des Staubs: in der Mitte hoch, zu den Wänden hin etwas flacher, mit Wehen quer zur Schlucht
static func staub(x: float, z: float) -> float:
	var g := grund(x, z)
	if absf(x) >= HALB:
		return g
	var h := -76.0 + 3.35 + 0.28 * sin(z * 0.55 + 0.8 * sin(x * 0.4)) + 0.16 * sin(x * 1.1 + z * 0.35) - 0.25 * smoothstep(3.5, 7.0, absf(x))
	return maxf(g, h)

## Der Bretterboden beim Durchbruch: Er wölbt sich erst hinunter, dann hinauf. Muss zu beule() in buehnenboden.gdshader passen.
static func beule(x: float, z: float, membran: float) -> float:
	var r := minf(1.0, Vector2(x, z).length() / 16.0)
	return pow(1.0 - r * r, 2.0) * (3.4 * smoothstep(0.42, 0.72, membran) - 2.4 * smoothstep(0.0, 0.22, membran) * (1.0 - smoothstep(0.36, 0.62, membran)))

# ---------- Türme ----------

## Jeder Turm: [Ort, Boxen, Kantenlänge]. Die ersten schauen von Anfang an heraus und lassen Platz zum Laufen, die anderen stecken
## im Staub und tauchen auf, wenn er weniger wird.
static func tuerme(anzahl: int, trichter: Vector2) -> Array:
	var z := RandomNumberGenerator.new()
	z.seed = 1414
	var aus := []
	var hohe := anzahl * 32 / 100
	for k in anzahl:
		var hoch := k < hohe
		var bester := Vector2.ZERO
		var beste := -INF
		for versuch in 90: # der Platz mit der meisten Luft ringsum
			var p := Vector2(z.randf_range(-5.4, 5.6), z.randf_range(-14.2, 14.2))
			if p.length() > 15.0 or p.distance_to(trichter) < 3.7 or auf_rampe(p.x - 0.9, p.y + 0.6) or hoch and im_ersten_blick(p.x, p.y):
				continue
			var luft := INF
			for q: Array in aus:
				var mal := 1.0 if hoch or aus.find(q) >= hohe else 1.12
				luft = minf(luft, p.distance_to(q[0]) * mal)
			if luft > beste:
				beste = luft
				bester = p
		var kante := z.randf_range(1.3, 1.62) if hoch else z.randf_range(1.0, 1.16)
		var n := (3 + z.randi() % 3) if hoch else (2 + int(z.randf() < 0.45))
		aus.append([bester, n, kante])
	return aus

## Wohin die befreiten Türme geschoben werden: [Ort, Blickrichtung, Höhe des Bodens]. Vor der Bühne, dahinter, am Gitter, an den Enden.
static func plaetze() -> Array:
	var l := []
	var reihe := func(x: float, von: float, bis: float, gier: float, hoch: float) -> void:
		var n := int((bis - von) / 1.72) + 1
		for i in n:
			l.append([Vector2(x, von + i * 1.72), gier, hoch])
	reihe.call(-6.05, -12.9, 2.4, PI * 0.5, -76.0)
	reihe.call(6.05, -12.9, -1.9, -PI * 0.5, -76.0)
	for x: float in [-3.4, -1.7, 0.0, 1.7, 3.4]:
		l.append([Vector2(x, -14.9), 0.0, -76.0])
	reihe.call(-8.3, -13.6, 13.0, PI * 0.5, BUEHNE)
	reihe.call(6.05, 5.6, 13.0, -PI * 0.5, -76.0)
	reihe.call(-10.1, -12.6, 12.6, PI * 0.5, BUEHNE)
	reihe.call(12.9, -8.4, 8.4, -PI * 0.5, TRIBUENE)
	reihe.call(-11.9, -10.6, 10.6, PI * 0.5, BUEHNE)
	reihe.call(14.6, -5.2, 5.2, -PI * 0.5, TRIBUENE)
	reihe.call(-13.7, -8.0, 8.0, PI * 0.5, BUEHNE)
	for x: float in [-4.3, 4.3]: # zuletzt eine zweite Reihe vorn, weit weg vom Lautstärkeregler in der Mitte
		reihe.call(x, -12.9, -7.0, -signf(x) * PI * 0.5, -76.0)
	reihe.call(4.3, 7.0, 13.0, -PI * 0.5, -76.0)
	return l

## In vier Schüben reißt der Mantel, jeder gleich groß: So viel ist bei dieser Arbeit (0 bis 1) schon ab.
static func geloest(arbeit: float) -> float:
	return floorf(clampf(arbeit, 0.0, 1.0) * SCHUEBE + 0.0001) / SCHUEBE

# ---------- Druckwelle ----------

## So viele Sekunden Arbeit fasst die Membran.
static func voll_s(bal: Balancing, schlag_s: float) -> float:
	return float(zahlen(bal)["kanone"]["voll_schlaege"]) * schlag_s

static func im_kegel(bal: Balancing, von: Vector3, hin: Vector3, p: Vector3, dick := 0.0) -> bool:
	var k: Dictionary = zahlen(bal)["kanone"]
	var d := (p - von) * Vector3(1, 0, 1)
	var l := d.length()
	if l - dick > float(k["kegel_m"]):
		return false
	if l < dick + 0.8:
		return true
	var flach := (hin * Vector3(1, 0, 1)).normalized()
	return absf(flach.signed_angle_to(d, Vector3.UP)) <= deg_to_rad(float(k["kegel_grad"]) * 0.5) + asin(clampf(dick / l, 0.0, 1.0))

## Verteilt Arbeit auf Türme. offen = wie viel jedem noch fehlt (in ganzen Türmen), getroffen = Nummern im Kegel, sonst der Reihe
## nach der nächste. Nichts geht verloren, solange irgendwo noch etwas fehlt.
static func verteilen(offen: PackedFloat32Array, getroffen: PackedInt32Array, naechste: PackedInt32Array, menge: float) -> PackedFloat32Array:
	var bekommt := PackedFloat32Array()
	bekommt.resize(offen.size())
	var wieviel := PackedFloat32Array()
	for k in getroffen:
		wieviel.append(offen[k])
	var teile := Haarspray.verteilen(wieviel, menge)
	for i in getroffen.size():
		bekommt[getroffen[i]] = teile[i]
		menge -= teile[i]
	for k in naechste:
		if menge <= 0.0000001:
			break
		var nimmt := minf(menge, offen[k] - bekommt[k])
		bekommt[k] += nimmt
		menge -= nimmt
	return bekommt

## So weit fliegt ein loses Teil. ladung 0 bis 1, nah = 0 an der Mündung bis 1 am Ende des Kegels. In der Luft erwischt: doppelt so weit.
static func flugweite(ladung: float, nah: float, in_luft: bool, zufall: float) -> float:
	return FLUG_M * lerpf(0.35, 1.0, clampf(ladung, 0.0, 1.0)) * lerpf(1.0, 0.45, nah) * lerpf(0.7, 1.0, zufall) * (2.0 if in_luft else 1.0)

## Hüpft gerade alles? phase = Teil des Schlags seit dem letzten Schlag, 0 bis 1
static func in_der_luft(bal: Balancing, phase: float, schlag_s: float) -> bool:
	return phase * schlag_s < float(zahlen(bal)["huepfen"]["dauer_s"])

## Höhe des Hüpfers, 0 bis 1. versatz: jede Form springt etwas anders hoch und spät.
static func huepfer(bal: Balancing, phase: float, schlag_s: float, versatz := 0.0) -> float:
	var t := (phase * schlag_s - versatz * 0.06) / float(zahlen(bal)["huepfen"]["dauer_s"])
	return 4.0 * t * (1.0 - t) if t > 0.0 and t < 1.0 else 0.0

# ---------- Die befreiten Boxen spielen mit ----------

## Zeigt in jedem Feld zum Trichter. Länge = so weit rückt Loses je Schlag. Eine einzelne Box schafft 25 cm, mit jeder weiteren im
## Umkreis wird es mehr, aber immer langsamer: Vierzig sind eine Strömung, kein Sturm.
static func schubfeld(bal: Balancing, boxen: PackedVector2Array, trichter: Array[Vector2], trichter_r: float) -> PackedVector2Array:
	var z: Dictionary = zahlen(bal)["mitspielen"]
	var feld := PackedVector2Array()
	feld.resize(FELD_N * FELD_N)
	if trichter.is_empty():
		return feld
	for j in FELD_N:
		for i in FELD_N:
			var p := Vector2(i + 0.5, j + 0.5) * FELD_M - Vector2.ONE * FELD_MITTE
			var n := 0
			for b in boxen:
				if b.distance_squared_to(p) < pow(float(z["umkreis_m"]), 2.0):
					n += 1
			if n == 0:
				continue
			var ziel := trichter[0]
			for t in trichter:
				if t.distance_to(p) < ziel.distance_to(p):
					ziel = t
			var weg := ziel.distance_to(p) - trichter_r - FREI_VOR_TRICHTER
			if weg <= 0.05:
				continue
			feld[j * FELD_N + i] = (ziel - p).normalized() * minf(weg, float(z["ruecken_je_schlag_m"]) * (1.0 + 0.35 * log(n)))
	return feld

static func feld_bei(feld: PackedVector2Array, x: float, z: float) -> Vector2:
	var i := int((x + FELD_MITTE) / FELD_M)
	var j := int((z + FELD_MITTE) / FELD_M)
	return feld[j * FELD_N + i] if i >= 0 and j >= 0 and i < FELD_N and j < FELD_N and not feld.is_empty() else Vector2.ZERO

## Ein Schritt mit dem Feld, der nie näher als einen Meter an den Trichter führt.
static func ruecken(p: Vector2, schritt: Vector2, trichter: Array[Vector2], trichter_r: float) -> Vector2:
	var neu := p + schritt
	for t in trichter:
		var d := neu.distance_to(t)
		var grenze := trichter_r + FREI_VOR_TRICHTER
		if d < grenze and d < p.distance_to(t):
			neu = t + (p - t).limit_length(maxf(grenze, 0.001)) if p.distance_to(t) <= grenze else t + (neu - t).normalized() * grenze
	return neu

## Zielort einer Druckwelle: nie in den Trichter hinein, davor bleibt es liegen.
static func neben_trichter(p: Vector2, trichter: Array[Vector2], trichter_r: float) -> Vector2:
	for t in trichter:
		var grenze := trichter_r + FREI_VOR_TRICHTER
		if p.distance_to(t) < grenze:
			p = t + ((p - t).normalized() if p.distance_to(t) > 0.01 else Vector2.RIGHT) * grenze
	return p

## Die Anzeige an der Wand: 1 am Anfang, 10 kurz vor dem Durchbruch. anteil = geräumt / nötig
static func stufe(anteil: float) -> int:
	return clampi(1 + floori(anteil * 9.0 + 0.001), 1, 10)

# ---------- Bassgetriebe ----------

## Das Bassgetriebe pumpt: kräftig auf dem Schlag, dann holt es Luft. Über einen ganzen Schlag gemittelt genau 1.
static func pumpe(phase: float) -> float:
	const K := 3.2
	return 0.3 + 0.7 * exp(-K * phase) * K / (1.0 - exp(-K))

# ---------- Auf elf ----------

## So viele Rasten steht der Regler weiter, wenn so viele Schläge lang gedreht wurde. Bei zehn klemmt er.
static func raste(bal: Balancing, schlaege: float) -> int:
	return clampi(floori(schlaege / float(zahlen(bal)["elf"]["schlaege_je_stufe"])), 0, 10)

# ---------- Moshpit ----------

## Liegen diese Punkte auf einem Kreis, den jemand gerade rennt? Liefert (Mitte x, Mitte z, Radius), Radius 0 = nein.
static func kreis(punkte: PackedVector2Array, hoechstens: float) -> Vector3:
	var n := punkte.size()
	if n < 6:
		return Vector3.ZERO
	var m := Vector2.ZERO
	for p in punkte:
		m += p / n
	var xx := 0.0
	var xy := 0.0
	var yy := 0.0
	var a := 0.0
	var b := 0.0
	for p in punkte: # kleinste Quadrate, auf die Mitte der Punkte bezogen
		var d := p - m
		var q := d.length_squared()
		xx += d.x * d.x
		xy += d.x * d.y
		yy += d.y * d.y
		a += d.x * q
		b += d.y * q
	var det := xx * yy - xy * xy
	if det < 0.01:
		return Vector3.ZERO
	var c := Vector2(a * yy - b * xy, b * xx - a * xy) / (2.0 * det)
	var r := sqrt(c.length_squared() + (xx + yy) / n)
	c += m
	if r > hoechstens or r < 0.8:
		return Vector3.ZERO
	var gedreht := 0.0
	for i in n:
		if absf(punkte[i].distance_to(c) - r) > 0.3 * r:
			return Vector3.ZERO
		if i > 0:
			gedreht += (punkte[i - 1] - c).angle_to(punkte[i] - c)
	return Vector3(c.x, c.y, r) if absf(gedreht) > 1.7 else Vector3.ZERO

## Wohin der Strudel ein Teil in einem Schritt trägt: ein Stück herum, ein Stück hinein. In der Mitte bleibt es liegen.
static func strudel(p: Vector2, mitte: Vector2, weg: float, links: bool) -> Vector2:
	var d := p - mitte
	var l := d.length()
	if l < 1.2:
		return p
	return mitte + d.rotated((1.0 if links else -1.0) * minf(1.1, weg * 0.8 / l)).normalized() * maxf(1.0, l - weg)
