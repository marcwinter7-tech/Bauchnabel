shader_type spatial;
// Salz als klares Glas: helle Kanten, innen Schlieren, am Rand ein Hauch Regenbogen. Instanzwerte: licht 0 bis 1 (Laser darin), ton (Farbe des Lichts)
render_mode blend_mix, cull_back, depth_draw_always, diffuse_burley;
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform vec3 klar : source_color = vec3(.97, .95, .97); uniform vec3 tief : source_color = vec3(.74, .72, .84); uniform float dichte = .42; uniform float bunt = .30; uniform float kern = 0.;
instance uniform float licht : hint_range(0., 1.) = 0.; instance uniform vec3 ton : source_color = vec3(1., .55, .45);
uniform bool werkzeug = false; uniform float sichtfeld = 55.; uniform float druecken = .12; varying vec3 op;
void vertex() { op = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz * 0. + VERTEX;
	if (werkzeug) { Z_CLIP_SCALE = druecken; if (!IN_SHADOW_PASS) { float f = sign(PROJECTION_MATRIX[1][1]) / tan(sichtfeld * PI / 360.); float seite = PROJECTION_MATRIX[1][1] / PROJECTION_MATRIX[0][0]; PROJECTION_MATRIX[0][0] = f / seite; PROJECTION_MATRIX[1][1] = f; } } else Z_CLIP_SCALE = 1.; }
void fragment() {
	float c = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0., 1.), rand = pow(1. - c, 2.); vec3 q = op * (werkzeug ? 3.2 : .8); float s = smoothstep(.40, .70, texture(rausch, q * vec3(.55, .22, .55)).r), ader = smoothstep(.03, .0, abs(texture(rausch, q * .30 + .4).r - .5));
	vec3 bogen = .5 + .5 * cos(6.2831 * (rand * 1.4 + texture(rausch, q * .2).r + vec3(0., .33, .67))); vec3 a = mix(tief, klar, clamp(.35 + s * .55 + rand * .5, 0., 1.)); a = mix(a, bogen, clamp(rand + bunt * .5, 0., 1.) * bunt);
	a = mix(a, tief * (.72 + .5 * s), kern * pow(c, 1.3) * (1. - .75 * ader));
	ALBEDO = a; ROUGHNESS = .07; SPECULAR = .7; CLEARCOAT = .6; CLEARCOAT_ROUGHNESS = .03; EMISSION = a * (.05 + .10 * rand + .14 * ader) + ton * licht * (.55 + 1.3 * s + .6 * rand); ALPHA = clamp(dichte + .24 * s + .34 * ader + .62 * rand + licht * .3, 0., 1.);
}
