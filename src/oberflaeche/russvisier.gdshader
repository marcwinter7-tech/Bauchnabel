shader_type canvas_item;
render_mode unshaded;
// Ruß auf dem Visier: weiche Schlieren vom Rand her, die herunterlaufen und verblassen. Die Bildmitte bleibt immer frei.

uniform float menge = 0.0;
uniform float ab = 0.0; // 0 frisch, 1 abgelaufen
uniform float seite = 1.78;
uniform float saat = 0.0;

float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
float n(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 p = vec2(UV.x * seite, UV.y) * 3.0 + saat;
	float spalte = n(vec2(p.x * 5.0, saat));
	p.y -= ab * ab * (0.7 + 2.2 * spalte);
	float w = n(p) * 0.55 + n(p * 2.3 + 7.0) * 0.3 + n(p * vec2(9.0, 5.0)) * 0.15;
	vec2 m = (UV - 0.5) * vec2(1.75, 2.0);
	float rand = smoothstep(0.55, 1.15, length(m) + 0.1 * (n(p * 0.8 + 3.0) - 0.5));
	float d = smoothstep(0.62 - 0.35 * rand, 0.95 - 0.35 * rand, w + 0.15 * rand) * rand;
	COLOR = vec4(vec3(0.035, 0.032, 0.03), clamp(d * menge * (1.0 - smoothstep(0.35, 1.0, ab)), 0.0, 0.92));
}
