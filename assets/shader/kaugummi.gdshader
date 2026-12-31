shader_type spatial;
// Kaugummi, durch den das Licht scheint. Drei Arten: Brocken (Bilder, COLOR = Ton je Instanz, INSTANCE_CUSTOM r = Risse, g = Frost, b = Fund darin 0/1, a = Zufall),
// eckdaten (Decke, Faeden: COLOR r = Dicke, g = Falten, a = Schatten; Ton und Frost als Instanzwerte ton, frost, schwingen, risse)
render_mode ambient_light_disabled, cull_back;
#include "gemeinsam.gdshaderinc"
uniform sampler2D bild : filter_linear_mipmap_anisotropic; uniform sampler2D relief : filter_linear_mipmap_anisotropic; uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform sampler3D weich : filter_linear_mipmap, repeat_enable; // weich: dasselbe Rauschen feiner abgestuft, fuer Dellen auf grossen Stuecken (sonst Kloetzchen im Glanz)
uniform bool eckdaten = false; uniform bool boden_folgen = false; uniform vec3 farbe : source_color = vec3(.95, .47, .60); uniform vec3 eisfarbe : source_color = vec3(.80, .92, .98); uniform vec4 lampen[8]; uniform vec3 lampenfarbe : source_color = vec3(1., .86, .70); uniform vec3 schachtfarbe : source_color = vec3(1., .95, .90);
uniform float tiefe = 2.6; uniform float leuchten = 1.; uniform float nacht = 0.; // tiefe: wie schnell dickes Material dunkler wird; nacht: T-Shirt-Nacht, Eis schimmert blau
instance uniform vec3 ton : source_color = vec3(1.); instance uniform float frost = 0.; instance uniform float schwingen = 0.; instance uniform float risse = 0.; instance uniform vec3 treffer = vec3(0.); // treffer: Richtung vom Mittelpunkt zum Treffpunkt in Weltachsen, dort beginnt der Reif, null = unbekannt
varying vec3 op; varying vec3 wp; varying vec3 wn; varying flat vec4 cu; varying mat3 tb; varying flat float gross; varying float fr_v; varying vec3 ip; varying float tv;
vec3 h33(vec3 p) { p = fract(p * vec3(.1031, .1030, .0973)); p += dot(p, p.yxz + 33.33); return fract((p.xxy + p.yxx) * p.zyx); }
vec2 zelle(vec3 p, out vec3 zu) { vec3 i = floor(p), f = fract(p); float a = 9., b = 9.; for (int x = -1; x < 2; x++) for (int y = -1; y < 2; y++) for (int z = -1; z < 2; z++) { vec3 g = vec3(float(x), float(y), float(z)); vec3 h = h33(i + g); vec3 r = g + h - f; float d = dot(r, r); if (d < a) { b = a; a = d; zu = vec3(r.xy, h.x); } else if (d < b) b = d; } return sqrt(vec2(a, b)); }
void vertex() {
	gross = length(MODEL_MATRIX[0].xyz); op = VERTEX; cu = INSTANCE_CUSTOM; tv = UV.x; if (eckdaten) { cu = vec4(risse, frost, 0., fract(MODEL_MATRIX[3].x * .37 + MODEL_MATRIX[3].z * .73)); float s = sin(PI * clamp(UV.x, 0., 1.)) * schwingen * (1. - .9 * frost); VERTEX.y += s * .55 * sin(TIME * 8.5 + cu.a * 9.); VERTEX.x += s * .18 * sin(TIME * 5.3 + cu.a * 5.); }
	else { float w = (1. - cu.g) * .012; VERTEX += NORMAL * w * sin(TIME * 1.3 + op.y * 3. + cu.a * 20.); }
	tb = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz)); wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	if (boden_folgen) VERTEX += (inverse(MODEL_MATRIX) * vec4(0., boden_versatz(MODEL_MATRIX[3].xz), 0., 0.)).xyz; }
