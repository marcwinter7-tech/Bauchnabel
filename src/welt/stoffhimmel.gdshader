shader_type sky;
// Platzhalter für den Himmel des dritten Riesen: eine helle Stoffbahn, sehr weit oben, mit einer runden Lücke. Weit weg ruht eine Hand im hellen Handschuh.
#include "wolkenhimmel.gdshaderinc"
uniform float weite = 0.; // Schicht 19: 1 = unter der Wolkendecke, dort ist der Himmel weit und blau
uniform float zeit = 0.; uniform float beschlag = 0.; uniform float nacht = 0.;
uniform float hebt = 0.; uniform float bebt = 0.; uniform float rund = 0.; // Großer Nieser: Die Hand kommt höflich davor, der Himmel wackelt, etwas Rundes beschlägt
uniform vec3 traumfarbe : source_color = vec3(1.); uniform float traum = 0.; // Farbstimmung eines Traums, 0..1
float zuf(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float rausch(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(zuf(i), zuf(i + vec2(1., 0.)), f.x), mix(zuf(i + vec2(0., 1.)), zuf(i + vec2(1., 1.)), f.x), f.y); }
float wolke(vec2 p) { return rausch(p) * .5 + rausch(p * 2.1 + 3.1) * .3 + rausch(p * 4.3 + 7.7) * .2; }
float kapsel(vec2 p, vec2 a, vec2 b, float ra, float rb) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0., 1.); return length(pa - ba * h) - mix(ra, rb, h); }
float weich(float a, float b, float k) { float h = clamp(.5 + .5 * (b - a) / k, 0., 1.); return mix(b, a, h) - k * h * (1. - h); }
float hand(vec2 p) { // in Grad, Handrücken liegt, Finger zeigen nach rechts unten
	float d = kapsel(p, vec2(-9., 2.), vec2(2., 1.), 5.6, 5.0);
	d = weich(d, kapsel(p, vec2(3., 4.2), vec2(13.5, 2.6), 2.1, 1.7), .7); d = weich(d, kapsel(p, vec2(3.6, 1.4), vec2(15.2, -1.2), 2.1, 1.7), .7);
	d = weich(d, kapsel(p, vec2(3., -1.2), vec2(13.6, -4.4), 2.0, 1.6), .7); d = weich(d, kapsel(p, vec2(1.6, -3.2), vec2(10.2, -7.0), 1.7, 1.4), .7);
	return weich(d, kapsel(p, vec2(-3., 5.), vec2(4.6, 10.2), 2.2, 1.8), 1.2); }
