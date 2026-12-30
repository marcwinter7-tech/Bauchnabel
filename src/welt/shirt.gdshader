shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Brunos Schlafshirt von unten: grobe Maschen, breite Streifen, große Falten, durch die ein Rest Licht dringt.
uniform float weht = 0.0;
uniform vec3 farbe : source_color = vec3(0.16, 0.24, 0.36);
uniform vec3 streifen : source_color = vec3(0.52, 0.47, 0.40);
varying vec3 ort;

float falte(vec2 p) {
	return sin(p.x * 0.045 + sin(p.y * 0.03) * 1.6) * 3.2 + sin(p.y * 0.07 + p.x * 0.018 + TIME * 0.7) * (1.4 + 4.0 * weht) + sin(p.x * 0.13 + p.y * 0.05) * 0.8;
}

void vertex() {
	vec2 p = VERTEX.xz;
	VERTEX.y += falte(p);
	float e = 1.0;
	NORMAL = normalize(vec3(falte(p - vec2(e, 0.0)) - falte(p + vec2(e, 0.0)), 2.0 * e, falte(p - vec2(0.0, e)) - falte(p + vec2(0.0, e))));
	ort = VERTEX;
}

void fragment() {
	float s = smoothstep(0.42, 0.46, abs(fract(ort.z / 34.0) - 0.5) * 2.0 - 0.1);
	vec2 m = fract(vec2(ort.x * 0.9, ort.z * 0.9 + 0.5 * step(0.5, fract(ort.x * 0.45))));
	float masche = smoothstep(0.02, 0.28, m.x) * smoothstep(0.98, 0.72, m.x) * (0.75 + 0.25 * sin(m.y * TAU));
	float fern = clamp(length(VERTEX) / 90.0, 0.0, 1.0);
	masche = mix(masche, 0.7, fern);
	ALBEDO = mix(streifen, farbe, s) * (0.55 + 0.45 * masche);
	ROUGHNESS = 0.95;
	float durch = pow(clamp(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 2.0);
	EMISSION = ALBEDO * (0.05 + 0.10 * masche) * (0.6 + 0.4 * durch);
}
