shader_type spatial;
// Aufgestelltes Metall am Haufen: liegt bei g = 0 flach an, richtet sich bis g = 1 zum Magneten auf, zittert und reckt sich. Gleiche Lagen und INSTANCE_CUSTOM wie der Haufen (Netze Metall0..3)
// Netz: VERTEX = aufgerichtete Lage; UV.xy + UV2.x = Abstand zum Fusspunkt; UV2.y = Zufall; COLOR.rgb = Farbe
render_mode ambient_light_disabled, cull_disabled;
#include "gemeinsam.gdshaderinc"
#include "metall.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform vec3 magnet = vec3(0., -999., 0.); // Weltlage der Pole; ohne Magnet zeigt alles nach aussen
varying vec3 wp; varying vec3 wn; varying vec3 fa;
mat3 dreh(vec3 a, float w) { float c = cos(w), s = sin(w), k = 1. - c; return mat3(vec3(c + a.x * a.x * k, a.y * a.x * k + a.z * s, a.z * a.x * k - a.y * s), vec3(a.x * a.y * k - a.z * s, c + a.y * a.y * k, a.z * a.y * k + a.x * s), vec3(a.x * a.z * k + a.y * s, a.y * a.z * k - a.x * s, c + a.z * a.z * k)); }
void vertex() { vec3 o = vec3(UV.x, UV.y, UV2.x); vec3 f = VERTEX - o; vec3 n = normalize(f); float zu = UV2.y; float g = smoothstep(zu * .45, zu * .45 + .5, INSTANCE_CUSTOM.g); vec3 t = normalize(cross(n, vec3(sin(zu * 40.), cos(zu * 29.), sin(zu * 17. + 1.))));
	float w = (1. - g) * 1.48 + g * (.10 * sin(TIME * 47. + zu * 60.) + .05 * sin(TIME * 71. + zu * 20.)); float ueber = g * (1. - g) * 1.2; mat3 d = dreh(t, w - ueber); vec3 p = d * o * mix(.55, 1.55, g); vec3 m = d * NORMAL;
	if (g > .01 && magnet.y > -900.) { vec3 zi = normalize((inverse(MODEL_MATRIX) * vec4(magnet, 1.)).xyz - f); vec3 ac = cross(n, zi); float l = length(ac); if (l > .001) { mat3 b = dreh(ac / l, min(asin(clamp(l, 0., 1.)), .75) * g); p = b * p; m = b * m; } }
	VERTEX = f - n * (1. - g) * .05 + p; NORMAL = m; if (INSTANCE_CUSTOM.r > zu) VERTEX = f * .5; wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); fa = COLOR.rgb; }
void fragment() { vec3 n = normalize(wn) * (FRONT_FACING ? 1. : -1.); vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.)).xyz); vec3 a = fa, e = metall_glanz(rausch, fa, n, v, wp, .9), al = fa * .42; roentgen_an(al, e, n, v, 1., wp); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz); ALBEDO = al; EMISSION = e; ROUGHNESS = .28; }
void light() { float so = sonne_da(LIGHT_IS_DIRECTIONAL, wp.y); float n = dot(NORMAL, LIGHT); DIFFUSE_LIGHT += so * clamp(n, 0., 1.) * ATTENUATION * LIGHT_COLOR / PI; vec3 h = normalize(LIGHT + VIEW + 1e-5); float a2 = pow(ROUGHNESS, 4.), nh = clamp(dot(NORMAL, h), 0., 1.), q = nh * nh * (a2 - 1.) + 1.; SPECULAR_LIGHT += so * (1. - roentgen) * ALBEDO * 2.2 * min(a2 / (q * q) * .5, 8.) * max(n, 0.) * ATTENUATION * LIGHT_COLOR / PI; }