void sky() {
	vec3 r = EYEDIR; float az = atan(r.x, -r.z) * 180. / PI, hoch = asin(r.y) * 180. / PI; az += bebt * 1.6 * sin(zeit * 7.3 + hoch * .11); hoch += bebt * 1.3 * sin(zeit * 9.1 + az * .07);
	// Stoffbahn als Ebene weit oben: Falten laufen auf den Betrachter zu und werden zum Rand hin enger
	vec2 q = r.xz / max(r.y + .16, .05); q += bebt * .10 * vec2(sin(zeit * 8. + q.y * 3.), cos(zeit * 6.7 + q.x * 2.)); float zug = wolke(q * .7 + 2.);
	float falte = sin(q.x * 3.1 + zug * 4.2 + .25 * sin(zeit * .05 + q.y)) * .5 + .5; float fein = sin(q.x * 11. + q.y * 1.7 + zug * 9.) * .5 + .5;
	vec3 c = mix(vec3(.80, .74, .66), vec3(1.10, 1.02, .90), smoothstep(-2., 50., hoch)); // unten warmer Dunst, oben hell durchschienen
	c *= .80 + .26 * smoothstep(.1, .9, falte) + .05 * fein; c *= .92 + .16 * zug;
	{ vec2 w = q * 95.; float web = .5 + .25 * sin(w.x * TAU * .5) + .25 * sin(w.y * TAU * .5); c *= mix(1., .95 + .08 * web, smoothstep(30., 70., hoch)); }
	// Naht quer über den Himmel, damit man sieht, dass es Stoff ist
	float naht = abs(q.y - .62 - .05 * sin(q.x * 1.3)); c *= 1. - .22 * smoothstep(.035, .0, naht); { float st = step(.42, fract(q.x * 9.)) * smoothstep(.012, .004, abs(naht - .05)); c = mix(c, vec3(1.08, .95, .72), st * .8); }
	// runde Lücke mit Tageslicht, zwei abgerissene Fäden am Rand
	vec3 lm = normalize(vec3(-.36, .86, -.36)); vec3 lx = normalize(cross(vec3(0., 1., 0.), lm)), ly = cross(lm, lx); vec2 l = vec2(dot(r, lx), dot(r, ly)) / max(dot(r, lm), .01) * 57.3; float rr = length(l);
	if (dot(r, lm) > 0.) { float rand = 6.4 + .22 * sin(atan(l.y, l.x) * 9.) + .1 * sin(atan(l.y, l.x) * 31.);
		c = mix(c, c * .62 + vec3(.10, .07, .03), smoothstep(2.0, .0, abs(rr - rand - .7)) * .8);
		vec3 licht = mix(vec3(1.6, 1.9, 2.3), vec3(3.4, 3.3, 3.0), smoothstep(7., 0., length(l - vec2(1.5, 1.)))); c = mix(c, licht, smoothstep(rand + .12, rand - .12, rr)); c += vec3(1., .95, .82) * .42 * exp(-max(rr - rand, 0.) * .13);
		for (int i = 0; i < 2; i++) { float s = float(i); float t = clamp((l.y + 6.) / -7.5, 0., 1.); float fx = mix(-2.6, 1.9, s) + (1.1 + s * .7) * sin(t * 3.2 + s * 2. + .3 * sin(zeit * .4 + s)) * t; float f = smoothstep(.34, .16, abs(l.x - fx)) * step(l.y, -5.4) * step(-6. - mix(6.6, 4.6, s), l.y); c = mix(c, vec3(.62, .10, .09) * (1. + .3 * sin(l.y * 9.)), f); } }
	if (rund > 0.) { vec2 g = vec2(az, hoch - 17.); float rr2 = length(g * vec2(1., 1.08)); float hauch = smoothstep(17., 4. + 9. * rund, rr2 + 5. * wolke(g * .16)); c = mix(c, vec3(1.02, 1.04, 1.05), hauch * rund * .85); // angehaucht, von der Mitte aus
		c += vec3(.9, .95, 1.) * rund * .35 * smoothstep(.7, .0, abs(rr2 - 18.)) * smoothstep(-.3, .9, dot(normalize(g + 1e-4), vec2(-.6, .8))); }
	// Hand auf dem Horizont
	vec2 hp = vec2(az + mix(58., 3., hebt), hoch - mix(13., 13.5, hebt)); hp = mat2(vec2(cos(hebt * .5), -sin(hebt * .5)), vec2(sin(hebt * .5), cos(hebt * .5))) * hp; if (abs(hp.x) < 40. + 30. * hebt && abs(hp.y) < 26. + 60. * hebt) { float d = hand(hp); float e = .25; vec2 g = vec2(hand(hp + vec2(e, 0.)) - d, hand(hp + vec2(0., e)) - d) / e;
		float arm = kapsel(hp, vec2(-9., 2.), mix(vec2(-46., -9.), vec2(-52., -62.), hebt), 5.4, mix(8., 11., hebt)); float innen = smoothstep(.0, -4.5, min(d, arm)); vec3 stoff = mix(vec3(.62, .60, .56), vec3(1.02, .97, .86), clamp(.45 + .55 * (d < arm ? g.y : .6) * (1. - innen) + .35 * innen, 0., 1.)); stoff *= .94 + .08 * wolke(hp * .9);
		stoff *= mix(vec3(1.), vec3(.86, .77, .64), hebt); if (arm < d) stoff *= vec3(.80, .86, .90); float bund = smoothstep(.5, .1, abs(hp.x + 11.5 + .2 * hp.y)); stoff = mix(stoff, vec3(.46, .50, .52), bund * .7);
		c = mix(c, mix(stoff, c, mix(.30, .08, hebt)), smoothstep(.28, -.1, min(d, arm))); }
	c = mix(c, vec3(dot(c, vec3(.33))) * 1.12 + .1, beschlag * smoothstep(35., 80., hoch) * (.45 + .3 * zug)); // sehr selten beschlägt es weit oben
	c = mix(c, dot(c, vec3(.3, .5, .2)) * traumfarbe * 1.25, traum * .55);
	c = mix(c, c * vec3(.10, .13, .24), nacht);
	c = mix(c, vec3(.42, .36, .34) * (1. - .8 * nacht), smoothstep(1.5, -5., hoch));
	if (weite > 0.) c = mix(c, weiter_himmel(EYEDIR, TIME), weite);
	COLOR = AT_CUBEMAP_PASS ? c * 1.05 : c;
}
