shader_type spatial;
// Keks, Zwieback, Chips, Salz und Zucker. COLOR = Toenung je Instanz, INSTANCE_CUSTOM: r = Risse 0..1, g = Glut 0..1 (Zuckerader, geroestet), a = Zufall
render_mode ambient_light_disabled, cull_back;
#include "gemeinsam.gdshaderinc"
uniform sampler2D bild : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D relief : filter_linear_mipmap_anisotropic; uniform sampler3D rausch : filter_linear_mipmap, repeat_enable;
uniform float glatt_rau = .32; uniform float rau = .88; uniform float durchschein = .0; uniform vec3 durchfarbe : source_color = vec3(1., .55, .12); uniform float funkeln = 0.; uniform float korn = 1.; uniform vec3 toenung : source_color = vec3(1.); uniform bool boden_folgen = false;
varying vec3 op; varying flat vec4 cu; varying mat3 tb; varying vec3 wp;
void vertex() { op = VERTEX; cu = INSTANCE_CUSTOM; tb = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz)); wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; if (boden_folgen) VERTEX += (inverse(MODEL_MATRIX) * vec4(0., boden_versatz(MODEL_MATRIX[3].xz), 0., 0.)).xyz; }
vec3 h33(vec3 p) { p = fract(p * vec3(.1031, .1030, .0973)); p += dot(p, p.yxz + 33.33); return fract((p.xxy + p.yxx) * p.zyx); }
float kanten(vec3 p) { vec3 i = floor(p), f = fract(p); float a = 9., b = 9.; for (int x = -1; x < 2; x++) for (int y = -1; y < 2; y++) for (int z = -1; z < 2; z++) { vec3 g = vec3(float(x), float(y), float(z)); vec3 r = g + h33(i + g) - f; float d = dot(r, r); if (d < a) { b = a; a = d; } else if (d < b) b = d; } return sqrt(b) - sqrt(a); }
void fragment() {
	vec4 f = texture(bild, UV), r = texture(relief, UV); vec3 n = r.xyz * 2. - 1.; vec3 a = f.rgb * COLOR.rgb * toenung; float ao = f.a, gl = r.a; float d = length(VERTEX); float nah = smoothstep(9., 2., d) * korn * (1. - gl * .8);
	if (nah > .01) { float e = .012; vec3 q = op * 5. + cu.a * 9.; float b = texture(rausch, q).r; vec3 g = vec3(texture(rausch, q + vec3(e, 0, 0) * 5.).r, texture(rausch, q + vec3(0, e, 0) * 5.).r, texture(rausch, q + vec3(0, 0, e) * 5.).r) - b; n = normalize(n - g * 1.1 * nah); a *= mix(1., .80 + .4 * b, nah); }
	if (cu.r > .01) { vec3 v3 = vec3(texture(rausch, op * .55 + .1).r, texture(rausch, op * .55 + .4).r, texture(rausch, op * .55 + .8).r) - .5; vec3 q = op * 1.35 + cu.a * 13. + v3 * 1.5; float k = kanten(q) * (.55 + 1.3 * texture(rausch, op * .8 + .6).r), w = texture(rausch, op * .22 + cu.a).r; float da = smoothstep(.0, .12, cu.r * 1.15 - smoothstep(.30, .70, w)); float br = mix(.012, .060, cu.r); float s = (1. - smoothstep(br * .5, br, k)) * da; a = mix(a * mix(1., 1.25, (1. - smoothstep(br, br * 2.4, k)) * da), vec3(.055, .018, .006), s * .92); ao *= 1. - s * .7; }
	n = normalize(tb * n); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz); ALBEDO = a; ROUGHNESS = mix(rau, glatt_rau, gl); SPECULAR = mix(.28, .5, gl);
	vec3 um = umgebungslicht(wp, n); float rand = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 3.);
	EMISSION = a * um * mix(.35, 1.06, ao) + durchfarbe * durchschein * um * .35 * (.4 + rand) + vec3(1., .42, .10) * cu.g * (.25 + 1.6 * rand);
	if (funkeln > 0.) { vec3 z = h33(floor(op * 26.)); float s = pow(clamp(dot(normalize(z - .5), normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.)).xyz)), 0., 1.), 60.); EMISSION += vec3(1., .95, .85) * s * 2.2 * funkeln * smoothstep(30., 8., d) * um; }
	AO = ao; AO_LIGHT_AFFECT = .3; BACKLIGHT = durchfarbe * durchschein;
}
void light() { float n = dot(NORMAL, LIGHT); vec3 w = clamp((n + vec3(.22, .12, .06)) / 1.16, 0., 1.) + BACKLIGHT * clamp(-n * .8 + .25, 0., 1.); DIFFUSE_LIGHT += w * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW); float a2 = pow(ROUGHNESS, 4.), nh = clamp(dot(NORMAL, h), 0., 1.), q = nh * nh * (a2 - 1.) + 1.; SPECULAR_LIGHT += SPECULAR_AMOUNT * .25 * a2 / (q * q) * max(n, 0.) * ATTENUATION * LIGHT_COLOR / PI; }
