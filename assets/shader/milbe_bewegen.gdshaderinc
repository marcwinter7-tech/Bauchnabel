// Wie sich eine Milbe aus dem Volk bewegt. Einfache (milbe_fern) und schoene Fassung (milbe_nah) rechnen hiermit, darum liegen sie beim Ueberblenden genau uebereinander.
// zusatz: r = Gang (0 stehen, 1 laufen, 2 tragen, 3 jubeln), g = Tempo, b = Zufall. bein = Beinnummer / 10 + 0,1, sonst 0. kopf = wie weit es sich mit umschaut
mat2 dreh(float w) { float c = cos(w), s = sin(w); return mat2(vec2(c, s), vec2(-s, c)); }
void milbe_bewegen(inout vec3 p, inout vec3 n, float phase, float kopfteil, vec4 zusatz, float zeit) {
	float z = zusatz.b, gang = zusatz.r, tempo = max(zusatz.g, .001); vec3 op = p;
	float laufen = clamp(gang, 0., 1.) * (1. - clamp(gang - 2., 0., 1.)), tragen = clamp(gang - 1., 0., 1.) * (1. - clamp(gang - 2., 0., 1.)), jubel = clamp(gang - 2., 0., 1.); float t = zeit * 15.7 * mix(.75, 1., tempo) * tempo / max(tempo, .001) * mix(1., tempo, .6) + z * 40.;
	if (phase > .05) { // Bein: schwingt um die Huefte, hebt vorn an
		float bn = floor(phase * 10. + .5) - 1.; float ph = t + mod(bn, 2.) * PI + floor(bn / 2.) * 1.35; float lang = clamp((.17 - p.y) / .17, 0., 1.); float sch = sin(ph) * .075 * laufen; p.z += sch * lang; p.y += max(cos(ph), 0.) * .045 * laufen * lang; p.x += sign(p.x) * .02 * jubel * lang; p.y += .05 * jubel * max(sin(zeit * 13. + bn * 1.7 + z * 20.), 0.) * lang;
	} else {
		float ru = sin(zeit * (1.7 + z) + z * 30.); float w = sin(t * 2.) * .013 * laufen + ru * .006 * (1. - laufen); p.y += w * smoothstep(.10, .3, p.y); p.xz *= 1. - w * .8; // wippen, atmen
		mat2 roll = dreh(sin(t) * .07 * laufen + sin(zeit * 9. + z * 20.) * .16 * jubel); p.xy = roll * (p.xy - vec2(0., .12)) + vec2(0., .12); n.xy = roll * n.xy; mat2 nick = dreh(-.16 * tragen + .22 * jubel); p.zy = nick * (p.zy - vec2(0., .14)) + vec2(0., .14); n.zy = nick * n.zy;
		float zk = zeit * (.35 + .25 * z) + z * 17.; float a = fract(sin(floor(zk) * 12.9 + z * 78.) * 4375.5), b = fract(sin((floor(zk) + 1.) * 12.9 + z * 78.) * 4375.5); float bl = (mix(a, b, smoothstep(.72, .92, fract(zk))) - .5) * 1.7 * (1. - .75 * laufen) * (1. - jubel); mat2 kopf = dreh(bl * kopfteil); p.xz = kopf * p.xz; n.xz = kopf * n.xz; // schaut sich ruckartig um
		p.y += .012 * tragen * sin(t * 2. + 1.) * step(.45, op.y); }
	float hopp = abs(sin(zeit * 6.6 + z * 25.)); p.y += jubel * .24 * hopp; p.y *= 1. + jubel * (hopp - .5) * .14;
}
