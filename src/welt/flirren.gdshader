shader_type spatial;
// Die Luft zwischen zwei Monitorboxen: stehende Welle, die das Bild dahinter verbiegt. Dunkelt nur ab und tönt, leuchtet nie.
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, unshaded;
uniform sampler2D schirm : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable;
instance uniform float staerke = 1.0;
instance uniform float lang = 8.0;

void fragment() {
	float x = UV.x * lang;
	float y = UV.y * 2.0 - 1.0;
	float knoten = sin(x * 1.35);                                    // Bäuche und Knoten der stehenden Welle
	float bauch = abs(knoten) * (0.55 + 0.45 * sin(TIME * 38.0));
	float breit = 0.16 + 0.62 * abs(knoten);
	float innen = smoothstep(breit, breit * 0.35, abs(y)) * smoothstep(0.0, 0.04, UV.x) * smoothstep(1.0, 0.96, UV.x);
	float n = texture(rausch, vec3(x * 0.35, y * 0.6, TIME * 0.9)).r - 0.5;
	vec2 v = vec2(n * 0.02, (bauch * sign(y) * 0.03 + n * 0.03)) * innen * staerke;
	vec3 c = textureLod(schirm, clamp(SCREEN_UV + v, 0.002, 0.998), 0.5).rgb;
	float saum = smoothstep(0.30, 0.02, abs(abs(y) - breit * 0.72)) * innen;
	c *= 1.0 - 0.10 * innen * staerke;
	c = mix(c, c * vec3(1.35, 0.95, 1.25) + vec3(0.03, 0.008, 0.025), saum * staerke);
	ALBEDO = c;
	ALPHA = clamp(innen * 1.4, 0.0, 1.0) * staerke;
}
