shader_type spatial;
// Platzhalter fuer das Mottennest, bis es gestein_mottennest und das Material "seide" gibt. Zusatzwerte: r = offen 0..1, g = Rascheln 0..1, b = Laterne 0..1, a = Zufall
render_mode ambient_light_disabled, cull_back;
#include "gemeinsam.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform vec3 seide : source_color = vec3(.62, .66, .78); uniform float abend = 0.;
varying vec3 op; varying vec3 wp; varying vec3 wn; varying flat vec4 cu;
void vertex() {
	op = VERTEX; cu = INSTANCE_CUSTOM; float z = cu.a * 40.; vec3 p = VERTEX;
	float f = sin(p.y * 9. + z) * .02 + sin(atan(p.x, p.z) * 7. + p.y * 5. + z) * .022; p += NORMAL * f;
	p += NORMAL * cu.g * .05 * sin(TIME * 23. + p.y * 14. + p.x * 11. + z); p.x += cu.g * .03 * sin(TIME * 17. + z); // drinnen raschelt es
	p.xz *= 1. - .22 * cu.r * smoothstep(-.5, .3, p.y); VERTEX = p; wp = (MODEL_MATRIX * vec4(p, 1.)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	VERTEX += (inverse(MODEL_MATRIX) * vec4(0., boden_versatz(MODEL_MATRIX[3].xz), 0., 0.)).xyz;
}
// Wickel aus Seidenfaden: eine Schar schraeger Straenge, in der Ferne weich ausgeblendet. x = Helligkeit, y = Kante fuer das Relief
vec2 wickel(float w) { float f = clamp(1.5 - fwidth(w) * .6, 0., 1.); float s = sin(w); return vec2(mix(.62, pow(abs(s), .55), f), s * cos(w) * f); }
void fragment() {
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.)).xyz); vec3 n = normalize(wn); float rand = pow(1. - clamp(dot(n, v), 0., 1.), 1.7);
	float faden = texture(rausch, vec3(op.x * .6, op.y * 5.5 + op.x * 1.4 + cu.a * 3., op.z * .6)).r; float quer = texture(rausch, vec3(op.x * 4. + op.y * 2., op.y * 1.1, op.z * 4.) + cu.a * 5.).r;
	float um = atan(op.x, op.z); float wirr = texture(rausch, op * 1.3 + cu.a * 9.).r - .5;
	vec2 w1 = wickel(op.y * 105. + sin(um + cu.a * 20.) * 34. + wirr * 7.); vec2 w2 = wickel(op.y * 88. - sin(um + 2. + cu.a * 31.) * 46. - wirr * 8.);
	float oben = smoothstep(.42, .58, texture(rausch, op * vec3(1.6, 1.1, 1.6) + cu.a * 3.).r); vec2 w = mix(w1, w2, oben); // mal liegt die eine Lage oben, mal die andere
	n = normalize(n + vec3(0., 1., 0.) * w.y * .35); faden = clamp(faden * .55 + w.x * .5, 0., 1.);
	vec3 tiefer = op - v * .32; float drin = smoothstep(.50, .66, texture(rausch, tiefer * .75 + cu.a * 7.).r) * (1. - rand); // dunkle Umrisse: was darin steckt
	float licht = max(cu.g, cu.r * .55); vec3 a = mix(seide * vec3(.62, .60, .68), seide * vec3(1.22, 1.18, 1.10), faden) * mix(.9, 1.08, quer); a = mix(a, vec3(.86, .80, .74), .35 * cu.r);
	a = mix(a, a * mix(vec3(.45), vec3(.12, .08, .10), licht), drin * mix(.55, .95, licht)); ALBEDO = a; ROUGHNESS = .42; SPECULAR = .55;
	vec3 warm = vec3(1., .66, .30); vec3 e = a * umgebungslicht(wp, n) * 1.05 + rand * vec3(.30, .34, .48) * (.35 + .4 * abend);
	e += warm * licht * (1. - drin) * mix(.30, .75, faden) * (1. - .4 * rand); EMISSION = e; float ro = 0.; roentgen_an(ALBEDO, EMISSION, n, v, ro, wp);
}
