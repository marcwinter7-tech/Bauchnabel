class_name Masse
extends RefCounted
## Die Füllung des Nabels als Höhenfeld: wird beim Saugen wirklich weniger, rutscht nach, kann aufgeschüttet werden.
## Nur Regeln und Zahlen, das Bild dazu macht masse_bild.gd. Mengen in Flocken der Schicht.

const N := 81                 # Punkte je Seite
const M := 0.5                # Abstand der Punkte in Metern
const HALB := 20.0
const HALT := 0.9             # steiler als das: der Hang kommt ins Rutschen (Höhe je Meter)
const RUHE := 0.6             # flacher als das: er bleibt wieder liegen
const RUHE_LAWINE := 0.3
const JE_BILD := 420          # so viele Punkte werden höchstens je Bild gerechnet

static var rand := 19.4               # weiter außen steht nur Wand. Es gibt immer nur eine Masse

var boden := PackedFloat32Array()     # Grund darunter: Haut, ab Schicht 3 der Boden der Schicht
var hoch := PackedFloat32Array()      # Oberfläche
var flocke_m3 := 1.0                  # Raum, den eine Flocke einnimmt
var geaendert: Dictionary = {}        # Punkte seit dem letzten Abholen, für Bild und lose Teile

var _drin := PackedByteArray()
var _dran := PackedInt32Array()       # Punkte, die gerade rutschen
var _wartet := PackedByteArray()      # 1 = steht schon in _dran
var _locker := PackedFloat32Array()   # Sekunden, die hier noch Lawine ist
var _lockere := PackedInt32Array()

func _init() -> void:
	var n := N * N
	boden.resize(n); hoch.resize(n); _drin.resize(n); _wartet.resize(n); _locker.resize(n)

## haut = Funktion (x, z) -> Höhe. form = Funktion (x, z) -> gewünschte Oberfläche
func anlegen(haut: Callable, form: Callable, flocken: float) -> void:
	for j in N:
		for i in N:
			var k := j * N + i
			var x := i * M - HALB
			var z := j * M - HALB
			boden[k] = haut.call(x, z)
			_drin[k] = 1 if x * x + z * z < rand * rand else 0
			hoch[k] = maxf(boden[k], form.call(x, z)) if _drin[k] == 1 else boden[k]
	flocke_m3 = maxf(0.0001, raum() / maxf(1.0, flocken))

## Füllt den Raum so, dass genau diese Menge drin liegt (Laden alter Stände, neue Schicht).
func raum() -> float:
	var s := 0.0
	for k in hoch.size():
		s += hoch[k] - boden[k]
	return s * M * M

func flocken() -> float:
	return raum() / flocke_m3

func _punkt(x: float, z: float) -> int:
	return clampi(roundi((z + HALB) / M), 0, N - 1) * N + clampi(roundi((x + HALB) / M), 0, N - 1)

func _lesen(a: PackedFloat32Array, x: float, z: float) -> float:
	var u := clampf((x + HALB) / M, 0.0, N - 1.001)
	var v := clampf((z + HALB) / M, 0.0, N - 1.001)
	var i := int(u)
	var j := int(v)
	var fu := u - i
	var fv := v - j
	var k := j * N + i
	return lerpf(lerpf(a[k], a[k + 1], fu), lerpf(a[k + N], a[k + N + 1], fu), fv)

func hoehe(x: float, z: float) -> float:
	return _lesen(hoch, x, z)

func dicke(x: float, z: float) -> float:
	return _lesen(hoch, x, z) - _lesen(boden, x, z)

static func liegt_drin(x: float, z: float) -> bool:
	return x * x + z * z < rand * rand

## Trägt rund um einen Ort Flocken ab. Liefert, wie viele wirklich da waren.
func nehmen(x: float, z: float, anzahl: float, radius := 0.9) -> float:
	return -_verteilen(x, z, -anzahl * flocke_m3, radius) / flocke_m3

func schuetten(x: float, z: float, anzahl: float, radius := 1.6) -> void:
	_verteilen(x, z, anzahl * flocke_m3, radius)

func _verteilen(x: float, z: float, m3: float, radius: float) -> float:
	var r := ceili(radius / M)
	var ci := roundi((x + HALB) / M)
	var cj := roundi((z + HALB) / M)
	var summe := 0.0
	var orte := PackedInt32Array()
	var gew := PackedFloat32Array()
	for j in range(maxi(0, cj - r), mini(N, cj + r + 1)):
		for i in range(maxi(0, ci - r), mini(N, ci + r + 1)):
			var k := j * N + i
			if _drin[k] == 0 or (m3 < 0.0 and hoch[k] <= boden[k] + 0.001):
				continue
			var d2 := (Vector2(i * M - HALB - x, j * M - HALB - z) / radius).length_squared()
			if d2 < 1.0:
				orte.append(k)
				gew.append(1.0 - d2)
				summe += 1.0 - d2
	if summe <= 0.0:
		return 0.0
	var fertig := 0.0
	for q in orte.size():
		var k := orte[q]
		var alt := hoch[k]
		hoch[k] = maxf(boden[k], alt + m3 * gew[q] / summe / (M * M))
		fertig += (hoch[k] - alt) * M * M
		geaendert[k] = true
		_wecken(k)
	return fertig

func _wecken(k: int) -> void:
	for q: int in [k, k - 1, k + 1, k - N, k + N]:
		if q >= 0 and q < _drin.size() and _drin[q] == 1 and _wartet[q] == 0:
			_wartet[q] = 1
			_dran.append(q)

