shader_type spatial;
// Schicht 16: Klangwaben aus goldgelbem Wachs, warm durchscheinend, und die losen Noten und Wachskruemel.
// Ecke (COLOR): r = Abstand zur Zellmitte 0..1, g = 1 Deckel, 0 Seite, b = Schub der Zelle (0, .25, .5, .75), a = Zufall der Zelle
// Zusatz je Lage (INSTANCE_CUSTOM): r = Arbeit 0..1 (jedes Viertel bricht heraus), g = Ton 0..1 (leuchtet kurz), b = Tonhoehe 0..1, a = Zufall
render_mode ambient_light_disabled;
#include "gemeinsam.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable;
uniform bool lose = false; uniform float nacht : hint_range(0., 1.) = 0.;
uniform vec3 honig : source_color = vec3(.95, .66, .20); uniform vec3 hell : source_color = vec3(1., .90, .56); uniform vec3 tief : source_color = vec3(.52, .27, .08);
varying vec3 wp; varying vec3 wn; varying vec4 cu; varying vec4 co; varying vec3 op;
vec3 regenbogen(float x) { return clamp(abs(fract(x + vec3(0., .667, .333)) * 6. - 3.) - 1., 0., 1.); }
void vertex() {
	cu = INSTANCE_CUSTOM; co = COLOR; op = VERTEX;
	if (!lose) { float s = floor(co.b * 4. + .1), weg = floor(cu.r * 4. + .001); if (s < weg) VERTEX = vec3(0.); else if (s < weg + .5) VERTEX += NORMAL * .012 * fract(cu.r * 4.) * step(.5, co.g); }
	float auf = lose || normalize(MODEL_MATRIX[1].xyz).y > .7 ? boden_versatz(MODEL_MATRIX[3].xz) : boden_luft; VERTEX += (inverse(MODEL_MATRIX) * vec4(0., auf, 0., 0.)).xyz; // was am Boden liegt, atmet mit
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	vec3 n = normalize(wn), v = normalize(CAMERA_POSITION_WORLD - wp); float r1 = texture(rausch, wp * .35).r - .5, r2 = texture(rausch, wp * 1.7 + .3).r - .5;
	float weit = length(VERTEX); vec3 nn = normalize(n + (vec3(texture(rausch, wp * .9).r, texture(rausch, wp * .9 + .4).r, texture(rausch, wp * .9 + .7).r) - .5) * .35 * smoothstep(30., 6., weit));
	vec3 u = umgebungslicht(wp, nn); float f = pow(1. - clamp(dot(nn, v), 0., 1.), 3.);
	vec3 a; vec3 e;
	if (lose) { float gold = smoothstep(.12, .30, co.r); a = co.rgb * (1. + r2 * .5); e = a * u * 1.1 + mix(hell, co.rgb * 1.4, gold * .4) * f * mix(.62, .5, gold) + co.rgb * gold * .10; }
	else {
		float zelle = co.a; float rand = smoothstep(.72, .98, co.r) * co.g; a = mix(honig, hell, clamp(zelle * .55 + r1 * .9 + .15, 0., 1.)); a = mix(a, hell * 1.05, rand * .75); a = mix(a, tief, (1. - co.g) * .55);
		float voll_ = step(.80, zelle); float punkt = smoothstep(.62, .10, co.r + r2 * .05) * co.g; // Honig in der Zelle, in jeder fuenften steckt ein Ton
		float durch = .22 + .45 * f + .22 * (r1 + .5); // Licht, das durchs Wachs kommt
		e = a * u * 1.05 + mix(honig, hell, .4) * durch * (.42 + .3 * co.g); e = mix(e, e * vec3(.98, .70, .42) + vec3(.10, .035, .0), punkt * .75); a = mix(a, a * vec3(1., .72, .45), punkt * .7); e += vec3(1., .82, .45) * punkt * punkt * voll_ * (.30 + .12 * sin(TIME * 1.3 + zelle * 40.));
		float s = floor(co.b * 4. + .1), weg = floor(cu.r * 4. + .001), dran = step(s, weg + .5) * fract(cu.r * 4.); // dieser Teil bricht als Naechstes
		float ri = abs(texture(rausch, wp * .8 + zelle * 3.).r - .5); float riss = smoothstep(.030 * dran + .001, .0, ri) * step(.02, dran); e = mix(e, vec3(1., .93, .72) * 1.5, riss * .85); e *= 1. + .55 * dran;
		vec3 tf = mix(vec3(1.), regenbogen(cu.b * .875), .62); e += tf * cu.g * (.55 * co.g + .9 * punkt + .35 * f + .15);
	}
	a *= mix(vec3(1.), vec3(.55, .68, 1.1), nacht * .45); e *= mix(vec3(1.), vec3(.72, .82, 1.15), nacht * .5);
	ALBEDO = a; ROUGHNESS = .32; SPECULAR = .5; NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.)).xyz); EMISSION = clamp(e, 0., 5.); roentgen_an(ALBEDO, EMISSION, n, v, 0., wp);
}
void light() { vec3 lk = ATTENUATION * LIGHT_COLOR / PI; lk /= 1. + .22 * max(lk.r, max(lk.g, lk.b)); float nl = dot(NORMAL, LIGHT); DIFFUSE_LIGHT += lk * clamp((nl + .45) / 1.45, 0., 1.); vec3 h = normalize(LIGHT + VIEW); SPECULAR_LIGHT += lk * step(0., nl) * pow(max(dot(NORMAL, h), 0.), 70.) * .5; }
