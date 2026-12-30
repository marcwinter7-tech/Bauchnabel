shader_type spatial;
// Leuchtender Niestropfen: glasige Huelle, helles Herz, schimmernder Rand
render_mode cull_back, specular_schlick_ggx, diffuse_burley;
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform vec3 tief : source_color = vec3(.05, .42, .44); uniform vec3 haut : source_color = vec3(.36, .86, .80); uniform vec3 herz : source_color = vec3(.95, 1., .86); uniform float leuchten = 1.0;
varying vec3 op;
void vertex() { op = VERTEX; }
void fragment() { float f = clamp(dot(NORMAL, VIEW), 0., 1.); vec3 g = normalize((VIEW_MATRIX * vec4(0., 1., 0., 0.)).xyz); float u = dot(NORMAL, g); float k = smoothstep(.62, 1., clamp(dot(NORMAL, normalize(VIEW - g * .45)), 0., 1.)); float n = texture(rausch, op * 1.6 + vec3(0., -TIME * .10, 0.)).r; float s = smoothstep(.50, .62, n) * f; vec3 c = mix(haut, tief, smoothstep(.15, .85, f) * (.75 + .25 * u)); c = mix(c, haut, s * .45); c = mix(c, herz, k * .92); float r = pow(1. - f, 2.6); c += haut * r * .9; ALBEDO = c * .35; EMISSION = c * leuchten * (.55 + .75 * k + .35 * r); ROUGHNESS = .05; SPECULAR = .8; }
