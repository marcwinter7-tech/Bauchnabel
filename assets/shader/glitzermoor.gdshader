shader_type spatial;
// Schicht 12, der Boden. Nass: tiefes Lila, zaeh wie Pudding, voller Funken. Trocken (Karte r = 0..1): erst mattes Fliederpuder mit Rissen, dann wachsen daraus runde Platten, bis sie als glatte Tanzflaeche aneinanderstossen.
// welle: Takt als fortlaufende Zahl (1 = ein Schlag). karte: r = trocken; farben: rgb = Farbe, a = wie stark die Platte leuchtet, wird in der Mitte jeder Platte gelesen. beide decken x, z von -halb bis halb
render_mode ambient_light_disabled;
#include "gemeinsam.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable;
#include "moor.gdshaderinc"
uniform sampler2D karte : filter_linear, repeat_disable, hint_default_black; uniform sampler2D farben : filter_linear, repeat_disable, hint_default_black; uniform float trocken_ueberall : hint_range(0., 1.) = 0.; uniform float karte_halb = 20.; uniform float plattenmass = 1.5; uniform float welle = 0.; uniform float schwappen = 1.;
uniform sampler2D hoehen : filter_linear, repeat_disable; uniform float halb = 20.; uniform float schritt = .5; uniform bool hoehenfeld = true;
varying vec3 wp; varying vec3 wn; varying vec3 fl_n; varying float fl_a; varying float glatt_;
float h(vec2 p) { return texture(hoehen, (p + halb + schritt * .5) / (2. * halb + schritt)).r; }
float dry(vec2 p) { return clamp(max(textureLod(karte, p / (2. * karte_halb) + .5, 0.).r, trocken_ueberall), 0., 1.); }
float woge(vec2 p) { float t = welle * PI; return (sin(p.x * .42 + p.y * .20 - t) * .5 + sin(p.y * .37 - p.x * .15 + t * .5 + 1.) * .35 + sin((p.x + p.y) * .9 + t) * .10) * .16 * schwappen; }
void vertex() { vec2 p = VERTEX.xz; vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; if (hoehenfeld) { VERTEX.y = h(p); NORMAL = normalize(vec3(h(p - vec2(schritt, 0.)) - h(p + vec2(schritt, 0.)), 2. * schritt, h(p - vec2(0., schritt)) - h(p + vec2(0., schritt)))); }
	float na = 1. - smoothstep(.35, .9, dry(m.xz)); float w = woge(m.xz); VERTEX.y += w * na; NORMAL = normalize(NORMAL + vec3(w - woge(m.xz + vec2(.4, 0.)), 0., w - woge(m.xz + vec2(0., .4))) / .4 * na); wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); if (hoehenfeld) VERTEX.y += boden_versatz(wp.xz); }
