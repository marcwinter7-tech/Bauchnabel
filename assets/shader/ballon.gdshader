shader_type spatial;
// Luftballon voll Schlotgas: leer dicke rote Gummihaut, voll duenn und durchscheinend, innen zieht Waldmeistergruen. UV.x = 0 Hals bis 1 Scheitel. Instanzwert fuellung 0 bis 1, rosa = Lachgas
render_mode blend_mix, cull_back, depth_draw_always, diffuse_burley;
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform vec3 gummi : source_color = vec3(.89, .26, .17); uniform vec3 gas_hell : source_color = vec3(.74, .98, .42); uniform vec3 gas_tief : source_color = vec3(.12, .52, .26); uniform vec3 lach : source_color = vec3(1., .55, .72);
instance uniform float fuellung : hint_range(0., 1.) = 0.; instance uniform float rosa : hint_range(0., 1.) = 0.;
uniform bool werkzeug = false; uniform float sichtfeld = 55.; uniform float druecken = .12; varying vec3 op; varying vec3 on;
void vertex() { op = VERTEX; on = NORMAL;
	if (werkzeug) { Z_CLIP_SCALE = druecken; if (!IN_SHADOW_PASS) { float f = sign(PROJECTION_MATRIX[1][1]) / tan(sichtfeld * PI / 360.); float seite = PROJECTION_MATRIX[1][1] / PROJECTION_MATRIX[0][0]; PROJECTION_MATRIX[0][0] = f / seite; PROJECTION_MATRIX[1][1] = f; } } else Z_CLIP_SCALE = 1.; }
void fragment() {
	float c = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0., 1.); float rand = pow(1. - c, 2.2), f = smoothstep(.02, .7, fuellung); vec3 d = normalize(on);
	vec3 q = d * .32 + vec3(0., -TIME * .035, TIME * .02); q += (texture(rausch, d * .21 + TIME * .012).r - .5) * .35; float s = texture(rausch, q).r * .65 + texture(rausch, q * 2.3 + .2).r * .35; s = smoothstep(.30, .70, s);
	vec3 gas = mix(gas_tief, gas_hell, s); gas = mix(gas, mix(lach * .45, lach, s), rosa); float hals = smoothstep(.30, .05, UV.x) + smoothstep(.985, 1., UV.x) * .5; float haut = clamp(rand * 1.1 + hals, 0., 1.); vec3 g2 = mix(gummi, mix(gummi, gas_hell, .22), f);
	vec3 a = mix(gummi, mix(gas, g2, haut), f); ALBEDO = a; ROUGHNESS = mix(.42, .16, f); SPECULAR = .5; CLEARCOAT = .35 + .5 * f; CLEARCOAT_ROUGHNESS = .08; BACKLIGHT = a * .35 * f;
	EMISSION = mix(vec3(0.), gas * (.32 + .30 * s) * (1. - haut), f); ALPHA = mix(1., mix(.70 + .16 * s, .96, haut), f);
}
