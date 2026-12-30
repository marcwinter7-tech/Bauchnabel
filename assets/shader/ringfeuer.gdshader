shader_type spatial;
// Feuer am Ring: Hoehe der Zunge steht im Eckpunkt-Rot (0 am Ring, 1 an der Spitze), Zungen lecken nach oben und reissen ab
render_mode unshaded, cull_back, depth_draw_never, blend_mix, shadows_disabled;
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform vec3 kern : source_color = vec3(1., .84, .42); uniform vec3 mitte : source_color = vec3(1., .40, .07); uniform vec3 rand : source_color = vec3(.80, .10, .03); uniform float staerke = 1.7; uniform float tempo = 1.;
varying float h; varying vec3 op;
void vertex() { float t = TIME * tempo; h = COLOR.r; op = VERTEX; vec3 q = VERTEX * .9 - vec3(0., t * 1.5, 0.); vec3 w = vec3(texture(rausch, q).r, texture(rausch, q + .31).r, texture(rausch, q + .67).r) - .5; VERTEX += w * vec3(.55, .75, .40) * h * h * 1.3; }
void fragment() { float t = TIME * tempo; float n = texture(rausch, vec3(op.x * 1.7, op.y * 1.3 - t * 1.7, op.z * 1.7)).r; float f = pow(clamp(dot(NORMAL, VIEW), 0., 1.), 1.2); float a = smoothstep(h * .66, h * .66 + .26, n * .62 + f * .60) * smoothstep(.0, .10, h + .05); vec3 c = mix(rand, mitte, smoothstep(.05, .55, f)); c = mix(c, kern, smoothstep(.42, 1., f * (1.30 - h))); ALBEDO = c * staerke; ALPHA = a * mix(.35, .95, f); }
