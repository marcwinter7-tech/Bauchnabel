shader_type spatial;
// Möbel, Hausrat und Wände von Brunos Haus: Holz, Lack, Stoff und Keramik aus der Eckpunktfarbe (Alpha = Art), Staub obendrauf.
// INSTANCE_CUSTOM: r = gefaltet 0..1, g = sauber 0..1, b = Watte 0..1, a = Zufall. UV = (Höhe 0..1, Höhe in m)
render_mode ambient_light_disabled, cull_disabled;
#include "res://assets/shader/gemeinsam.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform bool boden_folgen = false; uniform bool je_punkt = false; uniform bool steht = true; // steht = false: Das Skript rechnet das Atmen des Bauchs selbst dazu
 // je_punkt: Wände folgen dem atmenden Boden Punkt für Punkt
uniform vec4 loecher[4]; // Weltort, w = Zug 0..1: Dahin biegt sich alles
uniform float verstaubt = 1.; uniform float tapete = 0.; uniform sampler2D tapetenbild : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform float leer = 0.; // leer: helle Rechtecke, wo Bilder hingen
uniform vec4 bilder[6]; // auf der Wand: Mitte (Länge, Höhe), halbe Größe
varying vec3 op; varying vec3 wp; varying vec3 wn; varying flat vec4 cu; varying float knick; varying flat float mass; varying float glanz;
float dreieck(float x) { return abs(fract(x) * 2. - 1.); }
void vertex() {
	cu = INSTANCE_CUSTOM; op = VERTEX; mass = length(MODEL_MATRIX[0].xyz); float f = cu.r; float hoch = clamp(UV.x, 0., 1.); knick = 0.;
	if (f > .001) { // vier Schübe: erst zieht sich die Tiefe zusammen, dann klappt die Höhe im Zickzack auf einen flachen Stapel
		float falten = 3. + floor(UV.y * .8); float zick = dreieck(hoch * falten * .5) - .5; float tief = smoothstep(0., .55, f), flach = smoothstep(.12, 1., f);
		VERTEX.z = VERTEX.z * mix(1., .55, tief) + zick * UV.y * .34 * sin(f * 3.0) ; VERTEX.x *= mix(1., .86, tief) * (1. + .05 * zick * f); VERTEX.y *= mix(1., .085, flach);
		knick = f; }
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); vec3 zu = vec3(0.);
	for (int i = 0; i < 4; i++) if (loecher[i].w > 0.) { vec3 d = loecher[i].xyz - wp; float l = length(d); float zug = loecher[i].w * smoothstep(7.5, .6, l) * (boden_folgen ? .5 : hoch * .9 + .1); zu += d / max(l, .01) * min(l * .6, 1.5) * zug * (1. + .12 * sin(TIME * 21. + l * 3.)); }
	if (steht) zu.y += je_punkt ? boden_versatz(wp.xz) : boden_versatz(MODEL_MATRIX[3].xz);
	wp += zu; VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.)).xyz; }
