class_name Grafik
extends RefCounted
## Grafikstufen und alle Einzelregler dazu. Regeln nur, was man sieht, nie Spielmenge oder Geld.
## Eine Stufe legt für jeden Regler einen Platz in seiner Auswahl fest. Was der Spieler selbst verstellt, steht in
## Einstellungen "grafik_eigen" und gilt vor der Stufe. "Hoch" ist die Voreinstellung und das gewollte Aussehen.
## Wer sich laufend anpassen muss (Haare, Fell), hört auf Einstellungen.grafik_geaendert und fragt hier nach.

const NAMEN := ["Niedrig", "Mittel", "Hoch", "Ultra", "Sparsam"] # Nummern stehen in Spielständen, darum nie umsortieren
const REIHE := [4, 0, 1, 2, 3]                                    # von schnell nach schön
const STANDARD := 2
const TEXTE := {
	4: "Für schwache Rechner. Deutlich weniger Haare und nur grobe Schatten, dafür am schnellsten.",
	0: "Viel schneller als Hoch. Weniger Haare, gröbere Schatten, die Welt wird etwas kleiner gerechnet.",
	1: "Spürbar schneller als Hoch, sieht aber noch sehr ähnlich aus.",
	2: "So ist das Spiel gedacht. Das ist die Voreinstellung.",
	3: "Noch feiner als gedacht. Nur für sehr starke Grafikkarten.",
}

