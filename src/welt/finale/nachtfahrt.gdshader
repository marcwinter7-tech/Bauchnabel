shader_type spatial;
// Rockos Finale, Bild 3: Was man vom Moped aus sieht. Nasse Strasse, Laternen als lange Lichter, Haeuser mit hellen Fenstern, ein Tunnel mit einer Lampenreihe.
// Wird auf das Rundbild-Netz des Ausgucks gelegt, alles wird aus der Blickrichtung gerechnet. weg = gefahrene Meter
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D haeuser : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_transparent;
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable;
uniform float weg = 0.;
uniform float tunnel_ab = 160.; uniform float tunnel_bis = 400.;
uniform float hell = 1.;
uniform float neigung = 0.; // das Moped legt sich in die Kurve
uniform float regen = 1.;
const float ZEILE = 9.; const float HOCH = 20.; const float LANG = 80.; const float BOGEN = 5.6; const float DECKE = 5.2;
varying vec3 op;
float seite(vec3 d) { return d.x < 0. ? -1. : 1.; }
void vertex() { op = VERTEX; }
vec3 himmel(vec3 d) { float h = clamp(d.y, 0., 1.); return mix(vec3(.10, .075, .10), vec3(.010, .017, .045), smoothstep(0., .5, h)); }
vec3 lampen(vec3 o, vec3 d, float grenze) { // Laternen alle 20 m, links und rechts versetzt
	vec3 c = vec3(0.);
	for (int s = 0; s < 2; s++) for (int i = 0; i < 7; i++) {
		float z = -(20. * (float(i) + 1.) - mod(weg + 10. * float(s), 20.)); if (z < -grenze) continue;
		vec3 l = vec3(s == 0 ? -6. : 6., 5.6, z) - o; float t = dot(l, d); float ab = length(l - d * t);
		float nebel = exp(z / 95.) * smoothstep(-140., -110., z); c += vec3(1., .58, .22) * nebel * (.030 / (ab * ab + .012) + .10 / (1. + ab * ab * .5)) * step(0., t);
		vec3 p = o + d * (l.z / min(d.z, -.001)); }
	return c;
}
vec4 zeile(vec3 o, vec3 d, float bl) { // Haeuserzeilen links und rechts, a = getroffen, sonst Himmel
	float t = (ZEILE - o.x * seite(d)) / max(abs(d.x), .0005); vec3 p = o + d * t; float x = (weg - p.z) / LANG + (d.x > 0. ? .37 : 0.); x = d.x > 0. ? x : -x;
	vec2 u = vec2(x, 1. - p.y / HOCH); vec4 c = textureLod(haeuser, u, clamp(log2(max(t, 1.) * .055) + bl, 0., 7.)); c.rgb = c.rgb * c.rgb * 4.; if (p.y > HOCH || p.y < 0. || t < 0.) c.a = 0.;
	float n = exp(-t / 75.); return vec4(mix(himmel(vec3(0., .05, 0.)) * .8, c.rgb * 1.25, n), c.a * step(t, 300.));
}
vec3 strasse(vec3 o, vec3 d, float bl, float grenze) { vec4 z = zeile(o, d, bl); return mix(himmel(d), z.rgb, z.a) + lampen(o, d, grenze); }
vec3 roehre(vec3 o, vec3 d, float bl) { // im Tunnel: Waende, Decke, Lampen alle 4 m
	float ts = (BOGEN - o.x * seite(d)) / max(abs(d.x), .0005), td = d.y > .0005 ? (DECKE - o.y) / d.y : 1e4; float t = min(ts, td); vec3 p = o + d * t; float s = weg - p.z;
	float ende = tunnel_bis - weg; float zur = fract(s / 4.) - .5; float schein = .30 + .90 * exp(-zur * zur * 14.); float decke = step(td, ts); float hoch = p.y / DECKE;
	vec2 k = decke > .5 ? vec2(p.x, s) : vec2(p.y, s); vec2 kz = k * vec2(3.4, 1.7); kz.y += .5 * mod(floor(kz.x), 2.); vec2 fk = fract(kz); float weit = exp(-t / 11.); // Kacheln im Verband
	vec2 br_ = vec2(.05) + fwidth(kz); vec2 fu = smoothstep(vec2(0.), br_, fk) * smoothstep(vec2(0.), br_, 1. - fk); float fuge = mix(1., fu.x * fu.y, weit); float ton = fract(sin(dot(floor(kz), vec2(12.99, 78.23))) * 43758.5);
	float dreck = texture(rausch, vec3(k * vec2(.10, .05), .4)).r, laeufer = texture(rausch, vec3(.2, k.y * .55, k.x * .03)).r; float glanz = texture(rausch, vec3(k * .5, .8)).r;
	vec3 wand = mix(vec3(.44, .40, .33), vec3(.52, .49, .42), ton * weit) * (.42 + .58 * fuge); wand *= mix(.55, 1.05, smoothstep(.36, .60, dreck)) * mix(1., mix(.62, 1., smoothstep(.40, .56, laeufer)), 1. - decke);
	if (decke > .5) wand *= .42; else { wand = mix(wand, vec3(.10, .17, .15) * (.5 + .5 * fuge), smoothstep(.29, .285, hoch)); wand *= mix(1., .4, smoothstep(.10, .0, hoch)); float rohr = smoothstep(.045, .02, abs(hoch - .86)); wand = mix(wand, vec3(.16, .13, .11) * (.7 + .6 * smoothstep(.85, .88, hoch)), rohr); }
	schein = .20 + .62 * exp(-zur * zur * 9.) * mix(.55, 1.15, hoch); vec3 c = wand * vec3(1., .70, .38) * schein * (.92 + .3 * glanz);
	c = mix(vec3(.17, .10, .05), c, exp(-t / 60.));
	if (decke > .5) { float br = exp2(bl) * .02; float an = smoothstep(.46 + br, .40 - br, abs(p.x)) * smoothstep(.24 + br, .18 - br, abs(zur)); c += vec3(1., .74, .40) * (an * 2.4 + .30 * exp(-abs(p.x) * 1.1) * exp(-zur * zur * 9.)) * exp(-t / 90.); }
	if (t > ende) { vec3 q = o + d * (ende / max(-d.z, .001)); c = strasse(q, d, bl, 200.); }
	return c;
}
vec3 oben(vec3 o, vec3 d, float bl) { // alles ueber dem Asphalt
	float dz = tunnel_ab - weg; if (weg > tunnel_ab && weg < tunnel_bis) return roehre(o, d, bl);
	if (dz > 0. && dz < 150. && d.z < 0.) { float t = dz / -d.z; vec3 p = o + d * t; float wand = (ZEILE - abs(o.x)) / max(abs(d.x), .0005);
		if (t < wand * 1.02) { if (abs(p.x) < BOGEN && p.y < DECKE) return mix(himmel(vec3(0.)), roehre(p, d, bl), exp(-t / 90.)); if (p.y < 15.) { float st = .8 + .2 * step(.06, fract(p.y * .8)) * step(.03, fract(p.x * .4 + .5 * floor(p.y * .8))); float rand = smoothstep(.0, .5, max(abs(p.x) - BOGEN, p.y - DECKE)); return mix(himmel(vec3(0.)), vec3(.11, .085, .07) * st * mix(1.8, 1., rand), exp(-t / 90.)) + lampen(o, d, dz); } } }
	return strasse(o, d, bl, dz > 0. ? dz : 200.);
}
void fragment() {
	vec3 d = normalize(op); float cn = cos(neigung), sn = sin(neigung); d.xy = mat2(vec2(cn, sn), vec2(-sn, cn)) * d.xy; d.y += .04; d = normalize(d); vec3 o = vec3(1.3, 1.25, 0.); vec3 c;
	if (d.y > -.001) c = oben(o, d, 0.);
	else {
		float t = o.y / -d.y; vec3 p = o + d * t; float s = weg - p.z; vec2 b = vec2(p.x, s); bool drin = s > tunnel_ab && s < tunnel_bis; float nah = exp(-t / 22.);
		float n1 = texture(rausch, vec3(b * .11, .3)).r, n2 = textureLod(rausch, vec3(b * vec2(1.7, .9), .7), log2(1. + t * .3)).r, n3 = textureLod(rausch, vec3(b * 7., .1), log2(1. + t)).r; float pf = smoothstep(.48, .60, n1 + .10 * (n2 - .5)); // Pfuetzen
		vec3 a = vec3(.020, .021, .027) * (.7 + .8 * n3); float mitte = smoothstep(.09, .05, abs(p.x)) * step(fract(s / 6.), .5) * nah; a = mix(a, vec3(.16, .15, .13), mitte * (1. - pf * .6)); float bord = smoothstep(5.0, 5.1, abs(p.x)); a = mix(a, vec3(.045, .043, .047) * (.7 + .3 * step(.04, fract(s * .5))), bord);
		vec3 r = vec3(d.x, -d.y, d.z); r.x += (n2 - .5) * mix(.10, .015, pf); r.y += abs(n2 - .5) * mix(.5, .05, pf); r = normalize(r); float fr = .10 + .90 * pow(1. - clamp(-d.y, 0., 1.), 4.);
		vec3 sp = oben(p + vec3(0., .01, 0.), r, mix(4.5, 1.2, pf)); 
		vec3 lang = vec3(0.);
		if (!drin) for (int si = 0; si < 2; si++) for (int i = 0; i < 7; i++) { float z = -(20. * (float(i) + 1.) - mod(weg + 10. * float(si), 20.)); if (p.z < z || (tunnel_ab > weg && -z > tunnel_ab - weg)) continue; float ziel = ((si == 0 ? -6. : 6.) - o.x) / -z; float ab = abs(d.x / -d.z - ziel) * (30. + 14. * (n2 - .5)); lang += vec3(1., .55, .20) * exp(-ab * ab) * exp(z / 60.) * smoothstep(z, z * .35, p.z) * .55; } // die langen Lichter auf dem Asphalt
		c = a * (drin ? vec3(3.4, 2.4, 1.5) : vec3(2.2, 1.7, 1.4)) + sp * fr * mix(.38, .95, pf) + lang * (.7 + .6 * pf) * (.75 + .5 * n2);
		vec2 k = vec2(p.x - 1.3, -p.z - 8.); c += vec3(1., .86, .60) * a * 26. * exp(-k.x * k.x * .28 - k.y * k.y * .035); // eigener Scheinwerfer
		c = mix(himmel(vec3(0.)) * .8, c, exp(-t / 110.));
		if (drin && abs(p.x) > BOGEN) c = oben(o, d, 0.); // die Tunnelwand reicht bis auf den Asphalt
	}
	bool nass = weg < tunnel_ab || weg > tunnel_bis; if (nass && regen > 0.) { float w = atan(d.x, -d.z); for (int i = 0; i < 2; i++) { float g = 26. + 24. * float(i); vec2 q = vec2(w * g + d.y * 2., d.y * 3. + TIME * (3.4 - float(i))); float z = fract(sin(floor(q.x) * 91.7 + float(i) * 7.) * 4375.5); float st = smoothstep(.10, .0, abs(fract(q.x) - .5)) * smoothstep(.80, 1., fract(q.y * .7 + z * 9.)); c += (vec3(.10, .11, .14) + c * .35) * st * .55 * regen; } }
	ALBEDO = clamp(c * hell, 0., 10.);
}
