shader_type spatial;
// Platzhalter für Rockos Stachelhaare, bis gestein_stachelhaar vom Look-Thread kommt. Dieselben Zusatzwerte wie dort:
// INSTANCE_CUSTOM: r = Risse 0..1, g = Lage des Glanzstreifens 0..1, b = Spitzenfarbe, a = Zufall
// COLOR: r = so viel vom Haar steht noch, g = Leuchten der ganzen Reihe, b = Feuer
render_mode ambient_light_disabled, cull_disabled;
#include "res://assets/shader/gemeinsam.gdshaderinc"
uniform bool locke = false; // die Tolle: Winkel und Länge stehen in UV, Zusatzwerte gibt es nicht
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable;
varying vec3 op; varying flat vec4 cu; varying flat vec4 st; varying vec3 wp; varying flat float hoch; varying vec2 uv;
void vertex() {
	op = VERTEX; uv = UV; cu = locke ? vec4(0., -9., .1, .37) : INSTANCE_CUSTOM; st = locke ? vec4(1., 0., 0., 1.) : COLOR; hoch = length(MODEL_MATRIX[1].xyz);
	VERTEX += (inverse(MODEL_MATRIX) * vec4(0., boden_versatz(MODEL_MATRIX[3].xz), 0., 0.)).xyz;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}
vec3 spitze(float x) { return x > 1.5 ? vec3(.72, .74, .78) : x < .34 ? vec3(1., .06, .32) : x < .67 ? vec3(.015, .42, .46) : vec3(1., .52, .03); }
void fragment() {
	float w = locke ? uv.x * 18.85 : atan(op.z, op.x); float laenge = locke ? uv.y * .8 : op.y;
	float zack = (texture(rausch, vec3(w * .5, cu.a * 7., .3)).r - .5) * .9 + sin(w * 5. + cu.a * 20.) * .22;
	if (op.y * hoch > st.r * hoch + zack - .5 * step(st.r, .99) && st.r < .999) discard;
	vec3 farbe = spitze(cu.b);
	float t = smoothstep(.40, .92, laenge + .05 * sin(w * 3. + cu.a * 9.));
	float straehne = texture(rausch, vec3(w * 1.6, laenge * .12, cu.a * 5.)).r;
	if (cu.b > 1.5) t = 1.; // das eine graue Haar
	vec3 a = mix(vec3(.045, .028, .065) + vec3(.10, .06, .15) * straehne, farbe * (.55 + .5 * straehne), t);
	float rand = pow(1. - clamp(abs(dot(NORMAL, VIEW)), 0., 1.), 3.);
	vec3 n = NORMAL; if (!FRONT_FACING) { a = farbe * .35; n = -n; }
	// feine Strähnen unter dem Lack: Rillen von der Wurzel zur Spitze
	vec3 quer = normalize(cross(n, normalize((VIEW_MATRIX * vec4(0., 1., 0., 0.)).xyz)) + 1e-4);
	float fein = texture(rausch, vec3(w * 2.6, laenge * .06, cu.a * 3.)).r + .6 * texture(rausch, vec3(w * 7.1, laenge * .09, cu.a * 9.)).r - .8;
	float nah = smoothstep(26., 6., length(VERTEX)); n = normalize(n + quer * fein * mix(.5, 1.1, nah));
	a *= .55 + .9 * smoothstep(-.25, .3, fein);
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.)).xyz;
	vec3 e = vec3(0.);
	float bruch = 1. - smoothstep(0., .5, (st.r * hoch + zack - .5) - op.y * hoch); // frische Kante leuchtet bunt
	if (st.r < .999) { a = mix(a, farbe, bruch * .9); e += farbe * bruch * .35; }
	if (cu.r > .01) { // Risse im Lack
		vec3 q = vec3(cos(w), op.y * hoch * .8, sin(w)) * 1.4 + cu.a * 11.; float r1 = texture(rausch, q * .37).r, r2 = texture(rausch, q * .9 + .3).r;
		float k = abs(r1 - .5) + abs(r2 - .5) * .18; float s = 1. - smoothstep(.0, .012 + .03 * cu.r, k - .012); s *= smoothstep(0., .25, cu.r * 1.4 - r2 * .5);
		e += mix(farbe, vec3(1.), .35) * s * (.6 + 1.1 * cu.r);
	}
	float m = op.y - cu.g; float streif = exp(-m * m * hoch * hoch * 3.2) * (.75 + .5 * straehne) + .4 * smoothstep(.20, 0., -m) * step(m, 0.) * straehne; // rund einen Meter hoch, mit Schweif nach unten
	e += mix(vec3(.8), farbe, .45) * streif * (1. + rand);
	// Scheinwerfer hinter der Bühne: Pink von links, Petrol von rechts
	e += (vec3(.85, .05, .34) * smoothstep(.1, 1., -wn.x) + vec3(.01, .36, .42) * smoothstep(.1, 1., wn.x)) * (.10 + .42 * smoothstep(-.15, .35, fein)) * mix(.45, 1., laenge);
	e += (farbe * .9 + .1) * st.g * (.35 + 1.5 * rand);
	if (st.b > .01) { float f = texture(rausch, vec3(w * .6, op.y * hoch * .35 - TIME * 1.4, cu.a)).r; float hoeh = smoothstep(0., .35, st.b * 1.35 - abs(op.y - .3) * .8); e += mix(vec3(.02, .10, 1.), vec3(1.2, .07, .36), smoothstep(.52, .74, f)) * smoothstep(.46, .70, f) * hoeh * .8; }
	vec3 um = umgebungslicht(wp, wn);
	ALBEDO = a; ROUGHNESS = .30; SPECULAR = .5; CLEARCOAT = .5; CLEARCOAT_ROUGHNESS = .10; NORMAL = n;
	EMISSION = a * (um + 1.1) + um * rand * .05 + e;
}
