shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// Brunos Gesicht vor dem Rundbild: derselbe Ausschnitt, aber weich verformt. In Ruhe ist nichts davon zu sehen.
// Alle Orte in Grad: x = Azimut (0 = Brunos Kopf), y = Höhe. Masse aus dem Rundbild abgelesen.
uniform sampler2D zimmer : filter_linear_mipmap, repeat_enable, hint_default_black;
uniform sampler2D nase_auf : filter_linear_mipmap, repeat_disable, hint_default_black; // dieselbe Kamera, aber mit geblaehter Nase und echten Nasenloechern (Blender)
const vec4 NASE_AUF = vec4(-10., 7., 20., 20.); // Ausschnitt in Grad: links, unten, Breite, Hoehe
uniform vec4 bereich = vec4(0., -15., 360., 90.);
uniform float fluegel = 0.;  // auch: Nasenloecher offen; Nasenflügel gebläht
uniform float zucken = 0.;   // Nase wandert seitlich, Grad
uniform vec2 brauen = vec2(0.); // links und rechts hochgezogen
uniform float kneifen = 0.;  // Augen zu
uniform float mund = 0.;     // offen
uniform float nacken = 0.;   // Kopf im Nacken, Grad
uniform float vor = 0.;      // Kopf schnellt vor
uniform float backen = 0.;
uniform float laecheln = 0.; // 0 schlaeft ruhig, 1 laechelt im Schlaf. Weich dazwischen: beide Bilder werden aufeinander zu verformt
uniform sampler2D laecheln_auf : filter_linear_mipmap, repeat_disable, hint_default_black; // dieselbe Kamera, laechelnder Bruno (Blender)
uniform sampler2D laecheln_fluss : filter_linear, repeat_disable, hint_default_black; // wohin jeder Punkt wandert, Rot/Gruen, 128 = bleibt, Spanne 60 Bildpunkte
const vec4 LAECHELN = vec4(3640., 1207., 911., 773.); // Ausschnitt im Rundbild in Bildpunkten: links, oben, Breite, Hoehe
const vec2 RUNDBILD = vec2(8192., 2390.);

uniform sampler2D augen_auf : filter_linear_mipmap, repeat_disable, hint_default_black; // dieselbe Kamera, Augen offen (Blender), Alpha = Augapfel
const vec4 AUGEN_AUF = vec4(-15., 11., 30., 20.); // links, unten, Breite, Hoehe in Grad
const vec2 AUGE = vec2(5.38, 21.75);
uniform float augen = 0.;     // 0 zu, 1 ganz offen. Das Oberlid gleitet hoch
uniform vec2 blick = vec2(0.); // wohin er schaut, Grad: x nach rechts, y nach oben. 0 = zu den Spielern
uniform float pupille = .5;   // Radius in Grad
uniform float unterlid = 0.;  // Unterlid hebt sich wie beim Lachen
uniform float traenen = 0.;   // feuchte Augen, ab .4 rollt links und rechts eine Traene
// Bruno lacht (Finale): eigenes Bild mit offenem Mund, hohen Wangen und zugekniffenen Augen (Blender). Alpha = Augapfel, Iris zeichnet das Spiel
uniform sampler2D lachen_auf : filter_linear_mipmap, repeat_disable, hint_default_black;
uniform sampler2D lachen_zu : filter_linear_mipmap, repeat_disable, hint_default_black; // dasselbe mit geschlossenen Augen, fuers Blinzeln
uniform sampler2D lachen_fluss : filter_linear, repeat_disable, hint_default_black; // wohin die Punkte des ruhigen Gesichts beim Lachen wandern, 128 = bleibt, Spanne 6 Grad
uniform sampler2D ruhe_matt : filter_linear_mipmap, repeat_disable, hint_default_black; // das ruhige Gesicht mit matter Haut, sobald Bruno wach ist
const vec4 LACHEN = vec4(-17., 2., 34., 32.); const vec4 LACHEN_ZU = vec4(-17., 14., 34., 16.);
uniform float lachen = 0.;   // 0..1
uniform float lachen_lid = 0.; // 1 = Augen beim Lachen zu
uniform float beben = 0.;    // Lachen schuettelt Wangen und Bart, -1..1
uniform float matt = 0.;
const vec2 LACHAUGE = vec2(5.38, 22.62); // Mitte der Iris im lachenden Gesicht
const vec2 NASE = vec2(-.27, 16.4);
const vec2 LIPPEN = vec2(.2, 9.6);

