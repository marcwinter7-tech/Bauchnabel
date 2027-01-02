shader_type sky;
// Wie himmel.gdshader, nur für das Fliegen im Admin-Modus: Unter dem Rand des Rundbilds verläuft die letzte Zeile weich, statt Streifen zu ziehen.
uniform sampler2D zimmer : filter_linear, repeat_enable, hint_default_black; uniform float helligkeit = 1.;
uniform vec4 bereich = vec4(0., -15., 360., 90.);
void sky() { vec2 g = vec2(atan(EYEDIR.x, -EYEDIR.z), asin(clamp(EYEDIR.y, -1., 1.))) * 180. / PI; vec2 u = vec2(g.x / 360. + .5, clamp((bereich.w - g.y) / (bereich.w - bereich.y), .001, .999)); vec3 c;
	float t = AT_CUBEMAP_PASS ? 0. : smoothstep(0., 14., bereich.y - g.y);
	if (t > 0.) { float breit = .16 * t; float s = 0.; c = vec3(0.);
		for (int i = -16; i <= 16; i++) { float x = float(i) / 16.; float w = exp(-3. * x * x); vec3 p = textureLod(zimmer, vec2(u.x + x * breit, .999 - .012 * abs(x) * t), 0.).rgb; c += p * p * 4. * w; s += w; }
		c /= s; }
	else { c = textureLod(zimmer, u, AT_CUBEMAP_PASS ? 3. : 0.).rgb; c = c * c * 4.; }
	COLOR = c * helligkeit; }
