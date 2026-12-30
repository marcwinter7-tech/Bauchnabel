shader_type spatial;
// Halb durchsichtige Huelle: Bonbonschale der Ueberraschungskugel, Kaugummiblase. In der Mitte klar, am Rand satt, mit Schlieren und innerem Leuchten
render_mode blend_mix, cull_back, depth_draw_opaque, specular_schlick_ggx, diffuse_burley;
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform vec3 farbe : source_color = vec3(.9, .3, .4); uniform float klar = .34; uniform float dicht = .93; uniform float schlieren = .0; uniform float zittern = 0.; uniform float skala = 1.; uniform float rau = .06;
varying vec3 op;
void vertex() { op = VERTEX; if (zittern > 0.) { float w = sin(TIME * 3.1 + VERTEX.y * 3.2) * .5 + sin(TIME * 4.3 + VERTEX.x * 4.1 + VERTEX.z * 2.7) * .5; VERTEX += NORMAL * w * zittern; } }
void fragment() { float f = clamp(dot(NORMAL, VIEW), 0., 1.); float r = pow(1. - f, 1.7); vec3 g = (VIEW_MATRIX * vec4(0., 1., 0., 0.)).xyz; float n = texture(rausch, op * .8 * skala + vec3(0., TIME * .02, 0.)).r; float s = smoothstep(.48, .60, n) * schlieren; vec3 c = mix(farbe, vec3(1.), .16 * s); c *= mix(.86, 1.10, COLOR.g);
	ALBEDO = c; ALPHA = clamp(mix(klar, dicht, r) + s * .16, 0., 1.); EMISSION = c * (.10 + .22 * r + .12 * clamp(dot(NORMAL, g), 0., 1.)); ROUGHNESS = rau; SPECULAR = .7; CLEARCOAT = 1.; CLEARCOAT_ROUGHNESS = .04; RIM = .4; RIM_TINT = .5; }
