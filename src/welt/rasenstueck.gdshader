shader_type spatial;
// Das alte Rasenstück, auf dem die Mühle durchs All schwebt: oben kurzer Rasen aus Flusen, an der Kante Erde. rund = Erdklumpen darunter.
render_mode ambient_light_disabled, cull_back;
uniform sampler2D hoehen : filter_linear, repeat_disable; uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform sampler2D faser : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D erde : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform bool rund = false; uniform bool halm = false; uniform float rand_r = 7.6;
varying vec3 wp; varying vec3 wn; varying float t;
float h(vec2 p) { return texture(hoehen, (p + 20.25) / 40.5).r; }
void vertex() { t = COLOR.g;
	if (!rund && !halm) { vec2 p = VERTEX.xz; VERTEX.y = h(p); NORMAL = normalize(vec3(h(p - vec2(.5, 0.)) - h(p + vec2(.5, 0.)), 1., h(p - vec2(0., .5)) - h(p + vec2(0., .5)))); }
	if (halm) { vec3 o = MODEL_MATRIX[3].xyz; float a = t * t * .06 * sin(TIME * .8 + o.x * 2. + o.z); VERTEX.x += a; }
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() {
	float l = length(wp.xz); if (!rund && !halm && l > rand_r + .35 * (texture(rausch, wp * .4).r - .5)) discard;
	float r = texture(rausch, wp * .22).r; float f = texture(faser, wp.xz * .8).r; vec3 gras = mix(vec3(.10, .20, .055), vec3(.27, .40, .11), f * .7 + r * .4); gras = mix(gras, vec3(.42, .40, .16), smoothstep(.56, .74, texture(rausch, wp * .11 + .3).r) * .55);
	vec3 w = abs(wn); w /= w.x + w.y + w.z; vec3 e = texture(erde, wp.zy * .3).rgb * w.x + texture(erde, wp.xz * .3).rgb * w.y + texture(erde, wp.xy * .3).rgb * w.z; e *= vec3(.62, .48, .38);
	vec3 c = rund ? e : halm ? mix(vec3(.09, .17, .045), vec3(.38, .52, .16), t) : mix(gras, e, smoothstep(rand_r - .7, rand_r - .1, l + (r - .5) * .8));
	vec3 n = normalize(wn + (rund ? (vec3(r, f, 1. - r) - .5) * .7 : vec3(f - .5, 0., r - .5) * .6)); vec3 wv = normalize(CAMERA_POSITION_WORLD - wp);
	NORMAL = normalize((VIEW_MATRIX * vec4(FRONT_FACING ? n : -n, 0.)).xyz); ALBEDO = c; ROUGHNESS = .95; SPECULAR = .08; float lampe = exp(-dot(wp - vec3(0., -198.6, 0.), wp - vec3(0., -198.6, 0.)) * .035);
	EMISSION = c * (mix(vec3(.035, .04, .075), vec3(.09, .095, .15), n.y * .5 + .5) + vec3(.42, .26, .10) * lampe * (rund ? .15 : 1.)) + vec3(.4, .5, .9) * pow(1. - abs(dot(n, wv)), 3.) * .05; }
