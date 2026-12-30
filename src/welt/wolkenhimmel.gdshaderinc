// Weiter Himmel der Wolkenwolle (Schicht 19). Himmel, Wolkendecke und Dunst rechnen damit dieselbe Farbe, darum sieht man keine Naht.
// tag 0 = Mittag, 1 = Abend. dunkel 0..1 = der Amboss steht vor der Sonne. Setzt WolkenPlatzhalter.wetter().
uniform float tag = 0.; uniform float dunkel = 0.; uniform vec3 sonne = vec3(-.36, .86, -.36); uniform vec3 wtraumfarbe : source_color = vec3(1.); uniform float wtraum = 0.;
float whz(vec2 p) { p = fract(p * vec2(.1031, .1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float whr(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(whz(i), whz(i + vec2(1., 0.)), f.x), mix(whz(i + vec2(0., 1.)), whz(i + vec2(1., 1.)), f.x), f.y); }
vec3 weiter_himmel(vec3 d, float zeit) {
	float h = d.y; vec3 oben = mix(vec3(.13, .38, .80), vec3(.10, .13, .34), tag), rand = mix(vec3(.74, .88, .98), vec3(1.05, .60, .38), tag), unten = mix(vec3(.10, .32, .70), vec3(.12, .13, .32), tag);
	vec3 c = h > 0. ? mix(rand, oben, 1. - exp(-h * 2.6)) : mix(rand, unten, 1. - exp(h * 3.4));
	float s = max(dot(d, normalize(sonne)), 0.); c += mix(vec3(1., .93, .78), vec3(1.2, .52, .20), tag) * (pow(s, 6.) * .16 + pow(s, 60.) * .35);
	if (h > .02) { vec2 q = d.xz / (h + .12); float z = whr(q * 1.3 + zeit * .004) * .55 + whr(q * vec2(5., 2.2) + 7.) * .3 + whr(q * vec2(11., 5.)) * .15; c = mix(c, mix(vec3(1., .99, .97), vec3(1.1, .72, .60), tag), smoothstep(.56, .86, z) * .5 * smoothstep(.02, .25, h)); }
	c = mix(c, vec3(.075, .095, .16) * (1. + .8 * exp(-abs(h) * 4.)), dunkel * .86);
	return mix(c, dot(c, vec3(.3, .5, .2)) * wtraumfarbe * 1.2, wtraum * .4);
}
vec3 wolkendunst(vec3 c, vec3 ort, vec3 auge, float zeit) { vec3 w = ort - auge; float l = length(w); return mix(c, weiter_himmel(vec3(w.x, w.y * .5, w.z) / max(l, .01), zeit), 1. - exp(-max(l - 22., 0.) / 330.)); }
