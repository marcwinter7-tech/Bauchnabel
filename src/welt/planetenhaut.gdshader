shader_type spatial;
// Die Haut der Planeten (Schicht 20): zwölf Stoffe, die man schon kennt, von drei Seiten auf eine Kugel gelegt. Alles rechnet im Raum des
// Planeten, damit nichts schwimmt, wenn er sich dreht. Das Umlicht steckt im Shader, weil es hier draußen keine Umgebung gibt.
render_mode ambient_light_disabled, cull_back;
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform sampler2D bild : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 ton : source_color = vec3(1.); uniform vec3 ton2 : source_color = vec3(1.); uniform float farbig = 1.; // wie viel vom Bild kommt
uniform float kachel = .35; uniform float beule = .10; uniform float rauh = .9; uniform float glanz = .2; uniform float metall = 0.; uniform float tiefe = 1.; uniform float flaum = 0.;
uniform float teich = 0.; uniform float fenster = 0.; uniform float glutriss = 0.; uniform float facette = 0.; uniform float glitzer = 0.; uniform float muster = 0.; uniform float berge = 0.;
uniform vec3 rissfarbe : source_color = vec3(1., .72, .36);
instance uniform float riss = 0.; instance uniform float zufall = 0.; instance uniform float gluht = 0.; instance uniform float aufgeloest = 0.; instance uniform float gross = 2.;
global uniform vec4 spieler_ort;
varying vec3 op; varying float hoch;
float r3(vec3 p) { return textureLod(rausch, p, 0.).r; }
float beulen(vec3 d) { float a = r3(d * .23 + zufall), b = r3(d * .61 + zufall * 1.7); float h = (a - .5) * 1.3 + (b - .5) * .55; h = mix(h, floor(h * 5.) / 5. + .06, facette * .8); h += berge * .9 * smoothstep(.62, .74, r3(d * 1.1 + zufall * 2.3)); return h; }
void vertex() { vec3 d = normalize(VERTEX); hoch = beulen(d); if (teich > 0.) hoch = max(hoch, -.06); vec3 t = normalize(cross(d, abs(d.y) < .9 ? vec3(0., 1., 0.) : vec3(1., 0., 0.))), b = cross(d, t);
	const float e = .06; float hx = beulen(normalize(d + t * e)), hy = beulen(normalize(d + b * e)); if (teich > 0.) { hx = max(hx, -.06); hy = max(hy, -.06); }
	NORMAL = normalize(d - (t * (hx - hoch) + b * (hy - hoch)) * beule / e); VERTEX = d * length(VERTEX) * (1. + beule * hoch); op = d; }
