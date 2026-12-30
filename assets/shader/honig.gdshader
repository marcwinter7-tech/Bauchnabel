shader_type spatial;
// Honig: spiegelnd, leuchtet warm von innen, traege Wellen
render_mode ambient_light_disabled;
#include "gemeinsam.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform vec3 farbe : source_color = vec3(.94, .54, .07); uniform float leuchten = .5;
varying vec3 w; varying vec4 vc; varying vec3 wn;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; vc = COLOR; wn = NORMAL; VERTEX.y += boden_versatz(w.xz); }
void fragment() { vec3 p = w * .045 + vec3(TIME * .004, 0., TIME * .003); vec3 n = normalize(wn + (vec3(texture(rausch, p).r, .5, texture(rausch, p + .5).r) - .5) * .55); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz);
	float t = texture(rausch, w * .06).r * .6 + texture(rausch, w * .14).r * .4; vec3 irr = vc.rgb * vc.rgb * 4.; ALBEDO = farbe * .75; ROUGHNESS = .05; SPECULAR = .5; vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.)).xyz), r = reflect(-v, n); float f = .03 + .97 * pow(clamp(1. - dot(v, n), 0., 1.), 5.);
	EMISSION = farbe * irr * mix(.6, 1.25, smoothstep(.35, .65, t)) * (.7 + leuchten) + mix(vec3(.45, .14, .06), vec3(.9, .85, .8), smoothstep(.55, .85, r.y)) * f; }
