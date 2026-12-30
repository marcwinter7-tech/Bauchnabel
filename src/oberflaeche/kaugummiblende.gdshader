shader_type canvas_item;
// Geplatzte Riesenblase am Visier: erst alles rosa, dann reißen Löcher auf und die Fetzen rutschen ab.
uniform float ab = 0.0;   // 0 = ganz zu, 1 = ganz frei
uniform float seite = 1.78;

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float berg(vec2 p) { return n(p) * 0.6 + n(p * 2.1 + 7.0) * 0.28 + n(p * 4.7 + 3.0) * 0.12; }

float dicke(vec2 p) {
	float spalte = n(vec2(floor(p.x * 3.0 + n(vec2(p.y * 2.0, 1.0))), 5.0));
	float rutsch = ab * ab * (0.9 + 1.5 * spalte);
	vec2 q = vec2(p.x * 2.6, (p.y - rutsch) * 1.7); // beim Rutschen zieht es sich lang
	float schwelle = mix(-0.2, 0.86, smoothstep(0.0, 0.85, ab));
	return berg(q + 2.0) - schwelle - 0.35 * smoothstep(0.35, 0.0, p.y) * smoothstep(0.1, 0.8, ab);
}

void fragment() {
	vec2 p = vec2(UV.x * seite, UV.y);
	float d = dicke(p);
	vec2 e = vec2(0.006, 0.0);
	vec2 g = vec2(dicke(p + e.xy) - d, dicke(p + e.yx) - d) / e.x;
	float rand = 1.0 - smoothstep(0.0, 0.10, d);
	vec3 nrm = normalize(vec3(-g * (0.25 + 0.9 * rand), 1.0));
	float hell = clamp(dot(nrm, normalize(vec3(-0.4, -0.7, 0.8))), 0.0, 1.0);
	float glanz = pow(clamp(dot(nrm, normalize(vec3(-0.3, -0.55, 0.9))), 0.0, 1.0), 40.0);
	vec3 f = mix(vec3(0.62, 0.13, 0.36), vec3(0.98, 0.56, 0.75), hell);
	f = mix(f, vec3(1.0, 0.72, 0.86), 0.35 * smoothstep(0.12, 0.0, d)) + vec3(1.0, 0.95, 0.97) * glanz * 0.5 * rand;
	COLOR = vec4(f, smoothstep(0.0, 0.012, d) * mix(0.9, 1.0, smoothstep(0.0, 0.15, d)));
}
