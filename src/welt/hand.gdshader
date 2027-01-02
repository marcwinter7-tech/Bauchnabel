shader_type spatial;
// Ableger von assets/shader/haut.gdshader, gebildet von werkzeuge/ableger.py
// Riesenhaut: eingerechnetes Umgebungslicht in den Eckpunkten (sqrt(x/4), Alpha = Tiefe im Nabel), Sonne in Echtzeit, Rotschein am Schattenrand
render_mode ambient_light_disabled;
#include "res://assets/shader/gemeinsam.gdshaderinc"
#include "res://assets/shader/glatthaut.gdshaderinc"
uniform sampler2D fein : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D daten : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler3D rausch : filter_linear_mipmap, repeat_enable;
uniform vec3 dunkel : source_color; uniform vec3 mitte : source_color; uniform vec3 hell : source_color; uniform vec3 tief : source_color; uniform vec3 fleck : source_color; uniform vec3 ader : source_color;
uniform float kachel = 4.4; uniform float furchen = .30; uniform float flecken = .5; uniform float struktur = .75; uniform float glanz = 1.; uniform float licht = 1.; uniform bool wand = false; uniform bool objekt = false; uniform vec3 nabel_wand = vec3(1.); uniform vec3 nabel_wandton = vec3(1.); uniform vec3 wandrest = vec3(0.); /* ab Schicht 12: Restlicht, damit die Falten auch weit weg von der Lampe zu ahnen sind */ uniform float rotstreu = 1.; /* wie rot die Haut weit weg von der Lampe wird */ uniform float abdruecke = 0.; uniform float lichtflecken = 0.; uniform float salzreif = 0.; uniform float urfilz = 0.; uniform float reif_licht = 1.; /* Schicht 9: Salz blueht auf der Wand */ uniform vec3 fleckfarbe : source_color = vec3(1., .80, .42); // ab Schicht 6: Muenzen haben sich eingedrueckt, das Gold wirft wandernde Flecken
uniform sampler2D fell_maske : filter_linear, repeat_disable, hint_default_black; global uniform vec4 haar_mitte;
varying float fv; varying vec3 w; varying vec3 wo; varying float nassglanz; varying vec4 vc; varying vec3 wn; varying float glatt_; varying float salz_;
#ifdef ROCKO
// Rockos Haut: glatt wie nach der Rasur, etwas dunkler, feiner Glitzer in den Falten, drei Taetowierungen. Look.riese_setzen("rocko") schaltet um
uniform sampler2D tattoos : filter_linear_mipmap_anisotropic, repeat_disable; uniform vec4 tattoo_ort[3]; // x, z der Mitte, Breite in m, Drehung
uniform float takt : hint_range(0., 1.) = 0.; uniform vec3 buehne_links = vec3(.62, .13, .36); uniform vec3 buehne_rechts = vec3(.07, .40, .46); uniform vec3 buehne_oben = vec3(1.04, .84, .74); uniform float glitzer = 1.;
vec3 rocko_licht(vec3 alt, vec3 n) { float l = dot(alt, vec3(.3, .45, .25)); float k = 1. + .35 * takt; return l * (buehne_oben * (.62 + .30 * n.y) + (buehne_links * (.25 + max(0., dot(n, normalize(vec3(-.85, .45, -.25))))) + buehne_rechts * (.25 + max(0., dot(n, normalize(vec3(.85, .45, -.25)))))) * k); }
vec4 tinte(vec2 p, vec2 dx, vec2 dy) { vec4 e = vec4(0.); for (int i = 0; i < 3; i++) { vec2 q = p - tattoo_ort[i].xy; float g = tattoo_ort[i].z, c = cos(tattoo_ort[i].w), s = sin(tattoo_ort[i].w); mat2 m = mat2(vec2(c, -s), vec2(s, c)); q = m * q / g; if (max(abs(q.x), abs(q.y)) > .5) continue; vec2 sk = vec2(1. / 3., 1.); vec2 uv = vec2((clamp(q.x, -.498, .498) + .5 + float(i)) / 3., q.y + .5); vec4 t = textureGrad(tattoos, uv, m * dx / g * sk, m * dy / g * sk); if (t.a > e.a) e = t; } return e; }
// Glitzerstaub: kleine Plaettchen, jedes blitzt nur unter seinem Winkel auf
float glitzern(vec3 p, vec3 n, vec3 v, float gr) { vec3 i = floor(p / gr); vec3 f = fract(p / gr) - .5; float z = zufall3(i), z2 = zufall3(i + 7.7); f -= (vec3(z, z2, zufall3(i + 3.1)) - .5) * .5; float d = length(f - n * dot(f, n)); vec3 k = normalize(n + (vec3(z2, zufall3(i + 1.9), z) - .5) * 1.3); float b = pow(max(dot(k, normalize(v + vec3(-.35, .75, -.35))), 0.), 40.); return smoothstep(.20, .05, d) * step(.55, z2) * (.06 + b); }
#endif
float fbm(vec3 p) { return texture(rausch, p).r * .55 + texture(rausch, p * 2.07 + .3).r * .27 + texture(rausch, p * 4.3 + .7).r * .18; }
// >>> Bewegung
// Gelenke der Hand. Die Zahlen gehoeren zu werkzeuge/hand.py (bauchnabel-quellen) und zu src/welt/hand.gd.
// UV = Anteil am Grundgelenk von Zeige- und Mittelfinger, UV2 = Ring- und kleiner Finger, Daumen
uniform vec3 beuge = vec3(0.);    // Zeigefinger: Grundgelenk, Mittelgelenk, Endgelenk
uniform vec4 rest = vec4(0.);     // Mittelfinger, Ringfinger, Daumen, Handgelenk
uniform vec4 grund = vec4(0., 1., 0., -1000.); // Boden unter der Kuppe im Raum der Hand: Richtung und Hoehe
uniform float sprossen = .17; // je groesser, desto feiner die Sommersprossen
uniform vec3 schein_tief = vec3(.20, .145, .125); uniform vec3 schein_oben = vec3(.50, .335, .275); // Widerschein der Umgebung, bei Rocko das Buehnenlicht
void drehe(inout vec3 p, inout vec3 n, vec3 m, vec3 a, float wi) { float c = cos(wi), s = sin(wi); vec3 q = p - m; p = m + q * c + cross(a, q) * s + a * dot(a, q) * (1. - c); n = n * c + cross(a, n) * s + a * dot(a, n) * (1. - c); }
void vertex() {
	wo = VERTEX; vc = COLOR; vec3 p = VERTEX, n = NORMAL; float y = p.y;
	if (UV.x > .001) {
		float e = 1. - smoothstep(7.2, 11.4, y), m = 1. - smoothstep(15.6, 20.8, y); vec3 x = vec3(-1., 0., 0.);
		float innen = max(p.z, 0.) * .10; p.z += innen * beuge.z * 4. * e * (1. - e) + innen * beuge.y * 4. * m * (1. - m); // die Beugeseite quillt etwas auf
		drehe(p, n, vec3(0., 9.3, 0.), x, beuge.z * e); drehe(p, n, vec3(0., 18.2, .2), x, beuge.y * m); drehe(p, n, vec3(0., 31., -.2), x, beuge.x * UV.x);
	}
	if (UV.y > .001) drehe(p, n, vec3(7.7, 32.6, -1.), vec3(-1., 0., 0.), rest.x * UV.y);
	if (UV2.x > .001) drehe(p, n, vec3(18., 30.6, 0.), vec3(-1., 0., 0.), rest.y * UV2.x);
	if (UV2.y > .001) drehe(p, n, vec3(-1.5, 60., 2.6), normalize(vec3(-.5, .3, .8)), rest.z * UV2.y);
	if (y > 56.) drehe(p, n, vec3(8.2, 67., .6), vec3(-1., 0., 0.), rest.w * smoothstep(57., 79., y));
	if (y < 9.) { // die Fingerbeere gibt nach: unten flach, an der Seite breiter
		float h = dot(p, grund.xyz) - grund.w; float tief_ = .5 * (sqrt(h * h + .35) - h); tief_ = min(tief_, 1.5) * smoothstep(9., 5., y); vec3 quer = n - grund.xyz * dot(n, grund.xyz); p += grund.xyz * tief_ + quer * tief_ * .3;
	}
	VERTEX = p; NORMAL = n; w = (MODEL_MATRIX * vec4(p, 1.)).xyz; { vec3 q_ = MODEL_NORMAL_MATRIX * n; float l_ = length(q_); wn = l_ > 1e-4 ? q_ / l_ : vec3(0., 1., 0.); }
}
// <<< Bewegung
void fragment() {
	glatt_ = 0.; salz_ = 0.; nassglanz = 0.; fv = 0.; // light() liest sie immer: ohne Anfangswert macht eine echte Grafikkarte daraus NaN, die ganze Haut wird schwarz mit weissem Hof (Marcs Radeon)
	float ln_ = length(wn); vec3 N = ln_ > 1e-4 ? wn / ln_ : vec3(0., 1., 0.); vec3 bl = pow(abs(N) + 1e-5, vec3(5.)); bl /= max(bl.x + bl.y + bl.z, 1e-5); float d = length(VERTEX);
	vec3 kn = vec3(0.); vec3 dt = vec3(0.); float gew = 1.;
	for (int i = 0; i < 2; i++) { // zwei Groessen gegen sichtbare Wiederholung
		float k = i == 0 ? 1. / kachel : 1. / (kachel * 4.37); float st = i == 0 ? 1. : .26; mat2 r = i == 0 ? mat2(1.) : mat2(vec2(.8, .6), vec2(-.6, .8));
		vec2 ux = r * wo.zy * k, uy = r * wo.xz * k, uz = r * wo.xy * k; mat2 ri = transpose(r);
		vec2 nx = ri * (texture(fein, ux).xy * 2. - 1.), ny = ri * (texture(fein, uy).xy * 2. - 1.), nz = ri * (texture(fein, uz).xy * 2. - 1.); nx.y *= -1.; ny.y *= -1.; nz.y *= -1.;
		kn += (vec3(0., -nx.y, nx.x) * bl.x + vec3(ny.x, 0., -ny.y) * bl.y * vec3(1., 1., -1.) + vec3(nz.x, -nz.y, 0.) * bl.z) * st;
		vec3 da = texture(daten, ux).rgb * bl.x + texture(daten, uy).rgb * bl.y + texture(daten, uz).rgb * bl.z; dt += da * (i == 0 ? .82 : .18); }
	float n = fbm(wo * .010), n2 = texture(rausch, wo * .031 + .4).r, t = vc.a;
	vec3 a = mix(dunkel, mitte, smoothstep(.34, .50, n)); a = mix(a, hell, smoothstep(.50, .66, n)); a = mix(a, tief, t * .85);
	{ float r1 = texture(rausch, wo * .055 + .13).r, r2 = texture(rausch, wo * .13 + .61).r; a *= mix(vec3(1.), vec3(1.07, .86, .82), smoothstep(.50, .68, r1) * flecken); a *= mix(vec3(1.), vec3(1.05, 1.06, 1.02), smoothstep(.52, .70, r2) * flecken); } // gut durchblutete und blasse Stellen
	a = mix(a, ader, .16 * smoothstep(.055, .0, abs(n2 - .5)) * (1. - t)); // feine Aederchen unter der Haut
	a = mix(a, fleck, .30 * smoothstep(.70, .75, texture(rausch, wo * sprossen + .2).r + .05 * dt.r)); // Sommersprossen
	a *= mix(1.05, mix(1.05, .70, furchen), dt.g * .75) * (.93 + .14 * dt.r); a.gb *= 1. - .12 * dt.g * furchen;
	vec2 fu = w.xz / 100. + .5; float fm = objekt ? 0. : all(lessThan(abs(fu - .5), vec2(.499))) ? texture(fell_maske, fu).r : 0.; { vec2 kz = mat2(vec2(.6, .8), vec2(-.8, .6)) * w.xz; float st = texture(rausch, vec3(kz.x * 1.9, .3, kz.y * .35)).r * .6 + texture(rausch, vec3(kz.x * 5.3, .7, kz.y * .8)).r * .4; fv = fm * smoothstep(.25, .6, st + fm * .25); a = mix(a, haar_mitte.rgb * .8, fv * .62); }
	if (wand && !objekt) a = mix(vec3(dot(a, vec3(.35, .45, .2))), a, nabel_wand.z) * mix(vec3(1.), vec3(.86, 1.02, 1.04), 1. - nabel_wand.z) * nabel_wand.x;
#ifdef ROCKO
	vec4 gh = vec4(0.); vec4 ti = vec4(0.);
	if (!objekt) { float gr_ = texture(rausch, w * .045 + .2).r, za = texture(rausch, w * .21 + .6).r; vec3 s_ = mix(a, hell, .30); s_ = mix(s_, hell * vec3(.98, .86, .86), .40 * smoothstep(.62, .38, gr_)) * (1. + .16 * (za - .5)); a = mix(a, s_, wand ? .5 : 1.); kn *= wand ? .75 : .20; gh = vec4(wand ? .55 : 1., 0., .62 + .38 * smoothstep(.35, .65, texture(rausch, vec3(w.x * .11, .4, w.z * .11)).r), 0.);
		if (!wand) { ti = tinte(w.xz + (vec2(texture(rausch, w * .5).r, texture(rausch, w * .5 + .4).r) - .5) * .05, dFdx(w.xz), dFdy(w.xz)); ti.a *= .97 * smoothstep(.03, .22, ti.a) * (.88 + .24 * (texture(rausch, w * 1.7).r)); vec3 fa_ = ti.rgb * ti.rgb; a = mix(a, fa_ * mix(vec3(1.), a * 1.75, .55), clamp(ti.a, 0., 1.)); } }
#else
	vec4 gh = (wand || objekt) ? vec4(0.) : glatt_haut(rausch, w, a, kn, hell, dt.g);
#endif
	if (wand && !objekt && rotstreu < 1.) a = mix(vec3(dot(a, vec3(.35, .45, .2))), a, nabel_wand.z) * nabel_wandton; // ab Schicht 12: eigener Farbton statt Hautrot
	dt.g *= 1. - .70 * gh.x; fv *= 1. - gh.x;
#ifdef ROCKO
	if (!wand) dt.g *= .35;
#endif
	vec2 sr = schlammrand(rausch, w, a, 1.); float nass = sr.x; nassglanz = sr.y;
	if (objekt && vc.g > .01) { vec2 q = vec2(wo.x, (wo.y - 3.6) * .82); q += vec2(texture(rausch, wo * .05).r, texture(rausch, wo * .05 + .5).r) * 1.5 - .75; float ab = wo.y > 3.6 ? length(q) : length(vec2(q.x, q.y * .72)) + abs(q.x) * .10; float ph = ab * 21. + 5. * texture(rausch, wo * .11).r; vec2 gr = normalize(q + 1e-4); float fein_ = clamp(1.6 - fwidth(ph) * .55, 0., 1.) * vc.g * smoothstep(.25, .5, texture(rausch, wo * .21 + .4).r + .25); kn += vec3(gr.x, gr.y, 0.) * cos(ph) * .75 * fein_; a *= 1. - .16 * fein_ * (.5 - .5 * sin(ph)); }
	if (wand && abdruecke > 0.) { float wi = atan(w.z, w.x); vec2 q = vec2(wi * 19., w.y) * 1.05; vec2 z = floor(q); float tiefe = 0.; vec3 dn = vec3(0.); vec3 ta = vec3(-sin(wi), 0., cos(wi)); for (int i = -1; i < 2; i++) for (int j = -1; j < 2; j++) { vec2 c = z + vec2(float(i), float(j)); vec3 h = vec3(zufall3(vec3(c, 1.3)), zufall3(vec3(c, 4.7)), zufall3(vec3(c, 9.1))); if (h.z > .13 * abdruecke) continue; vec2 e = q - c - .15 - .7 * h.xy; float r = .30 + .38 * h.x * h.x; float l = length(e) / r; if (l > 1.25) continue; float rand = exp(-(l - 1.) * (l - 1.) * 100.); float drin = smoothstep(1., .90, l); float praeg = smoothstep(.10, .04, abs(l - .72)) + smoothstep(.09, .03, abs(l - .28)); tiefe = max(tiefe, drin); dn += (ta * e.x + vec3(0., e.y, 0.)) / max(length(e), .01) * (rand * (l < 1. ? -.9 : .55) + praeg * .22 * drin * sign(sin(l * 40.))); }
		N = normalize(N + dn * .75); a *= mix(vec3(1.), vec3(.80, .66, .62), tiefe); }
	float reif_ = 0.; if (wand && !objekt && salzreif > 0.) { float m1 = texture(rausch, w * .045 + .3).r * .6 + texture(rausch, w * .16 + .1).r * .4; float korn = texture(rausch, w * .9).r * .6 + texture(rausch, w * 2.6).r * .4; float hoch_ = smoothstep(nabel_boden + 46., nabel_boden + 10., w.y); reif_ = smoothstep(.42, .58, m1 + .13 * N.y + .13 * hoch_ - .03 + .22 * (korn - .5)) * hoch_ * salzreif; float e = .05; vec3 g = vec3(texture(rausch, (w + vec3(e, 0., 0.)) * 2.6).r, texture(rausch, (w + vec3(0., e, 0.)) * 2.6).r, texture(rausch, (w + vec3(0., 0., e)) * 2.6).r) - texture(rausch, w * 2.6).r; kn = mix(kn, -g * 2.2, reif_); a = mix(a, vec3(.78, .85, .96) * mix(.55, 1.08, korn), reif_ * .88); dt.g *= 1. - reif_ * .7; salz_ = reif_; }
	N = normalize(N + kn * struktur * mix(1., .55, smoothstep(20., 80., d))); NORMAL = normalize((VIEW_MATRIX * vec4(N, 0.)).xyz);
	vec3 irr = wand ? umgebungslicht(w, N) * vc.r : vc.rgb * vc.rgb * 4. * licht; 
#ifdef ROCKO
	irr = rocko_licht(irr, N);
#endif
	float frei_ = smoothstep(-110., 0., w.y); irr = irr * mix(1.3, 1.7, frei_) + mix(schein_tief, schein_oben, frei_) * (.66 - .38 * N.y) * vc.r; if (objekt) irr = mix(irr, vec3(dot(irr, vec3(.4, .4, .2))) * vec3(1.23, 1.04, .98), .80); if (objekt) a = mix(vec3(dot(a, vec3(.35, .45, .2))), a, 1.05) * 1.18; ALBEDO = a; EMISSION = a * irr * (1. + .6 * dot(N - normalize(wn), vec3(-.3, .8, -.5))) * mix(1.03, mix(1.03, .72, furchen), dt.g) * mix(1., .45, fv);
	ROUGHNESS = mix(clamp(.30 + .42 * dt.b, .25, .8), mix(.75, .16, nassglanz), nass); SPECULAR = .45; SSS_STRENGTH = (objekt ? .10 : .30) * (1. - nass);
	if (wand && salzreif > 0.) SPECULAR *= reif_licht;
	if (wand && !objekt) EMISSION += wandrest * (.35 + 2.2 * dot(a, vec3(.35, .45, .2))) * (.30 + .70 * vc.r) * clamp(.42 + .75 * dot(N, vec3(-.35, .78, .52)), .05, 1.2);
	SSS_STRENGTH *= 1. - salz_; if (wand && salzreif > 0.) { float un = smoothstep(nabel_boden + 44., nabel_boden + 4., w.y) * salzreif; ALBEDO = mix(ALBEDO, vec3(dot(ALBEDO, vec3(.35, .45, .2))) * vec3(1.06, .94, 1.04), (1. - salz_) * un * .86); EMISSION += mix(mix(a, vec3(.56, .50, .62), .75), a, salz_) * vec3(.34, .40, .56) * un * reif_licht * mix(.42, .62, salz_) * (.75 - .35 * N.y); }
#ifdef ROCKO
	const float rg_ = .58;
#else
	const float rg_ = .46;
#endif
	if (gh.x > 0.) { ROUGHNESS = mix(ROUGHNESS, rg_ - .12 * gh.z, gh.x); SPECULAR = mix(SPECULAR, .55, gh.x); glatt_ = gh.x * gh.z; SSS_STRENGTH = mix(SSS_STRENGTH, .34, gh.x); float fr = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 3.); vec3 vw = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.)).xyz); vec3 rf = reflect(-vw, N); float fen = smoothstep(.55, .98, dot(rf, normalize(vec3(-.50, .42, -.76)))) + .8 * smoothstep(.62, .98, dot(rf, normalize(vec3(-.86, .40, .10)))); EMISSION += gh.x * gh.z * (vec3(1., .95, .86) * (.02 + .40 * fr) * (.08 + fen * .42) * mix(.55, 1., vc.r)); }
	EMISSION += vec3(1., .93, .80) * (gh.w * (.38 + .9 * pow(clamp(dot(N, normalize(normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.)).xyz) + vec3(.35, .8, -.45))), 0., 1.), 14.)) + gh.y * gh.x * .05);
