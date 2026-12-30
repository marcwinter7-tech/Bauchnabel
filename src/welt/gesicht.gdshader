shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// Brunos Gesicht vor dem Rundbild: derselbe Ausschnitt, aber weich verformt. In Ruhe ist nichts davon zu sehen.
// Alle Orte in Grad: x = Azimut (0 = Brunos Kopf), y = Höhe. Masse aus dem Rundbild abgelesen.
uniform sampler2D zimmer : filter_linear_mipmap, repeat_enable, hint_default_black;
uniform sampler2D nase_auf : filter_linear_mipmap, repeat_disable, hint_default_black; // dieselbe Kamera, aber mit geblaehter Nase und echten Nasenloechern (Blender)
const vec4 NASE_AUF = vec4(-10., 7., 20., 20.); // Ausschnitt in Grad: links, unten, Breite, Hoehe
uniform vec4 bereich = vec4(0., -15., 360., 90.);
uniform float fluegel = 0.;  // auch: Nasenloecher offen; Nasenflügel gebläht
uniform float zucken = 0.;   // Nase wandert seitlich, Grad
uniform vec2 brauen = vec2(0.); // links und rechts hochgezogen
uniform float kneifen = 0.;  // Augen zu
uniform float mund = 0.;     // offen
uniform float nacken = 0.;   // Kopf im Nacken, Grad
uniform float vor = 0.;      // Kopf schnellt vor
uniform float backen = 0.;
uniform float laecheln = 0.; // 0 schlaeft ruhig, 1 laechelt im Schlaf. Weich dazwischen: beide Bilder werden aufeinander zu verformt
uniform sampler2D laecheln_auf : filter_linear_mipmap, repeat_disable, hint_default_black; // dieselbe Kamera, laechelnder Bruno (Blender)
uniform sampler2D laecheln_fluss : filter_linear, repeat_disable, hint_default_black; // wohin jeder Punkt wandert, Rot/Gruen, 128 = bleibt, Spanne 60 Bildpunkte
const vec4 LAECHELN = vec4(3640., 1207., 911., 773.); // Ausschnitt im Rundbild in Bildpunkten: links, oben, Breite, Hoehe
const vec2 RUNDBILD = vec2(8192., 2390.);

const vec2 NASE = vec2(-.27, 16.4);
const vec2 LIPPEN = vec2(.2, 9.6);

float hof(vec2 g, vec2 c, vec2 r) { vec2 d = (g - c) / r; float q = clamp(1. - dot(d, d), 0., 1.); return q * q; }
// vergrössert um c, am Rand r unverändert
vec2 blaehen(vec2 g, vec2 c, vec2 r, float k) { return g - (g - c) * hof(g, c, r) * k; }