float hof(vec2 g, vec2 c, vec2 r) { vec2 d = (g - c) / r; float q = clamp(1. - dot(d, d), 0., 1.); return q * q; }
// vergrössert um c, am Rand r unverändert
vec2 blaehen(vec2 g, vec2 c, vec2 r, float k) { return g - (g - c) * hof(g, c, r) * k; }

vec3 bild(vec2 g) { vec2 u = vec2(g.x / 360. + .5, clamp((bereich.w - g.y) / (bereich.w - bereich.y), .001, .999)); vec3 c = textureLod(zimmer, u, 0.).rgb;
	if (matt > 0.) { vec2 q = (g - LACHEN.xy) / LACHEN.zw; if (all(greaterThan(q, vec2(0.))) && all(lessThan(q, vec2(1.)))) { vec2 ra = min(q, 1. - q); c = mix(c, textureLod(ruhe_matt, vec2(q.x, 1. - q.y), 0.).rgb, matt * smoothstep(0., .06, min(ra.x, ra.y))); } }
	return c * c * 4.; }
// Rundbild samt Laecheln, das schlafende Gesicht
vec3 schlaf(vec2 g) {
	vec3 c = bild(g);
	if (laecheln > 0. && matt < 1.) {
		vec2 u = vec2(g.x / 360. + .5, clamp((bereich.w - g.y) / (bereich.w - bereich.y), .001, .999)), lp = u * RUNDBILD - LAECHELN.xy, lu = lp / LAECHELN.zw;
		if (all(greaterThan(lu, vec2(0.))) && all(lessThan(lu, vec2(1.)))) {
			float l = clamp(laecheln, 0., 1.); vec2 f = (textureLod(laecheln_fluss, lu, 0.).rg * 255. - 128.) / 127. * 60.; vec2 ra = min(lu, 1. - lu) * LAECHELN.zw; float rand = smoothstep(4., 50., min(ra.x, ra.y)); f *= rand;
			vec3 c0 = textureLod(zimmer, (lp - f * l + LAECHELN.xy) / RUNDBILD, 0.).rgb, c1 = textureLod(laecheln_auf, (lp + f * (1. - l)) / LAECHELN.zw, 0.).rgb;
			c0 *= c0 * 4.; c1 *= c1 * 4.; c = mix(c, mix(c0, c1, smoothstep(.25, .75, l) * rand), 1. - matt);
		}
	}
	return c;
}
vec4 offen_bild(vec2 g) { vec2 q = (g - AUGEN_AUF.xy) / AUGEN_AUF.zw; vec4 t = textureLod(augen_auf, vec2(q.x, 1. - q.y), 0.); t.rgb *= t.rgb * 4.; return t; }
float rausch1(float x) { float i = floor(x), f = fract(x); f = f * f * (3. - 2. * f); return mix(fract(sin(i * 91.7) * 4375.5), fract(sin((i + 1.) * 91.7) * 4375.5), f); }
// Ein Auge: s = -1 links, 1 rechts. c = Farbe des schlafenden Gesichts an dieser Stelle
vec3 auge_malen(vec2 g, float s, vec3 c) {
	vec2 m = vec2(AUGE.x * s, AUGE.y); float maske = 1. - smoothstep(.60, 1., length((g - m - vec2(0., .5)) / vec2(5.3, 4.6))); if (maske <= 0.) return c;
	float t = (g.x - m.x) * s, k = clamp(t, -2.77, 2.77), k2 = k * k;
	float yo = 23.63 - .0167 * k - .1527 * k2 - .0130 * k2 * k - .0124 * k2 * k2, yu = 20.25 - .0745 * k + .0615 * k2 - .0210 * k2 * k + .0116 * k2 * k2; // Raender der ganz offenen Lider
	float a = clamp(augen, 0., 1.), hub = unterlid * .95 * (1. - .09 * k2), kante = mix(yu, yo, a), unten = min(yu + hub, kante), x_in = 1. - smoothstep(2.45, 3.1, abs(t));
	vec4 o = offen_bild(g); vec3 voll = o.rgb;
	// Unterlid: Wangenhaut von unten nachschieben
	float tief = clamp((unten - g.y) / 3.2, 0., 1.); vec3 wange = offen_bild(vec2(g.x, g.y - (unten - yu) * (1. - tief) * (1. - tief))).rgb;
	// Augapfel mit Iris
	vec3 weiss = o.a > .5 ? o.rgb : offen_bild(vec2(m.x + clamp(t, -2.2, 2.2) * s, clamp(g.y, yu + .35, yo - .35))).rgb; float hell = dot(weiss, vec3(.35, .45, .2));
	vec2 d = g - (m + vec2(-.10 * s, -.12) + blick); d.x *= 1. + .012 * blick.x * blick.x; d.y *= 1. + .02 * blick.y * blick.y; float r = length(d), w = atan(d.y, d.x), ri = 1.42; float pu = clamp(pupille, .25, .9);
	float faser = rausch1(w * 21. + 3. * s) * .5 + rausch1(w * 47. + 40. + r * 2.) * .5, kr = smoothstep(pu, ri, r);
	vec3 iris = mix(vec3(.52, .40, .17), mix(vec3(.27, .35, .20), vec3(.50, .56, .36), faser), smoothstep(.0, .38, kr + (faser - .5) * .22)); iris *= mix(1.15, .82, kr) * (.80 + .35 * faser); iris *= 1. - .72 * smoothstep(ri - .30, ri - .02, r); iris *= .72 + .55 * smoothstep(ri, -ri, d.y); // unten faengt sie Licht
	iris = mix(iris, vec3(.012, .010, .012), 1. - smoothstep(pu - .06, pu + .05, r));
	vec3 rosa = mix(vec3(1.), vec3(1.02, .80, .74), smoothstep(1.7, 2.8, abs(t)) * .7 + traenen * .22); vec3 ball = weiss * rosa * 1.10; ball = mix(ball, iris * (hell * 1.9 + .05), 1. - smoothstep(ri - .05, ri + .07, r));
	ball *= mix(.42, 1., smoothstep(-.05, .95, kante - g.y)) * mix(.80, 1., smoothstep(0., .35, g.y - unten)); // Schatten der Lider
	vec2 f = (g - (m + vec2(-.62, .66) + blick * .55)) ; f = vec2(f.x * cos(.12) + f.y * sin(.12), f.y * cos(.12) - f.x * sin(.12)); f.x *= 1. + .18 * f.y; vec2 q = abs(f) - vec2(.40, .47); float fenster = 1. - smoothstep(-.05, .05, length(max(q, 0.)) + min(max(q.x, q.y), 0.) - .05); fenster *= smoothstep(.025, .06, abs(f.x)) * smoothstep(.025, .06, abs(f.y + .08)); // Fensterkreuz spiegelt sich
	ball += vec3(1.9, 1.62, 1.25) * fenster * smoothstep(.0, .25, kante - g.y); ball += vec3(.42, .36, .30) * (1. - smoothstep(.10, .42, length((g - (m + vec2(.62, -.72) + blick * .55)) * vec2(1., 1.35))));
	float nass = g.y - unten; ball += vec3(1., .86, .68) * hell * (.5 + .8 * traenen) * smoothstep(.03, .09, nass) * (1. - smoothstep(.12, .20 + .22 * traenen, nass)) * (.55 + .45 * sin(t * 3.1 + 1.)); // feuchter Rand
	// Oberlid: die Haut des geschlossenen Lids wird zur Lidfalte hinaufgeschoben, ihre Wimpern haengen darunter
	float falte = yo + 1.9, yz = g.y > kante ? yu + (g.y - kante) / max(falte - kante, .01) * (falte - yu) : yu - (kante - g.y); vec3 lid = g.y < falte ? bild(vec2(g.x, yz)) : c; float dunkel = smoothstep(.05, .22, dot(bild(vec2(g.x, yz)), vec3(.33)));
	float ist_ball = smoothstep(-.035, .035, kante - g.y) * smoothstep(-.035, .035, g.y - unten) * step(abs(t), 2.95); float fertig = smoothstep(.42, .66, a); float dach = yo + 4.; voll = offen_bild(vec2(g.x, g.y > kante ? mix(yo, dach, clamp((g.y - kante) / (dach - kante), 0., 1.)) + max(g.y - dach, 0.) : g.y)).rgb;
	vec3 zu = mix(c, lid, x_in * step(yu, g.y)); vec3 oben = mix(zu, voll, max(fertig, (1. - x_in) * a)); vec3 unter = mix(c, wange, smoothstep(0., .5, a)); vec3 haut = mix(unter, oben, smoothstep(-.04, .04, g.y - max(unten, mix(yu, kante, .5))));
	float wi = g.y < kante && kante - g.y < 1.3 ? mix(dunkel, 1., max(fertig, smoothstep(.8, 1.3, kante - g.y))) : 1.; vec3 aus = mix(haut, ball * mix(.25, 1., wi), ist_ball);
	// Traene
	if (traenen > .4) { float z = fract(TIME * .16 + .30 + (s > 0. ? .37 : 0.)); float lauf = z * z * 6.4, gr = .62 * smoothstep(0., .12, z) * (1. - smoothstep(.82, 1., z)); vec2 ort = vec2(m.x + (1.35 + .55 * sin(lauf * .55)) * s, unten - .12 - lauf), e = (g - ort) / max(gr, .01); e.y *= e.y > 0. ? .62 : 1.; float tr = length(e); float bahn = (1. - smoothstep(.05, .16, abs(g.x - (m.x + (1.35 + .55 * sin((unten - .12 - g.y) * .55)) * s)))) * step(ort.y, g.y) * step(g.y, unten); aus += aus * bahn * .75 * (traenen - .4); float drin = 1. - smoothstep(.85, 1., tr); vec3 trf = offen_bild(g - e * gr * 1.3).rgb * mix(.80, 1.75, smoothstep(.6, -.9, e.y)); trf += vec3(1.8, 1.6, 1.3) * (1. - smoothstep(.12, .24, length(e - vec2(-.30, .34)))); aus = mix(aus, trf, drin * smoothstep(.4, .6, traenen)); }
	return mix(c, aus, maske * smoothstep(0., .04, a));
}

