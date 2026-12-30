shader_type spatial;
// Trinkhalm: weiches Papier mit gewickelten Streifen, Wickelnaht, Glanz und etwas Schmutz am Fuß. UV = (Umfang 0..1, Länge in Metern)
render_mode ambient_light_disabled, cull_disabled;
#include "res://assets/shader/gemeinsam.gdshaderinc"
uniform vec3 streifen : source_color = vec3(0.78, 0.13, 0.06);
uniform vec3 papier : source_color = vec3(0.93, 0.87, 0.76);
uniform float gewachsen = 1000.0; // so viele Meter sind schon da
uniform float tageslicht = 0.; // Schicht 19 liegt im Freien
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
	vec3 n = normalize(wn);
	ALBEDO = a; ROUGHNESS = mix(.42, .6, k); SPECULAR = .45; CLEARCOAT = .35; CLEARCOAT_ROUGHNESS = .25;
	EMISSION = a * max(umgebungslicht(wp, n), mix(vec3(.62, .60, .70), vec3(.98, .94, .95), n.y * .5 + .5) * tageslicht * smoothstep(-22., -34., wp.y));
}
