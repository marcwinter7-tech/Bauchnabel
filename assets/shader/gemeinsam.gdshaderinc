// Gemeinsame Bausteine. Farben und Staerken kommen aus look.gd, nicht von hier.
#include "res://src/welt/boden_welle.gdshaderinc"
uniform vec3 licht_oben = vec3(.74, .76, .78);
uniform vec3 licht_unten = vec3(.52, .33, .26);
// Tiefe Schichten: Hoehe des Bodens, warmer Schein von unten, Restlicht am Boden. Gesetzt von Look.tiefe_setzen()
uniform float nabel_boden = -27.; uniform vec3 nabel_glut = vec3(0.); uniform float nabel_rest = .10; uniform vec3 nabel_ton = vec3(1.); // Farbstich je Schicht
// Umgebungslicht fuer lose Dinge: oben Zimmer, unten Rueckschein der Haut, im Nabel dunkler
// ab Schicht 5 liegt eine Decke darueber: die Sonne kommt dort nicht mehr hin (0), egal wie weit ihre Schatten reichen
float sonne_da(bool sonne, float y) { return sonne && nabel_boden < -60. && y < -50. ? 0. : 1.; }
// Milbenstadt: Karte mit dem Schein von Fenstern und Laternen (r = Helligkeit, g = Hoehe der Lichter). Setzt Look.stadt_licht()
uniform sampler2D stadt_karte : filter_linear, repeat_disable, hint_default_black; uniform vec3 stadtfarbe = vec3(1.36, .92, .54);
vec3 stadtlicht(vec3 ort, vec3 n) { if (nabel_boden > -90. || ort.y > -70.) return vec3(0.); vec2 k = textureLod(stadt_karte, (ort.xz + 20.) / 40., 0.).rg; float d = (ort.y - k.g) / 2.6; float hell = k.r / (1. + .35 * k.r); return stadtfarbe * hell * exp(-d * d) * (.62 - .38 * n.y * sign(d + .001) * min(1., abs(d) * 4.)); }
vec3 umgebungslicht(vec3 ort, vec3 n) {
	float r = length(ort.xz); float im_nabel = max(1. - smoothstep(16., 23., r), smoothstep(-3., -7., ort.y) * (1. - smoothstep(26., 32., r)));
	float tief = mix(1., mix(nabel_rest, .85, smoothstep(nabel_boden, -1., ort.y)), im_nabel);
	vec3 glut = nabel_glut * im_nabel * (1. - smoothstep(nabel_boden - 1., nabel_boden + 15., ort.y)) * (.72 - .28 * n.y);
	return mix(licht_unten, licht_oben, n.y * .5 + .5) * tief * mix(vec3(1.), nabel_ton, im_nabel) + glut + stadtlicht(ort, n);
}
// Roentgenbrille: 0 = aus, 1 = auf. Setzt Look.roentgen_setzen(). Welt wird tiefblau mit hellen Raendern, Metall leuchtet
uniform float roentgen = 0.;
void roentgen_an(inout vec3 a, inout vec3 e, vec3 n, vec3 v, float metall, vec3 ort) { if (roentgen <= 0.) return; float r = pow(1. - clamp(abs(dot(n, v)), 0., 1.), 2.2); float zeile = .93 + .07 * sin(ort.y * 40.); vec3 x = (vec3(.012, .045, .115) + vec3(.10, .34, .62) * r * .55 + vec3(.42, .86, 1.) * metall * (.10 + .55 * r)) * zeile; e = mix(e, x, roentgen); a *= 1. - roentgen; }
float zufall3(vec3 p) { p = fract(p * vec3(.1031, .1030, .0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float rau3(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f);
	return mix(mix(mix(zufall3(i), zufall3(i + vec3(1,0,0)), f.x), mix(zufall3(i + vec3(0,1,0)), zufall3(i + vec3(1,1,0)), f.x), f.y), mix(mix(zufall3(i + vec3(0,0,1)), zufall3(i + vec3(1,0,1)), f.x), mix(zufall3(i + vec3(0,1,1)), zufall3(i + vec3(1,1,1)), f.x), f.y), f.z); }

// Schlammsee: alles, was unter dem alten Stand lag, traegt eine Schlammschicht. oben = alter Stand, jetzt = heutiger Spiegel. Rueckgabe x = Schlamm, y = nasser Glanz
uniform float schlamm_oben = -999.; uniform float schlamm_jetzt = -999.; uniform vec3 schlammfarbe : source_color = vec3(.17, .12, .10);
vec2 schlammrand(sampler3D ra, vec3 w, inout vec3 a, float haftet) { if (w.y > schlamm_oben + 3.) return vec2(0.);
	float la = (texture(ra, vec3(w.x * .07, w.y * .05, w.z * .07)).r - .5) * 5. + (texture(ra, vec3(w.x * .24, w.y * .12, w.z * .24)).r - .5) * 1.8 + (texture(ra, w * .8).r - .5) * .35; la *= mix(.35, 1., haftet); float ue = schlamm_oben + la - w.y; float nass = smoothstep(0., .10, ue); float tr = smoothstep(schlamm_jetzt + 1.2, schlamm_jetzt + 5., w.y + la);
	float rippe = texture(ra, vec3(w.x * .06, w.y * .55, w.z * .06)).r; float loch = smoothstep(.60, .70, texture(ra, w * .11).r) * tr; nass *= 1. - loch * .8; nass *= mix(1., haftet * smoothstep(.62, .40, texture(ra, w * .31).r), tr * (1. - haftet)); a = mix(a, schlammfarbe * mix(1., 2.1, tr) * mix(.75, 1.25, rippe), nass * .94); a *= 1. - .45 * smoothstep(.30, .0, abs(ue)) * (1. - nass * .5); return vec2(nass, nass * (1. - tr)); }