#ifdef ROCKO
	if (glitzer > 0. && !objekt) { vec3 vw_ = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.)).xyz); float falte = clamp(.30 + .9 * smoothstep(.35, .8, dt.g / max(1. - .70 * gh.x, .3)) + (wand ? .35 : 0.), 0., 1.) * smoothstep(.40, .66, texture(rausch, w * .09 + .7).r + .12); float gl_ = glitzern(w, N, vw_, .055) * smoothstep(9., 2., d) + glitzern(w + 3., N, vw_, .16) * smoothstep(34., 10., d) * smoothstep(1.5, 4., d) * 1.2; EMISSION += mix(vec3(1., .72, .90), vec3(.72, .95, 1.), step(.5, zufall3(floor(w / .16)))) * gl_ * falte * glitzer * (.8 + .6 * takt) * clamp(dot(irr, vec3(.5)) + .15, 0., 1.4); }
#endif
	if (wand && lichtflecken > 0.) { float wi = atan(w.z, w.x); vec3 q = vec3(wi * 19. * .16, w.y * .20, 0.); vec3 q2 = q + .35 * (texture(rausch, q * .7 + vec3(0., 0., TIME * .010)).rgb - .5); float f1 = texture(rausch, q2 * .50 + vec3(TIME * .010, TIME * .006, TIME * .012)).r, f2 = texture(rausch, q2 * 1.05 + vec3(-TIME * .012, .3, TIME * .014)).r; float f = smoothstep(.56, .74, f1 * .62 + f2 * .42); f *= 1.15; // weiche, grosse Goldflecken, kein Netz
		EMISSION += (a * .7 + .12) * fleckfarbe * f * lichtflecken * smoothstep(nabel_boden + 26., nabel_boden + 4., w.y); }
	if (wand && !objekt && urfilz > 0.) { // Schicht 10: Haut wird blass und grau, von unten waechst Filz herauf
		float m1 = texture(rausch, w * .06 + .2).r * .6 + texture(rausch, w * .21).r * .4; float fz = smoothstep(.40, .62, m1 + .55 * smoothstep(nabel_boden + 17., nabel_boden + 6., w.y) - .22) * urfilz; float f1 = texture(rausch, vec3(w.x * .8, w.y * .22, w.z * .8)).r, f2 = texture(rausch, vec3(w.x * 3.1, w.y * .8, w.z * 3.1) + .4).r; vec3 fa = mix(vec3(.030, .027, .032), vec3(.155, .145, .165), smoothstep(.3, .7, f1 * .55 + f2 * .45));
		vec3 bl = vec3(dot(ALBEDO, vec3(.35, .45, .2))) * vec3(1.16, .92, .92); ALBEDO = mix(mix(ALBEDO, bl * .8, .72 * urfilz), fa, fz); EMISSION = mix(EMISSION * vec3(.7, .8, .9), fa * umgebungslicht(w, N), fz); SPECULAR *= 1. - .85 * fz; SSS_STRENGTH *= 1. - fz; }
	if (roentgen > 0.) { vec3 a_ = ALBEDO, e_ = EMISSION; roentgen_an(a_, e_, N, normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.)).xyz), 0., w); ALBEDO = a_; EMISSION = e_; }
	ALBEDO = clamp(ALBEDO, 0., 1.); EMISSION = clamp(EMISSION, 0., 12.); // an winzigen, schraeg gesehenen Dreiecken rechnet die Karte Eckpunktwerte weit ueber den Rand hinaus: ein negativer Bildpunkt wurde von der Hautstreuung zu einem schwarzen Fleck verschmiert
}
// ungueltig oder unendlich (an den Bits erkannt, das rechnet kein Treiber weg): kein Licht statt schwarzem Fleck
vec3 endlich(vec3 v) { return any(equal(floatBitsToUint(v) & uvec3(0x7f800000u), uvec3(0x7f800000u))) ? vec3(0.) : v; }
void light() { float at = clamp(ATTENUATION, 1e-6, 3.); // dicht an einer Lampe wuerde die Helligkeit sonst unendlich und die Hautstreuung verschmiert das zu einem schwarzen Fleck
	float so = sonne_da(LIGHT_IS_DIRECTIONAL, w.y); float n = dot(NORMAL, LIGHT); vec3 wr = objekt ? vec3(.28, .20, .16) : wand ? mix(vec3(.16, .11, .09), vec3(.34, .13, .07), nabel_wand.z * rotstreu) : vec3(.34, .13, .07); wr = mix(wr, vec3(.30, .32, .36), max(salz_, max(salzreif, urfilz) * .75)); vec3 d = clamp((n + wr) / (1. + wr), 0., 1.); d = mix(d, d * d * (3. - 2. * d), .25);
	vec3 sch = vec3(pow(at, mix(objekt ? .85 : wand ? mix(1., .6, rotstreu) : .6, 1., max(salz_, wand && !objekt ? urfilz * .85 : 0.))), pow(at, .92), at); DIFFUSE_LIGHT += endlich(so * d * sch * LIGHT_COLOR / PI * mix(1., .55, fv));
	vec3 H = normalize(VIEW + LIGHT + 1e-5); float nh = clamp(dot(NORMAL, H), 0., 1.), r2 = max(ROUGHNESS * ROUGHNESS, .02), a2 = r2 * r2, q = nh * nh * (a2 - 1.) + 1.; float fr = .035 + .965 * pow(clamp(1. - dot(VIEW, H), 0., 1.), 5.);
	SPECULAR_LIGHT += endlich(so * LIGHT_COLOR / PI * at * max(n, 0.) * min(a2 / (4. * q * q * mix(.25, 1., r2)) * fr, 3.) * glanz * (1. + .25 * glatt_));
}
