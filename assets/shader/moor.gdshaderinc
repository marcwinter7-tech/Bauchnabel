// Glitzermoor, Schicht 12: gemeinsame Bausteine fuer Moorboden, Klumpen, Tanzplatten und den rostigen Bogen.
// Vorher einbinden: gemeinsam.gdshaderinc und der Sampler "rausch".
uniform vec3 moor_tief : source_color = vec3(.12, .035, .22); uniform vec3 moor_hell : source_color = vec3(.42, .16, .62); uniform vec3 moor_rosa : source_color = vec3(.86, .34, .74); uniform vec3 moor_trocken : source_color = vec3(.74, .62, .86);
uniform float funkeln = 1.; uniform float hell : hint_range(0., 1.) = 0.; // hell: Durchbruch, alles spiegelt und strahlt
uniform vec3 licht_a = vec3(1.5, .34, .95); uniform vec3 licht_b = vec3(.25, 1.05, 1.35); uniform vec3 licht_c = vec3(1.35, .95, .45); // gemalte Farblichter: rosa, tuerkis, gold
vec3 mh33(vec3 p) { p = fract(p * vec3(.1031, .1030, .0973)); p += dot(p, p.yxz + 33.33); return fract((p.xxy + p.yxx) * p.zyx); }
vec3 glitzerton(float z) { return z < .38 ? vec3(1., .34, .78) : z < .66 ? vec3(.34, .82, 1.) : z < .86 ? vec3(1., .74, .30) : vec3(1., .95, 1.); }
// Eine Lage Flitter: je Zelle ein Plaettchen mit eigener Neigung. Rueckgabe rgb = Ton, a = da; fn = Normale des Plaettchens, bl = Aufblitzen beim Bewegen des Kopfes
vec4 flitter(vec3 p, vec3 n, vec3 v, float gr, float dichte, out vec3 fn, out float bl) {
	vec3 q = p / gr; vec3 i = floor(q); vec3 z = mh33(i + 3.7), z2 = mh33(i.zxy + 11.3); vec3 o = .30 + .40 * z; vec3 k = fract(q) - o; float d = max(abs(k.x) * .866 + abs(k.z) * .5, max(abs(k.z), abs(k.y))); float r = .16 + .16 * z2.x; float px = length(fwidth(q)) * .5;
	fn = normalize(n + (z2 - .5) * 1.5); float an = smoothstep(r + px, r - px, d) * step(z2.y, dichte); bl = pow(clamp(sin(z.x * 43. + dot(v, z - .5) * 38. + TIME * (.25 + .5 * z.y)), 0., 1.), 26.); return vec4(glitzerton(z2.z), clamp(an, 0., 1.)); }
// Flitter in passender Groesse fuer jede Entfernung: die Dichte im Bild bleibt gleich, nichts flimmert. mn = gewichtete Normale fuer echte Lampen
vec3 glitzern(vec3 p, vec3 n, vec3 v, float klein, float dichte, vec3 um, out vec3 mn, out float da) {
	float f = max(length(fwidth(p)) * 4.2 / klein, 1.); float l = log2(f); float a = floor(l), t = l - a; vec3 c = vec3(0.); mn = vec3(0.); da = 0.;
	for (int k = 0; k < 3; k++) { float g = klein * exp2(a + float(k)); float w = k == 0 ? 1. - t : k == 2 ? t * .8 : 1.; w *= k == 2 ? .8 : 1.; vec3 fn; float bl; vec4 s = flitter(p + float(k) * 5.3, n, v, g, dichte * (k == 2 ? .35 : k == 1 ? .6 : 1.), fn, bl); float m = s.a * w; float sp = clamp(dot(reflect(-v, fn), vec3(0., 1., 0.)) * .5 + .5, 0., 1.);
		c = mix(c, s.rgb * ((um + .02) * (.12 + 1.5 * sp * sp * sp) + bl * (2.4 + 1.6 * hell)), m); mn = mix(mn, fn, m); da = max(da, m); }
	return c * funkeln; }
// Gemalte Spiegelung der Buehne: drei weiche Farblichter und ein heller Streif aus dem Schacht
vec3 disco(vec3 r) { vec3 c = vec3(.10, .055, .17) * smoothstep(-.15, 1., r.y); float s = (.55 + .5 * hell) * smoothstep(.36, .64, texture(rausch, r * .55 + .3).r); c += licht_a * s * smoothstep(.72, 1., dot(r, normalize(vec3(-.78, .50, -.38)))); c += licht_b * s * smoothstep(.72, 1., dot(r, normalize(vec3(.80, .48, -.36)))); c += licht_c * s * .8 * smoothstep(.70, 1., dot(r, normalize(vec3(.10, .52, .85)))); c += vec3(1., .92, 1.) * .55 * s * smoothstep(.93, 1., r.y); return c; }
// Zaehe Schlieren: wie weit unten und wie rosa eine Stelle ist, x = Hoehe 0..1, y = Schliere 0..1
vec2 schlieren(vec3 p) { vec3 w = p * .16; vec3 q = w + (vec3(texture(rausch, w * .6).r, texture(rausch, w * .6 + .37).r, texture(rausch, w * .6 + .71).r) - .5) * 1.1; float a = texture(rausch, q * .55).r, b = texture(rausch, q * 1.25 + .4).r; float s = smoothstep(.50, .68, texture(rausch, q * vec3(.9, .35, .9) + .15).r + (b - .5) * .35); return vec2(clamp(a * .7 + b * .3, 0., 1.), s); }
vec3 moorfarbe(vec2 s) { vec3 a = mix(moor_tief, moor_hell, smoothstep(.38, .66, s.x)); return mix(a, moor_rosa, s.y * .50); }
// Risse in trockener Haut: x = Riss 0..1, y = Nummer der Scholle, z = Abstand zum Rand
vec3 schollen(vec3 p) { vec3 i = floor(p), f = fract(p); float a = 9., b = 9.; float nr = 0.; for (int x = -1; x < 2; x++) for (int y = -1; y < 2; y++) for (int z = -1; z < 2; z++) { vec3 g = vec3(float(x), float(y), float(z)); vec3 h = mh33(i + g); float d = length(g + h - f); if (d < a) { b = a; a = d; nr = h.x; } else if (d < b) b = d; } return vec3(1. - smoothstep(.02, .10, b - a), nr, b - a); }
// Tanzplatten: unregelmaessiges Raster, Kanten gerundet. Rueckgabe xy = Mitte, z = Abstand zur Fuge in Zellen, w = Zufall
vec2 pmitte(vec2 i) { return i + .5 + (mh33(vec3(i, 5.)).xy - .5) * .62; }
vec4 platte(vec2 q) { vec2 i = floor(q); vec2 c = vec2(0.); float b = 9.; for (int x = -1; x < 2; x++) for (int y = -1; y < 2; y++) { vec2 m = pmitte(i + vec2(float(x), float(y))); float d = dot(m - q, m - q); if (d < b) { b = d; c = m; } }
	float e = 9.; vec2 ic = floor(c); for (int x = -2; x < 3; x++) for (int y = -2; y < 3; y++) { vec2 m = pmitte(ic + vec2(float(x), float(y))); vec2 k = m - c; float l = length(k); if (l < .01) continue; float s = dot((m + c) * .5 - q, k / l); float h = clamp(.5 + .5 * (e - s) / .16, 0., 1.); e = mix(e, s, h) - .16 * h * (1. - h); } return vec4(c, e, mh33(vec3(ic, 9.)).x); }
