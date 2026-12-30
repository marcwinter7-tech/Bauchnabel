shader_type spatial;
// Motte aus der Ferne: ein Netz (motte_fern.glb) fuer viele Tiere, der Fluegelschlag steckt hier drin. Eckpunktfarbe r = Seite (0 links, 1 rechts), g = 1 Fluegel, b = Feld (0 Pelz, .25 Krause, .5 Auge, .75 Socke, 1 Fuehler). UV = u, v des Fluegels (+2 hinten).
// Zusatzwerte: r = Schlagtempo (0 = Fluegel zusammengelegt), g = Zufall (Farbe und Takt), b = silbern, a = Leuchten
render_mode ambient_light_disabled, cull_disabled;
#include "gemeinsam.gdshaderinc"
instance uniform float allein = 0.; instance uniform vec4 werte = vec4(1., .3, 0., 0.); // allein 1: ein einzelnes Bild statt MultiMesh
varying vec3 wp; varying vec3 wn; varying flat vec4 cu; varying vec4 fa;
const vec3 PELZ[4] = vec3[](vec3(.694, .381, .133), vec3(.347, .456, .578), vec3(.694, .275, .254), vec3(.397, .479, .188));
void vertex() {
	cu = mix(INSTANCE_CUSTOM, werte, allein); fa = COLOR; vec3 p = VERTEX, n = NORMAL; float t = TIME * 21.6 * cu.r + cu.g * 50., ruht = 1. - step(.01, cu.r);
	if (COLOR.g > .5) {
		float s = COLOR.r > .5 ? 1. : -1., hi = step(1.5, UV.y); vec3 o = mix(vec3(.056 * s, .062, -.030), vec3(.054 * s, .050, .058), hi); p -= o;
		float zu = ruht * mix(1.20, .62, hi), cz = cos(zu * s), sz = sin(zu * s); p.xz = vec2(cz * p.x - sz * p.z, sz * p.x + cz * p.z); n.xz = vec2(cz * n.x - sz * n.z, sz * n.x + cz * n.z); // nach hinten legen
		float w = mix(.18 + .95 * sin(t - UV.x * .5 - hi * .55), -.32 + .02 * sin(TIME * 1.7 + cu.g * 40.), ruht) * s, c = cos(w), q = sin(w); p.xy = vec2(c * p.x - q * p.y, q * p.x + c * p.y); n.xy = vec2(c * n.x - q * n.y, q * n.x + c * n.y); p += o;
	}
	p.y -= .022 * sin(t - .3) * (1. - ruht); VERTEX = p; NORMAL = n; wp = (MODEL_MATRIX * vec4(p, 1.)).xyz; wn = normalize((MODEL_MATRIX * vec4(n, 0.)).xyz);
}
float band(float x, float m, float b, float f) { return smoothstep(m - b - f, m - b + f, x) * (1. - smoothstep(m + b - f, m + b + f, x)); }
void fragment() {
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.)).xyz), n = normalize(wn); if (dot(n, v) < 0.) n = -n; float rand = pow(1. - clamp(dot(n, v), 0., 1.), 2.2), glanz = 0., s = 1.;
	vec3 g = mix(PELZ[int(cu.g * 3.999)], vec3(.584, .645, .745), cu.b), a = g * .92; float kalt = step(g.r + .02, g.b);
	if (fa.g > .5) {
		float u = UV.x, hi = step(1.5, UV.y), w = UV.y - 2. * hi, f = .012 + fwidth(u); vec3 dunkel = pow(g, vec3(1.7)) * mix(vec3(.46, .30, .28), vec3(.24, .30, .46), kalt), hell = mix(g, mix(vec3(1., .93, .80), vec3(.96, .98, 1.), kalt), .62);
		a = mix(g * .74, g * 1.10, smoothstep(.02, .55, u)); float b1 = u + .035 * sin(w * 15. + hi * 2.), b2 = u + .022 * sin(w * 22. + 1.); a = mix(a, dunkel, band(b1, .30, .020, f) * .85); a = mix(a, dunkel, band(b2, .83, .030, f)); a = mix(a, hell, band(b2, .775, .016, f) * .9); a = mix(a, hell, smoothstep(.95, .985, max(u, abs(w - .5) * 1.98)));
		vec2 p = hi > .5 ? vec2((u - .58) * .31, (w - .52) * .27) : vec2((u - .585) * .42, (w - .47) * .29); float r = length(p), e = max(fwidth(r), .0016), R = hi > .5 ? .042 : .050;
		a = mix(a, dunkel * .55, 1. - smoothstep(R - e, R + e, r)); a = mix(a, mix(vec3(.93, .60, .20), vec3(.72, .86, 1.), kalt), 1. - smoothstep(R * .80 - e, R * .80 + e, r)); a = mix(a, mix(vec3(.09, .30, .33), vec3(.10, .16, .36), kalt), 1. - smoothstep(R * .60 - e, R * .60 + e, r)); a = mix(a, vec3(.03, .03, .05), 1. - smoothstep(R * .36 - e, R * .36 + e, r));
	} else if (fa.b > .9) a = mix(vec3(.26, .10, .03), vec3(.88, .77, .76), cu.b);
	else if (fa.b > .65) a = mix(vec3(.62, .03, .03), vec3(.85, .72, .50), step(.5, fract(wp.y * 14.)));
	else if (fa.b > .40) { glanz = 1.; float vo = dot(n, normalize(mat3(MODEL_MATRIX) * vec3(0., 0., -1.))); a = mix(vec3(.90, .84, .76), vec3(.03, .20, .19), smoothstep(.62, .68, vo)); a = mix(a, vec3(.01), smoothstep(.80, .85, vo)); }
	else if (fa.b > .12) a = vec3(.80, .70, .58);
	ALBEDO = a; ROUGHNESS = mix(.95, .12, glanz); SPECULAR = mix(.08, .5, glanz);
	EMISSION = (a + a * rand * .6) * umgebungslicht(wp, n) * 1.02 + mix(a, vec3(1., .9, .6), .4) * cu.a * (.5 + rand) + glanz * smoothstep(.93, .97, dot(reflect(-v, n), normalize(vec3(.3, .85, .35))));
}
