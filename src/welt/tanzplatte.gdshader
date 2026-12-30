shader_type spatial;
// Platzhalter für die Tanzplatten: dunkles, glattes Violett, INSTANCE_CUSTOM.r lässt sie in ihrer Farbe leuchten.
render_mode cull_disabled;

varying float an;
varying vec3 ort;

void vertex() {
	an = INSTANCE_CUSTOM.r;
	ort = VERTEX;
}

void fragment() {
	float r = length(ort.xz) / 0.95;
	float rand = smoothstep(0.86, 0.94, r);
	vec3 grund = mix(vec3(0.17, 0.09, 0.26), vec3(0.05, 0.02, 0.09), rand);
	ALBEDO = mix(grund, COLOR.rgb, an * 0.7 * (1.0 - rand));
	ROUGHNESS = 0.18 + 0.4 * rand;
	METALLIC = 0.1;
	EMISSION = COLOR.rgb * (0.03 + an * 1.6 * (1.0 - 0.6 * r * r)) * (1.0 - rand);
}
