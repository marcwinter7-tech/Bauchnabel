shader_type spatial;
// Badeteich im Lager: klares tuerkises Wasser mit sanften Wellen und tanzenden Lichtlinien
render_mode ambient_light_disabled;
#include "gemeinsam.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform vec3 flach : source_color = vec3(.55, .86, .82); uniform vec3 tief : source_color = vec3(.10, .47, .52); uniform vec3 himmel : source_color = vec3(.80, .90, .92);
varying vec3 o; varying vec3 w;
float h(vec2 p) { return texture(rausch, vec3(mat2(vec2(.8, .6), vec2(-.6, .8)) * p * .10, TIME * .035)).r * .6 + texture(rausch, vec3(mat2(vec2(.5, -.87), vec2(.87, .5)) * p * .27 + .3, TIME * .06)).r * .4; }
void vertex() { o = VERTEX; VERTEX.y += .025 * sin(TIME * 1.3 + o.x * 1.7) * cos(TIME * 1.1 + o.z * 1.9) * COLOR.r; w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() { float e = .06; float a = h(o.xz), b = h(o.xz + vec2(e, 0.)), c = h(o.xz + vec2(0., e)); vec3 n = normalize(vec3(a - b, e * 1.7, a - c)); float rand = length(o.xz / vec2(4.3, 3.2)); vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.)).xyz); vec2 k = o.xz + n.xz * .5; float l1 = abs(texture(rausch, vec3(k * .22, TIME * .05)).r - .5), l2 = abs(texture(rausch, vec3(k * .27 + .5, TIME * -.04)).r - .5); float ka = smoothstep(.055, .0, l1) * .6 + smoothstep(.05, .0, l2) * .5; vec3 f = mix(tief, flach, smoothstep(.35, 1., rand + (a - .5) * .5)); f *= 1. + .55 * ka; float fr = .03 + .97 * pow(1. - clamp(dot(n, v), 0., 1.), 5.); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz); ALBEDO = f; EMISSION = f * umgebungslicht(w, n) + himmel * fr * .5; ROUGHNESS = .08; SPECULAR = .5; }