vec3 slachen_alt(vec2 g) { vec3 c = schlaf(g); return augen > 0. ? auge_malen(g, g.x < 0. ? -1. : 1., c) : c; }
// Iris samt Pupille und Fenster, das sich spiegelt. d = Abstand zur Mitte in Grad, hell = Licht auf dem Augapfel
vec3 lachauge(vec2 g, float s, vec3 weiss) {
	float hell = dot(weiss, vec3(.35, .45, .2)); vec2 m = vec2(LACHAUGE.x * s, LACHAUGE.y) + blick * .8, d = g - m; float r = length(d), w = atan(d.y, d.x), ri = 1.40, pu = clamp(pupille, .3, .8), kr = smoothstep(pu, ri, r), faser = rausch1(w * 21. + 3. * s) * .5 + rausch1(w * 47. + 40. + r * 2.) * .5;
	vec3 iris = mix(vec3(.52, .40, .17), mix(vec3(.27, .35, .20), vec3(.50, .56, .36), faser), smoothstep(.0, .38, kr + (faser - .5) * .22)); iris *= (.86 + .35 * faser) * (1. - .70 * smoothstep(ri - .28, ri - .02, r)) * (.80 + .60 * smoothstep(ri * .6, -ri, d.y)); iris = mix(iris, vec3(.012, .010, .012), 1. - smoothstep(pu - .06, pu + .05, r));
	vec3 b = mix(weiss * mix(vec3(1.12), vec3(1.16, .92, .88), traenen * .6), iris * (hell * 2.0 + .06), 1. - smoothstep(ri - .05, ri + .07, r));
	vec2 f = d - vec2(-.44, .44); f.x += .10 * f.y; vec2 q = abs(f) - vec2(.27, .30); float fe = 1. - smoothstep(-.05, .05, length(max(q, 0.)) + min(max(q.x, q.y), 0.) - .05); fe *= smoothstep(.02, .05, abs(f.x)) * smoothstep(.02, .05, abs(f.y)); b += vec3(2.0, 1.75, 1.40) * fe; b += vec3(.70, .62, .54) * (1. - smoothstep(.10, .26, length((d - vec2(.52, -.10)) * vec2(1., 1.2))));
	// nasse Augen: mehr Glanzpunkte, die zittern, und ein Traenensee auf dem Unterlid
	if (traenen > 0.) { float zi = .05 * sin(TIME * 9. + s); b += vec3(1.7, 1.65, 1.6) * traenen * (1. - smoothstep(.07, .15, length(d - vec2(.80 + zi, .36)))) + vec3(1.3, 1.25, 1.2) * traenen * (1. - smoothstep(.05, .13, length(d - vec2(-1.30, -.02 + zi)))); }
	return b; }
