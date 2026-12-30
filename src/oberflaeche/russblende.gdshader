shader_type canvas_item;
// Ruß am Rand des Visiers, in der Mitte bleibt die Sicht frei.
uniform float dicht = 0.0;
uniform float seite = 1.78;

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }

void fragment() {
	vec2 p = (UV - 0.5) * vec2(seite, 1.0);
	float wolke = n(p * 5.0) * 0.55 + n(p * 13.0) * 0.3 + n(p * 34.0) * 0.15;
	float rand = smoothstep(0.30, 0.95, length(p * vec2(0.8, 1.15)));
	float d = smoothstep(0.42, 0.95, rand * 0.9 + wolke * 0.62 - 0.12);
	COLOR = vec4(vec3(0.02, 0.018, 0.02), d * dicht * 0.93);
}
