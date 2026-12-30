shader_type canvas_item;
// Letzter Schliff: Weissabgleich, kuehle Schatten, Rand abdunkeln, schaerfen. Werte aus look.gd (SCHLIFF)
uniform sampler2D bild : hint_screen_texture, filter_linear; 
uniform vec3 abgleich = vec3(.975, .99, 1.025); uniform vec3 schatten = vec3(-.022, -.002, .020); uniform float kontrast = .22; uniform float saettigung = 1.0;
void fragment() { vec2 u = SCREEN_UV, p = SCREEN_PIXEL_SIZE; vec3 c = texture(bild, u).rgb, m = (texture(bild, u + vec2(p.x, 0)).rgb + texture(bild, u - vec2(p.x, 0)).rgb + texture(bild, u + vec2(0, p.y)).rgb + texture(bild, u - vec2(0, p.y)).rgb) * .25;
	c += (c - m) * .45; c = clamp(c * abgleich, 0., 1.); float l = dot(c, vec3(.3, .59, .11)); c = mix(vec3(l), c, saettigung); c = mix(c, c * c * (3. - 2. * c), kontrast); c += schatten * (1. - smoothstep(0., .55, l)) * smoothstep(0., .12, l); vec2 q = (u - .5) * 2.; c *= 1. - .16 * pow(clamp(length(q) - .55, 0., 1.), 1.4); COLOR = vec4(c, 1.); }
