class_name Thema
extends RefCounted
## Woraus eine Schicht ab Nummer 2 besteht: Netze, Farben, Form der Oberfläche, Klänge. Mengen stehen in balancing.json.

var nr := 2
var titel := ""
var unter := ""                    # zweite Zeile der Einblendung
var netz := "fussel"               # assets/modelle/<netz>.glb mit je fünf Formen
var formen: Array = ["FusselNah%d", "FusselMittel%d", "FusselFern%d"]
var netz_gross := "fusselballen"   # die festen Brocken
var formen_gross: Array = ["Ballen%d", "Ballen%dFern"]
var gross_sorten := 3
var stoff := "fussel"
var grund: Array = [Color("173a4c"), Color("3f86a0")] # Farben zwischen den Teilen: tief, hell
var je_m2 := 1.75                  # Teile auf der Oberfläche
var groesse := Vector2(0.85, 1.3)  # Meter
var groesse_mittel := Vector2(1.8, 2.3)
var klang_weg := "plopp_klein"
var klang_rutsch := "lawine"
var tiefe := 28.0                  # so tief liegt der Nabelboden unter dem Rand

static func fuer(nr_: int) -> Thema:
	var t := Thema.new()
	t.nr = nr_
	match nr_:
		2:
			t.titel = "Schicht 2: Das Fusseltal"
			t.unter = "Ein ganzes Tal voller Fusseln. Und irgendwo darunter ein Ring."
		3:
			t.titel = "Schicht 3: Der Krümelbruch"
			t.unter = "Alte Kekse, Chips und Brotkrumen, hart wie Stein."
			t.netz = "kruemel"
			t.formen = ["Kruemel%d", "Kruemel%d", "Kruemel%d"]
			t.stoff = "kruemel"
			t.netz_gross = "kruemel"
			t.formen_gross = ["Kruemel%d", "Kruemel%d"]
			t.gross_sorten = 5
			t.grund = [Color("3d2411"), Color("a9743a")]
			t.groesse = Vector2(0.8, 1.35)
			t.groesse_mittel = Vector2(1.9, 2.5)
			t.klang_rutsch = "geroell"
			t.tiefe = 42.0
	return t

func farbe(z: RandomNumberGenerator) -> Color:
	return Look.keks_farbe(z.randf()) if netz == "kruemel" else Look.fussel_farbe(z)

## Höhe der frischen Oberfläche: Hügel im Kreis, in der Mitte eine Mulde, zum Eingang (+Z) eine sanfte Rutsche.
func oberflaeche(x: float, z: float) -> float:
	var oben := 28.0 - tiefe       # tiefere Schichten beginnen dort, wo die vorige aufhörte
	var r := sqrt(x * x + z * z)
	var w := atan2(x, z)
	var h := -9.5 + 4.2 * smoothstep(5.0, 11.0, r)
	for k in 8:
		var a := (k + 0.5) * TAU / 8.0 + sin(k * 2.7) * 0.22
		var d := Vector2(x - sin(a) * (11.5 + 2.2 * sin(k * 1.9)), z - cos(a) * (11.5 + 2.2 * sin(k * 1.9))).length()
		h += (3.2 + 1.8 * sin(k * 4.1)) * exp(-d * d / (9.0 + 3.0 * cos(k * 3.3)))
	h += 0.35 * sin(x * 1.7 + z * 0.6) * cos(z * 1.4 - x * 0.4)
	if nr == 2: # die Rutsche vom Rand hinunter
		h = lerpf(h, lerpf(-7.5, -1.6, smoothstep(6.0, 19.0, r)), smoothstep(0.42, 0.12, absf(w)) * smoothstep(4.0, 9.0, r))
	return h + oben
