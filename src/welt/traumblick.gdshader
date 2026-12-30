shader_type canvas_item;
// Traum: weiche Farben in der Mitte kaum, am Rand wellt sich das Bild wie unter Wasser
uniform sampler2D bild : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform vec3 farbe : source_color = vec3(1.); uniform float staerke = 0.;
void fragment() {
	vec2 m = SCREEN_UV - .5; float r = length(m * vec2(1.25, 1.)); float rand = smoothstep(.28, .72, r) * staerke;
	vec2 w = vec2(sin(SCREEN_UV.y * 17. + TIME * 1.3), cos(SCREEN_UV.x * 14. - TIME * 1.1)) * .0075 * rand;
	vec3 c = textureLod(bild, SCREEN_UV + w, rand * 1.3).rgb; vec3 weich = textureLod(bild, SCREEN_UV + w, 3.).rgb;
	c = mix(c, max(c, weich), .28 * staerke); float g = dot(c, vec3(.3, .55, .15)); c = mix(c, mix(vec3(g), c, .8) * mix(vec3(1.), farbe, .55) * 1.06, staerke * (.42 + .5 * rand));
	COLOR = vec4(c, 1.);
}
