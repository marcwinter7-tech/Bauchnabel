shader_type spatial;
// Brunos weisses Hochzeitshemd von innen: feine Leinenbindung, durchscheinend. licht 0..1 = Tageslicht von draussen, licht_farbe. Falten wandern langsam mit seinem Atem (atem = Weg in m)
render_mode ambient_light_disabled, cull_disabled;
#include "gemeinsam.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform float licht : hint_range(0., 1.) = 1.; uniform vec3 licht_farbe : source_color = vec3(1., .86, .66); uniform vec3 stoff : source_color = vec3(.90, .88, .85); uniform vec3 schatten : source_color = vec3(.50, .44, .47); uniform float atem = .5; uniform float wandern = 1.;
varying vec3 op; varying vec3 wp; varying vec3 wn; varying float ao; varying float saum;
float welle(vec2 p, float z_) { float a = textureLod(rausch, vec3(p * vec2(.016, .009) + vec2(z_ * .010, z_ * .004), z_ * .006), 0.).r - .5; float b = textureLod(rausch, vec3(p * vec2(.045, .020) - vec2(z_ * .017, 0.), .4 + z_ * .010), 0.).r - .5; return a * 3.4 + b * 1.1; }
void vertex() {
	op = VERTEX; ao = COLOR.r; saum = COLOR.g; float t = TIME * wandern; float am = smoothstep(0., 7., UV.x) * (1. - exp(-pow(length(vec2(VERTEX.x, abs(VERTEX.y) - 19.)) / 9., 2.))); float e = .5; float h = welle(VERTEX.xy, t); vec2 g = vec2(welle(VERTEX.xy + vec2(e, 0.), t) - h, welle(VERTEX.xy + vec2(0., e), t) - h) / e; g *= am;
	VERTEX.z += h * am + atem * sin(TIME * .9) * (1. - VERTEX.y * VERTEX.y / 3600.); vec3 n = NORMAL; float si = sign(n.z + 1e-5); n = normalize(n * si + vec3(-g, 0.)) * si; NORMAL = n; ao *= 1. - .22 * clamp(-h * am, 0., 1.); wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * n);
}
void fragment() {
	vec3 n = normalize(wn) * (FRONT_FACING ? 1. : -1.); vec2 p = UV * vec2(1., 1.); float d = length(VERTEX);
	// Leinwandbindung: Kette und Schuss, mal dicker, mal duenner. Weit weg glatt
	vec2 q = p / .16; vec2 dick = vec2(texture(rausch, vec3(floor(q.x) * .171, q.y * .02, .2)).r, texture(rausch, vec3(floor(q.y) * .173, q.x * .02, .7)).r); vec2 f = fract(q) - .5; float ober = mod(floor(q.x) + floor(q.y), 2.); float px = max(fwidth(q.x), fwidth(q.y)); float fein = 1. - smoothstep(.25, .8, px); vec2 ru = 1. - pow(abs(f) * 2., vec2(2.)); float hk = ober > .5 ? ru.x * (.6 + .4 * ru.y) : ru.y * (.6 + .4 * ru.x); float loch = smoothstep(.38, .50, abs(f.x)) * smoothstep(.38, .50, abs(f.y));
	vec3 tx = normalize(cross(vec3(0., 1., 0.), n) + 1e-4), ty = cross(n, tx); n = normalize(n + (ober > .5 ? tx * f.x : ty * f.y) * .55 * fein); vec3 a = stoff * mix(1., .80 + .22 * hk, fein) * mix(.95, 1.05, .5 * (dick.x + dick.y)) ;
	// Saumnaht: Doppelstepp bei 4,6 m und am Rand
	float na = min(abs(p.x - 4.7), abs(p.x - .75)); float st = fract(p.y / 1.15); float stich = smoothstep(.13, .07, na) * smoothstep(.02, .10, st) * smoothstep(.84, .76, st); float zug = exp(-pow(na / .38, 2.)) * (1. - stich); a = mix(a, vec3(.93, .90, .84), stich); a *= 1. - .16 * zug; n = normalize(n + tx * sign(p.x - 4.7) * zug * .30 * step(abs(p.x - 4.7), 1.));
	float dopp = saum > .5 ? .52 : 1.; // umgeschlagen = doppelt = dunkler im Gegenlicht
	vec3 vw = normalize(CAMERA_POSITION_WORLD - wp); float falt = clamp(1. - abs(dot(n, vw)), 0., 1.); float dichte = mix(.70 + .55 * texture(rausch, vec3(p * .30, .1)).r * .6, 1., .3); float durch = licht * dopp * dichte * mix(1., .55, falt) * mix(1., 1.35, loch * fein) * (.55 + .45 * ao) * (1. + .45 * (dot(n, vec3(.35, .55, .0))));
	vec3 warm = mix(licht_farbe * vec3(1., .74, .56), licht_farbe, smoothstep(.25, .9, durch)); a = mix(a * schatten * 1.6, a, ao); ALBEDO = a; ROUGHNESS = .92; SPECULAR = .1; NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz); EMISSION = a * umgebungslicht(wp, n) * ao * .8 + a * warm * durch * .92;
}
void light() { float n = dot(NORMAL, LIGHT); DIFFUSE_LIGHT += (clamp((n + .3) / 1.3, 0., 1.) + .35 * clamp((-n + .2) / 1.2, 0., 1.)) * ATTENUATION * LIGHT_COLOR / PI; }
