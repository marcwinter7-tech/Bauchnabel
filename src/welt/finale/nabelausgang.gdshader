shader_type spatial;
// Rockos Finale, Bild 2: Was man am Ende des Gangs sieht. Innen in der dunklen Lederjacke, der Reissverschluss steht einen Spalt offen,
// draussen ist Nacht mit Laternen. UV 0..1, die Mitte liegt genau vor dem Gang
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
void fragment() {
	vec2 p = (UV - .5) * vec2(10., -10.); float bogen = .10 * sin(p.y * 1.3) + .05 * sin(p.y * 3.1); float x = p.x - bogen; float w = max(.015, .34 * smoothstep(1.7, -.9, p.y)); float d = abs(x) - w;
	vec3 nacht = mix(vec3(.16, .10, .10), vec3(.02, .035, .10), smoothstep(-1.2, 1.4, p.y));
	for (int i = 0; i < 5; i++) { float k = float(i); vec2 l = vec2(sin(k * 2.4) * .30, -1.1 + .52 * k + .05 * sin(TIME + k)); vec2 q = p - l; nacht += vec3(1., .60, .24) * (.010 / (dot(q, q) + .008) + .05 * exp(-dot(q, q) * 9.)); }
	// Futter: gesteppte Rauten, nur vom Spalt her beleuchtet
	vec2 r = vec2(x + p.y, x - p.y) * 1.25; vec2 f = abs(fract(r) - .5); float naht = smoothstep(.46, .5, max(f.x, f.y)); float licht = exp(-max(d, 0.) * 1.15) * .55 + .05;
	vec3 futter = vec3(.34, .035, .075) * licht * (1. - .6 * naht) * (.75 + .6 * (1. - max(f.x, f.y)));
	float leder = smoothstep(.34, .30, d); futter = mix(futter, vec3(.05, .042, .05) * (.4 + 1.6 * licht), leder);
	float zahn = step(.5, fract(p.y * 9. + (x > 0. ? .5 : 0.))) * smoothstep(.075, .06, d) * step(0., d); futter = mix(futter, vec3(.62, .50, .36) * (.35 + licht), zahn);
	float px = fwidth(d) + 1e-4; ALBEDO = mix(nacht * 1.3, futter, smoothstep(-px, px, d)) + vec3(1., .62, .30) * .10 * exp(-max(d, 0.) * 2.6) * step(0., d);
}
