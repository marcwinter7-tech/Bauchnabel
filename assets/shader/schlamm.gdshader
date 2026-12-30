shader_type spatial;
// Brauner Schlamm: feuchter Matsch mit Glanzstellen, Licht in den Eckpunkten
render_mode ambient_light_disabled;
#include "gemeinsam.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform vec3 hell : source_color = vec3(.48, .29, .13); uniform vec3 dunkel : source_color = vec3(.20, .11, .06);
varying vec3 w; varying vec4 vc; varying vec3 wn;
float fbm(vec3 p) { return texture(rausch, p).r * .55 + texture(rausch, p * 2.07 + .3).r * .27 + texture(rausch, p * 4.3 + .7).r * .18; }
float re(vec3 p) { return fbm(p * .10) * .75 + texture(rausch, p * .8).r * .14 + texture(rausch, p * 2.1).r * .05; }
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; vc = COLOR; wn = NORMAL; VERTEX.y += boden_versatz(w.xz); }
void fragment() { float e = .05, b = re(w); vec3 g = (vec3(re(w + vec3(e, 0, 0)), re(w + vec3(0, e, 0)), re(w + vec3(0, 0, e))) - b) / e; vec3 n = normalize(wn); n = normalize(n - 1.2 * (g - dot(g, n) * n)); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz);
	float t = smoothstep(.36, .60, b); vec3 a = mix(dunkel, hell, t); ALBEDO = a; ROUGHNESS = mix(.28, .8, t); SPECULAR = .5; EMISSION = a * vc.rgb * vc.rgb * 4. * mix(.5, 1.1, t); }
