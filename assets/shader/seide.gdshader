shader_type spatial;
// Schicht 15: Mottennester (gestein_mottennest) und leere Laternen (laterne_seide). Zusatzwerte: r = offen 0..1 (vier Schuebe, z. B. .25 .5 .75 1, reisst von unten auf, bei 1 ist nichts mehr da), g = Rascheln 0..1, b = Laterne an 0..1 (Laterne) bzw. angeleuchtet 0..1 (Nest), a = Zufall
// Netz: COLOR r = Schale / Licht, g = 1 Laterne, b = 1 Faden (Band aus Mittelpunkten, NORMAL = Richtung, UV = Seite, Laenge, UV2 = Zufall, Breite), a = 1 loses Ende
render_mode ambient_light_disabled, cull_disabled;
#include "gemeinsam.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform float abend : hint_range(0., 1.) = .5; uniform float glimmen = 1.; // Leuchten von innen insgesamt
uniform vec3 seide_kuehl : source_color = vec3(.60, .61, .78); uniform vec3 seide_hell : source_color = vec3(.92, .89, .95); uniform vec3 warm : source_color = vec3(1., .72, .40); uniform vec3 glut : source_color = vec3(1., .50, .32);
varying vec3 op; varying vec3 wp; varying vec3 wn; varying flat vec4 cu; varying vec4 vc; varying vec3 ko; varying vec2 fu; varying flat float frnd;
const mat3 RD = mat3(vec3(.36, .48, -.80), vec3(-.80, .60, 0.), vec3(.48, .64, .60));
void vertex() {
	cu = INSTANCE_CUSTOM; vc = COLOR; fu = UV; frnd = UV2.x; op = VERTEX; float z = cu.a * 40.; vec3 p = VERTEX; vec3 n = NORMAL;
	float unten = smoothstep(.45, -.45, p.y); float ra = cu.g * (1. - vc.g); p += normalize(p + 1e-4) * ra * .045 * sin(TIME * 21. + p.y * 13. + p.x * 10. + z) * (.4 + unten); p.x += ra * .022 * sin(TIME * 16. + z) * unten; // drinnen raschelt es
	p.xz *= 1. - .20 * cu.r * smoothstep(.45, -.35, p.y) * (1. - vc.g); p.y -= .10 * cu.r * cu.r * unten * (1. - vc.g); // leer haengt sie schlaff
	float wind = sin(TIME * 1.1 + z + p.y * 2.) * .5 + sin(TIME * 1.9 + z * 1.7 + frnd * 5.) * .3; if (vc.b > .5) p.xz += vec2(wind, wind * .6) * (.010 * fu.y + .020 * vc.a * fu.y);
	wp = (MODEL_MATRIX * vec4(p, 1.)).xyz; ko = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.)).xyz;
	if (vc.b > .5) { vec3 blick = normalize(ko - p); vec3 seite = normalize(cross(n, blick) + 1e-5); float d = distance(CAMERA_POSITION_WORLD, wp); float br = max(UV2.y, d * .00045 / length(MODEL_MATRIX[0].xyz)); p += seite * fu.x * br * (1. - .75 * fu.y * vc.a); n = normalize(cross(seite, n)); if (dot(n, blick) < 0.) n = -n; }
	wn = normalize(MODEL_NORMAL_MATRIX * n); VERTEX = p; VERTEX += (inverse(MODEL_MATRIX) * vec4(0., boden_versatz(MODEL_MATRIX[3].xz), 0., 0.)).xyz; }
