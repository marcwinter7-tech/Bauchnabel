shader_type spatial;
// Weiche Feuerzungen: Netz schwankt nach oben hin, loest sich auf, heller Kern
render_mode unshaded, cull_back, depth_draw_never, blend_mix, shadows_disabled;
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform vec3 kern : source_color = vec3(1., .86, .5); uniform vec3 mitte : source_color = vec3(1., .43, .08); uniform vec3 rand : source_color = vec3(.75, .10, .03); uniform float staerke = 1.9; uniform float hoehe = 1.75; uniform float tempo = 1.; uniform float zeit_versatz = 0.;
varying float h; varying vec3 op;
void vertex() { float t = TIME * tempo + zeit_versatz; op = VERTEX; h = clamp(VERTEX.y / hoehe, 0., 1.2); vec3 q = vec3(VERTEX.x * .35, VERTEX.y * .28 - t * .75, VERTEX.z * .35); vec2 w = vec2(texture(rausch, q).r, texture(rausch, q + .37).r) - .5; VERTEX.xz += w * h * h * 1.25; VERTEX.y *= 1. + .22 * (texture(rausch, vec3(t * .55, .2, .4)).r - .5) * 2. * h; }
void fragment() { float t = TIME * tempo + zeit_versatz; float n = texture(rausch, vec3(op.x * .8, op.y * .45 - t * .9, op.z * .8)).r; float f = pow(clamp(dot(NORMAL, VIEW), 0., 1.), 1.1); float a = smoothstep(h * .62, h * .62 + .24, n * .62 + f * .62) * smoothstep(.02, .14, h); vec3 c = mix(rand, mitte, smoothstep(.1, .6, f)); c = mix(c, kern, smoothstep(.45, 1., f * (1.25 - h))); ALBEDO = c * staerke; ALPHA = a * mix(.45, .96, f); }
