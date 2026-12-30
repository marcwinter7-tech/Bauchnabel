// Klangfiguren (Rost oder Staub sammelt sich auf den ruhigen Linien einer schwingenden Platte). p = Ort in der Figur (1 = Rand), form 0..7: Kreise, Stern 5, Gitter, Gitter fein, Stern 8, Bluete, Karo, Strahlenkranz
float klangwelle(vec2 p, float form) { int f = int(form + .5) % 8; float r = length(p); float w = atan(p.y, p.x + 1e-5); float P = 3.14159;
	if (f == 0) return sin(r * 13.);
	if (f == 1) return sin(r * 9.) * .75 + cos(w * 5.) * smoothstep(0., .35, r) * .75;
	if (f == 2) return cos(P * p.x) * cos(3. * P * p.y) - cos(3. * P * p.x) * cos(P * p.y);
	if (f == 3) return cos(2. * P * p.x) * cos(4. * P * p.y) + cos(4. * P * p.x) * cos(2. * P * p.y);
	if (f == 4) return cos(w * 8.) * smoothstep(.05, .4, r) + sin(r * 12.) * .55;
	if (f == 5) return sin(r * 11. + 1.5 * cos(w * 6.));
	if (f == 6) return cos(P * p.x) * cos(4. * P * p.y) - cos(4. * P * p.x) * cos(P * p.y);
	return mix(sin(r * 14.), cos(w * 12.), smoothstep(.42, .55, r)); }
// x = Staubhoehe 0..1, yz = Steigung (fuer das Licht). breite 1 = normal; aussen weich auslaufend
vec3 klangbild(vec2 p, float form, float breite) { float e = .012; float a = klangwelle(p, form), b = klangwelle(p + vec2(e, 0.), form), c = klangwelle(p + vec2(0., e), form); vec2 g = vec2(b - a, c - a) / e; float gl = max(length(g), 2.5); float d = abs(a) / gl; float rand = 1. - smoothstep(.72, 1., length(p)); float br = .042 * breite; float h = exp(-d * d / (br * br)) * rand; return vec3(h, -2. * d / (br * br) * h * sign(a) * g / gl * .05); }
