shader_type spatial;
// Wolken aus Schurwolle (Schicht 19). INSTANCE_CUSTOM: r = Laune 0 (dunkelgrau) bis 1 (weiß), g = Leuchten im Inneren, b = Eis, a = Zufall.
// Eckpunktfarbe = Tiefe der Falten. Weich nur am Rand, sonst wird es auf schwachen Karten zu langsam. Nichts hier macht das Bild selbst hell.
render_mode ambient_light_disabled, depth_prepass_alpha, cull_back, shadows_disabled;
#include "res://src/welt/boden_welle.gdshaderinc"
#include "wolkenhimmel.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform sampler2D faser : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool instanz = true; uniform float laune = 1.; uniform float leuchten = 0.; uniform bool boden_folgen = false; uniform float schwebt = 0.; uniform float kachel = .5; uniform float weich = .34; uniform float dunst = 1.; uniform float ader_mass = .10; uniform float ader_weich = .05;
uniform bool hoehenfeld = false; uniform sampler2D hoehen : filter_linear, repeat_disable; uniform float quillt = .06; uniform vec4 fahrt[4]; // fahrt: Löcher und Furchen, xyz + Stärke
varying vec3 wp; varying vec3 wn; varying flat vec4 cu; varying float falte; varying vec3 ton;
float h(vec2 p) { return texture(hoehen, (p + 20.25) / 40.5).r; }
void vertex() {
	cu = instanz ? INSTANCE_CUSTOM : vec4(laune, leuchten, 0., .3); falte = max(max(COLOR.r, COLOR.g), max(COLOR.b, .001)); ton = COLOR.rgb / falte;
	if (hoehenfeld) { vec2 p = VERTEX.xz; VERTEX.y = h(p); NORMAL = normalize(vec3(h(p - vec2(.5, 0.)) - h(p + vec2(.5, 0.)), 1., h(p - vec2(0., .5)) - h(p + vec2(0., .5)))); float r = textureLod(rausch, vec3(p * .16, VERTEX.y * .1), 0.).r; VERTEX.y += (r - .5) * .7; falte = smoothstep(.2, .7, r); ton = vec3(1.); }
	else { float r = textureLod(rausch, VERTEX * .35 + cu.a * 5. + TIME * .006, 0.).r; VERTEX += NORMAL * (r - .5) * quillt * 2.; }
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	if (schwebt > 0.) wp.y += schwebt * (1. + .35 * sin(TIME * .9 + cu.a * 40. + MODEL_MATRIX[3].x * 3.));
	if (boden_folgen) wp.y += boden_versatz(MODEL_MATRIX[3].xz); if (hoehenfeld) wp.y += boden_versatz(wp.xz);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(wp, 1.); }
void fragment() {
	vec3 n = normalize(wn); vec3 v = normalize(CAMERA_POSITION_WORLD - wp); float d = length(CAMERA_POSITION_WORLD - wp); float nah = smoothstep(34., 5., d);
	vec3 q = wp * .13 + cu.a * 3.; vec3 k = vec3(texture(rausch, q).r, texture(rausch, q + .37).r, texture(rausch, q + .71).r) - .5; vec3 k2 = vec3(texture(rausch, q * 4.).r, texture(rausch, q * 4. + .3).r, texture(rausch, q * 4. + .6).r) - .5;
	vec3 g = normalize(n + k * .9 + k2 * .45 * nah);
	vec3 bl = abs(n); bl /= bl.x + bl.y + bl.z; float fa = texture(faser, wp.zy * kachel).r * bl.x + texture(faser, wp.xz * kachel).r * bl.y + texture(faser, wp.xy * kachel).r * bl.z; // Fasern
	float la = clamp(cu.r, 0., 1.); vec3 grau = mix(vec3(.115, .135, .20), vec3(.36, .39, .47), smoothstep(-.2, 1., g.y * .5 + fa * .5)); vec3 weiss = mix(vec3(.90, .915, .95), vec3(1., .985, .955), fa);
	vec3 a = mix(grau, weiss, smoothstep(0., 1., la)); a *= ton; a *= mix(.62, 1., min(falte, 1.)) * mix(1., .84 + .3 * fa, .35 + .65 * nah);
	a = mix(a, vec3(.70, .88, .98), cu.b * .7);
	vec3 oben = weiter_himmel(vec3(0., 1., 0.), 0.) * .55 + .34 * (1. - dunkel * .8), unten = mix(vec3(.46, .56, .74), vec3(.52, .40, .48), tag) * (1. - dunkel * .75);
	vec3 um = mix(unten, oben + mix(vec3(.12, .10, .06), vec3(.26, .10, .02), tag), g.y * .5 + .5) * .82;
	float rand = pow(1. - clamp(dot(n, v), 0., 1.), 2.4); float gegen = pow(max(dot(-v, normalize(sonne)), 0.), 3.); // Licht scheint durch dünne Ränder
	vec3 e = a * um; e += mix(vec3(1., .95, .86), vec3(1.3, .62, .34), tag) * rand * (.10 + .55 * gegen) * (.35 + .65 * la) * (1. - dunkel);
	float ader = smoothstep(.55 - ader_weich, .55 + ader_weich, texture(rausch, wp * ader_mass + vec3(0., TIME * .035, 0.)).r); // das weiche Leuchten wandert
	e += vec3(.26, .46, 1.) * cu.g * (.25 + .9 * ader) * (1. - rand) * .62;
	NORMAL = normalize((VIEW_MATRIX * vec4(g, 0.)).xyz); ALBEDO = a; ROUGHNESS = 1.; SPECULAR = 0.; float du = dunst * (1. - exp(-max(d - 22., 0.) / 330.)); ALBEDO *= 1. - du; EMISSION = mix(e, wolkendunst(e, wp, CAMERA_POSITION_WORLD, 0.), dunst);
	float al = hoehenfeld ? 1. : smoothstep(0., weich, dot(n, v) + (fa - .45) * .3 * nah + (k.x) * .25); if (!hoehenfeld) al *= smoothstep(.45, 1.5, d); // wer hineingerät, sieht hindurch
	al = mix(1., al, smoothstep(.4, .85, falte)); // in den Fugen dicht, sonst blitzt der Himmel durch
	if (hoehenfeld) al = 1. - smoothstep(-.15, .15, length(wp.xz) - 17.6 - 2.4 * (texture(rausch, vec3(wp.xz * .05, .4)).r - .5)); // der Rand der Insel ist kein Raster
	ALPHA = al; }
void light() { float w = clamp((dot(NORMAL, LIGHT) + .42) / 1.42, 0., 1.); float s = LIGHT_IS_DIRECTIONAL ? 1. - dunkel : 1.; DIFFUSE_LIGHT += s * w * w * ATTENUATION * LIGHT_COLOR / PI * (LIGHT_IS_DIRECTIONAL ? mix(vec3(1.), vec3(1., .62, .42), tag) : vec3(1.)); }
