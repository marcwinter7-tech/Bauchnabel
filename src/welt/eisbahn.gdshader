shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;
// Gefrorener Schaum als Rutschbahn: milchig mit weißen Schlieren, am Rand ausgefranst, in der Mitte blank.
uniform float bis = 1.0;   // so weit ist sie schon gefroren (längs)
uniform float da = 1.0;    // taut weg
varying vec3 ort;

float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float n(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}

void vertex() { ort = VERTEX; }

void fragment() {
	float grob = n(ort.xz * 1.6) * 0.6 + n(ort.xz * 4.1) * 0.4;
	float schliere = n(vec2(UV.x * 7.0 + grob, UV.y * 2.2)) * 0.6 + n(vec2(UV.x * 19.0, UV.y * 5.0 + grob)) * 0.4;
	float rand = 1.0 - smoothstep(0.60, 1.0, abs(UV.x) + (grob - 0.5) * 0.55);
	float lang = smoothstep(0.0, 0.05, UV.y) * (1.0 - smoothstep(0.90, 1.0, UV.y + (grob - 0.5) * 0.12));
	float vorn = 1.0 - smoothstep(bis - 0.06, bis, UV.y);
	float weiss = smoothstep(0.45, 0.85, schliere) * 0.7 + (1.0 - rand) * 0.6;
	ALBEDO = mix(vec3(0.42, 0.66, 0.82), vec3(0.93, 0.97, 1.0), clamp(weiss, 0.0, 1.0));
	ROUGHNESS = mix(0.06, 0.55, clamp(weiss, 0.0, 1.0));
	SPECULAR = 0.7;
	EMISSION = ALBEDO * 0.07;
	RIM = 0.35;
	ALPHA = clamp(rand * 1.4, 0.0, 1.0) * lang * vorn * mix(0.72, 0.95, weiss) * smoothstep(0.0, 1.0, da + (grob - 0.5) * 0.6 * (1.0 - da));
}
