shader_type canvas_item;
// Letzter Schliff: Rand abdunkeln, schaerfen
uniform sampler2D bild : hint_screen_texture, filter_linear; 
void fragment() { vec2 u = SCREEN_UV, p = SCREEN_PIXEL_SIZE; vec3 c = texture(bild, u).rgb, m = (texture(bild, u + vec2(p.x, 0)).rgb + texture(bild, u - vec2(p.x, 0)).rgb + texture(bild, u + vec2(0, p.y)).rgb + texture(bild, u - vec2(0, p.y)).rgb) * .25;
	c += (c - m) * .45; vec2 q = (u - .5) * 2.; c *= 1. - .16 * pow(clamp(length(q) - .55, 0., 1.), 1.4); COLOR = vec4(c, 1.); }
