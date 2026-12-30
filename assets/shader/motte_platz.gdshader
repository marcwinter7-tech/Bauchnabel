shader_type spatial;
// Platzhalter fuer die Motten. Eckpunktfarbe r = Fluegel (0 links, 1 rechts), g = 1 Fluegel, b = Feld (0 Pelz, .5 Auge, 1 Fuehler). Zusatzwerte: r = Schlagtempo, g = Zufall, b = silbern, a = Leuchten
render_mode ambient_light_disabled, cull_disabled;
#include "gemeinsam.gdshaderinc"
instance uniform float allein = 0.; instance uniform vec4 werte = vec4(1., .3, 1., 0.); // allein 1: ein einzelnes Bild statt MultiMesh
varying vec3 op; varying vec3 wp; varying vec3 wn; varying flat vec4 cu;
const vec3 PELZ[4] = vec3[](vec3(.74, .56, .40), vec3(.62, .44, .52), vec3(.50, .50, .60), vec3(.82, .68, .46));
void vertex() {
	cu = mix(INSTANCE_CUSTOM, werte, allein); op = VERTEX; vec3 p = VERTEX, n = NORMAL; float t = TIME * 21.6 * cu.r + cu.g * 50.;
	if (COLOR.g > .5) { float s = COLOR.r > .5 ? 1. : -1.; float w = (.35 + .85 * sin(t - abs(p.x) * .9)) * s; float c = cos(w), q = sin(w); p.xy = mat2(vec2(c, q), vec2(-q, c)) * p.xy; n.xy = mat2(vec2(c, q), vec2(-q, c)) * n.xy; }
	else p.y -= .035 * sin(t); VERTEX = p; NORMAL = n; wp = (MODEL_MATRIX * vec4(p, 1.)).xyz; wn = normalize((MODEL_MATRIX * vec4(n, 0.)).xyz);
}
void fragment() {
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.)).xyz); vec3 n = normalize(wn); if (dot(n, v) < 0.) n = -n; float rand = pow(1. - clamp(dot(n, v), 0., 1.), 2.);
	vec3 pe = mix(PELZ[int(cu.g * 3.999)], vec3(.72, .77, .88), cu.b); vec3 a = pe; float glanz = .1;
	if (COLOR.g > .5) { float r = length(op.xz * vec2(.9, 1.1)); a = mix(pe * .8, pe * 1.25, smoothstep(.1, .7, r)); a = mix(a, pe * .42, smoothstep(.045, .02, abs(r - .52)) * .8); float auge = length(op.xz - vec2(sign(op.x) * .46, -.02)); a = mix(a, vec3(.12, .10, .16), smoothstep(.13, .11, auge)); a = mix(a, mix(vec3(1., .72, .34), vec3(.8, .92, 1.), cu.b), smoothstep(.07, .05, auge)); }
	else if (COLOR.b > .75) a = pe * .5; else if (COLOR.b > .25) { a = vec3(.015); glanz = .9; }
	ALBEDO = a; ROUGHNESS = mix(.95, .08, step(.5, glanz)); SPECULAR = glanz;
	EMISSION = a * umgebungslicht(wp, n) * 1.05 + a * rand * .5 + a * mix(vec3(1., .72, .42), vec3(.6, .75, 1.), cu.b) * cu.a + step(.5, glanz) * vec3(1.) * smoothstep(.93, .97, dot(reflect(-v, n), normalize(vec3(.3, .85, .35))));
}
