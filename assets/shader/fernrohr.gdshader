shader_type canvas_item;
// Blick durchs Fernrohr: Ausschnitt aus Brunos Zimmer im runden Glas. Der Wecker geht wirklich (uhrzeit in Stunden, 0 bis 12). blick 0..1 = wohin man schaut, zoom 1 (weit) bis 3 (nah), scharf 0..1, auf 0..1 (Bild oeffnet sich)
uniform sampler2D bild : filter_linear_mipmap, repeat_disable; uniform vec2 blick = vec2(.5); uniform float zoom : hint_range(1., 4.) = 1.; uniform float scharf : hint_range(0., 1.) = 1.; uniform float auf : hint_range(0., 1.) = 1.; uniform float uhrzeit = 10.15; uniform float seite = 1.7778; uniform float bild_seite = 1.543;
uniform vec2 uhr = vec2(.5889, .6162); uniform vec2 zwoelf = vec2(.5889, .5314); uniform vec2 drei = vec2(.6456, .6193);
float strich(vec2 p, vec2 r, float von, float bis, float dick) { float t = clamp(dot(p, r), von, bis); return length(p - r * t) - dick * mix(1., .55, (t - von) / (bis - von)); }
vec3 hole(vec2 u, float un) { vec3 c = textureLod(bild, u, un).rgb;
	vec2 d = u - uhr, a = drei - uhr, b = zwoelf - uhr; float det = a.x * b.y - a.y * b.x; vec2 p = vec2(d.x * b.y - d.y * b.x, a.x * d.y - a.y * d.x) / det; // Lage auf dem Zifferblatt, 1 = Rand
	if (dot(p, p) < 1.2) { float w = .012 + un * .02, h = uhrzeit * TAU / 12., m = fract(uhrzeit) * TAU, s = floor(fract(uhrzeit * 60.) * 60.) * TAU / 60.; vec2 ph = p + vec2(-.03, .04); vec3 dunkel = vec3(.12, .10, .11);
		float sch = min(strich(ph, vec2(sin(h), cos(h)), -.10, .46, .050), strich(ph, vec2(sin(m), cos(m)), -.14, .72, .036)); c *= 1. - .30 * smoothstep(.05, -.02, sch);
		c = mix(c, dunkel, smoothstep(w, -w, strich(p, vec2(sin(h), cos(h)), -.10, .46, .050))); c = mix(c, dunkel, smoothstep(w, -w, strich(p, vec2(sin(m), cos(m)), -.14, .72, .036))); c = mix(c, vec3(.80, .20, .14), smoothstep(w, -w, strich(p, vec2(sin(s), cos(s)), -.20, .78, .012))); c = mix(c, vec3(.80, .58, .26), smoothstep(w, -w, length(p) - .065)); }
	return c; }
void fragment() { vec2 q = (UV - .5) * vec2(seite, 1.) * 2.; float r = length(q) / .89; vec2 e = vec2(.5 / bild_seite, .5) * .98 / zoom; float wo = 1. - .10 * r * r; vec2 m = mix(e, 1. - e, blick); vec2 b = m + q * wo * e; b = clamp(b, vec2(.002), vec2(.998));
	float un = (1. - scharf) * 5.; vec2 fz = q * r * r * .0016 / zoom; vec3 c = vec3(hole(b + fz, un).r, hole(b, un).g, hole(b - fz, un).b); if (un > .2) { vec2 o = vec2(.008, 0.) * un / 5.; c = (c + hole(b + o, un) + hole(b - o, un) + hole(b + o.yx, un) + hole(b - o.yx, un)) / 5.; }
	c *= mix(1.14, .74, smoothstep(.45, 1., r)); float an = auf * 1.02; float rand = smoothstep(an, an - .018, r); float ring = smoothstep(.05, .0, abs(r - 1.035)) * auf, licht = .5 + .5 * dot(normalize(q + 1e-4), normalize(vec2(-.6, -.8)));
	vec3 aussen = vec3(.035, .022, .030) + vec3(.62, .40, .16) * ring * (.18 + .9 * pow(max(licht, 0.), 3.)); c = mix(aussen, c, rand); c += vec3(.10, .09, .12) * smoothstep(.25, .0, abs(length(q - vec2(-.20, -.22)) - .82)) * rand * .35 * smoothstep(.1, .9, -q.x - q.y);
	COLOR = vec4(c, 1.); }