## Kennung: Name, Erklärung, "last" = wie viel es bringt (0 nichts, 1 wenig bis 3 viel; gemessen mit bild.sh szene=stufen regler=1 ohne Grafikkarte, streut um 10 %), "wahl" = [[Name, Wert], ...] von schnell nach schön,
## "stufen" = Platz in der Auswahl für Sparsam, Niedrig, Mittel, Hoch, Ultra
const EINZEL := {
	"aufloesung": {"name": "Bildschärfe der Welt", "last": 2, "text": "Rechnet die 3D-Welt kleiner und zieht sie dann groß. Hilft vor allem auf großen Bildschirmen. Schrift und Menüs bleiben scharf.",
		"wahl": [["50 %", 0.5], ["62 %", 0.62], ["70 %", 0.7], ["77 %", 0.77], ["85 %", 0.85], ["100 %", 1.0], ["125 %", 1.25], ["150 %", 1.5]], "stufen": [0, 1, 4, 5, 6]},
	"hochrechnen": {"name": "Vergrößern", "last": 0, "text": "Wie ein kleiner gerechnetes Bild vergrößert wird. Gilt nur, wenn die Bildschärfe unter 100 % steht.",
		"wahl": [["Einfach", Viewport.SCALING_3D_MODE_BILINEAR], ["Scharf (FSR)", Viewport.SCALING_3D_MODE_FSR]], "stufen": [1, 1, 1, 1, 1]},
	"kanten": {"name": "Kantenglättung", "last": 3, "text": "Macht Treppchen an Haaren und Kanten glatt. MSAA ist am schönsten, kostet bei den vielen Haaren aber viel.",
		"wahl": [["Aus", [0, 0]], ["FXAA", [0, 1]], ["SMAA", [0, 2]], ["MSAA 2x", [1, 0]], ["MSAA 4x", [2, 0]], ["MSAA 8x", [3, 0]]], "stufen": [1, 1, 3, 4, 5]},
	"schatten": {"name": "Sonnenschatten", "last": 3, "text": "Wie fein die Schatten der Sonne sind. Ganz aus ist am schnellsten, dann wirkt alles flacher.",
		"wahl": [["Aus", [0, 0]], ["Grob", [1024, 0]], ["Niedrig", [2048, 0]], ["Mittel", [3072, 2]], ["Hoch", [4096, 4]], ["Ultra", [8192, 5]]], "stufen": [1, 2, 3, 4, 5]},
	"haarschatten": {"name": "Schatten von Haaren", "last": 3, "text": "Welche Haare einen Schatten werfen. Oben auf dem Bauch bringt das viel.",
		"wahl": [["Keine", 0], ["Große Haare", 1], ["Auch Haarwald", 2], ["Alle, auch Fell", 3]], "stufen": [1, 2, 3, 3, 3]},
	"schattenweite": {"name": "Schatten bis", "last": 1, "text": "Weiter weg als diese Strecke gibt es keine Sonnenschatten mehr.",
		"wahl": [["30 m", 30.0], ["60 m", 60.0], ["110 m", 110.0], ["160 m", 160.0]], "stufen": [1, 2, 2, 2, 3]},
	"haarwald": {"name": "Haare ringsum", "last": 3, "text": "Wie dicht der Haarwald rund um die Spielfläche steht. Haare, die Geld bringen, bleiben immer alle da.",
		"wahl": [["25 %", 0.25], ["45 %", 0.45], ["70 %", 0.7], ["85 %", 0.85], ["100 %", 1.0]], "stufen": [0, 1, 2, 4, 4]},
	"haar_nah": {"name": "Feine Haare bis", "last": 1, "text": "Bis zu dieser Strecke sind die Haare ringsum ganz rund. Dahinter nehmen einfachere ihren Platz ein.",
		"wahl": [["5 m", 5.0], ["9 m", 9.0], ["16 m", 16.0], ["24 m", 24.0], ["40 m", 40.0]], "stufen": [0, 1, 2, 3, 4]},
	"fell": {"name": "Fell am Boden", "last": 1, "text": "Wie dicht das kurze Fell zwischen den großen Haaren steht. Es ist nur fürs Auge.",
		"wahl": [["Sehr dünn", {"deck": 0.15, "unter": 0.1, "nah": 5.0}], ["Dünn", {"deck": 0.344, "unter": 0.25, "nah": 8.0}], ["Mittel", {"deck": 0.597, "unter": 0.529, "nah": 12.0}], ["Dicht", {"deck": 1.0, "unter": 1.0, "nah": 17.0}], ["Dicht und fein", {"deck": 1.0, "unter": 1.0, "nah": 28.0}]], "stufen": [0, 1, 2, 3, 4]},
	"formen": {"name": "Feinheit der Formen", "last": 1, "text": "Ab wann weit entfernte Dinge einfacher gezeichnet werden.",
		"wahl": [["Grob", 4.0], ["Mittel", 2.0], ["Hoch", 1.0], ["Ultra", 0.4]], "stufen": [0, 1, 2, 2, 3]},
	"ssao": {"name": "Weiche Schatten in Ritzen", "last": 1, "text": "Dunkelt Ecken und Ritzen leicht ab, dadurch wirkt alles plastischer.",
		"wahl": [["Aus", 0], ["Niedrig", 1], ["Mittel", 2], ["Hoch", 3], ["Ultra", 4]], "stufen": [0, 0, 2, 3, 4]},
	"leuchten": {"name": "Leuchten", "last": 1, "text": "Lampen und Glänzendes bekommen einen weichen Schein.",
		"wahl": [["Aus", false], ["An", true]], "stufen": [0, 0, 1, 1, 1]},
	"haut": {"name": "Durchscheinende Haut", "last": 1, "text": "Licht dringt ein wenig in die Haut ein, wie in echt.",
		"wahl": [["Aus", 0], ["Niedrig", 1], ["Mittel", 2], ["Hoch", 3]], "stufen": [0, 1, 2, 2, 3]},
	"lampenschatten": {"name": "Schatten vom Lichtstrahl", "last": 1, "text": "Der Lichtstrahl, der tief in den Nabel fällt, wirft eigene Schatten.",
		"wahl": [["Aus", [0, 0]], ["Niedrig", [2048, 1]], ["Hoch", [4096, 2]], ["Ultra", [8192, 4]]], "stufen": [0, 1, 2, 2, 3]},
	"texturen": {"name": "Schärfe von Oberflächen", "last": 1, "text": "Hält Haut und Böden auch bei schrägem Blick scharf. Kostet kaum etwas.",
		"wahl": [["2x", 1], ["4x", 2], ["8x", 3], ["16x", 4]], "stufen": [1, 2, 3, 3, 3]},
	"teilchen": {"name": "Staub und Funken", "last": 1, "text": "Wie viele kleine Teilchen durch die Luft fliegen.",
		"wahl": [["Wenig", 0.35], ["Mittel", 0.65], ["Alle", 1.0]], "stufen": [0, 1, 2, 2, 2]},
	"flocken": {"name": "Flocken an Fusseln", "last": 1, "text": "Kleine Flocken rund um jede Fussel. Ändert sich erst, wenn du das Spiel neu lädst oder eine neue Schicht beginnt.",
		"wahl": [["Wenige", 2], ["Mittel", 4], ["Alle", 6]], "stufen": [0, 0, 1, 2, 2]},
}

