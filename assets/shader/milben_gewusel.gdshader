shader_type spatial;
// Gewusel: viele kleine Milben von oben als Punkte auf einem Band (Netz aus Look.gewusel_bauen, UV.x = Weg in m, UV.y quer 0..1). Nur fuer die Ferne: naeher als nah m verschwinden sie, dort laufen echte Milben
render_mode ambient_light_disabled, cull_disabled, shadows_disabled;
#include "gemeinsam.gdshaderinc"
uniform float breite = 1.4; uniform float dichte = .7; uniform float tempo = .6; uniform float nah = 9.;
varying vec3 wp; varying vec3 wn;
const vec3 FELL[8] = vec3[](vec3(.88, .72, .48), vec3(.80, .42, .22), vec3(.42, .24, .15), vec3(.86, .80, .70), vec3(.62, .30, .32), vec3(.30, .42, .44), vec3(.82, .56, .20), vec3(.50, .40, .48));
const vec3 HUT[4] = vec3[](vec3(.66, .08, .04), vec3(.03, .20, .23), vec3(.75, .42, .07), vec3(.54, .33, .15));
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.)).xyz); VERTEX.y += boden_versatz(wp.xz) + .05; }
void fragment() {
	float d = length(VERTEX); float q = UV.y * breite, sp = .46; float bahn = floor(q / sp), li = 0.; vec3 a = vec3(0.); float da = 0.; vec3 n = normalize(wn);
	float r = fract(sin(bahn * 47.3) * 437.5); float ri = mod(bahn, 2.) * 2. - 1.; float x = UV.x * ri - TIME * tempo * mix(.75, 1.3, r) + r * 30.; float zelle = floor(x / .62); float z = fract(sin(zelle * 12.9 + bahn * 78.2) * 4375.5); vec2 p = vec2((fract(x / .62) - .5) * .62 + (z - .5) * .16, (fract(q / sp) - .5) * sp + sin(TIME * 9. + z * 40.) * .02 + (fract(z * 9.7) - .5) * .10);
	if (z < dichte) { float k = length(p * vec2(1., 1.1)) / .20; float hu = length(p + vec2(.03, 0.)) / .10; float bein = step(abs(p.y), .25) * step(.17, abs(p.y)) * smoothstep(.022, .012, abs(mod(p.x + .05 * sin(TIME * 18. + z * 30.) * sign(p.y), .11) - .055)) * step(abs(p.x), .17); if (k < 1. || bein > .5) { da = 1.; a = k < 1. ? FELL[int(fract(z * 31.7) * 7.999)] * mix(1.08, .45, k * k) : vec3(.05, .10, .11); if (hu < 1.) a = HUT[int(fract(z * 17.3) * 3.999)] * mix(1.15, .7, hu); } else if (k < 1.5) { da = .35 * (1.5 - k) * 2.; } }
	da *= smoothstep(nah, nah + 4., d) * smoothstep(.0, .05, UV.y) * smoothstep(1., .95, UV.y); if (da < .01) discard;
	ALBEDO = a * .85; ALPHA = da; ROUGHNESS = .9; SPECULAR = .1; EMISSION = a * .85 * umgebungslicht(wp, n);
}
