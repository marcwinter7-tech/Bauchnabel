shader_type spatial;
// Weicher Schein um Mond, Laterne oder Feuerwerk: Viereck, dreht sich zur Kamera
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 farbe : source_color = vec3(1., .84, .60); uniform float kraft = 1.;
void vertex() { mat4 m = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); MODELVIEW_MATRIX = m * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0., 0., 0.), vec4(0., length(MODEL_MATRIX[1].xyz), 0., 0.), vec4(0., 0., 1., 0.), vec4(0., 0., 0., 1.)); }
void fragment() { float d = length(UV - .5) * 2.; float s = exp(-d * d * 5.) * .32 + exp(-d * 9.) * .5; ALBEDO = farbe * s * smoothstep(1., .75, d) * kraft; }
