class_name Grafik
extends RefCounted
## Grafikstufen: niedrig, mittel, hoch. Regeln nur, was man sieht, nie Spielmenge oder Geld.
## Wer sich laufend anpassen muss (Haare, Flocken), hört auf Einstellungen.geaendert und fragt hier nach.

const NAMEN := ["Niedrig", "Mittel", "Hoch"]
const STUFEN := [
	{"aufloesung": 0.62, "msaa": Viewport.MSAA_DISABLED, "fxaa": true, "schatten": 2048, "weich": 1, "ssao": false, "haarwald": 0.45, "haar_nah": 9.0, "fell": "niedrig", "flocken": 2, "leuchten": false},
	{"aufloesung": 0.85, "msaa": Viewport.MSAA_2X, "fxaa": false, "schatten": 3072, "weich": 2, "ssao": true, "haarwald": 0.7, "haar_nah": 16.0, "fell": "mittel", "flocken": 4, "leuchten": true},
	{"aufloesung": 1.0, "msaa": Viewport.MSAA_4X, "fxaa": false, "schatten": 4096, "weich": 4, "ssao": true, "haarwald": 1.0, "haar_nah": 24.0, "fell": "hoch", "flocken": 6, "leuchten": true},
]

static func stufe() -> int:
	return clampi(int(Einstellungen.hole("qualitaet")), 0, 2)

static func wert(name: String) -> Variant:
	return STUFEN[stufe()][name]

## Bildweite Einstellungen. Wirken sofort.
static func anwenden(fenster: Viewport) -> void:
	var s: Dictionary = STUFEN[stufe()]
	fenster.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if s["aufloesung"] < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	fenster.scaling_3d_scale = s["aufloesung"]
	fenster.msaa_3d = s["msaa"]
	fenster.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if s["fxaa"] else Viewport.SCREEN_SPACE_AA_DISABLED
	RenderingServer.directional_shadow_atlas_set_size(s["schatten"], true)
	RenderingServer.directional_soft_shadow_filter_set_quality(s["weich"])

static func umgebung_anpassen(u: Environment) -> void:
	u.ssao_enabled = wert("ssao")
	u.glow_enabled = wert("leuchten")
