shader_type sky;
// Schlafzimmer als vorgerechnetes Rundbild (Farbe = Wert^2 x 4), sonst schlichter Verlauf
uniform sampler2D zimmer : filter_linear_mipmap, repeat_enable, hint_default_black; uniform bool bild = false; uniform float helligkeit = 1.;
uniform vec4 bereich = vec4(0., -30., 360., 90.); // Azimut-Start, Hoehe unten, Breite, Hoehe oben (Grad)
void sky() { vec2 g = vec2(atan(EYEDIR.x, -EYEDIR.z), asin(clamp(EYEDIR.y, -1., 1.))) * 180. / PI; vec3 c;
	if (bild) { vec2 u = vec2(g.x / 360. + .5, clamp((bereich.w - g.y) / (bereich.w - bereich.y), .001, .999)); c = textureLod(zimmer, u, AT_CUBEMAP_PASS ? 3. : 0.).rgb; c = c * c * 4.; }
	else { c = mix(vec3(.17, .29, .29), vec3(.8, .74, .66), smoothstep(10., 80., g.y)); float f = smoothstep(16., 12., abs(g.x + 32.)) * smoothstep(14., 11., abs(g.y - 17.)); c = mix(c, vec3(3.4, 2.7, 1.8), f); c = mix(c, vec3(.5, .4, .33), smoothstep(0., -12., g.y)); }
	COLOR = c * helligkeit; }
