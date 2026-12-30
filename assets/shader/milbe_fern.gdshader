shader_type spatial;
// Milbenvolk als MultiMesh (milbe_fern.glb, ein Netz). Farbfelder aus Eckpunktfarbe b, Beine aus r (Phase), Kopf aus g, Umgebungsschatten a
// Zusatzwerte je Milbe: r = Gang (0 stehen, 1 laufen, 2 tragen, 3 jubeln; Zwischenwerte blenden weich; 4 wippen im Takt, 5 Haende hoch und schwenken), g = Tempo (1 = 0,6 m/s), b = Zufall 0..1, a = Farbe 0..1
render_mode ambient_light_disabled, diffuse_burley;
#include "gemeinsam.gdshaderinc"
uniform vec3 hut : source_color = vec3(.54, .33, .15); uniform float volk = 1.; instance uniform vec4 fell : source_color = vec4(.95, .86, .68, 1.); // volk 0: Farbe aus fell statt aus Zusatzwert a
uniform float takt = 0.; uniform float laola = -1.; uniform vec2 laola_mitte = vec2(0.); // takt: laufende Schlaege (Zahl steigt je Schlag um 1); laola: Winkel der Welle in Umdrehungen 0..1, unter 0 aus
uniform float nachtglanz = .35; varying vec3 wp; varying vec3 wn; varying flat vec3 fa; varying flat float fe; varying vec3 op;
const vec3 FELL[8] = vec3[](vec3(.88, .72, .48), vec3(.80, .42, .22), vec3(.42, .24, .15), vec3(.86, .80, .70), vec3(.62, .30, .32), vec3(.30, .42, .44), vec3(.82, .56, .20), vec3(.50, .40, .48));
const vec3 HUT[6] = vec3[](vec3(.54, .33, .15), vec3(.66, .08, .04), vec3(.03, .20, .23), vec3(.75, .42, .07), vec3(.28, .45, .25), vec3(.62, .28, .34));
mat2 dreh(float w) { float c = cos(w), s = sin(w); return mat2(vec2(c, s), vec2(-s, c)); }
void vertex() {
	int i = int(round(COLOR.b * 8.)); float z = INSTANCE_CUSTOM.b, gang0 = INSTANCE_CUSTOM.r, wippe = gang0 > 3.5 ? 1. : 0., hoch = gang0 > 4.5 ? 1. : 0., gang = gang0 > 3.5 ? 0. : gang0, tempo = max(INSTANCE_CUSTOM.g, .001); vec3 pelz = mix(fell.rgb, FELL[int(INSTANCE_CUSTOM.a * 7.999)] * mix(.85, 1.12, fract(z * 7.1)), volk); fe = i == 2 ? 1. : 0.;
	fa = i == 0 ? pelz : i == 1 ? vec3(.93, .90, .82) : i == 2 ? vec3(.012, .012, .015) : i == 3 ? vec3(.68, .06, .03) : i == 4 ? vec3(.008, .11, .13) : i == 5 ? vec3(.80, .66, .46) : i == 6 ? mix(hut, HUT[int(fract(z * 13.7) * 5.999)], volk) : vec3(.80, .13, .05);
	float laufen = clamp(gang, 0., 1.) * (1. - clamp(gang - 2., 0., 1.)), tragen = clamp(gang - 1., 0., 1.) * (1. - clamp(gang - 2., 0., 1.)), jubel = clamp(gang - 2., 0., 1.); float t = TIME * 15.7 * mix(.75, 1., tempo) * tempo / max(tempo, .001) * mix(1., tempo, .6) + z * 40.; vec3 p = VERTEX, n = NORMAL; op = p;
	float welle = 0.; if (laola >= 0.) { vec2 q = (MODEL_MATRIX * vec4(0., 0., 0., 1.)).xz - laola_mitte; float d = fract(atan(q.y, q.x) / TAU - laola + .5 + (z - .5) * .012) - .5; welle = exp(-d * d * 620.); hoch = max(hoch, smoothstep(.15, .7, welle)); }
	float tk = (takt + (z - .5) * .16) * PI, bt = pow(abs(cos(tk)), 1.6), sw = sin(tk) * wippe;
	float phase = COLOR.r; if (phase > .05) { // Bein: schwingt um die Huefte, hebt vorn an
		float bn = floor(phase * 10. + .5) - 1.; float ph = t + mod(bn, 2.) * PI + floor(bn / 2.) * 1.35; float lang = clamp((.17 - p.y) / .17, 0., 1.); float sch = sin(ph) * .075 * laufen; p.z += sch * lang; p.y += max(cos(ph), 0.) * .045 * laufen * lang; p.x += sign(p.x) * .02 * jubel * lang; if (bn > 5.5 && hoch > 0.) { float ob = clamp((p.y - .15) / .13, 0., 1.); p.y += (.10 + .26 * ob) * hoch; p.x += sign(p.x) * .05 * hoch + sin(tk + z * 1.2) * .11 * ob * hoch; p.z -= .05 * hoch; } p.y += .05 * jubel * max(sin(TIME * 13. + bn * 1.7 + z * 20.), 0.) * lang;
	} else {
		float ru = sin(TIME * (1.7 + z) + z * 30.); float w = sin(t * 2.) * .013 * laufen + ru * .006 * (1. - laufen); p.y += w * smoothstep(.10, .3, p.y); p.xz *= 1. - w * .8; // wippen, atmen
		mat2 roll = dreh(sin(t) * .07 * laufen + sin(TIME * 9. + z * 20.) * .16 * jubel); p.xy = roll * (p.xy - vec2(0., .12)) + vec2(0., .12); n.xy = roll * n.xy; mat2 nick = dreh(-.16 * tragen + .22 * jubel); p.zy = nick * (p.zy - vec2(0., .14)) + vec2(0., .14); n.zy = nick * n.zy;
		float zk = TIME * (.35 + .25 * z) + z * 17.; float a = fract(sin(floor(zk) * 12.9 + z * 78.) * 4375.5), b = fract(sin((floor(zk) + 1.) * 12.9 + z * 78.) * 4375.5); float bl = (mix(a, b, smoothstep(.72, .92, fract(zk))) - .5) * 1.7 * (1. - .75 * laufen) * (1. - jubel); mat2 kopf = dreh(bl * COLOR.g); p.xz = kopf * p.xz; n.xz = kopf * n.xz; // schaut sich ruckartig um
		p.x += sw * .055 * smoothstep(.1, .5, op.y); p.y -= wippe * (1. - bt) * .050 * smoothstep(.10, .3, op.y); p.xz *= 1. + wippe * (1. - bt) * .05;
		p.y += .012 * tragen * sin(t * 2. + 1.) * step(.45, op.y); }
	float hopp = abs(sin(TIME * 6.6 + z * 25.)); p.y += jubel * .24 * hopp; p.y *= 1. + jubel * (hopp - .5) * .14;
	p.y += welle * .62; p.y *= 1. + welle * .10;
	VERTEX = p; NORMAL = normalize(n + 1e-5); wp = (MODEL_MATRIX * vec4(p, 1.)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.)).xyz);
}
void fragment() {
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.)).xyz), w = normalize(wn); float ra = pow(1. - clamp(dot(w, v), 0., 1.), 2.4), nacht = nabel_boden < -90. ? nachtglanz : 0.; vec3 a = fa * .85; ALBEDO = a; ROUGHNESS = mix(.85, .12, fe); SPECULAR = mix(.15, .6, fe);
	EMISSION = a * umgebungslicht(wp, w) * mix(.35, 1.05, COLOR.a) + (a * .7 + .06) * ra * (umgebungslicht(wp, w) * 1.2 + vec3(1., .72, .42) * nacht) * (1. - fe) + fe * vec3(1., .85, .65) * smoothstep(.93, .97, dot(reflect(-v, w), normalize(vec3(.3, .85, .35)))) * .9;
}