void fragment() {
	vec3 t = vec3(.7, 0., 0.); float ao = 1.; vec3 n; vec3 c = farbe; float d = length(VERTEX); float nah = eckdaten ? smoothstep(12., 4., d) : smoothstep(22., 6., d);
	if (eckdaten) { t = vec3(COLOR.r, COLOR.g, 0.); ao = COLOR.a; n = normalize(wn); c *= ton; } else { vec4 f = texture(bild, UV); t = f.rgb; ao = f.a; n = normalize(tb * (texture(relief, UV).xyz * 2. - 1.)); c = COLOR.rgb; }
	vec3 mp = eckdaten ? wp : op * gross + cu.a * 17.; // Meter, fest am Stueck
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.)).xyz);
	{ float e = .05; vec3 q = mp * vec3(.55, .55, .55); float b = texture(weich, q).r; vec3 g = vec3(texture(weich, q + vec3(e, 0., 0.)).r, texture(weich, q + vec3(0., e, 0.)).r, texture(weich, q + vec3(0., 0., e)).r) - b; vec3 gw = eckdaten ? g : tb * g; n = normalize(n - (gw - n * dot(gw, n)) * 1.1); } // weiche Dellen, wie Fingerdruck
	float nv = clamp(dot(n, v), 0., 1.); float dick = clamp(t.r, 0., 1.) * mix(1., clamp(gross, .3, 1.6), eckdaten ? 0. : 1.) ; float weg = dick * mix(.45, 1.15, nv); // am Rand schaut man durch weniger Material
	// Frost waechst vom Treffpunkt aus. Eis = glatte Kristallflaechen, dazwischen milchiger Reif
	float eis = 0.; float kante = 0.; float reif = 0.; float naht = 0.; if (cu.g > .004) {
		vec3 zu; vec2 zk = zelle(mp * 1.55, zu); vec3 zf; vec2 zk2 = zelle(mp * 5.2 + 3.7, zf); float gr_ = texture(rausch, mp * .22 + .3).r - .5;
		float strecke = dot(treffer, treffer) > .01 && !eckdaten ? .5 - .5 * dot(normalize(tb * op + 1e-4), treffer) : .45 + gr_ * .9;
		float fz = cu.g * 1.50 - .20 - strecke * .92 - gr_ * .30 - (zk2.x - .45) * .16; eis = smoothstep(.0, .10, fz); kante = smoothstep(-.02, .04, fz) * smoothstep(.20, .06, fz);
		vec3 kf = fract(vec3(zu.z * 13.13, zu.z * 57.71, zu.z * 91.37)) - .5; vec3 kn = eckdaten ? kf : tb * kf; float zw = smoothstep(.0, .16, zk.y - zk.x); n = normalize(n + (kn - n * dot(kn, n)) * .62 * zw * eis); // jede Zelle eine glatte Flaeche
		naht = (1. - smoothstep(.0, .05, zk.y - zk.x)) * eis * smoothstep(.40, .60, texture(rausch, mp * .5 + .2).r);
		reif = eis * clamp(smoothstep(.44, .60, texture(rausch, mp * .42 + .15).r) * .75 + smoothstep(.1, .9, n.y) * .35 + (1. - smoothstep(.0, .30, strecke)) * .35 + kante * .8, 0., 1.); }
	nv = clamp(dot(n, v), 0., 1.);
	// Lampen hinter und neben dem Stueck: was durchkommt, haengt von Dicke und Farbe ab
	vec3 hell = vec3(0.); float vorn = 0.; for (int i = 0; i < 8; i++) { if (lampen[i].w <= 0.) continue; vec3 l = lampen[i].xyz - wp; float a2 = dot(l, l); l /= sqrt(a2) + 1e-4; float ab = lampen[i].w / (1. + a2 * .022); float durch = pow(clamp(dot(-v, l) * .5 + .5, 0., 1.), 4.) * 1.5 + .30 * clamp(dot(-n, l) + .35, 0., 1.); hell += (i == 0 ? schachtfarbe : lampenfarbe) * ab * durch; vorn += ab * clamp(dot(n, l) * .7 + .3, 0., 1.); }
	vec3 grund = clamp(c, vec3(.02), vec3(.97)); vec3 filter_ = pow(grund, vec3(.30 + weg * tiefe)); filter_ = mix(filter_, pow(vec3(.50, .80, .93), vec3(.45 + weg * 1.5)), eis * .93); // duenn hell und rosig, dick tief himbeerrot
	float fund = 0.; if (!eckdaten && cu.b > .02) { vec3 vo = transpose(tb) * -v; vec3 o = op; float b = dot(o, vo); vec3 na = o - vo * b; float w = atan(na.y, na.x + .001); float rr = length(na * vec3(1., 1.5, 1.)); fund = smoothstep(.40, .22, rr + .05 * sin(w * 5. + cu.a * 30.)) * step(b, 0.) * cu.b; }
	// Blaeschen im Inneren: zwei Lagen, mit dem Blick verschoben
	float bl = 0.; float dunkel = 0.; if (nah > .01) { vec3 vi = normalize(-v - n * .9); for (int i = 0; i < 2; i++) { vec3 z2; float sk = i == 0 ? 3.1 : 5.7; vec3 q = (wp + vi * (i == 0 ? .10 : .30)) * sk; if (!eckdaten) q = (mp + (transpose(tb) * vi) * (i == 0 ? .10 : .30)) * sk; vec2 k = zelle(q, z2); float r = .10 + .22 * z2.z * step(.45, z2.z); float ri = smoothstep(r, r - .05, k.x) * step(.45, z2.z); float rand = smoothstep(r - .13, r - .02, k.x) * ri; bl += (rand * .9 + ri * .20) * (i == 0 ? 1. : .55); dunkel += ri * .12; } bl *= nah * (1. - eis * .8); }
	vec3 a = mix(pow(grund, vec3(.75)), pow(grund, vec3(1.9)), clamp(weg * .75 + t.g * .25, 0., 1.)); a = mix(a, a * 1.12 + .03, t.b * .5); a *= mix(.92, 1.08, texture(rausch, mp * .13).r * 1.6 - .3);
	float mehl = smoothstep(.56, .70, texture(rausch, mp * .35 + .7).r) * .22 * smoothstep(-.2, .7, n.y); a = mix(a, vec3(.98, .90, .90), mehl * (1. - eis)); // Puderzucker, der noch dran klebt
	a = mix(a, mix(mix(c, vec3(.30, .60, .76), .90), vec3(.88, .955, 1.), reif), eis); a = mix(a, vec3(.97, .99, 1.), max(kante * .75, naht * .6));
	vec3 um = umgebungslicht(wp, n); float rau_ = mix(mix(.30, .55, t.g * .5 + mehl), .10 + .50 * reif, eis);
	vec3 emi = a * um * mix(.45, 1.05, ao) + a * lampenfarbe * vorn * .10 * ao; vec3 drin = filter_ * hell * mix(1., .55, t.g) * mix(1., .62 - .25 * reif, eis) * (1. - fund * .88) * leuchten; emi += drin * mix(.55, 1., ao); emi += filter_ * bl * (hell * .9 + um * .30); a *= 1. - dunkel; a *= 1. - .5 * fund;
	if (cu.r > .01) { vec3 z3; vec2 k = zelle(mp * 1.15 + (texture(rausch, mp * .3).r - .5) * 1.5, z3); float br = mix(.012, .055, cu.r); float s = (1. - smoothstep(br * .4, br, k.y - k.x)) * smoothstep(0., .15, cu.r * 1.2 - smoothstep(.3, .7, texture(rausch, mp * .12).r)); a = mix(a, vec3(.97, .99, 1.), s * .85); emi += vec3(.75, .92, 1.) * s * (.10 + .5 * dot(hell, vec3(.33))) ; } // Risse im Eis leuchten hell
	vec3 r = reflect(-v, n); float fre = .03 + .97 * pow(1. - nv, 5.); float streif = smoothstep(.46, .62, texture(rausch, r * .20 + .5).r); emi += (um * .8 + .12) * streif * fre * (1. - .6 * nacht) * mix(1.6, 2.2 * (1. - .75 * reif), eis) * ao; // nasser Glanz
	if (eis > .01) { float fen = 0.; for (int i = 0; i < 8; i++) if (lampen[i].w > 0.) fen += pow(clamp(dot(r, normalize(lampen[i].xyz - wp)), 0., 1.), 60.); float hel = smoothstep(.44, .60, texture(rausch, r * .33 + .2).r); emi += vec3(.80, .94, 1.) * eis * (1. - reif * .8) * (fen * 1.1 + hel * (.10 + .55 * fre)) * mix(1., .4, nacht); } // Eis spiegelt klar
	if (eis > .01) { vec3 z = h33(floor(mp * 85.)); float g = pow(clamp(dot(normalize(z - .5), v), 0., 1.), 40.) * step(.72, z.x * .5 + z.y * .5 + .12); emi += vec3(.85, .96, 1.) * g * eis * nah * (.8 + .6 * vorn); emi += vec3(.62, .86, 1.) * eis * (pow(1. - nv, 2.5) * .55 + .10 * reif) * (um + .25 * (1. - .85 * nacht)); emi += vec3(.16, .45, 1.) * eis * nacht * (.10 + .55 * pow(1. - nv, 2.)); }
	if (eis > .01) { float le = dot(emi, vec3(.3, .55, .15)); emi = mix(emi, le * mix(vec3(.44, .92, 1.34), vec3(.80, 1.02, 1.16), reif) * (1. + .25 * reif), eis * .8); a = mix(a, a * vec3(.62, .92, 1.12), eis * (1. - reif * .6)); } // der rosa Schein der Hoehle faerbt das Eis nicht
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz); ALBEDO = a; EMISSION = emi; ROUGHNESS = rau_; SPECULAR = .5; AO = ao; AO_LIGHT_AFFECT = .3; BACKLIGHT = filter_ * (1. - eis * .5);
}
void light() { float an = LIGHT_IS_DIRECTIONAL && wp.y < -50. ? 0. : 1.; float n = dot(NORMAL, LIGHT); vec3 wr = BACKLIGHT * .45 + .05; vec3 w = clamp((n + wr) / (1. + wr), 0., 1.) + BACKLIGHT * clamp(.35 - n * .75, 0., 1.) * .8; DIFFUSE_LIGHT += an * w * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW + 1e-5); float a2 = pow(ROUGHNESS, 4.), nh = clamp(dot(NORMAL, h), 0., 1.), q = nh * nh * (a2 - 1.) + 1.; SPECULAR_LIGHT += an * min(.035 * a2 / (q * q), 2.2) * max(n, 0.) * ATTENUATION * LIGHT_COLOR / PI; }
