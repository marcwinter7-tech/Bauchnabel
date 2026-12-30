shader_type spatial;
// Schicht 16: Boden der Ohrwurm-Hoehle, geriffelt wie eine Schallplatte. nacht 0..1 blendet von Bernstein nach Nachtblau mit gemalten Leuchtsternen.
// rille = Lage der Nadel (Ort x, z und Staerke): Dort leuchten die Rillen auf, wo der Wurm gerade liegt.
render_mode ambient_light_disabled;
#include "gemeinsam.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform float nacht : hint_range(0., 1.) = 0.; uniform vec3 nadel = vec3(0., 0., 0.); uniform float takt : hint_range(0., 1.) = 0.;
uniform vec3 grund : source_color = vec3(.36, .20, .10); uniform vec3 hell : source_color = vec3(.80, .50, .20); uniform vec3 blau : source_color = vec3(.10, .15, .34);
uniform sampler2D hoehen : filter_linear, repeat_disable; uniform float halb = 20.; uniform float schritt = .5; uniform bool hoehenfeld = true;
varying vec3 wp; varying vec3 wn;
float h(vec2 p) { return texture(hoehen, (p + halb + schritt * .5) / (2. * halb + schritt)).r; }
void vertex() { if (hoehenfeld) { vec2 p = VERTEX.xz; VERTEX.y = h(p); NORMAL = normalize(vec3(h(p - vec2(schritt, 0.)) - h(p + vec2(schritt, 0.)), 2. * schritt, h(p - vec2(0., schritt)) - h(p + vec2(0., schritt)))); } wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); if (hoehenfeld) VERTEX.y += boden_versatz(wp.xz); }
float stern(vec2 p) { vec2 i = floor(p / 1.7), f = fract(p / 1.7) - .5; float z = zufall3(vec3(i, 2.)); vec2 o = (vec2(zufall3(vec3(i, 5.)), zufall3(vec3(i, 9.))) - .5) * .5; vec2 d = f - o; float w = atan(d.y, d.x) + z * 6., l = length(d); float form = .13 * (.62 + .38 * cos(w * 5.)); return smoothstep(form, form * .72, l) * step(.55, z); }
void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp); float weit = length(VERTEX); float r = length(wp.xz), w = atan(wp.z, wp.x);
	float s = (r + w / TAU * .42) / .42; float br = fwidth(r) / .42; float da = smoothstep(.55, .12, br); // Spirale. Weit weg verschmelzen die Rillen
	float ph = s * TAU; float steig = cos(ph) * da; float tal = (.5 + .5 * sin(ph)) * da; float breit = smoothstep(.96, 1., sin(s * TAU / 9.)) * smoothstep(.5, .1, br / 4.); // alle neun Rillen eine Pause wie zwischen zwei Liedern
	vec3 hin = vec3(wp.x, 0., wp.z) / max(r, .1); vec3 wb = normalize(wn); if (boden_gaensehaut > 0.) { float g0 = gaensehaut(wp.xz); wb = normalize(wb - vec3(gaensehaut(wp.xz + vec2(.08, 0.)) - g0, 0., gaensehaut(wp.xz + vec2(0., .08)) - g0) / .08); } vec3 n = normalize(wb - hin * steig * .42 * (1. - breit));
	float a1 = texture(rausch, wp * .06).r - .5, a2 = texture(rausch, wp * .5).r - .5; vec3 a = mix(grund, hell, clamp(.30 + a1 * 1.3 + a2 * .4 + tal * .28, 0., 1.)); a = mix(a, mix(blau, blau * 2.1, clamp(.4 + a1 + tal * .3, 0., 1.)), nacht * .8);
	vec3 u = umgebungslicht(wp, n); float f = pow(1. - clamp(dot(n, v), 0., 1.), 4.);
	// Schallplattenglanz: ein heller Faecher quer zu den Rillen
	vec3 q = normalize(cross(hin, vec3(0., 1., 0.))); float faecher = pow(max(0., 1. - abs(dot(normalize(v + vec3(.3, .9, .2)), q))), 14.) * (.35 + .65 * tal); vec3 glanz = mix(vec3(1., .74, .36), vec3(.55, .75, 1.2), nacht);
	vec3 e = a * u * 1.15 + glanz * (faecher * .16 + f * .16); vec2 d = wp.xz - nadel.xy; e += glanz * tal * exp(-dot(d, d) / 14.) * nadel.z * (.30 + .3 * takt);
	float st = stern(wp.xz) * nacht; e += vec3(.75, 1., .62) * st * (.55 + .15 * sin(TIME * .7 + r));
	ALBEDO = a; ROUGHNESS = .38; SPECULAR = .5; NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz); EMISSION = clamp(e, 0., 5.); roentgen_an(ALBEDO, EMISSION, n, v, 0., wp);
}
void light() { vec3 lk = ATTENUATION * LIGHT_COLOR / PI; lk /= 1. + .22 * max(lk.r, max(lk.g, lk.b)); float nl = dot(NORMAL, LIGHT); DIFFUSE_LIGHT += lk * clamp((nl + .15) / 1.15, 0., 1.); vec3 h = normalize(LIGHT + VIEW); SPECULAR_LIGHT += lk * step(0., nl) * pow(max(dot(NORMAL, h), 0.), 40.) * .30; }
