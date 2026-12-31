shader_type spatial;
// Weicher Lichtkegel von oben mit wanderndem Staub. UV.y = 0 oben .. 0,5 unten
// Ohne Tiefenpruefung: Liegt eine Wand vor dem Kegelmantel, blendet der Shader ihn ueber einige Meter weich aus. Mit Tiefenpruefung schneidet die Wand
// den Kegel hart ab, und die Kante wandert mit dem Atmen ueber die Haut.
render_mode unshaded, blend_add, cull_front, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
uniform vec3 farbe : source_color = vec3(1., .82, .55); uniform float kraft = .16; uniform float saum = 4.5; // saum: ueber so viele Meter blendet der Kegel hinter einer Wand aus
uniform float auslauf = 0.; // auslauf: Anteil am unteren Ende, ueber den der Kegel verschwindet
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform sampler2D tiefe : hint_depth_texture, filter_nearest;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() { float f = clamp(abs(dot(NORMAL, VIEW)), 0., 1.); vec4 p = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2. - 1., texture(tiefe, SCREEN_UV).r, 1.); float ab = -p.z / p.w;
	float a = pow(f, 2.3) * kraft * (auslauf > 0. ? smoothstep(1., 1. - auslauf, UV.y * 2.) : 1.) * smoothstep(.0, .10, UV.y) * smoothstep(2., 14., -VERTEX.z) * smoothstep(saum, 0., -VERTEX.z - ab);
	if (a < .0005) discard;
	float s = texture(rausch, wp * .045 + vec3(0., TIME * .006, TIME * .004)).r * .6 + texture(rausch, wp * .13 - vec3(TIME * .008, 0., 0.)).r * .4; ALBEDO = farbe; ALPHA = a * mix(.80, 1.2, smoothstep(.30, .70, s)); }
