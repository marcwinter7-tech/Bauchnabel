shader_type spatial;
// Das schwarze Loch im Teebeutel: innen ganz dunkel, am Rand ein warmer, kreisender Schein. werkzeug und sichtfeld wie in stoff.gdshader
render_mode unshaded;
uniform bool werkzeug = false; uniform float sichtfeld = 55.; uniform float druecken = .12;
void vertex() {
	if (werkzeug) { Z_CLIP_SCALE = druecken; if (!IN_SHADOW_PASS) { float f = sign(PROJECTION_MATRIX[1][1]) / tan(sichtfeld * PI / 360.); float seite = PROJECTION_MATRIX[1][1] / PROJECTION_MATRIX[0][0]; PROJECTION_MATRIX[0][0] = f / seite; PROJECTION_MATRIX[1][1] = f; } } else Z_CLIP_SCALE = 1.; }
void fragment() {
	float r = 1. - clamp(dot(NORMAL, VIEW), 0., 1.);
	float wirbel = .5 + .5 * sin(atan(NORMAL.y, NORMAL.x) * 3. + TIME * 5. + r * 9.);
	ALBEDO = mix(vec3(.008, .004, .016), mix(vec3(1.5, .55, .18), vec3(.65, .28, 1.3), wirbel), smoothstep(.55, .95, r)); }
