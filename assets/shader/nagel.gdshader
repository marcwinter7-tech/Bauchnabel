shader_type spatial;
// Riesiger Fingernagel (finger.glb): rosige Platte, heller Halbmond, helle Kante mit etwas Schmutz, feine Laengsrillen
render_mode ambient_light_disabled, specular_schlick_ggx;
#include "gemeinsam.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable;
uniform vec3 platte : source_color = vec3(.93, .66, .57); uniform vec3 mond : source_color = vec3(.98, .86, .79); uniform vec3 kante : source_color = vec3(.95, .89, .77); uniform vec3 schmutz : source_color = vec3(.36, .23, .15);
varying vec3 o; varying vec3 w; varying vec4 vc;
void vertex() { o = VERTEX; vc = COLOR; w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	float u = o.x / 2.32, r = texture(rausch, o * .09).r, r2 = texture(rausch, o * .55).r; float g = o.y - (.34 + .95 * u * u + .30 * (r - .5) + .10 * (r2 - .5));
	float m = 1. - smoothstep(.80, 1.12, length(vec2(u / .60, (o.y - 5.9) / 1.40)) + .12 * (r2 - .5));
	vec3 a = platte * mix(.90, 1.08, smoothstep(.3, .7, r)) * mix(vec3(1.), vec3(1.0, .86, .84), smoothstep(.55, 1., abs(u)) * .8 + .5 * smoothstep(1.4, .5, o.y));
	a = mix(a, mond, m * .9); a = mix(kante, a, smoothstep(-.06, .10, g)); a = mix(a, schmutz, .65 * smoothstep(.16, .0, abs(g + .05)) * smoothstep(.42, .62, texture(rausch, vec3(o.x * .5, .3, .7)).r + .12));
	float ri = texture(rausch, vec3(o.x * 1.6, o.y * .03, .2)).r * .6 + texture(rausch, vec3(o.x * 4.1, o.y * .04, .6)).r * .4; float ri2 = texture(rausch, vec3((o.x + .03) * 1.6, o.y * .03, .2)).r * .6 + texture(rausch, vec3((o.x + .03) * 4.1, o.y * .04, .6)).r * .4;
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.)).xyz); vec3 xa = normalize((INV_VIEW_MATRIX * VIEW_MATRIX * MODEL_MATRIX * vec4(1., 0., 0., 0.)).xyz); n = normalize(n - xa * (ri2 - ri) * .55); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz);
	vec3 um = umgebungslicht(w, n); um = mix(um, vec3(dot(um, vec3(.4, .4, .2))) * vec3(1.10, 1., .92), .5); vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.)).xyz); float fr = pow(1. - clamp(dot(n, v), 0., 1.), 4.); vec3 sp = umgebungslicht(w, reflect(-v, n));
	ALBEDO = a * mix(.97, 1.02, ri); EMISSION = a * (um * 2.0 + .22) * sqrt(max(vc.r, 0.)) + sp * (.05 + .45 * fr); ROUGHNESS = .24; SPECULAR = .5;
}
