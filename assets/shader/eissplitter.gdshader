shader_type spatial;
// Eisscherbe mit rosa Kern, unter 40 Dreiecke, viele Stueck. Licht der Kaugummilampen faellt hindurch, Kanten blitzen
render_mode blend_mix, cull_back, depth_draw_opaque, ambient_light_disabled, shadows_disabled;
#include "gemeinsam.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform vec3 kern : source_color = vec3(.96, .55, .76); uniform vec3 eis : source_color = vec3(.86, .96, 1.); uniform vec4 lampen[8]; uniform vec3 lampenfarbe : source_color = vec3(1., .90, .84);
varying vec3 o; varying vec3 wp; varying vec3 wn;
void vertex() { o = VERTEX; wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() { vec3 n = normalize(wn), v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.)).xyz); float nv = clamp(dot(n, v), 0., 1.); float r = pow(1. - nv, 2.2); float mi = smoothstep(.55, .08, length(o)) * smoothstep(.35, .60, texture(rausch, o * .9 + v * .12).r + .12);
	float fl = smoothstep(.52, .60, texture(rausch, o * vec3(2.6, 1.1, 2.6) + v * .2).r); vec3 a = mix(eis, kern, mi * .8); vec3 um = umgebungslicht(wp, n);
	vec3 hell = vec3(0.); for (int i = 0; i < 8; i++) { if (lampen[i].w <= 0.) continue; vec3 l = lampen[i].xyz - wp; float a2 = dot(l, l); l /= sqrt(a2) + 1e-4; hell += lampenfarbe * lampen[i].w / (1. + a2 * .022) * (pow(clamp(dot(-v, l) * .5 + .5, 0., 1.), 3.) * .9 + .30 + 1.6 * pow(clamp(dot(reflect(-v, n), l), 0., 1.), 24.)); }
	ALBEDO = a; EMISSION = a * (um * .9 + hell * .62) * mix(.75, 1.25, fl) + eis * r * (um + hell) * .7; ROUGHNESS = .12; SPECULAR = .7; ALPHA = clamp(.62 + r * .5 + mi * .3 + fl * .12, 0., 1.); }
