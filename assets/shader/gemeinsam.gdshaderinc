// Gemeinsame Bausteine. Farben und Staerken kommen aus look.gd, nicht von hier.
#include "res://src/welt/boden_welle.gdshaderinc"
uniform vec3 licht_oben = vec3(.74, .76, .78);
uniform vec3 licht_unten = vec3(.52, .33, .26);
// Umgebungslicht fuer lose Dinge: oben Zimmer, unten Rueckschein der Haut, im Nabel dunkler
vec3 umgebungslicht(vec3 ort, vec3 n) {
	float im_nabel = 1. - smoothstep(16., 23., length(ort.xz));
	float tief = mix(1., mix(.10, .85, smoothstep(-27., -1., ort.y)), im_nabel);
	return mix(licht_unten, licht_oben, n.y * .5 + .5) * tief;
}
float zufall3(vec3 p) { p = fract(p * vec3(.1031, .1030, .0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float rau3(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f);
	return mix(mix(mix(zufall3(i), zufall3(i + vec3(1,0,0)), f.x), mix(zufall3(i + vec3(0,1,0)), zufall3(i + vec3(1,1,0)), f.x), f.y), mix(mix(zufall3(i + vec3(0,0,1)), zufall3(i + vec3(1,0,1)), f.x), mix(zufall3(i + vec3(0,1,1)), zufall3(i + vec3(1,1,1)), f.x), f.y), f.z); }
