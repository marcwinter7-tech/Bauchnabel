shader_type canvas_item;
// Knall von Brunos Nase: laufender Ring, der das Bild verbiegt, Streifen nach aussen, Windlinien
uniform sampler2D bild : hint_screen_texture, repeat_disable, filter_linear;
uniform vec2 mitte = vec2(.5, .4); uniform float her = 0.; uniform float breit = 1.78;
float h(float n) { return fract(sin(n * 127.1) * 43758.5); }
void fragment() {
	vec2 d = (SCREEN_UV - mitte) * vec2(breit, 1.); float r = length(d); vec2 n = d / max(r, 1e-4) / vec2(breit, 1.);
	float ring = her * 1.5 + .03; float q = (r - ring) / (.05 + ring * .16);
	float bieg = exp(-q * q) * .085 * exp(-her * 1.6);
	float zug = (.13 * exp(-her * 4.) + .020 * exp(-her * .5)) * smoothstep(.02, .5, r);
	vec3 c = vec3(0.); float w = 0.;
	for (int i = 0; i < 10; i++) { float f = float(i) / 9.; float g = 1. - f * .6; c += textureLod(bild, clamp(SCREEN_UV - n * (bieg + zug * f), .001, .999), 0.).rgb * g; w += g; }
	c /= w; c += vec3(1., .93, .82) * exp(-q * q * 2.) * .30 * exp(-her * 2.5);
	// Windlinien laufen von der Nase nach aussen
	float a = atan(d.y, d.x) / 6.28318 * 90.; float k = floor(a); float s = h(k); float lauf = fract(s * 7. + her * (1.6 + s * 1.8));
	float linie = smoothstep(.5, .0, abs(fract(a) - .5) * (2. + 5. * h(k + 3.))) * smoothstep(.0, .12, r - lauf * 1.5) * smoothstep(.55, .12, r - lauf * 1.5) * step(.5, h(k + 9.));
	c = mix(c, vec3(1., .95, .86), linie * .42 * smoothstep(.12, .5, r) * exp(-her * .35));
	COLOR = vec4(c, 1.);
}
