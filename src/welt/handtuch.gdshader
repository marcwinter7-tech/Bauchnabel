shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Rockos Handtuch: Frottee mit Streifen. UV = Lage im Tuch, Höhe steckt schon im Netz.
// fall 0 = noch oben, 1 = liegt; zug 0 = liegt, 1 = weggezogen (nach +X des Knotens)
uniform float fall = 0.0;
uniform float zug = 0.0;
uniform vec2 mass = vec2(14.0, 14.0);
varying vec2 tuch;

float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float rausch(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	tuch = UV;
	float mitte = 1.0 - length(UV - 0.5);
	float t = clamp(fall * 1.6 - mitte * 0.6, 0.0, 1.0);
	float oben = 26.0 * (1.0 - t) * (1.0 - t);
	VERTEX.y += oben + sin(UV.x * 9.0 + TIME * 5.0) * cos(UV.y * 7.0 - TIME * 4.0) * (1.0 - t) * 1.4;
	// gezogen: das ferne Ende kommt zuerst nach, der Stoff staucht sich zu Falten
	float s = zug * (1.0 + 0.35 * (1.0 - UV.x));
	float falten = sin(UV.x * 46.0 + UV.y * 5.0) * 0.5 + sin(UV.x * 23.0 - UV.y * 8.0) * 0.5;
	VERTEX.x += s * mass.x * 1.5;
	VERTEX.y += falten * 0.45 * smoothstep(0.0, 0.25, zug) + 6.0 * zug * zug;
	VERTEX.y += 0.05 * sin(TIME * 1.7 + UV.x * 11.0 + UV.y * 13.0);
	NORMAL = normalize(NORMAL + vec3(cos(UV.x * 46.0) * 0.8 * smoothstep(0.0, 0.25, zug), 0.0, 0.0));
}

void fragment() {
	float streif = smoothstep(0.08, 0.10, abs(tuch.x - 0.14)) * smoothstep(0.08, 0.10, abs(tuch.x - 0.86));
	float schmal = smoothstep(0.012, 0.018, abs(tuch.x - 0.26)) * smoothstep(0.012, 0.018, abs(tuch.x - 0.74));
	vec3 f = mix(vec3(0.70, 0.13, 0.07), vec3(0.80, 0.70, 0.54), streif);
	f = mix(vec3(0.05, 0.28, 0.31), f, schmal);
	vec2 p = tuch * mass;
	float flor = 0.6 * rausch(p * 26.0) + 0.4 * rausch(p * 61.0);
	float feucht = smoothstep(0.45, 0.7, rausch(p * 0.35 + 4.0)); // hier hat er sich die Stirn gewischt
	f *= mix(0.62, 1.12, flor) * mix(1.0, 0.62, feucht);
	ALBEDO = f;
	ROUGHNESS = mix(0.96, 0.6, feucht);
	BACKLIGHT = vec3(0.10, 0.05, 0.03);
	NORMAL = normalize(NORMAL + 0.35 * (vec3(rausch(p * 26.0), rausch(p * 26.0 + 9.0), 0.5) - 0.5));
}