void fragment() {
	vec3 n = normalize(wn); if (!FRONT_FACING) n = -n;
	if (knick > .02) { vec3 fl = normalize((INV_VIEW_MATRIX * vec4(cross(dFdx(VERTEX), dFdy(VERTEX)), 0.)).xyz); if (dot(fl, normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.)).xyz)) < 0.) fl = -fl; n = normalize(mix(n, fl, smoothstep(.02, .2, knick))); } // kantig wie Papier
	vec3 a = COLOR.rgb; float art = COLOR.a; float d = length(VERTEX); float nah = smoothstep(26., 6., d); vec3 q = op + cu.a * 7.;
	float holz = smoothstep(.85, .95, art), stoff = smoothstep(.1, .03, abs(art - .5)), hart = smoothstep(.1, .03, abs(art - .25)); float rau = .74;
	if (holz > 0.) { float m1 = texture(rausch, q * vec3(.10, .62, .62)).r, m2 = texture(rausch, q * vec3(.45, 3.1, 3.1) + .3).r; float ring = smoothstep(.35, .65, fract(m1 * 7. + m2 * .5)); a *= mix(1., mix(.74, 1.14, ring) * mix(.88, 1.1, m2), holz * (.5 + .5 * nah)); rau = mix(.52, .74, m2); }
	if (stoff > 0.) { float w1 = sin(q.x * 90.) * sin(q.y * 90. + q.z * 90.), fa = texture(rausch, q * .55).r; a *= 1. + stoff * ((fa - .5) * .34 + .06 * w1 * smoothstep(7., 2., d)); n = normalize(n + stoff * (vec3(texture(rausch, q * .7).r, texture(rausch, q * .7 + .3).r, texture(rausch, q * .7 + .6).r) - .5) * .7); rau = mix(rau, .96, stoff); }
	rau = mix(rau, .22, hart);
	if (tapete > 0. && art < .1) { // Tapete aus dem Rundbild (schicht_17_tapete.py), dazu die hellen Rechtecke
		vec2 t = vec2(op.x, op.y); a *= pow(texture(tapetenbild, vec2(t.x / 2.87, -t.y / 2.40)).rgb, vec3(1.18)) * mix(.88, 1.1, texture(rausch, q * .16).r);
		a = max(mix(vec3(dot(a, vec3(.21, .72, .07))), a, 1.2), vec3(0.));
		for (int i = 0; i < 6; i++) { vec2 e = abs(t - bilder[i].xy) - bilder[i].zw; float in_ = smoothstep(.06, -.04, max(e.x, e.y)); a = mix(a, a * 1.55 + .05, in_ * leer * step(.01, bilder[i].z)); } }
	vec3 gn = normalize(wn); if (!FRONT_FACING) gn = -gn; // Staub liegt auf allem, was nach oben zeigt, und fällt beim Falten ab
	float ra = texture(rausch, wp * .33).r * .6 + texture(rausch, wp * 1.3).r * .4; float st = smoothstep(.25, .85, gn.y + (ra - .5) * .9) * .62 + smoothstep(.62, .5, ra) * .16 * smoothstep(1.6, .1, op.y); st *= verstaubt * (1. - .85 * cu.g) * (1. - .45 * stoff); a = mix(a, vec3(.40, .375, .39) * mix(.82, 1.14, ra), st); rau = mix(rau, .98, st);
	a = mix(a, vec3(1., .52, .72), cu.b * .7); if (cu.r > .02) a = mix(a, a * 1.08 + .03, .5);
	vec3 um = umgebungslicht(wp, n); vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.)).xyz); float rand = pow(1. - clamp(dot(n, v), 0., 1.), 4.); vec3 e = a * um * mix(.62, 1.04, smoothstep(-.1, 1.2, op.y)) * (1. + rand * (.35 + stoff * .5));
	roentgen_an(a, e, n, v, 0., wp);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz); ALBEDO = a; EMISSION = e; ROUGHNESS = rau; SPECULAR = .3; glanz = mix(mix(.22, .04, max(max(stoff, st), tapete * step(art, .1))), .8, hart); // eigener Glanz: SPECULAR kommt in light() nicht an, matte Wände lägen sonst unter grauem Schleier
 }
void light() { float so = sonne_da(LIGHT_IS_DIRECTIONAL, wp.y) * (LIGHT_IS_DIRECTIONAL ? .5 : .62); float n = dot(NORMAL, LIGHT); DIFFUSE_LIGHT += so * clamp((n + .14) / 1.14, 0., 1.) * ATTENUATION * LIGHT_COLOR / PI; vec3 h = normalize(LIGHT + VIEW + 1e-5); float a2 = pow(ROUGHNESS, 4.), nh = clamp(dot(NORMAL, h), 0., 1.), q = nh * nh * (a2 - 1.) + 1.; SPECULAR_LIGHT += so * min(SPECULAR_AMOUNT * .25 * a2 / (q * q), 2.) * ATTENUATION * LIGHT_COLOR * .3 * glanz; }
