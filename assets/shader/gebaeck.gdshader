shader_type spatial;
// Keks, Chip, Zwieback: koerniger Bruch, unregelmaessige Poren, gebackene Kruste. Eckpunktfarbe: r = Umgebungsschatten, g = Kante, b = Kruste (0 = heller Bruch, 1 = dunkel gebacken)
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable;
uniform vec3 farbe : source_color = vec3(.80, .55, .27); uniform vec3 kruste : source_color = vec3(.50, .23, .08); uniform vec3 hell : source_color = vec3(.95, .80, .55);
uniform float skala = 1.; uniform float korn = 1.; uniform float relief = 1.; uniform float poren = 1.; uniform float rau = .9; uniform float fett = 0.; uniform float durchschein = .1; uniform float fleck = 1.;
varying vec3 op; varying vec3 on; varying vec4 vc; varying mat3 tb;
const mat3 D1 = mat3(vec3(.36, .48, -.80), vec3(-.80, .60, 0.), vec3(.48, .64, .60)); const mat3 D2 = mat3(vec3(.60, 0., .80), vec3(-.64, .60, .48), vec3(-.48, -.80, .36));
float fbm(vec3 p) { p = D1 * p; return texture(rausch, p).r * .52 + texture(rausch, D2 * p * 2.13 + .3).r * .29 + texture(rausch, D1 * p * 4.37 + .7).r * .19; }
void vertex() { op = VERTEX * skala; on = NORMAL; vc = COLOR; tb = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz)); }
float loch(vec3 p) { vec3 q = p + (fbm(p * .7) - .5) * vec3(.9, .7, 1.1); float a = fbm(q * .50), b = fbm(q * 1.35 + 3.1); return smoothstep(.40, .27, a) * .9 + smoothstep(.40, .30, b) * .55; }
float hoehe(vec3 p) { return fbm(p * .42) * .60 + (1. - abs(fbm(p * 1.3 + 1.7) * 2. - 1.)) * .20 * korn + fbm(p * 3.1) * .10 * korn - loch(p) * .16 * poren; }
void fragment() {
	vec3 n = normalize(on); float e = .035, h = hoehe(op); vec3 g = (vec3(hoehe(op + vec3(e, 0, 0)), hoehe(op + vec3(0, e, 0)), hoehe(op + vec3(0, 0, e))) - h) / e; float nah = smoothstep(.9, .12, length(fwidth(op))); n = normalize(n - (g - dot(g, n) * n) * relief * mix(.25, 1., nah));
	float ko = fbm(op * 2.3), gr = fbm(op * .16 + 5.), l = loch(op) * poren, kr = clamp(vc.b + (gr - .5) * .9 * mix(-.12, 1., fleck) + (ko - .5) * .25 * fleck, 0., 1.);
	vec3 a = mix(mix(hell, farbe, smoothstep(.02, .42, kr)), kruste, smoothstep(.50, 1., kr)); a *= mix(1., mix(.74, 1.20, smoothstep(.30, .68, ko)), fleck); a = mix(a, hell, smoothstep(.62, .85, vc.g + (ko - .5) * .3) * .45); a = mix(a, a * a * .55, clamp(l, 0., 1.) * .75); a *= mix(.42, 1., smoothstep(.05, .75, vc.r));
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(tb * n), 0.)).xyz); if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = a; ROUGHNESS = mix(rau, .34, fett); SPECULAR = .35; AO = mix(.25, 1., vc.r) * mix(1., .6, clamp(l, 0., 1.)); AO_LIGHT_AFFECT = .4; BACKLIGHT = a * durchschein;
}
