shader_type spatial;
// Lautlose Druckwelle: eine dünne Kugelschale, die nur am Rand zu sehen ist.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform float kraft = 0.; uniform vec3 farbe : source_color = vec3(.62, .74, 1.);
void fragment() { float r = 1. - abs(dot(normalize(NORMAL), VIEW)); ALBEDO = farbe; ALPHA = kraft * (pow(r, 5.) * .75 + pow(r, 14.) * .5); }
