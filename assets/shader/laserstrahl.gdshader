shader_type spatial;
// Lichtstrahl des Laserpointers: duenner heller Kern, weicher Saum, Staub glitzert darin. Band von (0,0,0) bis (0,1,0), dreht sich um seine Laenge zur Kamera (Look.strahl_lage).
// COLOR = Farbe, INSTANCE_CUSTOM: r = Kraft 0..1, g = Flackern 0..1 (Batterie), b = Zufall. punkt = Lichtpunkt am Ende statt Strahl
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform float breite = .30; uniform bool punkt = false; uniform float mindest = .0016; // mindest: so breit bleibt der Kern auch in der Ferne (Bruchteil der Bildhoehe)
varying vec3 wp; varying vec2 q; varying flat vec4 cu; varying flat vec3 fa; varying flat float lang; varying float kern;
void vertex() { cu = INSTANCE_CUSTOM; fa = COLOR.rgb; vec3 a = MODEL_MATRIX[3].xyz; vec3 ax = MODEL_MATRIX[1].xyz; lang = length(ax); vec3 k = CAMERA_POSITION_WORLD; float br = breite;
	if (punkt) { vec3 v = normalize(k - a); vec3 s = normalize(cross(v, vec3(0., 1., .01))); vec3 o = cross(s, v); q = VERTEX.xy * 2. - vec2(0., 1.); wp = a + (s * q.x + o * q.y) * br * 3. * length(MODEL_MATRIX[0].xyz) + v * .12; kern = .1; }
	else { vec3 p = a + ax * VERTEX.y; vec3 v = k - p; vec3 s = normalize(cross(ax, v) + vec3(1e-5)); float d = length(v); kern = .016 + d * mindest; br = max(br, kern * 5.); q = vec2(VERTEX.x * 2., VERTEX.y); wp = p + s * VERTEX.x * 2. * br; kern /= br; }
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(wp, 1.); }
void fragment() { float fl = 1. - cu.g * (.55 + .45 * step(.5, texture(rausch, vec3(TIME * .9, cu.b, .3)).r + .12 * sin(TIME * 13.))); float kr = cu.r * fl; vec3 weiss = mix(fa, vec3(1.), .72); vec3 c;
	if (punkt) { float r = length(q); float w = atan(q.y, q.x); float st = pow(abs(cos(w * 3. + cu.b * 6.)), 22.) * exp(-r * 5.) + pow(abs(cos(w * 2. + 1. + cu.b)), 40.) * exp(-r * 3.2) * .6; c = weiss * (exp(-r * r * 90.) * 5. + st * .8 * (.8 + .2 * sin(TIME * 7. + cu.b * 9.))) + fa * exp(-r * 5.5) * .55; c *= smoothstep(1., .7, r); }
	else { float x = abs(q.x); float s = texture(rausch, wp * .35 + vec3(0., -TIME * .02, TIME * .015)).r; float en = smoothstep(0., .02, q.y); c = weiss * smoothstep(kern * 1.5, kern * .4, x) * 2.6 + fa * exp(-x * x * 16.) * .42 * mix(.6, 1.5, smoothstep(.35, .65, s)) * smoothstep(1., .75, x);
		vec3 g = wp * 16. + vec3(0., TIME * .5, TIME * .2); vec3 i = floor(g); vec3 z = fract(sin(vec3(dot(i, vec3(12.9, 78.2, 37.7)), dot(i, vec3(39.3, 11.1, 83.1)), dot(i, vec3(73.1, 52.2, 9.1)))) * 43758.5); c += weiss * step(.90, z.x) * smoothstep(.34, .05, length(fract(g) - .5 - (z - .5) * .3)) * (.5 + .5 * sin(TIME * 4. + z.y * 40.)) * 2.4 * smoothstep(.62, .2, x) * smoothstep(14., 5., length(VERTEX)); c *= mix(.6, 1., en); }
	ALBEDO = clamp(c * kr, 0., 9.); }
