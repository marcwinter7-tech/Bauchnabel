shader_type spatial;
// Trinkhalm: weiches Papier mit gewickelten Streifen, Wickelnaht, Glanz und etwas Schmutz am Fuß. UV = (Umfang 0..1, Länge in Metern)
render_mode ambient_light_disabled, cull_disabled;
#include "res://assets/shader/gemeinsam.gdshaderinc"
uniform vec3 streifen : source_color = vec3(0.78, 0.13, 0.06);
uniform vec3 papier : source_color = vec3(0.93, 0.87, 0.76);
uniform float gewachsen = 1000.0; // so viele Meter sind schon da
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	if (UV.y > gewachsen) discard;
	float g = UV.x + UV.y * .42; float s = fract(g * 2.); float w = fwidth(g * 2.) + .004;
	float rot = smoothstep(.5 - w, .5 + w, s) * (1. - smoothstep(1. - w, 1., s));
	float naht = 1. - smoothstep(0., .02 + w, min(abs(s - .5), min(s, 1. - s)));
	float k = rau3(wp * 9.) ; float fleck = rau3(wp * 1.3);
	vec3 a = mix(papier, streifen, rot) * mix(.86, 1.06, k) * mix(.88, 1.04, fleck) * (1. - .28 * naht);
	a = mix(a, a * vec3(.42, .5, .6), (1. - smoothstep(0., 4.5, UV.y + fleck * 2.)) * .55);
	// von nahem: Papierfasern längs der Wicklung, leicht geknittert, die Lagen stehen an der Naht etwas über, in den Falten des Knicks ist es dunkler
	vec3 n = normalize(wn); float nah = smoothstep(11., 2.5, length(VERTEX));
	vec2 q = vec2(UV.x * 3.9, UV.y); vec2 l = vec2(q.x * .53 - q.y * .85, q.x * .85 + q.y * .53);
	float falte = (.5 + .5 * sin(UV.y * 14.28)) * smoothstep(1.6, 2.2, UV.y) * (1. - smoothstep(5.6, 6.2, UV.y)); a *= mix(1., .55 + .5 * falte, smoothstep(1.6, 2.2, UV.y) * (1. - smoothstep(5.6, 6.2, UV.y)));
	if (nah > .01) {
		float fa = rau3(vec3(l.x * 7., l.y * 75., 1.)) * .6 + rau3(vec3(l.x * 16., l.y * 160., 5.)) * .4; a *= mix(1., .84 + .32 * fa, nah);
		float e = .05; float k0 = rau3(vec3(q * 3.1, 2.)) + .45 * rau3(vec3(q * 7.3, 8.)); vec2 g = vec2(rau3(vec3((q + vec2(e, 0.)) * 3.1, 2.)) + .45 * rau3(vec3((q + vec2(e, 0.)) * 7.3, 8.)), rau3(vec3((q + vec2(0., e)) * 3.1, 2.)) + .45 * rau3(vec3((q + vec2(0., e)) * 7.3, 8.))) - k0;
		vec3 lang = normalize(cross(n, vec3(n.z, .3, -n.x) + 1e-4)); vec3 rum = cross(n, lang); float kante = smoothstep(.10, .0, abs(s - .5)) * sign(s - .5) + smoothstep(.10, .0, s) - smoothstep(.90, 1., s);
		n = normalize(n - (rum * g.x + lang * g.y) * 1.0 * nah + lang * kante * .22 * nah + lang * (fa - .5) * .22 * nah); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz) * (FRONT_FACING ? 1. : -1.); }
	ALBEDO = a; ROUGHNESS = mix(.50, .68, k); SPECULAR = .4; CLEARCOAT = .22; CLEARCOAT_ROUGHNESS = .35;
	EMISSION = a * umgebungslicht(wp, n);
}
