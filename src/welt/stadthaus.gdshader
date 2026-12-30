shader_type spatial;
// Häuser, Kleinkram, Laternen und Ballons der Kleinstadt. Eckpunktfarbe mit Alpha als Stoff: 0 Putz (bekommt je Haus einen Ton), 0.25 blank, 0.45 Laub (nimmt nie den Ton des Stücks an), 0.5 Stoff, 0.6 Stein, 0.75 Lack, 1 Holz.
// UV2.x = Schub, mit dem das Teil geht, UV2.y = Glas. INSTANCE_CUSTOM: r = gelöst 0..1, g = Wackeln, b = Licht an, a = Zufall
render_mode ambient_light_disabled, cull_disabled;
#include "res://assets/shader/gemeinsam.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform bool boden_folgen = false; uniform float schweben = 0.; uniform vec3 fensterlicht : source_color = vec3(1., .66, .34); uniform float gluehen = 1.;
varying vec3 op; varying vec3 wp; varying vec3 wn; varying flat vec4 cu; varying float glas; varying float brw;
const vec3 TON[8] = vec3[](vec3(.78, .30, .19), vec3(.86, .60, .24), vec3(.84, .74, .56), vec3(.30, .50, .50), vec3(.72, .42, .42), vec3(.44, .56, .40), vec3(.36, .42, .60), vec3(.80, .52, .36));
void vertex() {
	cu = INSTANCE_CUSTOM; op = VERTEX; glas = UV2.y; float schub = UV2.x; brw = 0.;
	if (schub < 8.) { // Dach, oben, unten, Keller verschwinden nacheinander: rutschen zur Seite und sacken weg
		float bis = schub < .5 ? .2 : schub < 1.5 ? .45 : schub < 2.5 ? .7 : 1.; float weg = smoothstep(bis - .09, bis, cu.r); float ri = cu.a * 40. + schub * 2.;
		VERTEX += vec3(sin(ri), -.9, cos(ri)) * weg * .32 * (1. - .4 * schub / 3.); VERTEX *= mix(1., .55, weg); if (weg > .97) VERTEX = vec3(0., -.5, 0.);
		float w = cu.g * (1.2 - schub * .3); VERTEX.x += w * .014 * sin(TIME * 47. + schub * 2.); VERTEX.z += w * .014 * cos(TIME * 41. + schub * 3.); brw = weg; }
	if (schweben > 0.) { float t = TIME * (.35 + .2 * cu.a) + cu.a * 40.; vec3 v = vec3(sin(t * .7) * .5, sin(t) * .7, cos(t * .6) * .5) * schweben; VERTEX += (inverse(MODEL_MATRIX) * vec4(v, 0.)).xyz; }
	else if (boden_folgen || schub < 8.) VERTEX += (inverse(MODEL_MATRIX) * vec4(0., boden_versatz(MODEL_MATRIX[3].xz), 0., 0.)).xyz;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() {
	vec3 n = normalize(wn); vec3 a = COLOR.rgb; float art = COLOR.a; float d = length(VERTEX); float nah = smoothstep(24., 5., d); float rau = .82; vec3 q = op * 2.2 + cu.a * 7.; vec3 e = vec3(0.);
	if (!FRONT_FACING) n = -n;
	if (art < .1) { int k = int(mod(cu.a * 61., 8.)); a = pow(TON[k], vec3(1.75)) * .72;
		vec3 hin = (vec4(0., 0., 0., 1.) * MODEL_MATRIX).xyz; vec3 innen = vec3(-op.x, 0., -op.z); // Wand, die zur Hausmitte schaut: Tapete in vier Farben
		vec3 on = normalize((vec4(n, 0.) * MODEL_MATRIX).xyz); if (abs(on.y) < .5 && dot(on, normalize(innen)) > .55 && length(op.xz) < .6) { vec3 ta[4] = vec3[](vec3(.80, .62, .36), vec3(.42, .60, .58), vec3(.82, .56, .52), vec3(.62, .66, .42)); vec2 t = vec2(op.x + op.z, op.y); a = pow(ta[int(mod(cu.a * 23., 4.))], vec3(2.2)) * mix(.86, 1.12, smoothstep(.4, .6, abs(fract(t.x * 11.) - .5) * 2.)); float bl = smoothstep(.3, .2, length(fract(t * vec2(11., 11.)) - .5)); a = mix(a, vec3(.80, .66, .44), bl * .5); }
		else { float m = texture(rausch, q * .22).r, f = texture(rausch, q * 1.6).r; a *= mix(.80, 1.14, m) * mix(1., mix(.86, 1.08, f), nah); a = mix(a, a * .62, smoothstep(-.42, -.62, op.y) * .6); } }
	else if (art > .9) { float ring = texture(rausch, q * vec3(.3, 1.8, 1.8)).r; a *= mix(.78, 1.16, ring); rau = .7; }
	else if (art > .42 && art < .48) a = vec3(.10, .24, .055) * mix(.62, 1.5, smoothstep(-.3, .5, op.y)) * mix(.75, 1.2, texture(rausch, q * .9).r);
	else if (art < .3) rau = .22;
	else if (art > .7) rau = .42;
	else a *= mix(.82, 1.12, texture(rausch, q * .9).r);
	if (glas > .5) { float an = cu.b; a = mix(a, fensterlicht, an); e += fensterlicht * an * 1.5 * gluehen; rau = mix(.12, .5, an); if (COLOR.r > 1.) e += COLOR.rgb * 1.1; }
	float ra = texture(rausch, wp * .4).r * .6 + texture(rausch, wp * 1.7).r * .4; float fl = boden_folgen || schweben > 0. ? 0. : smoothstep(.55, .95, n.y + (ra - .5) * .8) * .5 * (1. - brw) * .30; a = mix(a, vec3(.10, .14, .15) * mix(.8, 1.15, ra), fl); // Flaum liegt auf allem, was nach oben zeigt
	vec3 um = umgebungslicht(wp, n); vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.)).xyz); float rand = pow(1. - clamp(dot(n, v), 0., 1.), 4.);
	e += a * um * (1. + rand * .4);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz); ALBEDO = a; EMISSION = e; ROUGHNESS = rau; SPECULAR = art < .3 ? .3 : .12; }
void light() { float so = LIGHT_IS_DIRECTIONAL && wp.y < -30. ? 0. : 1.; DIFFUSE_LIGHT += so * clamp((dot(NORMAL, LIGHT) + .14) / 1.14, 0., 1.) * ATTENUATION * LIGHT_COLOR / PI; vec3 h = normalize(LIGHT + VIEW + 1e-5); float a2 = pow(ROUGHNESS, 4.), nh = clamp(dot(NORMAL, h), 0., 1.), q = nh * nh * (a2 - 1.) + 1.; SPECULAR_LIGHT += so * min(SPECULAR_AMOUNT * .25 * a2 / (q * q), 2.) * ATTENUATION * LIGHT_COLOR * clamp(dot(NORMAL, LIGHT) * 3., 0., 1.) * mix(.24, .015, smoothstep(.2, .7, ROUGHNESS)); }
