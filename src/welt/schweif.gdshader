shader_type spatial;
// Schweif des Kometen: ein Rohr entlang Z (0 bis 1), vorn schmal, hinten weit. Goldene Körner treiben darin nach hinten.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec3 p0; uniform vec3 p1; uniform vec3 p2; uniform float kraft = 0.; uniform sampler3D rausch : filter_linear_mipmap, repeat_enable;
varying float t; varying vec3 wn; varying vec3 q; varying vec2 u;
vec3 lauf(float x) { return mix(mix(p0, p1 * 2. - (p0 + p2) * .5, x), mix(p1 * 2. - (p0 + p2) * .5, p2, x), x); }
float hz(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
void vertex() { t = VERTEX.z; vec3 z = normalize(lauf(t + .02) - lauf(t) + 1e-5); vec3 s = normalize(cross(z, abs(z.y) < .9 ? vec3(0., 1., 0.) : vec3(1., 0., 0.))), k = cross(s, z); wn = s * VERTEX.x + k * VERTEX.y; float d = mix(1.1, 4.2, pow(t, .7)); vec3 w = lauf(t) + wn * d; q = wn * d; u = vec2(atan(VERTEX.x, VERTEX.y) / TAU + .5, t); NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.)).xyz); VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.)).xyz; }
void fragment() { vec3 n = normalize((VIEW_MATRIX * vec4(wn, 0.)).xyz); float r = pow(abs(dot(n, VIEW)), 2.2); float a = texture(rausch, vec3(q.xy * .12, t * 1.6 - TIME * .35)).r; float str = smoothstep(.38, .7, a);
	vec2 g = vec2(u.x * 26., t * 60. - TIME * 5.); vec2 i = floor(g); vec2 f = fract(g) - .5; float korn = step(.82, hz(i)) * smoothstep(.34, .0, length(f)) * (.5 + .5 * sin(TIME * 9. + hz(i + 3.) * TAU)); float aus = pow(1. - t, 1.4) * smoothstep(0., .03, t);
	ALBEDO = mix(vec3(1., .66, .22), vec3(1., .90, .62), 1. - t); ALPHA = kraft * aus * (r * (.16 + .34 * str) + korn * 1.1); }