vec3 lachbild(vec2 g) { vec2 q = (g - LACHEN.xy) / LACHEN.zw; vec4 t = textureLod(lachen_auf, vec2(q.x, 1. - q.y), 0.); t.rgb *= t.rgb * 4.; vec3 c = t.rgb; float s_ = g.x < 0. ? -1. : 1.; if (t.a > .01) c = mix(c, lachauge(g, s_, t.rgb), t.a);
	// Oberlid gleitet herunter: oberhalb seiner Kante steht das Bild mit den geschlossenen Augen, um denselben Weg hochgeschoben, der Wimpernkranz sitzt also immer an der Kante
	if (lachen_lid > 0.) { float x = g.x * s_ - 5.3, ll = clamp(lachen_lid, 0., 1.); float ma = 1. - smoothstep(.62, 1., length((g - vec2(LACHAUGE.x * s_, LACHAUGE.y + .4)) / vec2(5.4, 4.6))); if (ma > 0.) { float zuk = 21.95 - .125 * x * x, offen = max(23.85 - .32 * x * x, zuk), k = mix(offen, zuk, ll), weg = k - zuk; float d = g.y - k; vec2 h = vec2(g.x, g.y - weg * (1. - smoothstep(.0, 2.6, d))); vec2 u = (h - LACHEN_ZU.xy) / LACHEN_ZU.zw; vec3 z = textureLod(lachen_zu, vec2(u.x, 1. - u.y), 0.).rgb; float unten = mix(-.75, -1.1, ll); float kante = max(smoothstep(unten - .25, unten + .25, d), smoothstep(.85, 1., ll)); c = mix(c, z * z * 4., ma * kante * smoothstep(0., .12, ll)); } }
	return c; }