// Seidenlagen: lang gezogene, weiche Fasern in vier Richtungen, in sich gewellt
float lage(vec3 p, vec3 l, float s) { vec3 w = p + (vec3(texture(rausch, p * .9 + s).r, texture(rausch, p * .9 + s + .3).r, texture(rausch, p * .9 + s + .6).r) - .5) * .30; vec3 e = l * dot(w, l); vec3 q = w - e; return texture(rausch, RD * (q * 5.5 + e * .45) + s).r * .62 + texture(rausch, RD * (q * 13. + e * .8) + s * 1.7).r * .38; }
float strich(vec2 p, vec2 a, vec2 b, float r) { vec2 q = p - a, l = b - a; return length(q - l * clamp(dot(q, l) / dot(l, l), 0., 1.)) - r; }
// Was darin steckt, als weicher Umriss: 0 Becher mit Halm, 1 Stiefel, 2 Gitarre, 3 Fussel, 4 Hut. Groesse etwa 1
float ding(vec2 p, int i) {
	if (i == 0) { float b = max(abs(p.x) - (.30 + .16 * p.y), abs(p.y) - .42); return min(b, strich(p, vec2(.05, .3), vec2(.30, .85), .05)); }
	if (i == 1) { return min(max(abs(p.x + .12) - .22, abs(p.y - .12) - .52), min(strich(p, vec2(-.10, -.38), vec2(.36, -.40), .19), max(abs(p.x - .08) - .50, abs(p.y + .60) - .06))); }
	if (i == 2) { return min(min(length(p - vec2(0., -.42)) - .36, length(p - vec2(0., .02)) - .26), min(strich(p, vec2(0., .1), vec2(0., .85), .06), max(abs(p.x) - .12, abs(p.y - .92) - .12))); }
	if (i == 3) { float w = atan(p.x, p.y); return length(p) - .40 - .035 * sin(w * 5.) - .025 * sin(w * 9. + 1.); }
	return min(max(abs(p.x) - .62, abs(p.y + .22) - .07), max(abs(p.x) - .34 + .10 * p.y, abs(p.y - .08) - .30)); }
