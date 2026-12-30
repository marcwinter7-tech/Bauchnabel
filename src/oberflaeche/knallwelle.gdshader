shader_type canvas_item;
render_mode unshaded;
// Druckwelle: Die Luft biegt sich ringförmig vom Knall weg. Höchstens zwei Ringe zugleich.

uniform sampler2D bild : hint_screen_texture, repeat_disable, filter_linear;
uniform vec4 ring_a = vec4(0.5, 0.5, 0.0, 0.0); // Mitte, Radius (Bildhöhen), Stärke
uniform vec4 ring_b = vec4(0.5, 0.5, 0.0, 0.0);
uniform float seite = 1.78;

vec2 biegen(vec2 uv, vec4 r) {
	vec2 d = (uv - r.xy) * vec2(seite, 1.0);
	float l = length(d);
	float w = exp(-pow((l - r.z) / (0.035 + 0.10 * r.z), 2.0)) * r.w;
	return (l > 0.0001 ? d / l : vec2(0.0)) * w * 0.045 / vec2(seite, 1.0);
}

void fragment() {
	vec2 v = biegen(SCREEN_UV, ring_a) + biegen(SCREEN_UV, ring_b);
	COLOR = vec4(texture(bild, clamp(SCREEN_UV - v, 0.001, 0.999)).rgb, 1.0);
}
