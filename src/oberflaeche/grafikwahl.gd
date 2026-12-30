class_name Grafikwahl
extends RefCounted
## Misst einmal hinter dem Ladebild, wie lange die Grafikkarte an der echten Welt rechnet, und wählt danach die Grafikstufe.
## Gemessen wird die reine Rechenzeit der Karte, darum zählen Bildsperre und Nachladen nicht mit.

const FASSUNG := 2                      # höher setzen, wenn sich die Kosten der Stufen ändern: dann wird überall neu gemessen
const ZIEL_MS := 11.5                   # 60 Bilder je Sekunde brauchen 16,6 ms; beim Spielen fliegt mehr herum als am Start
const BILDER := 24
const HOECHSTENS_MS := 700

static func noetig() -> bool:
	return bool(Einstellungen.hole("grafik_auto")) and int(Einstellungen.hole("grafik_gemessen")) != FASSUNG and DisplayServer.get_name() != "headless" and not "--fenster" in OS.get_cmdline_user_args()

static func messen(baum: SceneTree) -> void:
	var protokoll: Array[String] = []
	Grafik.nachlass = 1.0
	for stufe: int in [2, 1, 0]:
		Einstellungen.werte["qualitaet"] = stufe
		Einstellungen.anwenden()
		Einstellungen.geaendert.emit()
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		var ms := await _karte(baum)
		protokoll.append("%s %.1f ms" % [Grafik.NAMEN[stufe], ms])
		if ms <= ZIEL_MS or stufe == 0:
			# reicht es nicht einmal auf Niedrig, rechnet die Welt mit weniger Bildpunkten
			Grafik.nachlass = clampf(sqrt(ZIEL_MS / maxf(ms, 0.1)), 0.6, 1.0)
			break
	Einstellungen.merken("grafik_nachlass", Grafik.nachlass)
	Einstellungen.merken("grafik_gemessen", FASSUNG)
	print("Grafikmessung auf %s: %s" % [RenderingServer.get_video_adapter_name(), ", ".join(protokoll)])

## Mittlere Zeit je Bild in Millisekunden. Kennt die Karte keine Zeitstempel, zählt der Abstand der Bilder.
static func _karte(baum: SceneTree) -> float:
	var bild := baum.root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(bild, true)
	var start := Time.get_ticks_msec()
	for i in 8: # Schatten und Bildgröße haben sich gerade geändert, die ersten Bilder gelten nicht
		await RenderingServer.frame_post_draw
		if i >= 2 and Time.get_ticks_msec() - start > HOECHSTENS_MS:
			break
	var karte := PackedFloat32Array()
	var abstand := PackedFloat32Array()
	var vorher := Time.get_ticks_usec()
	for i in BILDER:
		await RenderingServer.frame_post_draw
		var jetzt := Time.get_ticks_usec()
		abstand.append((jetzt - vorher) / 1000.0)
		vorher = jetzt
		karte.append(RenderingServer.viewport_get_measured_render_time_gpu(bild))
		if i >= 2 and jetzt / 1000 - start > 2 * HOECHSTENS_MS: # sehr langsame Karten sind schnell durchschaut
			break
	karte.sort()
	abstand.sort()
	var k := karte[karte.size() / 2]
	return k if k > 0.05 else abstand[abstand.size() / 2]
