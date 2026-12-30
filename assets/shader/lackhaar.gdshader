shader_type spatial;
// Rockos lackierte Stachelhaare, ihre Splitter und die grosse Tolle. Schwarzes Haar unter dickem Lack, Spitzen bunt, Farblichter der Buehne spiegeln sich.
// Zusatz je Lage (INSTANCE_CUSTOM): r = Risse 0..1, g = Glanzstreifen (0 aus, bis .9 = Lage des Streifens von Wurzel bis Spitze, .9..1 = das ganze Haar leuchtet auf), b = Spitzenfarbe (0 Pink, .33 Petrol, .66 Gelb), a = Zufall.
// Farbe je Lage (COLOR der Lage, b): Rest des Haars 0..1, darueber ist es abgebrochen (1 = ganz)
render_mode ambient_light_disabled, cull_disabled;
#include "gemeinsam.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable;
uniform int art = 0; // 0 Haar, 1 Splitter, 2 Tolle
uniform float takt : hint_range(0., 1.) = 0.; // Buehnenlicht hebt sich mit dem Schlag
uniform vec3 pink : source_color = vec3(1., .16, .47); uniform vec3 petrol : source_color = vec3(.03, .66, .70); uniform vec3 gelb : source_color = vec3(1., .72, .10); uniform vec3 schwarz : source_color = vec3(.045, .040, .062); uniform vec3 braun : source_color = vec3(.15, .115, .19);
uniform vec3 licht_pink = vec3(1.5, .34, .82); uniform vec3 licht_petrol = vec3(.20, 1.15, 1.25);
uniform float risse = 0.; uniform vec4 keime[24]; // nur Tolle
varying vec3 wp; varying vec3 wn; varying vec3 wt; varying vec4 cu; varying float rest; varying float li; varying float zu; varying float hoch; varying vec3 op;
void vertex() {
	cu = art == 2 ? vec4(risse, 0., 0., .3) : INSTANCE_CUSTOM; rest = 1.; li = COLOR.r; zu = COLOR.g; op = VERTEX; mat3 m = mat3(MODEL_MATRIX); hoch = length(m[1]);
	if (art == 2) { op = vec3(UV.x, UV.y, UV2.x); } 
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; vec3 l2 = vec3(dot(m[0], m[0]), dot(m[1], m[1]), dot(m[2], m[2])); wn = normalize(m * (NORMAL / max(l2, vec3(1e-6)))); wt = normalize(m[1]);
}
vec3 zellen(vec3 p) { // Abstand zur naechsten Zellgrenze (x), Nummer (y)
	vec3 i = floor(p), f = fract(p); float d1 = 9., d2 = 9., nr = 0.; for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int w = -1; w <= 1; w++) { vec3 g = vec3(float(x), float(y), float(w)); vec3 q = i + g; vec3 o = vec3(zufall3(q), zufall3(q + 17.3), zufall3(q + 41.7)); float d = length(g + o - f); if (d < d1) { d2 = d1; d1 = d; nr = zufall3(q + 5.1); } else if (d < d2) d2 = d; } return vec3(d2 - d1, nr, d1); }
vec3 buehne(vec3 r, float rau) { // gemaltes Spiegelbild: Pink von links, Petrol von rechts, warme Birnen oben, schmale helle Leuchten
	float k = 1. + .45 * takt; vec3 c = vec3(.055, .045, .075) + vec3(.10, .08, .13) * smoothstep(-.4, .8, r.y); float w = mix(.10, .32, rau); c += licht_pink * k * smoothstep(1. - w * 2.2, 1. - w * .4, dot(r, normalize(vec3(-.86, .30, -.40)))) * .85; c += licht_petrol * k * smoothstep(1. - w * 2.2, 1. - w * .4, dot(r, normalize(vec3(.88, .34, -.32)))) * .85; c += vec3(1.5, 1.32, 1.12) * smoothstep(.10 + rau * .2, .0, abs(r.x + .15 * r.z - .18)) * smoothstep(.15, .5, r.y) * smoothstep(.98, .7, r.y); c += vec3(.55, .44, .50) * smoothstep(.72, .95, r.y); return c; }
