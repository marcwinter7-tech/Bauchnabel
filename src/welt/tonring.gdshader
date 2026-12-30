shader_type spatial;
// Ring am Boden, wenn ein Kristall klingt. Eckenzahl und Farbe gehören zum Ton (kristalle.gd)
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
instance uniform vec3 ton : source_color = vec3(1.0);
instance uniform float kraft = 1.0;
void fragment() { ALBEDO = ton * 1.6; ALPHA = clamp(kraft * kraft, 0.0, 1.0) * 0.75; }
