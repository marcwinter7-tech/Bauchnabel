shader_type spatial;
// Rockos schwarze Lederjacke, riesengross. UV = Meter (x = Abstand von der Kante, y = laengs), COLOR.r = Schatten. takt 0..1 hebt das Buehnenlicht
render_mode ambient_light_disabled, cull_disabled;
#include "gemeinsam.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform float takt = 0.; uniform vec3 leder : source_color = vec3(.120, .108, .122); uniform vec3 futter : source_color = vec3(.42, .055, .10); uniform vec3 faden : source_color = vec3(.62, .55, .50); uniform vec3 licht_a : source_color = vec3(1., .30, .52); uniform vec3 licht_b : source_color = vec3(.16, .66, .74);
varying vec3 wp; varying vec3 wn; varying float ao;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); ao = COLOR.r; }
vec2 h2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
// Narben des Leders: weiche Kissen zwischen feinen Rillen. x = Abstand zur Rille, yz = Richtung zur Kissenmitte
vec3 narbe(vec2 p) { vec2 i = floor(p), f = fract(p); float a = 9., b = 9.; vec2 r = vec2(0.); for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 g = vec2(float(x), float(y)), d = g + .15 + .7 * h2(i + g) - f; float q = dot(d, d); if (q < a) { b = a; a = q; r = d; } else b = min(b, q); } return vec3(sqrt(b) - sqrt(a), r); }
void fragment() {
	vec3 n = normalize(wn) * (FRONT_FACING ? 1. : -1.); vec3 tx = normalize(cross(vec3(0., 0., 1.), n) + 1e-4), ty = cross(n, tx); vec2 p = UV; float px = max(fwidth(p.x), fwidth(p.y)); bool innen = p.x < -1.6 || !FRONT_FACING;
	float g1 = texture(rausch, vec3(p * .045, .3)).r, g2 = texture(rausch, vec3(p * .16, .6)).r; vec2 ver = vec2(g2 - .5, texture(rausch, vec3(p * .16, .15)).r - .5) * 1.1; vec3 na = narbe((p + ver) / .52); float fein = 1. - smoothstep(.06, .26, px); vec3 nb = narbe((p + ver) / .21 + 7.); float fei2 = 1. - smoothstep(.02, .09, px);
	float ri = smoothstep(-.05, .42, na.x), r2 = smoothstep(.0, .25, nb.x); vec2 nei = -na.yz * (1. - smoothstep(.1, .6, na.x)) * .38 * fein - nb.yz * (1. - r2) * .30 * fei2;
	vec3 a = leder * mix(.80, 1.30, g1) * mix(1., mix(.74, 1.04, ri), fein) * mix(1., mix(.82, 1.03, r2), fei2); float abrieb = smoothstep(.50, .72, g2 * .6 + g1 * .5) * .35 + .5 * exp(-pow((p.x - .6) / .55, 2.)); a = mix(a, vec3(.30, .24, .235), abrieb * mix(.6, ri, fein) * .55); float rauh = mix(.36, .52, g2) + .12 * (1. - ri) * fein; float spek = .5;
	// Doppelnaht neben der Kante und eine weiter aussen
	float qn = min(min(abs(p.x - 2.1), abs(p.x - 3.0)), min(abs(p.x - 14.2), abs(p.x - 15.1))); float st = fract(p.y / 1.25); float stich = smoothstep(.17, .11, qn) * smoothstep(.02, .10, st) * smoothstep(.86, .78, st); float zug = exp(-pow(qn / .45, 2.)) * (1. - stich); a *= 1. - .45 * zug; float w_ = sin((st - .44) * 7.4); nei.y += stich * w_ * .35; a = mix(a, faden * mix(.75, 1.1, smoothstep(.16, 0., qn)), stich); rauh = mix(rauh, .75, stich);
	float kap = exp(-pow((p.x - 14.65) / .22, 2.)); a *= 1. - .6 * kap;
	if (innen) { ri = 1.; float ka = abs(fract((p.x + p.y) / 7.) - .5), kb = abs(fract((p.x - p.y) / 7.) - .5); float st2 = max(exp(-pow((.5 - ka) * 7. / .22, 2.)), exp(-pow((.5 - kb) * 7. / .22, 2.))); a = futter * mix(.85, 1.15, g1) * (1. - .5 * st2); rauh = .38; nei = vec2((fract((p.x + p.y) / 7.) - .5) + (fract((p.x - p.y) / 7.) - .5), (fract((p.x + p.y) / 7.) - .5) - (fract((p.x - p.y) / 7.) - .5)) * .5; }
	n = normalize(n + tx * nei.x + ty * nei.y); vec3 v = normalize(CAMERA_POSITION_WORLD - wp); float fr = pow(1. - clamp(dot(n, v), 0., 1.), 4.); vec3 r = reflect(-v, n);
	// Buehnenlicht: zwei weiche Farbscheinwerfer spiegeln sich im Leder
	float la = pow(clamp(dot(r, normalize(vec3(-.75, .5, -.35))), 0., 1.), 9.), lb = pow(clamp(dot(r, normalize(vec3(.8, .42, -.3))), 0., 1.), 9.); vec3 sch = (licht_a * la + licht_b * lb) * (.30 + .30 * takt) + umgebungslicht(wp, r) * (.05 + .35 * fr); sch *= ao * mix(1., mix(.35, 1., ri), fein) * (1. - stich);
	ALBEDO = a; ROUGHNESS = rauh; SPECULAR = spek; METALLIC = 0.; NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz); EMISSION = a * umgebungslicht(wp, n) * ao * 1.2 + sch;
	vec3 e = EMISSION, al = ALBEDO; roentgen_an(al, e, n, v, 0., wp); ALBEDO = al; EMISSION = clamp(e, 0., 6.);
}
