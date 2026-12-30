shader_type spatial;
// Einstellung "Dichter Boden": eine weiche Dunstschicht unter der Wolkeninsel
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
#include "wolkenhimmel.gdshaderinc"
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() { float r = length(wp.xz - CAMERA_POSITION_WORLD.xz); float w = whr(wp.xz * .05 + TIME * .01) * .6 + whr(wp.xz * .13) * .4; vec3 c = mix(vec3(.84, .90, .97), vec3(.86, .62, .56), tag) * (1. - .8 * dunkel); ALBEDO = mix(c, weiter_himmel(normalize(wp - CAMERA_POSITION_WORLD), TIME), smoothstep(120., 330., r)); ALPHA = (.80 + .18 * w) * smoothstep(350., 200., r); }