void fragment() {
	vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.)).xyz - CAMERA_POSITION_WORLD; w = normalize(w);
	vec2 g = vec2(atan(w.x, -w.z), asin(w.y)) * 180. / PI; vec2 ziel = g;
	// Brusthaar davor bleibt stehen, der Kopf dahinter bewegt sich
	float kopf = (1. - smoothstep(.62, 1.45, length((g - vec2(0., 17.)) / vec2(19., 17.)))) * smoothstep(3.4, 7.5, g.y);
	g = mix(g, (g - vec2(0., 6.)) / (1. + vor * .34) + vec2(0., 6.), kopf);
	g.y -= nacken * kopf * smoothstep(3.6, 17., g.y); // Bart dehnt sich, die Brust bleibt
	g.y = mix(g.y, 13. + (g.y - 13.) * (1. + nacken * .035), kopf * smoothstep(13., 24., g.y)); // Stirn wird kürzer
	vec2 vorher = g;
	// Mund: ein Loch schiebt Lippen und Bart zur Seite
	vec2 offen = vec2(2.6, 3.9) * mund; vec2 md = g - LIPPEN + vec2(0., .5 * mund); float innen = 0.; float tiefe = 0.;
	if (mund > .01) {
		vec2 ra = vec2(8.5, 8.); float r = length(md / ra), loch = length(md / max(offen, vec2(.01)));
		float h = length(normalize(md + 1e-5) * offen / ra) ; // Lochrand in Einheiten von ra (genähert)
		h = min(h, .62); innen = 1. - smoothstep(.90, 1.04, loch); tiefe = clamp(1. - loch, 0., 1.);
		if (r < 1. && loch > .9) g = LIPPEN - vec2(0., .5 * mund * smoothstep(.55, 1., r)) + md * mix((r - h) / max(1. - h, .05) / max(r, 1e-4), 1., smoothstep(.75, 1., r));
	}
	g.x -= zucken * hof(g, NASE, vec2(6.5, 6.)); g.y += abs(zucken) * .35 * hof(g, NASE + vec2(0., 2.), vec2(6., 6.));
	g = blaehen(g, NASE + vec2(-3.1, .2), vec2(3.6, 3.), fluegel * .42); g = blaehen(g, NASE + vec2(3.1, 0.), vec2(3.6, 3.), fluegel * .42);
	g = blaehen(g, NASE, vec2(6.5, 5.2), fluegel * .16);
	g = blaehen(g, vec2(-9.5, 14.5), vec2(5.5, 5.5), backen * .4); g = blaehen(g, vec2(9.5, 14.5), vec2(5.5, 5.5), backen * .4);
	for (int k = 0; k < 2; k++) {
		float s = k == 0 ? -1. : 1.; vec2 auge = vec2(6.2 * s, 20.6);
		g.y += (g.y - auge.y) * hof(g, auge, vec2(5.2, 3.6)) * kneifen * .9;   // zusammengestaucht
		g.y -= brauen[k] * 2.6 * hof(g, vec2(5.4 * s, 26.2), vec2(6., 4.6));
		g.y += kneifen * 1.7 * hof(g, vec2(4.4 * s, 25.4), vec2(5.6, 4.2));
	}
	vec2 u = vec2(g.x / 360. + .5, clamp((bereich.w - g.y) / (bereich.w - bereich.y), .001, .999));
	vec3 c = textureLod(zimmer, u, 0.).rgb; c = c * c * 4.;
	if (laecheln > 0.) {
		vec2 lp = u * RUNDBILD - LAECHELN.xy, lu = lp / LAECHELN.zw;
		if (all(greaterThan(lu, vec2(0.))) && all(lessThan(lu, vec2(1.)))) {
			float l = clamp(laecheln, 0., 1.); vec2 f = (textureLod(laecheln_fluss, lu, 0.).rg * 255. - 128.) / 127. * 60.; vec2 ra = min(lu, 1. - lu) * LAECHELN.zw; float rand = smoothstep(4., 50., min(ra.x, ra.y)); f *= rand;
			vec3 c0 = textureLod(zimmer, (lp - f * l + LAECHELN.xy) / RUNDBILD, 0.).rgb, c1 = textureLod(laecheln_auf, (lp + f * (1. - l)) / LAECHELN.zw, 0.).rgb;
			c0 *= c0 * 4.; c1 *= c1 * 4.; c = mix(c0, c1, smoothstep(.25, .75, l) * rand);
		}
	}
	// Nasenloecher gehen auf: weich in das Bild mit den echten Vertiefungen ueberblenden, erst die Loecher, dann die ganze Nase
	float auf = clamp((fluegel - .12) / .55, 0., 1.);
	if (auf > 0.) {
		vec2 nu = (g - NASE_AUF.xy) / NASE_AUF.zw; nu.y = 1. - nu.y;
		float maske = smoothstep(1., .72, length((g - NASE - vec2(0., -.3)) / vec2(6.4, 5.6)));
		vec3 n = texture(nase_auf, nu).rgb; n = n * n * 4.;
		float loch = smoothstep(1., .55, length((vec2(abs(g.x - NASE.x), g.y - NASE.y) - vec2(2.35, -1.35)) / vec2(2.2, 1.75))); n *= mix(1., mix(.22, 1., smoothstep(.10, .42, n.r)), loch); // tief drinnen dunkler
		c = mix(c, n, maske * smoothstep(0., 1., auf));
	}
	if (innen > 0.) {
		float zunge = smoothstep(.15, .9, hof(md, vec2(0., -offen.y * .75), vec2(offen.x * .85, offen.y * .75)));
		vec3 rachen = mix(vec3(.085, .016, .010), vec3(.006, .001, .001), smoothstep(.0, .55, tiefe));
		rachen = mix(rachen, vec3(.30, .058, .040) * (.55 + .45 * smoothstep(-offen.y, 0., md.y)), zunge * .9);
		float bogen = offen.y * (.60 + .16 * pow(md.x / max(offen.x, .01), 2.)); float zahn = smoothstep(bogen - .10, bogen + .10, md.y) * (1. - .45 * smoothstep(.10, .0, abs(fract(md.x / .95 + .5) - .5) * .95));
		rachen = mix(rachen, vec3(.30, .25, .17) * (.35 + .65 * smoothstep(offen.y, offen.y * .55, md.y)) * (1. - .5 * abs(md.x) / max(offen.x, .01)), zahn);
		c = mix(c, rachen, innen);
	}
	ALBEDO = c;
}
