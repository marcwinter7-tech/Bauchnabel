shader_type canvas_item;
uniform float staerke = 0.; uniform float gold = 0.; uniform vec2 gross = vec2(1920., 1080.);
void fragment() {
	vec2 p = (UV - .5) * gross / gross.y; float r = length(p); float radius = mix(1.2, .43, staerke);
	float px = 1.5 / gross.y;
	float aussen = smoothstep(radius - px, radius + px, r);
	// Messingring mit einem Lichtstreif, dahinter das dunkle Rohr
	float ring = smoothstep(radius, radius + px * 2., r) * (1. - smoothstep(radius + .030 - px, radius + .030, r));
	float w = atan(p.y, p.x); float q = (r - radius) / .030;
	vec3 messing = mix(vec3(.33, .16, .05), vec3(.93, .64, .25), pow(sin(clamp(q, 0., 1.) * 3.14159), .7) * (.55 + .45 * sin(w * 2. - .9)));
	vec3 rohr = vec3(.030, .018, .013) * (1. + .5 * smoothstep(radius + .4, radius, r));
	vec4 c = vec4(mix(rohr, messing, ring), aussen);
	float rand = smoothstep(radius * .72, radius, r) * (1. - aussen); c = mix(c, vec4(.05, .02, .01, .62), rand * rand);
	// Fadenkreuz aus Garn: Ring und vier kurze Striche
	vec3 garn = mix(vec3(.96, .91, .81), vec3(1., .72, .22), gold); float kreis = .062 - .012 * gold;
	float k = 1. - smoothstep(.0016, .0016 + px, abs(r - kreis));
	float strich = step(kreis + .008, r) * step(r, kreis + .05); float a = min(abs(p.x), abs(p.y)); k = max(k, strich * (1. - smoothstep(.0014, .0014 + px, a)));
	k = max(k, 1. - smoothstep(.003, .003 + px, r)); c = mix(c, vec4(garn, 1.), k * staerke * (1. - aussen));
	COLOR = c * vec4(1., 1., 1., smoothstep(0., .15, staerke));
}
