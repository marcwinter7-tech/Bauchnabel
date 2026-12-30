shader_type canvas_item;
// Brunos Schlafblase an der Nase: dünne schillernde Haut mit zwei Fensterspiegelungen.
uniform float zeit = 0.0;
varying vec4 ton;

void vertex() {
	ton = COLOR;
}

void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	float w = atan(q.y, q.x);
	float r = length(q) * (1.0 + 0.018 * sin(w * 3.0 + zeit * 5.0)) * 1.06;
	float rand = smoothstep(1.0, 0.97, r);
	float haut = pow(clamp(r, 0.0, 1.0), 4.0);
	vec3 schiller = 0.62 + 0.38 * cos(vec3(0.0, 2.1, 4.2) + r * 5.0 + q.y * 2.6 + zeit * 0.7);
	vec2 l = (q - vec2(0.38, -0.42)) * mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	float licht = smoothstep(0.24, 0.12, max(abs(l.x) * 1.0, abs(l.y) * 1.5)) * (1.0 - 0.75 * smoothstep(0.030, 0.015, min(abs(l.x), abs(l.y))));
	float licht2 = smoothstep(0.10, 0.02, length(q - vec2(-0.45, 0.5)));
	vec3 c = mix(vec3(0.80, 0.95, 0.96), schiller, 0.65) + licht + licht2 * 0.5;
	COLOR = vec4(c, rand * clamp(0.10 + 0.62 * haut + licht * 0.85 + licht2 * 0.5, 0.0, 1.0)) * ton;
}
