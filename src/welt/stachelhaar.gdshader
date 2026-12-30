shader_type spatial;
// Platzhalter für Rockos Stachelhaare, bis gestein_stachelhaar vom Look-Thread kommt. Dieselben Zusatzwerte wie dort:
// INSTANCE_CUSTOM: r = Risse 0..1, g = Lage des Glanzstreifens 0..1, b = Spitzenfarbe, a = Zufall
// COLOR: r = so viel vom Haar steht noch, g = Leuchten der ganzen Reihe, b = Feuer
render_mode ambient_light_disabled, cull_disabled;
#include "res://assets/shader/gemeinsam.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable;
varying vec3 op; varying flat vec4 cu; varying flat vec4 st; varying vec3 wp; varying flat float hoch;
void vertex() {
	op = VERTEX; cu = INSTANCE_CUSTOM; st = COLOR; hoch = length(MODEL_MATRIX[1].xyz);
	VERTEX += (inverse(MODEL_MATRIX) * vec4(0., boden_versatz(MODEL_MATRIX[3].xz), 0., 0.)).xyz;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}
vec3 spitze(float x) { return x > 1.5 ? vec3(.72, .74, .78) : x < .34 ? vec3(1., .06, .32) : x < .67 ? vec3(.015, .42, .46) : vec3(1., .52, .03); }
void fragment() {
	float w = atan(op.z, op.x);
	float zack = (texture(rausch, vec3(w * .5, cu.a * 7., .3)).r - .5) * .9 + sin(w * 5. + cu.a * 20.) * .22;
	if (op.y * hoch > st.r * hoch + zack - .5 * step(st.r, .99) && st.r < .999) discard;
	vec3 farbe = spitze(cu.b);
	float t = smoothstep(.62, .97, op.y + .05 * sin(w * 3. + cu.a * 9.));
	float straehne = texture(rausch, vec3(w * 1.6, op.y * .35, cu.a * 5.)).r;
	if (cu.b > 1.5) t = 1.; // das eine graue Haar
	vec3 a = mix(vec3(.012, .010, .016) + vec3(.03, .025, .045) * straehne, farbe * (.55 + .5 * straehne), t);
	float rand = pow(1. - clamp(abs(dot(NORMAL, VIEW)), 0., 1.), 3.);
	vec3 n = NORMAL; if (!FRONT_FACING) { a = farbe * .35; n = -n; }
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.)).xyz;
	vec3 e = vec3(0.);
	float bruch = 1. - smoothstep(0., .5, (st.r * hoch + zack - .5) - op.y * hoch); // frische Kante leuchtet bunt
	if (st.r < .999) { a = mix(a, farbe, bruch * .9); e += farbe * bruch * .35; }
	if (cu.r > .01) { // Risse im Lack
		vec3 q = vec3(cos(w), op.y * hoch * .8, sin(w)) * 1.4 + cu.a * 11.; float r1 = texture(rausch, q * .37).r, r2 = texture(rausch, q * .9 + .3).r;
		float k = abs(r1 - .5) + abs(r2 - .5) * .18; float s = 1. - smoothstep(.0, .012 + .03 * cu.r, k - .012); s *= smoothstep(0., .25, cu.r * 1.4 - r2 * .5);
		e += mix(farbe, vec3(1.), .35) * s * (.6 + 1.1 * cu.r);
	}
	float m = op.y - cu.g; float streif = exp(-m * m * 260.) + .35 * smoothstep(.22, 0., -m) * step(m, 0.); // Schweif nach unten
	e += mix(vec3(1.), farbe, .3) * streif * (1.6 + rand * 2.);
	e += (farbe * .9 + .1) * st.g * (.35 + 1.5 * rand);
	if (st.b > .01) { float f = texture(rausch, vec3(w * .6, op.y * hoch * .35 - TIME * 1.4, cu.a)).r; float hoeh = smoothstep(0., .35, st.b * 1.35 - abs(op.y - .3) * .8); e += mix(vec3(.03, .12, 1.1), vec3(1.5, .16, .55), smoothstep(.45, .75, f)) * smoothstep(.42, .72, f) * hoeh * 1.1; }
	vec3 um = umgebungslicht(wp, wn);
	ALBEDO = a; ROUGHNESS = .13; SPECULAR = .6; CLEARCOAT = 1.; CLEARCOAT_ROUGHNESS = .06; NORMAL = n;
	EMISSION = a * um + um * rand * .16 + e;
}
