shader_type spatial;
// Ein Wirbelsturm als stehendes Quadrat, das sich um die Hochachse zur Kamera dreht. Vorder- und Rückwand des Trichters
// laufen gegeneinander, dadurch dreht er sich wirklich. Lage = Fuß, Größe x = Halbmesser, y = Höhe.
render_mode unshaded, skip_vertex_transform, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable;
uniform sampler2D tiefe : hint_depth_texture, filter_nearest;
uniform vec3 hell : source_color = vec3(0.80, 0.85, 0.88);
uniform vec3 dunkel : source_color = vec3(0.26, 0.29, 0.35);
instance uniform float kraft : hint_range(0.0, 1.0) = 1.0;
instance uniform float beugt : hint_range(0.0, 1.0) = 0.0; // verbeugt sich zum Trichter hin
instance uniform vec3 wohin = vec3(0.0, 0.0, 1.0);
instance uniform float zufall = 0.0;
instance uniform float feuer : hint_range(0.0, 1.0) = 0.0; // Haarhurrikan: er brennt von unten nach oben, innen am hellsten
varying float hoch;

float breite(float u) { return 0.20 + 0.42 * u + 0.52 * u * u * u; }

void vertex() {
	vec3 m = MODEL_MATRIX[3].xyz;
	float r = length(MODEL_MATRIX[0].xyz);
	hoch = length(MODEL_MATRIX[1].xyz);
	vec3 z = CAMERA_POSITION_WORLD - m;
	z.y = 0.0;
	z = normalize(z + 1e-4);
	vec3 quer = vec3(z.z, 0.0, -z.x);
	float u = VERTEX.y + 0.5;
	float t = TIME + zufall * 9.0;
	vec3 schlaengeln = vec3(sin(u * 4.2 - t * 3.1), 0.0, cos(u * 3.4 - t * 2.6)) * 0.22 * r * u;
	vec3 q = m + quer * VERTEX.x * 2.6 * r * breite(u) + schlaengeln;
	q.y += u * hoch * kraft * (1.0 - 0.45 * beugt * u);
	q += wohin * beugt * u * u * hoch * 0.55;
	VERTEX = (VIEW_MATRIX * vec4(q, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}

float wand(float a, float u, float t) {
	vec3 p = vec3(a / 6.2832 * 1.0 - t * 0.62 + u * 0.75, u * hoch * 0.045 - t * 0.10, zufall);
	float n = texture(rausch, p).r * 0.62 + texture(rausch, p * vec3(3.0, 2.3, 1.0) + 0.37).r * 0.38;
	float band = 0.5 + 0.5 * sin((a / 6.2832 - t * 0.62) * 18.85 + u * 26.0);
	return mix(n, band * 0.5 + n * 0.5, 0.42);
}

void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float u = 1.0 - UV.y;
	float a = asin(clamp(x, -1.0, 1.0));
	float vorn = wand(a, u, TIME);
	float hinten = wand(3.1416 - a, u, TIME);
	float saum = smoothstep(1.0, 0.82, abs(x) + (vorn - 0.5) * 0.35);
	float dicht = smoothstep(0.30, 0.74, vorn);
	float dahinter = smoothstep(0.34, 0.78, hinten) * 0.45;
	float ende = smoothstep(0.0, 0.05, u) * smoothstep(1.0, 0.72, u + (vorn - 0.5) * 0.3);
	float f = (dicht + dahinter * (1.0 - dicht)) * saum * ende;
	vec4 s = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(tiefe, SCREEN_UV).r, 1.0);
	float weich = smoothstep(0.0, 1.4, -s.z / s.w + VERTEX.z);
	float nah = smoothstep(0.6, 4.0, -VERTEX.z); // wer drinsteht, sieht noch hinaus
	float rund = sqrt(max(1.0 - x * x, 0.0));
	ALBEDO = mix(dunkel, hell, clamp(0.25 + 0.55 * vorn + 0.35 * dicht * rund - 0.25 * (1.0 - rund), 0.0, 1.0));
	float hitze = clamp(1.15 - 0.95 * u + (vorn - 0.5) * 1.5 - 0.35 * (1.0 - rund), 0.0, 1.0);
	vec3 brennt = mix(vec3(0.16, 0.03, 0.06), vec3(1.0, 0.13, 0.16), smoothstep(0.05, 0.40, hitze));
	brennt = mix(brennt, vec3(1.35, 0.52, 0.10), smoothstep(0.35, 0.72, hitze));
	brennt = mix(brennt, vec3(1.75, 1.25, 0.55), smoothstep(0.74, 1.0, hitze));
	ALBEDO = mix(ALBEDO, brennt, feuer);
	ALPHA = clamp(f * 0.74 * weich * mix(0.18, 1.0, nah) * smoothstep(0.0, 0.2, kraft), 0.0, 1.0);
}
