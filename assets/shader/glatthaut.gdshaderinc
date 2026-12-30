// Glattrasur: Rot = glatt, Gruen = Schaum. Bild 576 x 288 deckt x -36..36, z 10..46 ab. Look.glatt_maske_setzen(bild), Look.glanzlauf_setzen(0..1)
uniform sampler2D glatt_maske : filter_linear, repeat_disable, hint_default_black; uniform bool glatt_an = false; uniform float glanzlauf = 0.;
const vec2 SCHAUM_SONNE = vec2(-.64, -.77); // dort steht die Sonne
vec2 glatt_uv(vec2 xz) { return (xz - vec2(-36., 10.)) / vec2(72., 36.); }
vec2 glatt_wert(vec2 xz) { vec2 u = glatt_uv(xz); return (u.x > 0. && u.x < 1. && u.y > 0. && u.y < 1.) ? textureLod(glatt_maske, u, 0.).rg : vec2(0.); }
// vier versetzte Proben: glaettet die Treppen des groben Bildes, Kanten werden saubere Kurven
vec2 glatt_weich(vec2 xz) { const float o = .085; return .25 * (glatt_wert(xz + vec2(o, o)) + glatt_wert(xz + vec2(-o, o)) + glatt_wert(xz + vec2(o, -o)) + glatt_wert(xz - vec2(o, o))); }
// Haare und Stoppeln stehen nur ausserhalb der Bahn
float glatt_haar(vec2 xz) { return glatt_an ? step(glatt_wert(xz).r, .42) : 1.; }
// Haut: a = Farbe, kn = Unebenheit, liefert vec4(glatt, Kante, Creme, Glanzlauf)
vec4 glatt_haut(sampler3D ra, vec3 w, inout vec3 a, inout vec3 kn, vec3 hf, float poren) {
	if (!glatt_an) return vec4(0.);
	vec2 e = vec2(.09, 0.); float m = glatt_weich(w.xz).r; vec2 gr = vec2(glatt_weich(w.xz + e.xy).r - glatt_weich(w.xz - e.xy).r, glatt_weich(w.xz + e.yx).r - glatt_weich(w.xz - e.yx).r) / .18; float gl = length(gr);
	float ab = (m - .5) / max(gl, .8); // Abstand zur Bahnkante in Metern
	float px = max(fwidth(ab), .004); float g = smoothstep(-px, px, ab); float kante = gl > .8 ? exp(-ab * ab / .0010) : 0.;
	float gross = texture(ra, w * .045 + .2).r, zart = texture(ra, w * .21 + .6).r; vec3 grau = vec3(dot(a, vec3(.35, .45, .2)));
	vec3 sauber = mix(a, hf, .34); sauber = mix(sauber, hf * vec3(1.03, .90, .86), .42 * smoothstep(.62, .38, gross)); sauber *= vec3(1.0, .985, .98) * (1. + .16 * (zart - .5)); // gleichmaessig, hell, gut durchblutet
	a = mix(a, sauber, g); kn = mix(kn, kn * .30, g); // feine Poren bleiben, sonst sieht es nach Plastik aus
	vec3 zur = gl > .01 ? vec3(gr.x, 0., gr.y) / gl : vec3(0.); kn += zur * (exp(-(ab + .035) * (ab + .035) / .0009) * -.55 + kante * .25) * step(.8, gl); // kleine Stufe: aussen stehen die Stoppeln, innen ist es glatt
	a *= 1. - .16 * exp(-(ab + .05) * (ab + .05) / .0022) * step(.8, gl) * (1. - g);
	float creme = g * (.62 + .38 * smoothstep(.35, .65, texture(ra, vec3(w.x * .11, .4, w.z * .11)).r));
	// weicher Schatten des dicken Schaums auf der Haut: ringsum schmal, von der Sonne weg breiter
	float sf = 0.; for (int i = 0; i < 6; i++) { float wi = float(i) * 1.0472; sf += glatt_wert(w.xz + vec2(cos(wi), sin(wi)) * .20).g; } sf /= 6.; float sl = glatt_wert(w.xz + SCHAUM_SONNE * .22).g * .6 + glatt_wert(w.xz + SCHAUM_SONNE * .42).g * .4; a *= mix(vec3(1.), vec3(.60, .42, .42), clamp(sf * .75 + sl * .55, 0., 1.));
	float lauf = 0.; if (glanzlauf > 0. && glanzlauf < 1.) { float p = dot(w.xz, vec2(.94, .34)) + 2.2 * (gross - .5); float lm = mix(-34., 52., glanzlauf); float x = p - lm; lauf = g * (1.5 * exp(-x * x / 1.8) + .6 * exp(-(x + 3.4) * (x + 3.4) / 1.2)) * smoothstep(0., .06, glanzlauf) * smoothstep(1., .94, glanzlauf); }
	return vec4(g, kante, creme, lauf);
}
