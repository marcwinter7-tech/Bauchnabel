shader_type sky;
// Platzhalter für den Raum hinter der Bühne: warmes Dunkel, ein Türspalt zur Bühne, ein Schminkspiegel mit Glühbirnen, Plakate
uniform float takt = 0.;
float kasten(vec2 p, vec2 m, vec2 h, float w) { vec2 q = abs(p - m) - h; return 1. - smoothstep(0., w, max(q.x, q.y)); }
void sky() {
	vec2 g = vec2(atan(EYEDIR.x, -EYEDIR.z), asin(EYEDIR.y)) * 180. / PI;
	vec3 c = mix(vec3(.40, .22, .18), vec3(.17, .09, .13), smoothstep(5., 65., g.y));
	c *= .85 + .15 * smoothstep(-.2, .2, sin(g.x * .55)); // Bretterwand
	c = mix(c, vec3(.16, .09, .07), smoothstep(2., -4., g.y)); // Boden
	c += vec3(.9, .5, .28) * .55 * exp(-dot((g - vec2(48., 26.)) / vec2(38., 26.), (g - vec2(48., 26.)) / vec2(38., 26.))); // Lampe über dem Spiegel
	// Türspalt: dahinter leuchtet die Bühne
	float tuer = kasten(g, vec2(-52., 20.), vec2(3.4, 21.), .5);
	vec3 buehne = mix(vec3(2.6, .5, 1.5), vec3(.4, 1.9, 2.1), smoothstep(4., 36., g.y)) * (1. + .35 * takt);
	c = mix(c, buehne, tuer);
	c += vec3(.75, .22, .5) * (.5 + .25 * takt) * exp(-abs(g.x + 52.) * .07) * smoothstep(-15., 5., g.y) * smoothstep(75., 25., g.y);
	// Schminkspiegel
	vec2 s = g - vec2(50., 21.);
	c = mix(c, vec3(.34, .19, .11), kasten(s, vec2(0.), vec2(15.5, 12.5), .3));
	c = mix(c, vec3(.42, .40, .42) + .1 * smoothstep(.0, .4, sin((s.x + s.y) * .35)), kasten(s, vec2(0.), vec2(12.5, 9.5), .3));
	for (int i = 0; i < 7; i++) for (int k = 0; k < 2; k++) {
		vec2 o = vec2(-12.6 + 4.2 * float(i), k == 0 ? 11. : -11.); float r = length(s - o);
		c = mix(c, vec3(4.5, 3.4, 2.1), smoothstep(1.15, .8, r)); c += vec3(1., .62, .3) * .25 * exp(-r * .55); }
	// Tourplakate
	for (int i = 0; i < 4; i++) {
		vec2 o = vec2(82. + 22. * float(i), 22. + 4. * sin(float(i) * 2.3)); vec2 p = g - o; vec3 f = i % 2 == 0 ? vec3(.62, .16, .26) : vec3(.10, .36, .38);
		c = mix(c, f, kasten(p, vec2(0.), vec2(7., 10.), .3)); c = mix(c, vec3(.85, .68, .35), kasten(p, vec2(0., 4.5), vec2(5., 1.6), .3)); c = mix(c, vec3(.75, .62, .55), smoothstep(3.6, 3.3, length(p + vec2(0., 2.5)))); }
	COLOR = AT_CUBEMAP_PASS ? c * 2.2 + vec3(.16, .13, .13) : c; // die Lampen hinter der Bühne füllen die Schatten auf
}
