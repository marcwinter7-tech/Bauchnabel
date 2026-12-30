shader_type spatial;
// Muttis Gesicht ganz nah: vier gemalte Mienen, die ineinander uebergehen. Wurzelkodiert (hell = 4*c*c), siehe mutti.py
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D schaut : filter_linear_mipmap, repeat_disable; uniform sampler2D staunt : filter_linear_mipmap, repeat_disable; uniform sampler2D laechelt : filter_linear_mipmap, repeat_disable; uniform sampler2D zu : filter_linear_mipmap, repeat_disable;
uniform float w_staunt = 0.; uniform float w_laechelt = 0.; uniform float w_zu = 0.; uniform float hell = 1.;
vec4 bild(sampler2D b, vec2 u) { vec4 c = texture(b, u); return vec4(c.rgb * c.rgb * 4. * c.a, c.a); }
void fragment() {
	vec4 c = bild(schaut, UV); if (w_staunt > 0.) c = mix(c, bild(staunt, UV), w_staunt); if (w_laechelt > 0.) c = mix(c, bild(laechelt, UV), w_laechelt); if (w_zu > 0.) c = mix(c, bild(zu, UV), w_zu * smoothstep(.62, .52, UV.y));
	vec2 r = smoothstep(vec2(0.), vec2(.10, .07), UV) * smoothstep(vec2(0.), vec2(.10, .16), 1. - UV); // am Bildrand weich
	ALBEDO = c.rgb / max(c.a, .01) * hell; ALPHA = c.a * r.x * r.y;
}
