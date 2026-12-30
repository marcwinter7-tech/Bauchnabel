shader_type spatial;
// Das große Loch am Rüssel: schwarze Mitte, leuchtender Ring, Licht läuft in Spiralen hinein.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform float saugt = 0.;
void fragment() {
	vec2 p = (UV - .5) * 3.4; float l = length(p), a = atan(p.y, p.x); float sp = texture(rausch, vec3(a / TAU * 2. + log(l + .05) * .55, l * .15, TIME * (.10 + .35 * saugt))).r;
	float loch = smoothstep(.98, .93, l); float ring = exp(-pow((l - 1.0) * 13., 2.)); float hof = smoothstep(1.65, 1., l) * step(.95, l); float arm = smoothstep(.45, .68, sp) * hof;
	vec3 c = mix(vec3(1., .62, .26), vec3(.75, .55, 1.), .5 + .5 * sin(a * 2. + TIME)); ALBEDO = c * (ring * 1.6 + arm * (.5 + .7 * saugt)); ALPHA = clamp(max(loch, ring + arm * .55 * (.4 + saugt)), 0., 1.); }