// Bahn einer Traene, l = Weg in Grad nach unten. 0 = aussen ueber die Wange in den Backenbart, 1 = innen an der Nase entlang in den Schnurrbart
float traenenweg(int k) { return k == 0 ? 6.0 : 5.0; }
vec2 traenenbahn(float s, int k, float l) { float t = clamp(l / traenenweg(k), 0., 1.2); float x = k == 0 ? 7.35 + 1.5 * smoothstep(0., .45, t) + 2.5 * t * t : 3.75 - .35 * sin(t * 3.0) + 2.0 * t * t; return vec2((x + .06 * sin(l * 2.1 + float(k) * 2. + s)) * s, (k == 0 ? 21.95 : 21.75) - l); }
vec3 freudentraenen(vec2 g, vec3 c) {
	float s = g.x < 0. ? -1. : 1.; float st = smoothstep(.25, .8, traenen); vec3 licht = vec3(2.3, 2.2, 2.05);
	// Traenensee: eine dicke, glaenzende Woelbung auf dem Unterlid
	{ float x = (g.x * s - LACHAUGE.x), y = g.y - (LACHAUGE.y - .42 - .085 * x * x + .05 * sin(TIME * 5. + x * 2.)); float h = .36 * st * (1. - lachen_lid) * (1. - smoothstep(1.5, 2.35, abs(x))); float d = abs(y) - h; float drin = 1. - smoothstep(-.05, .04, d); if (h > .02 && drin > 0.) { float n = y / max(h, .01); vec3 w = lachbild(vec2(g.x + x * .02, g.y - y * .22)) * mix(.95, 1.30, smoothstep(.4, -.9, n)) + vec3(.035, .034, .032) * smoothstep(.5, -.6, n); w += licht * .75 * (1. - smoothstep(.05, .30, length(vec2((x + .75) * .55, n - .30)))) + licht * .35 * (1. - smoothstep(.03, .20, length(vec2((x - 1.0) * .6, n - .15)))) + vec3(.13, .125, .115) * smoothstep(-.2, -.9, n); c = mix(c, w, drin); } }
	for (int k = 0; k < 2; k++) {
		// feuchte Spur: weich, etwas satter und dunkler als trockene Haut, nur ein Hauch Glanz auf der Fensterseite
		float ende = traenenweg(k), l = traenenbahn(s, k, 0.).y - g.y; if (l < -1.8 || l > ende + 1.6) continue; vec2 b = traenenbahn(s, k, l), b2 = traenenbahn(s, k, l + .1); float sch = length(b2 - b) / .1; float q = (g.x - b.x) / sch; float br = (k == 0 ? .52 : .34) * (.75 + .35 * rausch1(l * 1.3 + 9. * float(k) + s * 3.)); float sp = st * (1. - smoothstep(.35, 1.25, abs(q) / br)) * smoothstep(-.2, .7, l) * (1. - smoothstep(ende - 1.3, ende + .2, l));
		if (sp > 0.) { float hell = dot(c, vec3(.35, .45, .2)); c *= mix(vec3(1.), vec3(.90, .89, .90), sp); c += vec3(1., .97, .94) * hell * .20 * sp * smoothstep(.9, .1, abs(q / br + .30)) * (.35 + .65 * rausch1(l * 2.4 + 4. * float(k) + s)); }
		// Tropfen: aussen ein grosser und ein kleiner hinterher, innen ein mittlerer. Er sammelt sich am Lid, rollt los und versickert im Bart
		for (int j = 0; j < 2 - k; j++) { float z = fract(TIME * (k == 0 ? .19 : .155) + .56 * float(j) + .37 * float(k) + (s > 0. ? .29 : 0.)); float gr0 = k == 1 ? .50 : j == 0 ? .78 : .36; float lauf = z < .24 ? .10 : .10 + pow((z - .24) / .76, 1.6) * (ende + .3); float nah = smoothstep(ende - 1.5, ende, lauf); float gr = gr0 * smoothstep(0., .22, z) * (1. - .55 * nah) * st; if (gr < .13) continue;
			vec2 o = traenenbahn(s, k, lauf), ri = normalize(traenenbahn(s, k, lauf + .15) - traenenbahn(s, k, lauf - .15)); vec2 e0 = (g - o) / gr; vec2 e = vec2(dot(e0, vec2(-ri.y, ri.x)), -dot(e0, ri)); // e.y zeigt gegen die Laufrichtung
			float schatten = (1. - smoothstep(.55, 1.35, length((e0 - vec2(.16, -.22)) * vec2(1., .92)))) * (1. - nah); float zug = 1. + .75 * smoothstep(.24, .5, z); if (e.y > 0.) { e.y /= zug; e.x *= 1. + .50 * e.y * e.y * (zug - 1.); } float d = length(e); if (d > 1. && schatten <= 0.) continue;
			c *= 1. - .24 * schatten * step(1., d + .12) ; if (d >= 1.) continue; float ho = sqrt(max(0., 1. - d * d)); vec2 er = e.x * vec2(-ri.y, ri.x) - e.y * ri; vec3 n = normalize(vec3(er * 1.05, ho + .12)); float drin = (1. - smoothstep(.86, 1., d)) * (1. - nah * nah);
			vec3 w = lachbild(g - er * gr * (.55 * d * d + .10)); float gegen = dot(er, normalize(vec2(.62, -.78))); w *= mix(.80, 1.34, smoothstep(-.75, .85, gegen)) * mix(1., .90, smoothstep(.75, 1., d)); float hl = dot(w, vec3(.35, .45, .2)); w = mix(w, vec3(hl) * vec3(1.06, 1., .97), .22); w += licht * .16 * smoothstep(.35, .95, gegen) * smoothstep(.45, .8, d) * (1. - smoothstep(.86, 1., d));
			vec3 h_ = normalize(normalize(vec3(-.62, .58, .62)) + vec3(0., 0., 1.)); w += licht * (.85 * smoothstep(.975, .994, dot(n, h_)) + .10 * pow(max(dot(n, h_), 0.), 14.)); w += vec3(.16, .16, .17) * pow(1. - ho, 3.) * smoothstep(.2, -.8, gegen);
			c = mix(c, w, drin); }
	}
	return c; }

