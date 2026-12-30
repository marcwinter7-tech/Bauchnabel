shader_type spatial;
// Weicher Lichtkegel von oben mit wanderndem Staub. UV.y = 0 oben .. 1 unten
render_mode unshaded, blend_add, cull_front, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 farbe : source_color = vec3(1., .82, .55); uniform float kraft = .16; uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform sampler2D tiefe : hint_depth_texture, filter_nearest;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() { float f = clamp(abs(dot(NORMAL, VIEW)), 0., 1.); float s = texture(rausch, wp * .045 + vec3(0., TIME * .006, TIME * .004)).r * .6 + texture(rausch, wp * .13 - vec3(TIME * .008, 0., 0.)).r * .4; vec4 p = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2. - 1., texture(tiefe, SCREEN_UV).r, 1.); float ab = -p.z / p.w; float weit = smoothstep(2., 14., -VERTEX.z);
	ALBEDO = farbe; ALPHA = pow(f, 1.7) * kraft * mix(.80, 1.2, smoothstep(.30, .70, s)) * smoothstep(1., .55, UV.y) * smoothstep(.0, .10, UV.y) * weit * (ab < -VERTEX.z ? clamp((ab - 4.) / 30., .15, 1.) : 1.); }
