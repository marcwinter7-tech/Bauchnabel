class_name Kaugummi
extends RefCounted
## Rechenregeln der Kaugummihöhle (Schicht 5): Frost, Kette, Fall. Zahlen stehen in balancing.json, Block "kaugummihoehle".

const KETTE_KRAFT := 1.7             # so viel Kraft bringt der Knopf Splitterkette, 1,0 davon gilt dem Ziel

static func zahlen(bal: Balancing) -> Dictionary:
	return bal.roh["kaugummihoehle"]

## Teilt die Arbeit am Frost auf: was am Ziel wirkt, und was durch die Fäden zu den Nachbarn wandert. Zusammen immer alles.
static func frost_teilen(arbeit: float, kette: bool, ziel_voll: bool, nachbarn: int) -> Vector2:
	if nachbarn <= 0 or not kette:
		return Vector2(arbeit, 0.0)
	if ziel_voll:
		return Vector2(0.0, arbeit)
	var ziel := arbeit / KETTE_KRAFT
	return Vector2(ziel, arbeit - ziel)

## Wie weit ein Schlag läuft: von start aus durch lauter Gefrorenes. nachbarn: Nummer -> Array. Liefert [[Nummer, Schritt], …]
static func kette(start: int, nachbarn: Dictionary, gefroren: Callable, schritte: int) -> Array:
	var aus := [[start, 0]]
	var war := {start: true}
	var i := 0
	while i < aus.size():
		var k: int = aus[i][0]
		var s: int = aus[i][1]
		i += 1
		if s >= schritte:
			continue
		for n: int in nachbarn.get(k, []):
			if not war.has(n) and gefroren.call(n):
				war[n] = true
				aus.append([n, s + 1])
	return aus

## Anteil eines Klumpens, der bis zu dieser Arbeit schon abgeknackt ist: je ein Stück bei einem, zwei und drei Vierteln.
static func geloest(arbeit: float) -> float:
	return 0.06 * minf(3.0, floorf(clampf(arbeit, 0.0, 1.0) * 4.0 + 0.0001))
