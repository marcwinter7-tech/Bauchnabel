shader_type spatial;
// Klinge aus Licht: hinten (UV.y = 0) grell, nach vorn auslaufend, feine Streifen laufen nach vorn. Instanzwert: licht (0 bis 2)
render_mode blend_mix, cull_disabled, depth_draw_never, unshaded, shadows_disabled;
uniform vec3 kern : source_color = vec3(1., .86, .72); uniform vec3 rand : source_color = vec3(1., .16, .08); uniform float staerke = 2.7;
instance uniform float licht : hint_range(0., 2.) = 1.;
uniform bool werkzeug = false; uniform float sichtfeld = 55.; uniform float druecken = .12;
void vertex() {
	if (werkzeug) { Z_CLIP_SCALE = druecken; float f = sign(PROJECTION_MATRIX[1][1]) / tan(sichtfeld * PI / 360.); float seite = PROJECTION_MATRIX[1][1] / PROJECTION_MATRIX[0][0]; PROJECTION_MATRIX[0][0] = f / seite; PROJECTION_MATRIX[1][1] = f; } else Z_CLIP_SCALE = 1.; }
float h(float n) { return fract(sin(n * 91.7) * 4375.5); }
void fragment() {
	float x = UV.x * 46., a = floor(x), b = smoothstep(0., 1., fract(x)); float strahl = mix(h(a), h(a + 1.), b); float lauf = .5 + .5 * sin(UV.y * 9. - TIME * (5. + 6. * h(a)) + 6.28 * h(a + 7.));
	float v = 1. - UV.y, e = v * v * (.55 + .45 * strahl) * (.75 + .25 * lauf), s = smoothstep(0., .05, UV.x) * smoothstep(1., .95, UV.x);
	ALBEDO = mix(rand * 1.5, kern * 2.2, clamp(pow(max(v, 0.), 4.) * 1.2, 0., 1.)); ALPHA = clamp(e * s * staerke * licht * .62, 0., 1.);
}
