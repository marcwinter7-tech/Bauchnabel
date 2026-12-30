shader_type canvas_item;
// Im Koffer: rotes Futter mit Karos, von oben ein Streifen Licht durch den Reißverschluss. dicht = 0 weg, 1 ganz zu
uniform float dicht = 0.0;
uniform float weg = 0.0;

void fragment() {
	vec2 p = UV * vec2(1.7, 1.0);
	p += 0.05 * vec2(sin(UV.y * 9.0 + weg * 26.0), cos(UV.x * 7.0 + weg * 31.0));
	vec2 k = abs(fract(vec2(p.x + p.y, p.x - p.y) * 5.0 + weg * 1.3) - 0.5);
	float naht = smoothstep(0.03, 0.09, min(k.x, k.y));
	float polster = 0.55 + 0.45 * smoothstep(0.0, 0.5, min(k.x, k.y));
	vec3 f = vec3(0.42, 0.045, 0.06) * polster * mix(0.55, 1.0, naht);
	f += vec3(1.0, 0.78, 0.5) * exp(-abs(UV.y - 0.08) * 26.0) * 0.8;
	f *= 1.0 - 0.75 * smoothstep(0.25, 0.75, distance(UV, vec2(0.5, 0.35)));
	float loch = distance(UV, vec2(0.5));
	COLOR = vec4(f, smoothstep(0.0, 0.25, dicht * 1.25 - (0.75 - loch) * (1.0 - dicht)));
}
