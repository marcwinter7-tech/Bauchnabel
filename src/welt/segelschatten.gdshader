shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Der Schatten des Kristallsegels: ein weicher Halbmond in den Farben des Regenbogens
instance uniform float kraft = 1.0;

vec3 farbe(float t) {
	return clamp(vec3(abs(t * 6.0 - 3.0) - 1.0, 2.0 - abs(t * 6.0 - 2.0), 2.0 - abs(t * 6.0 - 4.0)), 0.0, 1.0);
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float r = length(p * vec2(1.0, 1.05));
	float band = smoothstep(0.42, 0.55, r) * smoothstep(1.0, 0.86, r) * smoothstep(0.0, 0.25, p.y);
	ALBEDO = farbe(clamp((0.96 - r) / 0.5, 0.0, 0.8)) * 0.42;
	ALPHA = band * kraft * 0.75;
}