static func stufe() -> int:
	return clampi(int(Einstellungen.hole("qualitaet")), 0, NAMEN.size() - 1)

## Platz in der Auswahl, den die Stufe vorgibt
static func vorgabe(name: String, st := -1) -> int:
	return EINZEL[name]["stufen"][REIHE.find(stufe() if st < 0 else st)]

static func platz(name: String) -> int:
	return clampi(int(Einstellungen.hole("grafik_eigen").get(name, vorgabe(name))), 0, EINZEL[name]["wahl"].size() - 1)

static func wert(name: String) -> Variant:
	return EINZEL[name]["wahl"][platz(name)][1]

static func waehlen(name: String, nr: int) -> void:
	var eigen: Dictionary = Einstellungen.hole("grafik_eigen").duplicate()
	if nr == vorgabe(name):
		eigen.erase(name)
	else:
		eigen[name] = nr
	Einstellungen.setzen("grafik_eigen", eigen)

static func stufe_waehlen(nr: int) -> void:
	Einstellungen.mehrere_setzen({"qualitaet": nr, "grafik_eigen": {}})

## "Hoch" oder "Hoch, 2 selbst geändert"
static func beschreibung() -> String:
	var n: int = Einstellungen.hole("grafik_eigen").size()
	return NAMEN[stufe()] + ("" if n == 0 else ", %d selbst geändert" % n)

## Bildweite Einstellungen. Wirken sofort.
static func anwenden(fenster: Viewport) -> void:
	var gr: float = wert("aufloesung")
	fenster.scaling_3d_mode = wert("hochrechnen") if gr < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	fenster.scaling_3d_scale = gr
	var k: Array = wert("kanten")
	fenster.msaa_3d = k[0]
	fenster.screen_space_aa = k[1]
	fenster.mesh_lod_threshold = wert("formen")
	fenster.anisotropic_filtering_level = wert("texturen")
	var s: Array = wert("schatten")
	RenderingServer.directional_shadow_atlas_set_size(maxi(int(s[0]), 256), true)
	RenderingServer.directional_soft_shadow_filter_set_quality(s[1])
	var l: Array = wert("lampenschatten")
	fenster.positional_shadow_atlas_size = l[0]
	RenderingServer.positional_soft_shadow_filter_set_quality(l[1])
	RenderingServer.sub_surface_scattering_set_quality(wert("haut"))
	var ao := int(wert("ssao"))
	if ao > 0:
		RenderingServer.environment_set_ssao_quality(ao, ao < 4, 0.5, 2, 50.0, 300.0)

static func umgebung_anpassen(u: Environment) -> void:
	u.ssao_enabled = int(wert("ssao")) > 0
	u.glow_enabled = wert("leuchten")
	u.adjustment_brightness = Einstellungen.hole("helligkeit")
	u.adjustment_contrast = Einstellungen.hole("kontrast")
	u.adjustment_saturation = Einstellungen.hole("farbkraft")

static func sonne_anpassen(l: DirectionalLight3D) -> void:
	l.shadow_enabled = int(wert("schatten")[0]) > 0
	l.directional_shadow_max_distance = wert("schattenweite")

## Teilchenwolken, die ihre Menge nicht selbst steuern
static func teilchen_anpassen(p: GPUParticles3D) -> void:
	if p.get_script() == null:
		p.amount_ratio = wert("teilchen")
