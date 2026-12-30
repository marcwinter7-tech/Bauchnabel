class_name SeeMasse
extends Masse
## Füllung des Schlammsees: fester Grund mit Terrassen und Rinnen, darüber der Spiegel. Der Schlamm selbst ist nur eine Zahl
## (Brei, in Flocken). Für alles Lose ist die Oberfläche der höhere Wert aus Spiegel und Grund.

const UNTER := 3.0                    # so tief dürfen sich Rinnen höchstens graben, weiter unten beginnt das Fundament
const WATEN := 0.95                   # so tief sinkt man im Schlamm ein
const TEICH := 0.12                   # weniger Schlamm als das zählt als trocken

var spiegel := -38.0
var brei := 0.0
var brei_voll := 1.0                  # bei so viel Brei ist der See ganz bedeckt

func grund_anlegen(form: Callable, flocken: float) -> void:
	for j in N:
		for i in N:
			var k := j * N + i
			var x := i * M - HALB
			var z := j * M - HALB
			hoch[k] = form.call(x, z)
			boden[k] = hoch[k] - UNTER
			_drin[k] = 1 if x * x + z * z < rand * rand else 0
	brei = flocken
	brei_voll = maxf(1.0, flocken)

func grund(x: float, z: float) -> float:
	return _lesen(hoch, x, z)

func hoehe(x: float, z: float) -> float:
	return maxf(spiegel, _lesen(hoch, x, z))

## Wo man mit den Füßen steht: auf dem Grund, oder bis zum Bauch im Schlamm.
func tritt(x: float, z: float) -> float:
	return maxf(_lesen(hoch, x, z), spiegel - WATEN)

func im_schlamm(x: float, z: float) -> bool:
	return _lesen(hoch, x, z) < spiegel - TEICH

## 0 bis 1: wie dicht die Batzen schwimmen
func dichte() -> float:
	return clampf(sqrt(brei / brei_voll) * 0.9, 0.0, 0.9)

## Batzen schwimmen in Grüppchen. Je weniger Brei, desto mehr Stellen bleiben frei.
func dicke(x: float, z: float) -> float:
	if brei < 1.0 or not im_schlamm(x, z):
		return 0.0
	var gruppe := 0.5 + 0.25 * sin(x * 0.55 + 1.3) * cos(z * 0.62) + 0.25 * sin(x * 0.31 - z * 0.44 + 2.0)
	var korn := fposmod(sin(x * 12.9898 + z * 78.233) * 43758.5453, 1.0)
	return 2.0 if gruppe * 0.65 + korn * 0.35 < dichte() else 0.0

func flocken() -> float:
	return brei

func nehmen(_x: float, _z: float, anzahl: float, _radius := 0.9) -> float:
	var weg := minf(brei, anzahl)
	brei -= weg
	return weg

func schuetten(_x: float, _z: float, anzahl: float, _radius := 1.6) -> void:
	brei += anzahl

## Gräbt eine Rinne in den Grund. Sie bleibt.
func graben(x: float, z: float, tief: float, hoechstens: float) -> void:
	for j in range(-1, 2):
		for i in range(-1, 2):
			var k := _punkt(x + i * M, z + j * M)
			var unten := boden[k] + UNTER - hoechstens
			hoch[k] = maxf(unten, hoch[k] - tief * (1.0 if i == 0 and j == 0 else 0.45))
			geaendert[k] = true

# Der Grund ist fest: Hier rutscht nichts nach.
func lockern(_x: float, _z: float, _radius: float, _sekunden: float) -> void:
	pass

func schritt(_dt: float) -> void:
	pass

func beruhigen(_hoechstens := 400) -> void:
	geaendert.clear()
