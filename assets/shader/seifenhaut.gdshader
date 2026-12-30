shader_type spatial;
// Seifenhaut: fast durchsichtig, am Rand schillernd, innen auf Wunsch gruenes Gas (Instanzwert gas 0 bis 1)
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, specular_schlick_ggx;
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform vec3 gas_hell : source_color = vec3(.74, .98, .42); uniform vec3 gas_tief : source_color = vec3(.12, .52, .26);
instance uniform float gas : hint_range(0., 1.) = .8;
uniform bool werkzeug = false; uniform float sichtfeld = 55.; uniform float druecken = .12; varying vec3 op; varying vec3 on;
void vertex() { op = VERTEX; on = NORMAL;
	if (werkzeug) { Z_CLIP_SCALE = druecken; if (!IN_SHADOW_PASS) { float f = sign(PROJECTION_MATRIX[1][1]) / tan(sichtfeld * PI / 360.); float seite = PROJECTION_MATRIX[1][1] / PROJECTION_MATRIX[0][0]; PROJECTION_MATRIX[0][0] = f / seite; PROJECTION_MATRIX[1][1] = f; } } else Z_CLIP_SCALE = 1.; }
void fragment() {
	float c = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0., 1.); float rand = pow(1. - c, 2.4); vec3 q = op * (werkzeug ? 5. : 1.1);
	float d = texture(rausch, q * .30 + vec3(0., TIME * .05, TIME * .02)).r + op.y * .6 + rand * 1.3; vec3 farbe = .55 + .45 * cos(6.2831 * (d * 1.6 + vec3(0., .33, .67))); farbe = mix(vec3(.95, 1., .98), farbe, .62);
	float s = smoothstep(.32, .72, texture(rausch, q * .45 - vec3(0., TIME * .04, 0.)).r); vec3 g = mix(gas_tief, gas_hell, s); float ga = werkzeug ? gas * .25 : gas;
	ALBEDO = mix(g, farbe, clamp(rand * 1.4 + (1. - ga), 0., 1.)); EMISSION = g * ga * (.45 + .75 * s) * (1. - rand) + farbe * rand * .28; ROUGHNESS = .05; SPECULAR = .8; ALPHA = clamp(.08 + ga * (.30 + .45 * s) * sqrt(c) + rand * .75, 0., .92);
	if (!FRONT_FACING) ALPHA *= .35;
}
