shader_type spatial;
// Milbenvolk als MultiMesh (milbe_fern.glb, ein Netz). Farbfelder aus Eckpunktfarbe b, Beine aus r (Phase), Kopf aus g, Umgebungsschatten a
// Zusatzwerte je Milbe: r = Gang (0 stehen, 1 laufen, 2 tragen, 3 jubeln; Zwischenwerte blenden weich), g = Tempo (1 = 0,6 m/s), b = Zufall 0..1, a = Farbe 0..1
render_mode ambient_light_disabled, diffuse_burley;
#include "gemeinsam.gdshaderinc"
#include "milbe_bewegen.gdshaderinc"
uniform vec3 hut : source_color = vec3(.54, .33, .15); uniform float volk = 1.; instance uniform vec4 fell : source_color = vec4(.95, .86, .68, 1.); // volk 0: Farbe aus fell statt aus Zusatzwert a
uniform float nachtglanz = .35; varying vec3 wp; varying vec3 wn; varying flat vec3 fa; varying flat float fe; varying vec3 op;
const vec3 FELL[8] = vec3[](vec3(.88, .72, .48), vec3(.80, .42, .22), vec3(.42, .24, .15), vec3(.86, .80, .70), vec3(.62, .30, .32), vec3(.30, .42, .44), vec3(.82, .56, .20), vec3(.50, .40, .48));
const vec3 HUT[6] = vec3[](vec3(.54, .33, .15), vec3(.66, .08, .04), vec3(.03, .20, .23), vec3(.75, .42, .07), vec3(.28, .45, .25), vec3(.62, .28, .34));
void vertex() {
	int i = int(round(COLOR.b * 8.)); float z = INSTANCE_CUSTOM.b; vec3 pelz = mix(fell.rgb, FELL[int(INSTANCE_CUSTOM.a * 7.999)] * mix(.85, 1.12, fract(z * 7.1)), volk); fe = i == 2 ? 1. : 0.;
	fa = i == 0 ? pelz : i == 1 ? vec3(.93, .90, .82) : i == 2 ? vec3(.012, .012, .015) : i == 3 ? vec3(.68, .06, .03) : i == 4 ? vec3(.008, .11, .13) : i == 5 ? vec3(.80, .66, .46) : i == 6 ? mix(hut, HUT[int(fract(z * 13.7) * 5.999)], volk) : vec3(.80, .13, .05);
	vec3 p = VERTEX, n = NORMAL; op = p; milbe_bewegen(p, n, COLOR.r, COLOR.g, INSTANCE_CUSTOM, TIME);
	if (COLOR.a < 0.) p -= n * .02; if (COLOR.a == 0.) p = vec3(0.); // Farbwert a der Milbe: -1 = die schoene Fassung blendet gerade darueber, 0 = sie steht ganz da (milbennaehe.gd)
	VERTEX = p; NORMAL = normalize(n + 1e-5); wp = (MODEL_MATRIX * vec4(p, 1.)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.)).xyz);
}
void fragment() {
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.)).xyz), w = normalize(wn); float ra = pow(1. - clamp(dot(w, v), 0., 1.), 2.4), nacht = nabel_boden < -90. ? nachtglanz : 0.; vec3 a = fa * .85; ALBEDO = a; ROUGHNESS = mix(.85, .12, fe); SPECULAR = mix(.15, .6, fe);
	EMISSION = a * umgebungslicht(wp, w) * mix(.35, 1.05, abs(COLOR.a)) + (a * .7 + .06) * ra * (umgebungslicht(wp, w) * 1.2 + vec3(1., .72, .42) * nacht) * (1. - fe) + fe * vec3(1., .85, .65) * smoothstep(.93, .97, dot(reflect(-v, w), normalize(vec3(.3, .85, .35)))) * .9;
}
