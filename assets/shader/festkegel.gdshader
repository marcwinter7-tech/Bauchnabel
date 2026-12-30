shader_type spatial;
// Weicher Lichtkegel der Festbuehne. UV.y 0 = Lampe, 1 = Ende. kraft 0..1
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 farbe : source_color = vec3(1., .6, .4); uniform float kraft = 1.;
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() { float r = abs(dot(normalize(wn), normalize(CAMERA_POSITION_WORLD - wp))); float d = length(VERTEX); float y = clamp(UV.y * 2., 0., 1.); ALBEDO = farbe; ALPHA = 1.; float s = pow(r, 1.8) * pow(1. - y, 1.6) * .55 * smoothstep(.3, 2.5, d); ALBEDO *= s * kraft; }