void fragment() {
	vec3 n = normalize(wn) * (FRONT_FACING ? 1. : -1.); vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.)).xyz); float t = art == 2 ? UV2.y : UV.y, kerbe = art == 2 ? zu : UV2.x, teil = art == 2 ? COLOR.b * 2. : UV2.y; float r = cu.r; float weit = length(VERTEX);
	vec3 fz = cu.b < .17 ? pink : cu.b < .5 ? petrol : gelb; if (art == 2) fz = mix(pink, petrol, smoothstep(-.4, .4, sin(UV.x * 1.3 + .6))); if (art == 1) t = .45 + .5 * cu.a;
	float bruchrand = 0.; if (art == 0 && COLOR.b < .999) { float k = COLOR.b + (texture(rausch, vec3(UV.x * 2., cu.a, .2)).r - .5) * .10 + .012 * sin(UV.x * 44. + cu.a * 9.); if (t > k) discard; bruchrand = smoothstep(.035, .0, k - t); }
	// Riss: von der Spitze nach unten, wie in Glas
	float ri = 0., stuf = 0., hof = 0.; if (r > .001 && art != 1) { vec3 p = art == 2 ? op * .9 : vec3(cos(UV.x * TAU), UV.y * hoch * .75, sin(UV.x * TAU)) * vec3(1.1, 1., 1.1) + cu.a * 31.; vec3 ze; if (art == 2) { float d1 = 1e9, d2 = 1e9; float nr = 0.; for (int i = 0; i < 24; i++) { float d = distance(op, keime[i].xyz); if (d < d1) { d2 = d1; d1 = d; nr = float(i); } else if (d < d2) d2 = d; } ze = vec3((d2 - d1) * .8, fract(nr * .618), 0.); } else ze = zellen(p); float bis = art == 2 ? r * 1.15 - .15 * ze.y : smoothstep(1.02 - r * 1.05, 1.10 - r * .8, t + .10 * (ze.y - .5)); float st = clamp(bis, 0., 1.); float br = mix(.004, .020, r * r) * st * (.5 + 1.1 * texture(rausch, wp * .35).r); float px = fwidth(ze.x) * .8 + .003; ri = smoothstep(br + px, br - px, ze.x) * step(.0005, br) * clamp(st * 6., 0., 1.); hof = exp(-ze.x / (.05 + .05 * r)) * st * r; stuf = (ze.y - .5) * clamp(bis, 0., 1.) * r; n = normalize(n + (vec3(zufall3(vec3(ze.y * 91.)), zufall3(vec3(ze.y * 37.)), zufall3(vec3(ze.y * 13.))) - .5) * .28 * r * clamp(bis, 0., 1.)); }
	// Haar unter dem Lack
	vec3 tq = normalize(cross(wt, n) + 1e-4); float an = art == 1 ? UV.x * 5. : art == 2 ? UV2.x + UV.x * .5 : UV.x; float faser = texture(rausch, vec3(an * 7., t * .8 + cu.a, .3)).r - .5, fein = texture(rausch, vec3(an * 22., t * 2.3, cu.a)).r - .5; float nah = smoothstep(34., 8., weit); vec3 nl = normalize(n + tq * (faser * .30 + fein * .34 * nah)); vec3 nc = normalize(n + tq * faser * .10 + (vec3(texture(rausch, wp * .16).r, texture(rausch, wp * .16 + .3).r, texture(rausch, wp * .16 + .6).r) - .5) * (art == 2 ? .05 : .22));
	float sp = smoothstep(.55, .80, t + .10 * faser + .06 * (cu.a - .5)); if (art == 2) sp = smoothstep(.86, 1.0, t + .10 * faser) * .55; vec3 a = mix(mix(schwarz, braun, .5 * kerbe + faser * .7 + fein * .5), fz * mix(.62, 1.12, kerbe + fein * .5), sp); if (art == 2) a *= .8; a = max(a, vec3(.01));
	bool bruch = teil > 1.5 && teil < 2.5; if (bruch) { ri = 0.; hof *= .4; float sch = smoothstep(.35, .65, texture(rausch, vec3(UV * .35, UV2.x * .35)).r); a = mix(fz * .50, vec3(.62, .52, .78), .22 * sch); } if (!FRONT_FACING || teil > 2.5) a = mix(a, vec3(.10, .07, .15), .5);
	float f = pow(1. - clamp(dot(nc, v), 0., 1.), 5.); vec3 u = umgebungslicht(wp, nl); float ao = mix(.45, 1., li); vec3 rf = reflect(-v, nc); vec3 b = buehne(rf, .1); vec3 b2 = buehne(reflect(-v, nl), .8); float da = dot(u, vec3(.33)); float ho = mix(.35, 1., smoothstep(nabel_boden - 1., nabel_boden + 9., wp.y));
	vec3 rand = (licht_pink * max(0., dot(n, normalize(vec3(-1., .25, -.2)))) + licht_petrol * max(0., dot(n, normalize(vec3(1., .25, -.2))))) * (.16 + .12 * takt) * ho;
	vec3 e = a * u * ao * 1.25 + a * rand * ao * 1.6 + (b * mix(.10, .75, f) + b2 * mix(.05, .18, sp)) * mix(.55, 1., ao) * ho * mix(.7, 1.1, clamp(da * 1.6, 0., 1.)); 
	// Glanzstreifen: laeuft von der Wurzel zur Spitze, mit Schweif. Ganz oben leuchtet alles auf
	float g = cu.g; if (art == 0 && g > .001) { float la = g / .9, d = la - t; float str = exp(-pow(d / .022, 2.)) + .20 * pow(smoothstep(.26, .0, d), 1.6) * step(0., d); str *= smoothstep(0., .04, g) * (1. - smoothstep(.90, .93, g)); float auf_ = smoothstep(.90, 1., g); vec3 gl = mix(vec3(1., .80, .90), fz * 1.3 + .12, .55); e += gl * str * (.9 + 1.1 * kerbe) + mix(gl, fz * 1.6 + .2, .6) * auf_ * (.32 + .75 * f + .55 * kerbe + .5 * sp); }
	e += fz * bruchrand * .8;
	e = mix(e, vec3(1., .72, .92) * (1.0 + .8 * takt) * (.7 + .6 * ho), ri * .92) + mix(licht_pink, fz * 1.4, .5) * hof * .34 * (.6 + .5 * takt); e *= 1. + stuf * .7; if (bruch) e += fz * (.10 + .30 * f) * ho; a *= 1. - .8 * ri;
	ALBEDO = a; ROUGHNESS = .2; SPECULAR = .5; NORMAL = normalize((VIEW_MATRIX * vec4(nc, 0.)).xyz); EMISSION = clamp(e, 0., 6.); roentgen_an(ALBEDO, EMISSION, n, v, 0., wp);
}
void light() { vec3 lk = ATTENUATION * LIGHT_COLOR / PI; lk /= 1. + .22 * max(lk.r, max(lk.g, lk.b)); vec3 h = normalize(LIGHT + VIEW); float nh = max(dot(NORMAL, h), 0.), nl = dot(NORMAL, LIGHT), da = smoothstep(-.05, .2, nl); DIFFUSE_LIGHT += lk * clamp((nl + .25) / 1.25, 0., 1.); SPECULAR_LIGHT += lk * da * (pow(nh, 30.) * .10 + pow(nh, 220.) * .9 + pow(nh, 1400.) * 3.); }
