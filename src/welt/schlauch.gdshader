shader_type spatial;
// Gummischlauch entlang einer Punktreihe. Schlucke wandern als Beulen von der Pumpe (UV.y = 1) zum Spieler (UV.y = 0).
render_mode ambient_light_disabled, world_vertex_coords;
#include "res://assets/shader/gemeinsam.gdshaderinc"
const int N = 26;
uniform vec3 punkte[26];
uniform float lauf = 0.0;
uniform float zug = 0.0;
uniform float dick = 0.085;
uniform float schmutz = 1.0;
uniform float leuchtet = 0.0;
uniform vec3 gummi : source_color = vec3(0.13, 0.12, 0.115);
uniform vec3 streifen : source_color = vec3(0.886, 0.314, 0.184);
uniform vec3 schlamm : source_color = vec3(0.17, 0.10, 0.055);
varying vec3 wp; varying vec3 wn; varying float beule;
vec3 kurve(float t) {
	float f = clamp(t, 0., 1.) * float(N - 1); int i = min(int(f), N - 2); float x = f - float(i);
	vec3 a = punkte[max(i - 1, 0)], b = punkte[i], c = punkte[i + 1], d = punkte[min(i + 2, N - 1)];
	return .5 * (2. * b + (c - a) * x + (2. * a - 5. * b + 4. * c - d) * x * x + (3. * b - a - 3. * c + d) * x * x * x);
}
void vertex() {
	float t = UV.y;
	vec3 p = kurve(t);
	vec3 v = normalize(kurve(t + .004) - kurve(t - .004) + vec3(0., 1e-5, 0.));
	vec3 q = normalize(cross(v, abs(v.y) < .95 ? vec3(0., 1., 0.) : vec3(1., 0., 0.)));
	vec3 h = cross(q, v);
	float w = UV.x * 6.28318;
	vec3 n = q * cos(w) + h * sin(w);
	beule = pow(max(.5 + .5 * sin((t * 5. + lauf * 1.25) * 6.28318), 0.), 5.) * zug;
	float rille = .5 + .5 * sin(t * 26. * 40.);
	VERTEX = p + n * dick * (1. + .75 * beule + .05 * rille);
	NORMAL = n; wp = VERTEX; wn = n;
}
void fragment() {
	float quer = fract(UV.y * 26. * 2.);
	float rille = smoothstep(.0, .25, quer) * smoothstep(1., .75, quer);
	float st = smoothstep(.40, .42, UV.x) * smoothstep(.52, .50, UV.x);
	float dreck = smoothstep(.35, .7, rau3(wp * 3.) + .25 * smoothstep(.05, .5, UV.y)) * schmutz;
	vec3 a = mix(gummi * mix(.6, 1.25, rille), streifen, st * .85);
	a = mix(a, schlamm, dreck * .75);
	a *= 1. + .5 * beule;
	vec3 n = normalize(wn);
	ALBEDO = a; ROUGHNESS = mix(.55, .22, dreck); SPECULAR = .5;
	EMISSION = a * (umgebungslicht(wp, n) + leuchtet);
}
