class_name Grafik
extends RefCounted
## Grafikstufen: niedrig, mittel, hoch. Regeln nur, was man sieht, nie Spielmenge oder Geld.
## Wer sich laufend anpassen muss (Haare, Flocken), hört auf Einstellungen.geaendert und fragt hier nach.

const NAMEN := ["Niedrig", "Mittel", "Hoch"]
# pixel: so viele Bildpunkte rechnet die 3D-Welt höchstens. Auf einem 4K-Bildschirm wird darüber hochgerechnet, Schrift und Menüs bleiben immer scharf.
# haut = wie fein das Licht unter der Haut streut, schraeg = wie scharf schräg gesehene Flächen sind (4 = beste)
const STUFEN := [
	{"aufloesung": 0.67, "pixel": 1.0e6, "msaa": Viewport.MSAA_DISABLED, "fxaa": true, "schatten": 2048, "weich": 1, "ssao": false, "haut": 0, "schraeg": 2, "haarwald": 0.45, "haar_nah": 9.0, "fell": "niedrig", "flocken": 2, "leuchten": false},
	{"aufloesung": 0.85, "pixel": 2.1e6, "msaa": Viewport.MSAA_2X, "fxaa": false, "schatten": 3072, "weich": 2, "ssao": true, "haut": 1, "schraeg": 3, "haarwald": 0.7, "haar_nah": 16.0, "fell": "mittel", "flocken": 4, "leuchten": true},
	{"aufloesung": 1.0, "pixel": 3.7e6, "msaa": Viewport.MSAA_4X, "fxaa": false, "schatten": 4096, "weich": 3, "ssao": true, "haut": 1, "schraeg": 4, "haarwald": 1.0, "haar_nah": 24.0, "fell": "hoch", "flocken": 6, "leuchten": true},
]

## Zusätzlicher Faktor für die Auflösung der 3D-Welt. Stellt der Bildregler nach, wenn es beim Spielen eng wird.
static var nachlass := 1.0
static var _gesetzt := {}

static func stufe() -> int:
	return clampi(int(Einstellungen.hole("qualitaet")), 0, 2)

static func wert(name: String) -> Variant:
	return STUFEN[stufe()][name]

## Bildweite Einstellungen. Wirken sofort. Gesetzt wird nur, was sich ändert: Schatten und Bildgröße neu anzulegen kostet jedes Mal einen Ruckler.
static func anwenden(fenster: Window) -> void:
	var s: Dictionary = STUFEN[stufe()]
	aufloesung_anwenden(fenster)
	if _gesetzt.get("stufe") == stufe():
		return
	_gesetzt["stufe"] = stufe()
	fenster.msaa_3d = s["msaa"]
	fenster.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if s["fxaa"] else Viewport.SCREEN_SPACE_AA_DISABLED
	fenster.anisotropic_filtering_level = s["schraeg"]
	RenderingServer.directional_shadow_atlas_set_size(s["schatten"], true)
	RenderingServer.directional_soft_shadow_filter_set_quality(s["weich"])
	RenderingServer.sub_surface_scattering_set_quality(s["haut"])

## Anteil der echten Bildschirmauflösung, mit dem die 3D-Welt gerechnet wird
static func anteil(groesse: Vector2i) -> float:
	var s: Dictionary = STUFEN[stufe()]
	var voll := maxf(1.0, float(groesse.x) * groesse.y)
	return maxf(0.4, snappedf(minf(float(s["aufloesung"]), sqrt(float(s["pixel"]) / voll)) * nachlass, 0.01))

static func aufloesung_anwenden(fenster: Window) -> void:
	var a := anteil(fenster.size)
	if _gesetzt.get("anteil") == a:
		return
	_gesetzt["anteil"] = a
	fenster.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if a < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	fenster.scaling_3d_scale = a

static func umgebung_anpassen(u: Environment) -> void:
	u.ssao_enabled = wert("ssao")
	u.glow_enabled = wert("leuchten")
