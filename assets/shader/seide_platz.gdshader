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
// Feine Seidenfasern: Rauschen, lang gezogen entlang einer schraegen Richtung. Verschwimmt in der Ferne von selbst, darum kein Flimmern
float fasern(vec3 p, vec3 laengs, float z) { vec3 l = laengs * dot(p, laengs); vec3 q = p - l; return texture(rausch, q * 9. + l * .4 + z).r * .5 + texture(rausch, q * 22. + l * .8 + z * 1.7).r * .5; }
void fragment() {
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.)).xyz); vec3 n = normalize(wn); float schraeg = clamp(dot(n, v), 0., 1.); float rand = pow(1. - schraeg, 1.7);
	float quer = texture(rausch, vec3(op.x * 4. + op.y * 2., op.y * 1.1, op.z * 4.) + cu.a * 5.).r; vec3 wo = op + (vec3(texture(rausch, op * .7 + cu.a * 9.).r, texture(rausch, op * .7 + 3.1).r, texture(rausch, op * .7 + 6.7).r) - .5) * .35;
	float f1 = fasern(wo, normalize(vec3(.75, .45, .48)), cu.a * 3.); float f2 = fasern(wo, normalize(vec3(-.62, .50, -.60)), cu.a * 5. + 2.); float f3 = fasern(wo, normalize(vec3(.30, -.25, .92)), cu.a * 7. + 4.);
	float oben = smoothstep(.40, .60, texture(rausch, op * vec3(1.6, 1.1, 1.6) + cu.a * 3.).r); float faden = smoothstep(.30, .72, mix(max(f1, f2), max(f2, f3), oben)); // Lagen kreuz und quer
	if (schraeg < .30 * smoothstep(.42, .70, max(f1, f3))) discard; // abstehende Faeden machen den Umriss weich
	float flaum = smoothstep(.35, .75, texture(rausch, op * 2.6 + cu.a * 4.).r); n = normalize(n + (vec3(f1, f2, f3) - .5) * .30);
	vec3 tiefer = op - v * .32; float drin = smoothstep(.50, .66, texture(rausch, tiefer * .75 + cu.a * 7.).r) * (1. - rand); // dunkle Umrisse: was darin steckt
	float licht = max(cu.g, cu.r * .55); vec3 a = mix(seide * vec3(.80, .74, .86), seide * vec3(1.48, 1.42, 1.36), faden * .8 + flaum * .2) * mix(.9, 1.08, quer); a = mix(a, vec3(.86, .80, .74), .35 * cu.r);
	a = mix(a, a * mix(vec3(.62, .52, .60), vec3(.12, .08, .10), licht), drin * mix(.45, .95, licht)); ALBEDO = a; ROUGHNESS = .78; SPECULAR = .25;
	vec3 warm = vec3(1., .66, .30); vec3 e = a * umgebungslicht(wp, n) * 1.05 + rand * mix(.6, 1.2, faden) * vec3(.42, .42, .56) * (.45 + .4 * abend); // Flaum am Rand
	e += seide * vec3(1.42, 1.05, .82) * (1. - rand) * (1. - .7 * drin) * mix(.30, .55, flaum) * mix(.8, 1.15, faden) * (.8 + .2 * sin(TIME * .7 + cu.a * 40.)); // glimmt weich von innen
	e += warm * licht * (1. - drin) * mix(.30, .75, faden) * (1. - .4 * rand); EMISSION = e; float ro = 0.; roentgen_an(ALBEDO, EMISSION, n, v, ro, wp);
}