vec3 drei(sampler2D s, vec3 p, vec3 w) { return texture(s, p.zy).rgb * w.x + texture(s, p.xz).rgb * w.y + texture(s, p.xy).rgb * w.z; }
float zelle(vec3 p) { return fract(sin(dot(floor(p), vec3(12.99, 78.23, 37.72))) * 43758.5); }
void fragment() {
	vec3 d = normalize(op); vec3 p = d * gross * kachel + zufall * 7.; vec3 w = pow(abs(d), vec3(5.)); w /= w.x + w.y + w.z; float weit = length(VERTEX); float nah = smoothstep(60., 12., weit);
	vec3 c = drei(bild, p, w); c = mix(vec3(dot(c, vec3(.3, .5, .2)) * 1.6), c, farbig); float gr = r3(d * .5 + zufall * 3.1); c *= mix(ton2, ton, smoothstep(.36, .62, gr));
	vec3 n = normalize(NORMAL); float rh = drei(relief, p, w).r; float e = .35 / max(length(fwidth(p)) * 90., 1.);
	vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX); float hx = dFdx(rh), hy = dFdy(rh); vec3 r1 = cross(dy, n), r2 = cross(n, dx); float det = dot(dx, r1); vec3 zug = sign(det) * (hx * r1 + hy * r2); n = normalize(abs(det) * n - zug * tiefe * .10 * gross * .3 * nah);
	float ra = rauh, sp = glanz, me = metall; vec3 em = vec3(0.);
	float wasser = teich * smoothstep(-.045, -.062, hoch); if (wasser > 0.) { c = mix(c, vec3(.20, .11, .05), wasser); ra = mix(ra, .06, wasser); sp = mix(sp, .6, wasser); n = normalize(mix(n, normalize(NORMAL), wasser)); }
	if (berge > 0.) c = mix(c, vec3(.13, .065, .035), berge * smoothstep(.28, .55, hoch));
	if (muster > 0.) { float la = atan(d.x, d.z) / TAU * 14., br = d.y * gross * .9; vec2 q = vec2(fract(la), fract(br + .5 * mod(floor(la), 2.))) - .5; float bl = length(q) + .05 * sin(atan(q.y, q.x) * 6.); float st = smoothstep(.44, .47, abs(q.x)); c = mix(c, vec3(.78, .30, .26), smoothstep(.20, .17, bl)); c = mix(c, vec3(.96, .80, .42), smoothstep(.075, .055, length(q))); c = mix(c, vec3(.50, .66, .58), st * .85); }
	if (fenster > 0.) { vec2 q = vec2(atan(d.x, d.z) * gross * 1.6, d.y * gross * 2.2); vec2 z = fract(q) - .5; float wer = zelle(vec3(floor(q), 3.)); float da = smoothstep(.40, .5, r3(d * .8 + zufall)) * step(.42, wer) * step(abs(d.y), .93); float f = smoothstep(.26, .20, abs(z.x)) * smoothstep(.34, .28, abs(z.y)); f *= smoothstep(.015, .03, abs(z.x)); em += mix(vec3(1., .62, .22), vec3(1., .82, .5), wer) * f * da * (1.1 + .25 * sin(TIME * .7 + wer * 40.)) * smoothstep(110., 40., weit); }
	if (glitzer > 0.) { vec3 g = floor(d * gross * 16.); float zg = zelle(g + .5), blz = pow(max(0., sin(zg * 90. + dot(VIEW, vec3(37., 23., 11.)) * 4. + TIME * .6)), 24.); em += (.5 + .5 * cos(zg * 20. + vec3(0., 2., 4.))) * blz * step(.72, zg) * glitzer * nah * 1.4; c = mix(c, .5 + .4 * cos(zg * 9. + vec3(0., 2.1, 4.2)), .22); }
	float netz_ = abs(r3(d * .42 + zufall * 5.) - .5), netz2 = abs(r3(d * .9 + zufall * 3. + .4) - .5);
	if (glutriss > 0.) { float g = smoothstep(.030, .004, netz2) + .35 * smoothstep(.09, .0, netz2); em += vec3(1.3, .34, .06) * g * glutriss * (.75 + .25 * sin(TIME * .8 + gr * 20.)); }
	// Risse: laufen von einer Stelle aus um ihn herum, je mehr Arbeit, desto weiter und breiter
	float reicht = smoothstep(riss * 2.5 + .05, riss * 2.5 - .35, 1. - dot(d, normalize(vec3(sin(zufall * 40.), cos(zufall * 23.), sin(zufall * 71.) + .01)))) * step(.002, riss);
	float br = .008 + .016 * riss; float li = smoothstep(br, br * .25, netz_) + .6 * smoothstep(br * .8, 0., netz2) * smoothstep(.35, .7, riss); float hof = smoothstep(br * 5., 0., netz_);
	c *= 1. - .6 * hof * reicht; em += rissfarbe * reicht * (li * (1.6 + .5 * sin(TIME * 2. + gr * 12.)) + hof * .22) * (1. + gluht);
	if (flaum > 0.) c *= mix(1., .7 + .6 * rh, flaum);
	float rand = pow(1. - clamp(dot(n, VIEW), 0., 1.), 3.); vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.)).xyz;
	em += c * (mix(vec3(.030, .034, .070), vec3(.075, .080, .135), wn.y * .5 + .5) + gluht * rissfarbe * .35); em += mix(c, vec3(.55, .65, 1.), .5) * rand * .16;
	if (aufgeloest > 0.) { float a = r3(d * 1.3 + zufall) * .7 + rh * .3; float s = aufgeloest * 1.15 - .1; if (a < s) discard; em += rissfarbe * smoothstep(s + .06, s, a) * 1.6; }
	ALBEDO = c; ROUGHNESS = ra; SPECULAR = sp; METALLIC = me; NORMAL = n; EMISSION = em;
}
