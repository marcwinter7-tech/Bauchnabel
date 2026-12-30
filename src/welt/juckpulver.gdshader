shader_type spatial;
// Juckpulver auf dem Boden: ein glitzernder Streifen, der wandert und kribbelt. Mit Fingerfarben ist es Schaum.
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://assets/shader/gemeinsam.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable;
instance uniform float alter = 0.; instance uniform float schaum = 0.;
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; VERTEX.y += boden_versatz(w.xz) + .03 * sin(TIME * 31. + w.x * 9.) * sin(TIME * 27. + w.z * 8.); }
void fragment() {
	float r = texture(rausch, vec3(w.xz * .55, TIME * .22)).r, f = texture(rausch, vec3(w.xz * 2.3 + TIME * vec2(.13, -.1), TIME * .6)).r;
	float rand = smoothstep(1., .55, UV.y + (r - .5) * .7); vec2 z = w.xz * 9. + vec2(sin(TIME * 3. + w.z * 2.), cos(TIME * 2.6 + w.x * 2.)) * .25; vec2 c = floor(z); float h = fract(sin(dot(c, vec2(127.1, 311.7))) * 43758.5);
	float korn = smoothstep(.42, .1, length(fract(z) - .5)) * step(.45, h) * (.5 + .5 * sin(TIME * (5. + 9. * h) + h * 40.));
	vec3 rosa = mix(vec3(.95, .32, .62), vec3(1., .74, .30), h); vec3 a = mix(rosa, vec3(1.), .25 * f);
	a = mix(a, mix(vec3(.96, .95, .92), rosa, .25), schaum);
	ALBEDO = a; EMISSION = rosa * korn * (1.7 - 1.2 * schaum) + a * .18; ROUGHNESS = .6;
	ALPHA = rand * clamp(.30 + .5 * f + korn + schaum * .5, 0., 1.) * (1. - smoothstep(.75, 1., alter)); }
