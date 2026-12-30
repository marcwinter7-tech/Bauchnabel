shader_type canvas_item;
// Luft anhalten: Der Atem beschlägt das Visier von unten und von den Rändern, beim Ausatmen reißt er auf.
uniform float dicht : hint_range(0, 1) = 0.0;
uniform float seite = 1.78;
uniform sampler2D bild : hint_screen_texture, filter_linear_mipmap;

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float r(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 p = (UV - vec2(0.5, 0.42)) * vec2(seite, 1.0);
	float rand_ = length(p * vec2(0.72, 1.0));
	float n = r(p * 7.0) * 0.6 + r(p * 19.0) * 0.3 + r(p * 60.0) * 0.1;
	float zu = smoothstep(0.98 - dicht * 0.86, 1.22 - dicht * 0.80, rand_ + n * 0.34);
	vec3 weich = textureLod(bild, SCREEN_UV, zu * 3.6).rgb;
	float puls = 0.93 + 0.07 * sin(TIME * 7.0) * dicht;
	COLOR = vec4(mix(weich, vec3(0.86, 0.90, 0.92), 0.42 * zu * puls), smoothstep(0.0, 0.25, zu));
}
