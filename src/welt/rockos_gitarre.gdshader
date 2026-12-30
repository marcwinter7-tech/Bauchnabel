shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, blend_premul_alpha, depth_draw_never;
// Rockos Hand mit der Gitarre, Bild aus Blender (band.py ebene=gitarre). Farbe wie im Rundbild gespeichert: hell = 4 c^2
uniform sampler2D bild : filter_linear_mipmap, repeat_disable; uniform float anschlag = 0.; // 1 = Saiten schwingen
void fragment() { vec2 u = UV; vec2 q = (u - vec2(.548, .60)) * mat2(vec2(.985, .17), vec2(-.17, .985)); float s = (1. - smoothstep(.02, .045, abs(q.x))) * (1. - smoothstep(.30, .42, abs(q.y + .10))); u.x += anschlag * .0022 * s * sin(TIME * 190. + u.y * 60.);
	vec4 c = texture(bild, u); ALBEDO = c.rgb * c.rgb * 4. * c.a; ALPHA = c.a; }