float zaeh(vec2 p) { vec3 q = vec3(p * .10, .3 + welle * .004); float a = texture(rausch, q).r, b = texture(rausch, q * 2.3 + a * .35).r; return a * .62 + b * .30 + texture(rausch, vec3(p * .55, .8)).r * .07; }
void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp); float weit = length(VERTEX); vec3 g = normalize(wn); vec2 p = wp.xz; float t0 = dry(p); float rn = texture(rausch, vec3(p * .16, .55)).r - .5;
	// nass: dicke Wuelste, wie umgeruehrter Pudding
	float e = .34; float z0 = zaeh(p); vec2 gr = vec2(zaeh(p + vec2(e, 0.)) - zaeh(p - vec2(e, 0.)), zaeh(p + vec2(0., e)) - zaeh(p - vec2(0., e))) * .5; vec3 nn = normalize(g + vec3(-gr.x, 0., -gr.y) / e * 1.15); vec2 sl = schlieren(vec3(p, 0.) * 1.3); sl.x = mix(sl.x, z0, .5); vec3 a = moorfarbe(sl); vec3 n = nn; float rau = .13; float blank = 1.;
	// Puder: matt, hell, kleine Schollen
	float pu = smoothstep(.08, .38, t0 + rn * .22); float ri = 0.; if (pu > .001) { vec3 s = schollen(vec3(p.x, .4, p.y) * 2.6 + rn * 2.4 + (texture(rausch, vec3(p * .8, .1)).r - .5) * 1.3); ri = s.x * smoothstep(20., 8., weit) * smoothstep(.46, .60, texture(rausch, vec3(p * .22, .35)).r) * .8; vec3 pa = moor_trocken * (.92 + .10 * s.y) * mix(1., .52, ri) * (.86 + .5 * (z0 - .3)); pa = mix(pa, moorfarbe(sl) * 1.3, .22); a = mix(a, pa, pu); n = normalize(mix(nn, g + (nn - g) * .45, pu)); rau = mix(rau, .82, pu); blank = 1. - pu; }
	// Platten wachsen aus der Mitte: erst rund, zuletzt eckig bis an die Fuge
	float pl = 0.; float fuge = 0.; vec3 leucht = vec3(0.); vec2 q = p / plattenmass; if (t0 > .3) { vec4 c = platte(q); vec2 cm = c.xy * plattenmass; float tc = dry(cm); float wa = smoothstep(.46, .92, tc + (c.w - .5) * .16); float ab = length(q - c.xy); float rund = wa * .62 - ab; float d = mix(min(rund, c.z - .035), c.z - .028, smoothstep(.75, 1., wa)); float px = max(length(fwidth(q)), .0005) * .8;
		pl = smoothstep(-px, px, d) * step(.02, wa); float kante = smoothstep(.055, .0, d) * pl; vec2 ri2 = (q - c.xy) / max(ab, .05); n = normalize(mix(n, vec3(ri2.x * kante * .55, 1., ri2.y * kante * .55), pl)); fuge = (1. - pl) * smoothstep(-.09, -.0, d) * smoothstep(.2, .7, wa);
		vec3 pf = mix(moor_hell * .55, moor_trocken * .62, .18 + .5 * c.w); pf *= .86 + .3 * texture(rausch, vec3(p * .7, c.w)).r; a = mix(a * (1. - .65 * fuge), pf, pl); rau = mix(rau, .07, pl); blank = max(blank, pl);
		vec4 fa = textureLod(farben, cm / (2. * karte_halb) + .5, 0.); leucht = fa.rgb * fa.rgb * fa.a * pl * (1.15 - .55 * smoothstep(0., .6, ab)) * (1. - .45 * kante); a = mix(a, fa.rgb * fa.rgb * .45 + .02, fa.a * pl); }
	glatt_ = blank; vec3 u = umgebungslicht(wp, n); vec3 mn; float da; vec3 gl = glitzern(vec3(p.x, wp.y * .3, p.y) - vec3(v.x, 0., v.z) / max(v.y, .25) * .03 * blank, n, v, .017, mix(.85, .55, pl), u + hell * .10, mn, da); fl_n = mn; fl_a = da * mix(1., .55, pu * (1. - pl)); vec3 r = reflect(-v, n); float nv = clamp(dot(n, v), 0., 1.); float f = .045 + .955 * pow(1. - nv, 5.); vec3 b = disco(r);
	float streif = smoothstep(.47, .60, texture(rausch, r * .22 + .5).r); // zaeher Glanz auf den Wuelsten
	vec3 em = a * u * mix(.95, 1.1, pl) * (1. - .55 * ri * pu * (1. - pl)); em += gl * fl_a * .9; em += blank * (b * min(f * 1.4 + .035 + .06 * pl * (.4 + hell), .8) + (u * .55 + .035) * streif * (.10 + f)); em += moor_hell * moor_rosa * hell * .12 * (.5 + .5 * pl); em += leucht * .9; em += mix(vec3(.5, .2, .9), vec3(1., .6, .95), .5) * fuge * .10 * (1. + 2. * hell);
	ALBEDO = a; ROUGHNESS = rau; SPECULAR = .5; NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz); EMISSION = clamp(em, 0., 7.); roentgen_an(ALBEDO, EMISSION, n, v, 0., wp); }
void light() { vec3 lk = ATTENUATION * LIGHT_COLOR / PI; lk /= 1. + .20 * max(lk.r, max(lk.g, lk.b)); vec3 hv = normalize(LIGHT + VIEW + 1e-5); float nh = clamp(dot(NORMAL, hv), 0., 1.), nl = dot(NORMAL, LIGHT); DIFFUSE_LIGHT += lk * clamp((nl + .25) / 1.25, 0., 1.); vec3 fv = normalize((VIEW_MATRIX * vec4(fl_n, 0.)).xyz + 1e-5); SPECULAR_LIGHT += lk * step(0., nl) * (glatt_ * (pow(nh, 45.) * .16 + pow(nh, 220.) * .9) + fl_a * pow(clamp(dot(fv, hv), 0., 1.), 60.) * 5.); }
