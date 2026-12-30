shader_type spatial;
// Lichtstrahl der Supernova: weicher Kegel, innen heller, nach außen verblasst er.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform float kraft = 0.; varying float t;
void vertex() { t = VERTEX.y / 46. + .5; }
void fragment() { float r = abs(dot(normalize(NORMAL), VIEW)); ALBEDO = vec3(1., .86, .58); ALPHA = kraft * .22 * pow(r, 1.6) * pow(1. - t, 1.5) * smoothstep(0., .04, t); }
