class_name Klangpruefung extends Node
## Hängt sich an eine Prüfung und merkt sich, was wirklich klingt. laute() nennt die Dauergeräusche, die gerade zu hören sind,
## bericht() schreibt alles Gehörte mit Sekunden, vergessene Dauergeräusche und unbekannte Namen und gibt die Zahl der Fehler zurück.

var gehoert: Dictionary = {}

func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(dt: float) -> void:
	for n: String in laute():
		gehoert[n] = float(gehoert.get(n, 0.0)) + dt
	for teil: Array in [[Klang._raum, Klang._wer_raum], [Klang._flach, Klang._wer_flach]]:
		for i in teil[0].size():
			if teil[0][i].playing:
				gehoert[teil[1][i]] = float(gehoert.get(teil[1][i], 0.0)) + dt

static func laute() -> Array:
	return Klang._schleifen.keys().filter(func(n: String) -> bool: return Klang._schleifen[n][2] > 0.0)

## Einzelne Klänge, die von selbst nie aufhören würden
static func endlose() -> Array:
	var aus := []
	for p: Node in Klang._raum + Klang._flach:
		if p.playing and (p.stream.get("loop_mode") == AudioStreamWAV.LOOP_FORWARD or p.stream.get("loop") == true):
			aus.append(p.stream.resource_path)
	return aus

func bericht() -> int:
	var fehler := 0
	for p: Array in [["Dauergeräusch vergessen", Klang.vergessen], ["unbekannter Name", Klang.unbekannt]]:
		print("%s %s %s" % ["ok    " if p[1].is_empty() else "FEHLER", "kein " + p[0], p[1]])
		fehler += int(not p[1].is_empty())
	var namen := gehoert.keys()
	namen.sort()
	print("GEHOERT ", " ".join(namen.map(func(n: String) -> String: return "%s:%.1f" % [n, gehoert[n]])))
	return fehler
