shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Lichtstreifen der Lichtsense: vorn eine scharfe Kante, dahinter läuft das Licht aus
instance uniform float kraft = 1.0;
uniform bool steht = false; // die aufrechte Klinge vorn: unten scharf, nach oben läuft sie aus

void fragment() {
	float vorn = steht ? UV.y : 1.0 - UV.y;
	float kante = smoothstep(0.96, 1.0, vorn);
	float fahne = steht ? vorn * vorn * 1.3 : pow(max(vorn, 0.0), 5.0) * 0.35;
	float seite = smoothstep(0.0, 0.05, UV.x) * smoothstep(1.0, 0.95, UV.x);
	ALBEDO = mix(vec3(1.0, 0.55, 0.62), vec3(1.0, 0.95, 0.85), kante) * (kante * 2.2 + fahne);
	ALPHA = clamp((kante + fahne) * seite * kraft, 0.0, 1.0);
}
