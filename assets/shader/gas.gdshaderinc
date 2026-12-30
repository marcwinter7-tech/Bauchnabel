// Gemeinsames fuer Wolken und Saeulen: quellendes Rauschen, Farben, Licht im Inneren
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform sampler2D tiefe : hint_depth_texture, filter_nearest;
uniform vec3 hell : source_color = vec3(.93, .94, .62); uniform vec3 mitte : source_color = vec3(.57, .65, .25); uniform vec3 schatten : source_color = vec3(.17, .25, .10); uniform vec3 rosa_hell : source_color = vec3(1., .80, .88); uniform vec3 rosa_mitte : source_color = vec3(.90, .46, .64); uniform vec3 rosa_schatten : source_color = vec3(.36, .13, .32);
// drei Groessen, leicht verwirbelt: grosse Ballen, Fetzen, feiner Dunst
float quell(vec3 q) { vec3 w = q + (textureLod(rausch, q * .47 + .13, 0.).r - .5) * vec3(.55, .30, .42); return textureLod(rausch, w, 0.).r * .54 + textureLod(rausch, w * 2.17 + .31, 0.).r * .29 + textureLod(rausch, w * 4.7 + .77, 0.).r * .17; }
vec3 gasfarbe(float l, vec3 H, vec3 M, vec3 S) { return l < .5 ? mix(S, M, smoothstep(0., 1., l * 2.)) : mix(M, H, smoothstep(0., 1., l * 2. - 1.)); }
float gitter(vec2 f) { return fract(52.98 * fract(dot(f, vec2(.0671, .00584)))); }
