shader_type spatial;
// Das schwarze Loch im Teebeutel: innen ganz dunkel, am Rand ein warmer, kreisender Schein.
render_mode unshaded;
void fragment() {
	float r = 1. - clamp(dot(NORMAL, VIEW), 0., 1.);
	float wirbel = .5 + .5 * sin(atan(NORMAL.y, NORMAL.x) * 3. + TIME * 5. + r * 9.);
	ALBEDO = mix(vec3(.008, .004, .016), mix(vec3(1.5, .55, .18), vec3(.65, .28, 1.3), wirbel), smoothstep(.55, .95, r)); }
