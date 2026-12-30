// Eine Farbe fuer alle Haarsorten. Die Farben selbst setzt look.gd (globale Werte, linear, haar_wurzel, haar_mitte, haar_spitze, Alpha ungenutzt).
global uniform vec4 haar_wurzel; global uniform vec4 haar_mitte; global uniform vec4 haar_spitze;
vec3 haar_farbe(float laengs, float zufall) {
	vec3 a = laengs < .4 ? mix(haar_wurzel.rgb, haar_mitte.rgb, smoothstep(0., .4, laengs)) : mix(haar_mitte.rgb, haar_spitze.rgb, smoothstep(.4, 1., laengs));
	a *= .62 + .65 * zufall; return mix(a, a * vec3(1.15, .85, .7), fract(zufall * 7.3) * .5); }
// Rueckgabe: x diffus, danach Durchlicht und Glanz getrennt nutzbar in light()
vec3 haar_streulicht(vec3 n, vec3 v, vec3 l) { float nl = dot(n, l); float gegen = pow(clamp(dot(v, -l), 0., 1.), 5.); float duenn = pow(clamp(1. - abs(dot(n, v)), 0., 1.), 1.5); return vec3(clamp((nl + .3) / 1.3, 0., 1.)) + vec3(2., 1.2, .67) * gegen * (.25 + duenn); }
float haar_glanz(vec3 n, vec3 v, vec3 l) { vec3 h = normalize(v + l + 1e-5); float nh = max(dot(n, h), 0.), f = .04 + .96 * pow(clamp(1. - dot(v, h), 0., 1.), 5.); return (pow(nh, 70.) * .8 + pow(nh, 16.) * .14 + f * pow(nh, 30.) * 2.) * smoothstep(-.1, .3, dot(n, l)); }
// ein Halm schmaler als ein Bildpunkt: am Rand hochgerechnete Werte koennen ungueltig werden
vec3 gueltig(vec3 v) { return dot(v, v) < 1e8 ? v : vec3(0.); }