## Lawine: hier hält der Hang für kurze Zeit fast nichts mehr.
## Drückt die Masse in der Mitte weg. tiefer < 0 senkt auch den Grund darunter bis auf diese Höhe.
func mulde(r: float, tiefer: float) -> void:
	for k in hoch.size():
		var l := Vector2((k % N) * M - HALB, (k / N) * M - HALB).length()
		if l > r + 1.5:
			continue
		var t := 1.0 - smoothstep(r - 1.0, r + 1.5, l)
		if tiefer < 0.0:
			boden[k] = lerpf(boden[k], tiefer, t)
		hoch[k] = maxf(boden[k], lerpf(hoch[k], boden[k], t))
		geaendert[k] = true

func lockern(x: float, z: float, radius: float, sekunden: float) -> void:
	var r := ceili(radius / M)
	var ci := roundi((x + HALB) / M)
	var cj := roundi((z + HALB) / M)
	for j in range(maxi(0, cj - r), mini(N, cj + r + 1)):
		for i in range(maxi(0, ci - r), mini(N, ci + r + 1)):
			var k := j * N + i
			if _drin[k] == 1 and Vector2(i - ci, j - cj).length() * M < radius:
				if _locker[k] <= 0.0:
					_lockere.append(k)
				_locker[k] = maxf(_locker[k], sekunden)
				_wecken(k)

## Zieht Spitzen rund, ohne dass etwas dazukommt oder verschwindet: Jeder Punkt gibt an seine tieferen Nachbarn ab.
func runden(x: float, z: float, radius: float, wie_sehr: float) -> void:
	var r := ceili(radius / M)
	var ci := roundi((x + HALB) / M)
	var cj := roundi((z + HALB) / M)
	for j in range(maxi(0, cj - r), mini(N - 1, cj + r + 1)):
		for i in range(maxi(0, ci - r), mini(N - 1, ci + r + 1)):
			if Vector2(i - ci, j - cj).length() * M > radius:
				continue
			var k := j * N + i
			for q: int in [k + 1, k + N]:
				if _drin[k] == 0 or _drin[q] == 0:
					continue
				var weg := (hoch[k] - hoch[q]) * 0.25 * wie_sehr
				weg = clampf(weg, -(hoch[q] - boden[q]), hoch[k] - boden[k])
				if absf(weg) < 0.002:
					continue
				hoch[k] -= weg
				hoch[q] += weg
				geaendert[k] = true
				geaendert[q] = true

func rutscht() -> int:
	return _dran.size()

## Lässt zu steile Stellen nachrutschen. Rechnet je Bild nur eine begrenzte Zahl Punkte.
func schritt(dt: float) -> void:
	var n := 0
	for q in _lockere.size():
		var k := _lockere[q]
		_locker[k] -= dt
		if _locker[k] > 0.0:
			_lockere[n] = k
			n += 1
	_lockere.resize(n)
	var anzahl := mini(_dran.size(), JE_BILD)
	if anzahl == 0:
		return
	var jetzt := _dran.slice(0, anzahl)
	_dran = _dran.slice(anzahl)
	var tempo := minf(0.5, dt * 14.0)
	for k in jetzt:
		_wartet[k] = 0
		var h := hoch[k]
		if h <= boden[k] + 0.001:
			continue
		var lawine := _locker[k] > 0.0
		var ruhe := (RUHE_LAWINE if lawine else RUHE) * M
		var halt := (RUHE_LAWINE if lawine else HALT) * M
		# in die Richtung, in die es am steilsten hinuntergeht
		var tief := 0.0
		var wohin := -1
		for q: int in [k - 1, k + 1, k - N, k + N]:
			if _drin[q] == 1 and h - hoch[q] > tief:
				tief = h - hoch[q]
				wohin = q
		var schraeg := false
		for q: int in [k - N - 1, k - N + 1, k + N - 1, k + N + 1]:
			if _drin[q] == 1 and (h - hoch[q]) * 0.7071 > tief:
				tief = (h - hoch[q]) * 0.7071
				wohin = q
				schraeg = true
		if wohin < 0 or tief <= halt:
			continue
		var weg := (tief - ruhe) * (1.4142 if schraeg else 1.0) * 0.5
		weg = minf(weg * tempo * 2.0, h - boden[k])
		if weg < 0.004:
			continue
		hoch[k] = h - weg
		hoch[wohin] += weg
		geaendert[k] = true
		geaendert[wohin] = true
		_wecken(k)
		_wecken(wohin)

## Rechnet zu Ende, bis alles liegt. Fürs Anlegen und Laden.
func beruhigen(hoechstens := 400) -> void:
	for k in _drin.size():
		if _drin[k] == 1 and _wartet[k] == 0:
			_wartet[k] = 1
			_dran.append(k)
	for i in hoechstens:
		if _dran.is_empty():
			break
		schritt(0.05)
	geaendert.clear()

# ---------- Speichern und Netz: Höhe über dem Boden in Zentimetern, gepackt ----------

func packen() -> String:
	var b := PackedByteArray()
	b.resize(N * N * 2)
	for k in hoch.size():
		b.encode_u16(k * 2, clampi(roundi((hoch[k] - boden[k]) * 100.0), 0, 65535))
	return Marshalls.raw_to_base64(b.compress(FileAccess.COMPRESSION_ZSTD))

func auspacken(t: String) -> bool:
	var b := Marshalls.base64_to_raw(t).decompress(N * N * 2, FileAccess.COMPRESSION_ZSTD)
	if b.size() != N * N * 2:
		return false
	for k in hoch.size():
		var neu := boden[k] + b.decode_u16(k * 2) * 0.01
		if absf(neu - hoch[k]) > 0.006: # feiner geht es nicht, geschickt werden ganze Zentimeter. Gröber summierte sich beim Gast rund 1 % zu viel
			hoch[k] = neu
			geaendert[k] = true
	return true