void fragment() {
	bool faden = vc.b > .5; bool lampe = vc.g > .5; float weit = length(VERTEX); vec3 v = normalize(ko - op); vec3 vw = normalize(CAMERA_POSITION_WORLD - wp); vec3 g = normalize(wn); if (!FRONT_FACING && !faden) g = -g; float s = cu.a * 17.;
	float loch = texture(rausch, op * 1.05 + s).r * .65 + texture(rausch, op * 2.9 + s).r * .35; float weg = lampe ? -1. : cu.r * 1.32 - .30 + (.0 - op.y) * .28 * smoothstep(0., .3, cu.r); float fransen = 0.;
	if (faden) { if (!lampe && frnd * .9 + .12 < smoothstep(.10, 1., cu.r) * (1.05 - .25 * op.y)) discard; } else { float k = loch - weg; if (k < 0.) discard; fransen = smoothstep(.09, .0, k) * step(.02, cu.r); }
	float f1 = lage(op, normalize(vec3(.75, .45, .48)), s), f2 = lage(op, normalize(vec3(-.62, .50, -.60)), s + 2.3), f3 = lage(op, normalize(vec3(.20, .12, .97)), s + 5.1); float nah = smoothstep(26., 6., weit); float fa = max(f1, max(f2, f3)); fa = mix(.60, fa, .35 + .65 * nah); float flor = smoothstep(.40, .86, fa); float ndv0 = clamp(abs(dot(normalize(wn), vw)), 0., 1.);
	if (!faden && !lampe && vc.r > .05) { float fl = texture(rausch, RD * op * 17. + s).r * .55 + texture(rausch, op * 31. + s).r * .45; if (fl < .50 + .10 * ndv0) discard; } // Schalen aus Flaum
	vec3 kr = vec3(f1, f2, f3) - .5; vec3 n = faden ? g : normalize(g + MODEL_NORMAL_MATRIX * kr * .30 * nah); float ndv = clamp(abs(dot(normalize(wn), vw)), 0., 1.);
	// Blickstrahl durch den Kokon: wie nah er an der Glut in der Mitte vorbeigeht
	vec3 mi = vec3(.0, -.02, .0); float tm = dot(mi - op, -v); float vorb = length(op - v * max(tm, 0.) - mi); float kern = exp(-vorb * vorb * (lampe ? 9. : 11.)); float dicke = clamp(ndv * 1.15, 0., 1.);
	float an = lampe ? cu.b : (.27 + .14 * abend + .62 * cu.b + .28 * cu.g) * (1. - .55 * cu.r); float puls = .92 + .08 * sin(TIME * .8 + cu.a * 40.); float schein = 1.25 * (kern * 1.35 + dicke * dicke * .22) * an * puls * glimmen;
	float dunkel = 0.; if (!lampe) { vec3 re = normalize(cross(vec3(0., 1., 0.), v) + 1e-5), au = cross(v, re); // Beute als Schattenriss mit echter Tiefe
		for (int i = 0; i < 3; i++) { float fi = float(i); if (cu.r > .24 + fi * .30) continue; float h1 = fract(sin(cu.a * 91.7 + fi * 12.9) * 437.5), h2 = fract(h1 * 91.3), h3 = fract(h2 * 57.1); vec3 c = vec3((fi - 1.) * .19 + (h1 - .5) * .12, (mod(fi, 2.) - .55) * .30 + (h2 - .5) * .14, (h3 - .5) * .30); c += cu.g * .035 * vec3(sin(TIME * 13. + fi * 2.), cos(TIME * 15. + fi), 0.); float t = dot(c - op, -v); if (t < -.05) continue; vec3 q = op - v * t - c; float w = (h3 - .5) * 2.4 + cu.g * .3 * sin(TIME * 11. + fi); vec2 p2 = vec2(dot(q, re), dot(q, au)); p2 = mat2(vec2(cos(w), sin(w)), vec2(-sin(w), cos(w))) * p2 / (.24 + .06 * h2); float d = ding(p2, int(mod(floor(cu.a * 23.) + fi * 2. + step(.5, h1), 5.))); float we = .04 + .13 * clamp(t, 0., .6); dunkel = max(dunkel, smoothstep(we, -we * .6, d) * mix(1., .70, clamp(t * 1.6, 0., 1.))); } }
	vec3 a = mix(seide_kuehl, seide_hell, flor * .75 + .15); if (faden) a = mix(seide_kuehl, seide_hell, .45 + .45 * vc.r); if (lampe) a = mix(a, vec3(.95, .82, .74), .45) * .7;
	vec3 u = umgebungslicht(wp, n); u = mix(vec3(dot(u, vec3(.3, .45, .25))) * vec3(.94, .96, 1.12), u, .30); float ao = faden ? 1. : mix(.72, 1.08, flor) * mix(1., 1.12, vc.r); float rand = pow(1. - ndv, 2.2); vec3 em = a * u * ao * .72; em += mix(seide_kuehl, vec3(.8, .7, .85), .5) * u * rand * (faden ? .1 : .6);
	vec3 lw = warm, lg = glut; if (lampe) { int fw = int(fract(cu.a * 7.77) * 5.); lw = fw == 0 ? vec3(1., .50, .13) : fw == 1 ? vec3(1., .36, .26) : fw == 2 ? vec3(1., .30, .42) : fw == 3 ? vec3(1., .62, .22) : vec3(.36, .82, .70); lg = lw * lw * vec3(.9, .7, .8); } vec3 li = mix(lg, lw, clamp(kern * 1.15 + (lampe ? .25 : 0.), 0., 1.)); vec3 inn = li * schein * mix(.80, 1.12, flor); inn *= 1. - .93 * dunkel; if (faden) inn = li * schein * (.80 + .3 * vc.r) * (1. - .80 * dunkel) * (vc.a > .5 && !lampe ? .6 : 1.);
	em += inn * (lampe ? 1.7 : 1.9); em += li * fransen * an * 1.2; a *= 1. - .80 * dunkel; a = mix(a, a * .45, clamp(schein * .7, 0., 1.)); if (!FRONT_FACING && !faden) em += li * an * .5;
	ALBEDO = a; ROUGHNESS = .82; SPECULAR = .18; NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz); EMISSION = clamp(em, 0., 5.); roentgen_an(ALBEDO, EMISSION, n, vw, 0., wp); }
void light() { vec3 lk = ATTENUATION * LIGHT_COLOR / PI; lk /= 1. + .16 * max(lk.r, max(lk.g, lk.b)); float nl = dot(NORMAL, LIGHT); DIFFUSE_LIGHT += lk * clamp((nl + .55) / 1.55, 0., 1.) * .62; DIFFUSE_LIGHT += lk * vec3(1., .72, .60) * pow(clamp(dot(VIEW, -LIGHT), 0., 1.), 3.) * .35; }
