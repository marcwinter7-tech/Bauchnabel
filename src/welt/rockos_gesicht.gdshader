shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// Rockos Gesicht vor dem Rundbild "backstage": derselbe Ausschnitt, weich verformt, drei weitere Bilder aus Blender (grinst, singt, nase_auf) in genau derselben Lage.
// Alle Orte in Grad: x = Azimut (0 = Kopfmitte), y = Hoehe. In Ruhe ist nichts davon zu sehen.
uniform sampler2D zimmer : filter_linear_mipmap, repeat_enable, hint_default_black; uniform vec4 bereich = vec4(0., -15., 360., 90.);
uniform sampler2D grinst_bild : filter_linear_mipmap, repeat_disable, hint_default_black; uniform sampler2D singt_bild : filter_linear_mipmap, repeat_disable, hint_default_black; uniform sampler2D nase_bild : filter_linear_mipmap, repeat_disable, hint_default_black; uniform sampler2D niest_bild : filter_linear_mipmap, repeat_disable, hint_default_black; uniform sampler2D ohne_bild : filter_linear_mipmap, repeat_disable, hint_default_black;
const vec4 FELD = vec4(-22., -2., 44., 46.); // links, unten, Breite, Hoehe
uniform float grinst = 0.; uniform float singt = 0.; uniform float nase = 0.; uniform float niest = 0.; uniform float ohne = 0.; // 0..1, die Bilder. niest und ohne zeigen Rocko ohne Sonnenbrille
uniform float atem = 0.;    // -1..1: Kopf hebt und senkt sich, Kiefer geht mit
uniform float schnarch = 0.; // 0..1: Lippen flattern
uniform float zucken = 0.;  // Nase wandert, Grad
uniform float brauen = 0.;  // hochgezogen
uniform float nicken = 0.;  // Kopf wippt zum Takt, Grad
uniform float neigen = 0.;  // Kopf legt sich schief, Grad
uniform float stachel = 0.; // Stachelhaare federn nach, -1..1
uniform float takt = 0.;    // Buehnenlicht im Tuerspalt und auf der Brille
const vec2 NASE = vec2(0., 19.3); const vec2 MUND = vec2(0., 11.2); const vec2 HALS = vec2(0., 2.5); const vec2 GLAS = vec2(5.5, 23.3);
float hof(vec2 g, vec2 c, vec2 r) { vec2 d = (g - c) / r; float q = clamp(1. - dot(d, d), 0., 1.); return q * q; }
vec3 zi(vec2 g) { vec3 c = textureLod(zimmer, vec2(g.x / 360. + .5, clamp((bereich.w - g.y) / (bereich.w - bereich.y), .001, .999)), 0.).rgb; return c * c * 4.; }
vec3 aus(sampler2D b, vec2 g, vec3 sonst) { vec2 q = (g - FELD.xy) / FELD.zw; vec2 ra = min(q, 1. - q); float m = smoothstep(0., .05, min(ra.x, ra.y)); if (m <= 0.) return sonst; vec3 c = textureLod(b, vec2(q.x, 1. - q.y), 0.).rgb; return mix(sonst, c * c * 4., m); }
void fragment() {
	vec3 w = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 1.)).xyz - CAMERA_POSITION_WORLD); vec2 g = vec2(atan(w.x, -w.z), asin(w.y)) * 180. / PI;
	// Kopf samt Haaren bewegt sich um den Hals, Kragen und Brust davor bleiben stehen
	float r = length((g - vec2(0., 21.)) / vec2(19.5, 21.)); float kopf = (1. - smoothstep(.80, 1.06, r)) * smoothstep(1.5, 8., g.y); float hoch = max(g.y - HALS.y, 0.);
	float a = neigen * PI / 180. * kopf; vec2 d = g - HALS; g = HALS + vec2(d.x * cos(a) - d.y * sin(a), d.x * sin(a) + d.y * cos(a));
	g.y -= (nicken + atem * .42) * kopf * smoothstep(2., 16., hoch) * (1. - smoothstep(35., 41., g.y)); // Rohre und Traverse ueber den Haaren bleiben gerade
	// Stachelhaare: je weiter aussen, desto mehr federn sie
	float haar = smoothstep(27., 38., g.y) * kopf; g.x -= stachel * .55 * haar * (g.y - 27.) * .12; g.y -= stachel * .22 * haar * sin(g.x * 1.1);
	// Kiefer: sinkt beim Ausatmen, die Lippen flattern beim Schnarchen
	float kiefer = hof(g, vec2(0., 7.6), vec2(10.5, 6.8)); g.y += (atem * .55 + .10 * schnarch * sin(TIME * 47.)) * kiefer; g.x += .06 * schnarch * sin(TIME * 53. + g.y * 2.) * hof(g, MUND, vec2(6., 4.));
	g.x -= zucken * hof(g, NASE, vec2(6., 6.)); g.y += abs(zucken) * .30 * hof(g, NASE + vec2(0., 1.5), vec2(6., 6.));
	for (int k = 0; k < 2; k++) g.y -= brauen * 1.5 * hof(g, vec2(k == 0 ? -5.6 : 5.6, 28.6), vec2(6., 3.4));
	vec3 c = zi(g); float mf = 1. - smoothstep(.86, 1.02, length((g - vec2(0., 13.)) / vec2(15., 14.))); // Gesicht ohne Haare: dort wird uebergeblendet, die Stacheln bleiben dieselben
	if (nase > 0.) c = mix(c, aus(nase_bild, g, c), smoothstep(0., 1., nase) * (1. - smoothstep(.75, 1., length((g - NASE - vec2(0., -1.)) / vec2(7.5, 7.)))));
	if (grinst > 0.) c = mix(c, aus(grinst_bild, g, c), smoothstep(0., 1., grinst) * mf);
	if (singt > 0.) c = mix(c, aus(singt_bild, g, c), smoothstep(0., 1., singt) * mf);
	if (ohne > 0.) c = mix(c, aus(ohne_bild, g, c), smoothstep(0., 1., ohne)); if (niest > 0.) c = mix(c, aus(niest_bild, g, c), smoothstep(0., 1., niest));
	// Buehnenlicht wandert als weicher Schein ueber die Brille
	if (takt > 0.) for (int k = 0; k < 2; k++) { float s = k == 0 ? -1. : 1.; vec2 e = (g - vec2(GLAS.x * s, GLAS.y)) / vec2(4.1, 2.9); c += mix(vec3(1., .20, .55), vec3(.15, .85, .95), .5 + .5 * s) * .34 * takt * (1. - max(ohne, niest)) * (1. - smoothstep(.55, 1., length(e))) * (.6 + .4 * sin(e.x * 2. + e.y * 3.)); }
	ALBEDO = clamp(c, 0., 12.);
}