void fragment() {
	vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.)).xyz - CAMERA_POSITION_WORLD; w = normalize(w);
	vec2 g = vec2(atan(w.x, -w.z), asin(clamp(w.y, -1., 1.))) * 180. / PI; vec2 ziel = g;
	// Brusthaar davor bleibt stehen, der Kopf dahinter bewegt sich
	float kopf = (1. - smoothstep(.62, 1.45, length((g - vec2(0., 17.)) / vec2(19., 17.)))) * smoothstep(3.4, 7.5, g.y);
	g = mix(g, (g - vec2(0., 6.)) / (1. + vor * .34) + vec2(0., 6.), kopf);
	g.y -= nacken * kopf * smoothstep(3.6, 17., g.y); // Bart dehnt sich, die Brust bleibt
	g.y = mix(g.y, 13. + (g.y - 13.) * (1. + nacken * .035), kopf * smoothstep(13., 24., g.y)); // Stirn wird kürzer
	vec2 vorher = g;
	// Mund: ein Loch schiebt Lippen und Bart zur Seite
	vec2 offen = vec2(2.6, 3.9) * mund; vec2 md = g - LIPPEN + vec2(0., .5 * mund); float innen = 0.; float tiefe = 0.;
	if (mund > .01) {
		vec2 ra = vec2(8.5, 8.); float r = length(md / ra), loch = length(md / max(offen, vec2(.01)));
		float h = length(normalize(md + 1e-5) * offen / ra) ; // Lochrand in Einheiten von ra (genähert)
		h = min(h, .62); innen = 1. - smoothstep(.90, 1.04, loch); tiefe = clamp(1. - loch, 0., 1.);
		if (r < 1. && loch > .9) g = LIPPEN - vec2(0., .5 * mund * smoothstep(.55, 1., r)) + md * mix((r - h) / max(1. - h, .05) / max(r, 1e-4), 1., smoothstep(.75, 1., r));
	}
	g.x -= zucken * hof(g, NASE, vec2(6.5, 6.)); g.y += abs(zucken) * .35 * hof(g, NASE + vec2(0., 2.), vec2(6., 6.));
	g = blaehen(g, NASE + vec2(-3.1, .2), vec2(3.6, 3.), fluegel * .42); g = blaehen(g, NASE + vec2(3.1, 0.), vec2(3.6, 3.), fluegel * .42);
	g = blaehen(g, NASE, vec2(6.5, 5.2), fluegel * .16);
	g = blaehen(g, vec2(-9.5, 14.5), vec2(5.5, 5.5), backen * .4); g = blaehen(g, vec2(9.5, 14.5), vec2(5.5, 5.5), backen * .4);
	for (int k = 0; k < 2; k++) {
		float s = k == 0 ? -1. : 1.; vec2 auge = vec2(6.2 * s, 20.6);
		g.y += (g.y - auge.y) * hof(g, auge, vec2(5.2, 3.6)) * kneifen * .9;   // zusammengestaucht
		g.y -= brauen[k] * 2.6 * hof(g, vec2(5.4 * s, 26.2), vec2(6., 4.6)) * mix(1., smoothstep(23.4, 27.4, g.y), clamp(augen * 1.5, 0., 1.));
		g.y += kneifen * 1.7 * hof(g, vec2(4.4 * s, 25.4), vec2(5.6, 4.2));
	}
	vec3 c = schlaf(g);
	if (augen > 0. && lachen < 1.) c = auge_malen(g, g.x < 0. ? -1. : 1., c);
	// Nasenloecher gehen auf: weich in das Bild mit den echten Vertiefungen ueberblenden, erst die Loecher, dann die ganze Nase
	float auf = clamp((fluegel - .12) / .55, 0., 1.);
	if (auf > 0.) {
		vec2 nu = (g - NASE_AUF.xy) / NASE_AUF.zw; nu.y = 1. - nu.y;
		float maske = smoothstep(1., .72, length((g - NASE - vec2(0., -.3)) / vec2(6.4, 5.6)));
		vec3 n = texture(nase_auf, nu).rgb; n = n * n * 4.;
		float loch = smoothstep(1., .55, length((vec2(abs(g.x - NASE.x), g.y - NASE.y) - vec2(2.35, -1.35)) / vec2(2.2, 1.75))); n *= mix(1., mix(.22, 1., smoothstep(.10, .42, n.r)), loch); // tief drinnen dunkler
		c = mix(c, n, maske * smoothstep(0., 1., auf));
	}
	if (innen > 0.) {
		float zunge = smoothstep(.15, .9, hof(md, vec2(0., -offen.y * .75), vec2(offen.x * .85, offen.y * .75)));
		vec3 rachen = mix(vec3(.085, .016, .010), vec3(.006, .001, .001), smoothstep(.0, .55, tiefe));
		rachen = mix(rachen, vec3(.30, .058, .040) * (.55 + .45 * smoothstep(-offen.y, 0., md.y)), zunge * .9);
		float bogen = offen.y * (.60 + .16 * pow(abs(md.x) / max(offen.x, .01), 2.)); float zahn = smoothstep(bogen - .10, bogen + .10, md.y) * (1. - .45 * smoothstep(.10, .0, abs(fract(md.x / .95 + .5) - .5) * .95));
		rachen = mix(rachen, vec3(.30, .25, .17) * (.35 + .65 * smoothstep(offen.y, offen.y * .55, md.y)) * (1. - .5 * abs(md.x) / max(offen.x, .01)), zahn);
		c = mix(c, rachen, innen);
	}
	if (lachen > 0.) { // beide Gesichter werden aufeinander zu verformt, das lachende bebt
		vec2 h = ziel; h.y -= beben * .16 * smoothstep(23., 8., h.y) * kopf; h = blaehen(h, vec2(-9., 17.), vec2(6., 5.), beben * .03); h = blaehen(h, vec2(9., 17.), vec2(6., 5.), beben * .03);
		for (int k = 0; k < 2; k++) h.y -= brauen[k] * 1.5 * hof(h, vec2((k == 0 ? -3.6 : 3.6), 27.0), vec2(4.6, 3.6)); // Brauen innen hoch: geruehrt
		for (int k = 0; k < 2; k++) { vec2 au = vec2(LACHAUGE.x * (k == 0 ? -1. : 1.), LACHAUGE.y - .15); h.y += (h.y - au.y) * hof(h, au, vec2(4.6, 3.0)) * kneifen; }
		vec2 q = (h - LACHEN.xy) / LACHEN.zw; if (all(greaterThan(q, vec2(0.))) && all(lessThan(q, vec2(1.)))) {
			vec2 ra = min(q, 1. - q); float rand = smoothstep(0., .07, min(ra.x, ra.y)); float l = clamp(lachen, 0., 1.), ls = l * l * (3. - 2. * l); vec2 f = (textureLod(lachen_fluss, vec2(q.x, 1. - q.y), 0.).rg * 255. - 128.) / 127. * 6. * rand;
			vec3 n = lachbild(h + f * (1. - ls)); if (l < 1.) { vec3 alt = slachen_alt(h - f * ls); float oben_ = smoothstep(12.5, 16.5, h.y); n = mix(alt, n, mix(smoothstep(.10, .34, l), smoothstep(.40, .60, l), oben_)); /* der Mund wechselt, solange er fast zu ist, die Augen wechseln hinter dem Blinzeln */ } if (traenen > .25) n = freudentraenen(h, n); c = mix(c, n, rand); }
	}
	ALBEDO = c;
}
