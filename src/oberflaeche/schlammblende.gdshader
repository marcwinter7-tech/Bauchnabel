shader_type canvas_item;
// Schlamm vor den Augen: deckt alles zu und läuft dann in dicken Nasen herunter.
uniform float ab = 0.0; // 0 = ganz zu, 1 = ganz frei
uniform float seite = 1.78;

float h(float x) { return fract(sin(x * 127.1) * 43758.5453); }
float n(float x) { float i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(h(i), h(i + 1.0), f); }

void fragment() {
	vec2 p = UV;
	float x = p.x * seite;
	float nase = n(x * 5.0) * 0.6 + n(x * 13.0 + 4.0) * 0.28 + n(x * 31.0 + 9.0) * 0.12;
	float kante = ab * (1.5 + nase * 0.9) - 0.45 * nase * smoothstep(0.0, 0.25, ab) - 0.05;
	float d = p.y - kante; // unter der Kante liegt noch Schlamm
	float deck = smoothstep(-0.004, 0.004, d);
	float wulst = exp(-max(d, 0.0) * 26.0);
	float laengs = n(x * 22.0 + p.y * 1.5) * 0.6 + n(x * 57.0 + p.y * 3.0) * 0.4;
	vec3 f = mix(vec3(0.055, 0.032, 0.018), vec3(0.15, 0.088, 0.048), laengs * 0.6 + wulst * 0.4);
	f += vec3(0.55, 0.5, 0.42) * pow(wulst, 6.0) * smoothstep(0.45, 0.75, laengs) * 0.5;
	COLOR = vec4(f, deck);
}
