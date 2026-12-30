shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_disabled, specular_schlick_ggx;
// Grüner Rotzschleim: innen hell, am Rand satt, Schlieren laufen in Fahrtrichtung, Blasen stecken darin.
instance uniform float lang = 10.0;
instance uniform float da = 1.0;       // wächst von vorn nach hinten
instance uniform float zittert = 0.0;

float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float n(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	float w = sin(UV.y * 1.7 - TIME * 2.1) * 0.02 + sin(UV.y * 5.0 - TIME * 17.0) * 0.07 * zittert;
	VERTEX.y += w * smoothstep(0.0, 1.5, UV.y) * smoothstep(0.0, 1.5, lang - UV.y);
}

void fragment() {
	if (UV.y > da * (lang + 0.1)) { discard; }
	vec2 u = vec2(UV.x * 9.0, UV.y * 0.8 - TIME * 0.9);
	float s = n(u + n(u * 1.7)) * 0.6 + n(u * vec2(2.6, 1.1)) * 0.4;
	vec2 z = vec2(UV.x * 14.0, UV.y * 2.4 - TIME * 0.35);
	vec2 i = floor(z); vec2 f = fract(z) - 0.5;
	float r = 0.10 + 0.22 * h(i + 3.7);
	float blase = h(i) > 0.72 ? smoothstep(r, r - 0.05, length(f)) - 0.7 * smoothstep(r - 0.05, r - 0.12, length(f)) : 0.0;
	float schraeg = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	vec3 hell = vec3(0.72, 0.90, 0.24);
	vec3 satt = vec3(0.20, 0.46, 0.06);
	ALBEDO = mix(satt, hell, clamp(s * 0.9 + 0.1 - schraeg * 0.35, 0.0, 1.0)) + blase * vec3(0.25, 0.28, 0.12);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(vec3(s - 0.5, 0.0, blase * 0.4) * 0.5, 0.0)).xyz);
	ROUGHNESS = 0.08;
	SPECULAR = 0.75;
	EMISSION = hell * (0.05 + 0.10 * (1.0 - schraeg));
	BACKLIGHT = hell * 0.6;
	ALPHA = clamp(0.72 + schraeg * 0.35, 0.0, 0.97);
}
