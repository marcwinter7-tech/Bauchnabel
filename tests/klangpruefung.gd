class_name Klangpruefung extends Node
## Hängt sich an eine Prüfung und merkt sich, was wirklich klingt. laute() nennt die Dauergeräusche, die gerade zu hören sind,
## bericht() schreibt alles Gehörte mit Sekunden, vergessene Dauergeräusche und unbekannte Namen und gibt die Zahl der Fehler zurück.

var gehoert: Dictionary = {}
var folge: Array = []                  # jeder Klang: [Millisekunde, Name, Datei, dB, Höhe, verdrängter Name, Datei, Stelle in s, Entfernung in m oder -1]
var strom: Dictionary = {}             # Dauergeräusch -> Leistung mal Sekunden
var _stand: Dictionary = {}            # Spieler -> [seit, Name, Datei, Stelle]

func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(dt: float) -> void:
	for n: String in laute():
		gehoert[n] = float(gehoert.get(n, 0.0)) + dt
		strom[n] = float(strom.get(n, 0.0)) + db_to_linear(Klang._schleifen[n][0].volume_db * 2.0) * dt
	for teil: Array in [[Klang._raum, Klang._wer_raum], [Klang._flach, Klang._wer_flach]]:
		for i in teil[0].size():
			if teil[0][i].playing:
				gehoert[teil[1][i]] = float(gehoert.get(teil[1][i], 0.0)) + dt
	_folge_schreiben()

func _folge_schreiben() -> void:
	var kamera := get_viewport().get_camera_3d()
	var ohr := kamera.global_position if kamera else Vector3.ZERO
	for teil: Array in [[Klang._raum, Klang._wer_raum, Klang._seit_raum], [Klang._flach, Klang._wer_flach, Klang._seit_flach]]:
		for i in teil[0].size():
			var p: Node = teil[0][i]
			var alt: Array = _stand.get(p, [0, "", "", -1.0])
			var datei: String = p.stream.resource_path.get_file() if p.stream else ""
			if teil[2][i] != alt[0]:
				var weg: bool = alt[3] >= 0.0 # die Stimme klang im letzten Bild noch
				folge.append([teil[2][i], teil[1][i], datei, snappedf(p.volume_db, 0.1), snappedf(p.pitch_scale, 0.001), alt[1] if weg else "", alt[2] if weg else "", snappedf(alt[3], 0.001), snappedf(ohr.distance_to(p.global_position), 0.1) if p is AudioStreamPlayer3D else -1.0])
			_stand[p] = [teil[2][i], teil[1][i], datei, p.get_playback_position() if p.playing else -1.0]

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
