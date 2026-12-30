shader_type spatial;
// Einzelne große Seifenblase, bewegt wird sie von seifenblasen.gd. Farben wie assets/shader/seifenblase.gdshader, nur kräftiger.
render_mode blend_mix, cull_back, depth_draw_never, shadows_disabled, unshaded;
varying float id;
varying vec3 nw;

void vertex() {
	id = INSTANCE_CUSTOM.a;
	nw = NORMAL;
	VERTEX *= 1. + .025 * sin(TIME * 6. + id * 40. + VERTEX.y * 7.);
}

void fragment() {
	float c = clamp(dot(NORMAL, VIEW), 0., 1.);
	float rand = pow(max(1. - c, 1e-4), 1.7);
	float d = 1.6 * c + .5 * sin(nw.y * 4. + TIME * .8 + id * 20.) + .3 * sin(nw.x * 5. - TIME * .5) + id * 3.;
	vec3 ton = .55 + .45 * cos(6.283 * (d * .55 + vec3(0., .33, .67)));
	vec3 r = reflect(-VIEW, NORMAL);
	float glanz = pow(max(dot(r, normalize(vec3(-.4, .75, .5))), 1e-3), 50.) + .6 * pow(max(dot(r, normalize(vec3(.45, -.6, .6))), 1e-3), 30.);
	ALBEDO = clamp(mix(ton, vec3(1.), .3) * 1.15 + glanz * 1.6, vec3(0.), vec3(2.));
	ALPHA = clamp(.12 + .85 * rand + glanz, 0., .95);
}
