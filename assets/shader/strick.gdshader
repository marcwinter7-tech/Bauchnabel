shader_type spatial;
// Gestrickte Ringelsocken. Eckpunktfarbe: r = Schatten, g = Ringel (ueber 0,5 farbig, sonst creme), b = 0 rot, 1 petrol
uniform vec3 creme : source_color = vec3(.95, .89, .78); uniform vec3 rot : source_color = vec3(.80, .20, .13); uniform vec3 petrol : source_color = vec3(.06, .36, .40); uniform float masche = .0085;
varying vec3 op; varying vec3 on; varying vec4 vc; varying mat3 tb;
float hoehe(vec2 u) { float x = fract(u.x) - .5, y = u.y - abs(x) * 1.3; float z = 1. - pow(abs(fract(y) * 2. - 1.), 2.2); float s = smoothstep(0., .10, abs(x)) * (1. - smoothstep(.38, .5, abs(x)) * .8); return z * .65 * s + s * .35; }
void vertex() { op = VERTEX; on = NORMAL; vc = COLOR; tb = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz)); }
void fragment() {
	vec3 n = normalize(on), b = abs(n); vec3 ax, ay; vec2 u; if (b.y > .80) { u = op.xz; ax = vec3(1, 0, 0); ay = vec3(0, 0, 1); } else if (b.x > b.z) { u = op.zy; ax = vec3(0, 0, 1); ay = vec3(0, 1, 0); } else { u = op.xy; ax = vec3(1, 0, 0); ay = vec3(0, 1, 0); }
	u /= vec2(masche, masche * .72); float nah = smoothstep(.75, .20, max(fwidth(u.x), fwidth(u.y))); float h = hoehe(u), hx = hoehe(u + vec2(.06, 0)) - h, hy = hoehe(u + vec2(0, .06)) - h; n = normalize(n - (ax * hx + ay * hy) * 2.2 * nah);
	float g = smoothstep(.5 - fwidth(vc.g) - .02, .5 + fwidth(vc.g) + .02, vc.g + (h - .5) * .12 * nah); vec3 a = mix(creme, mix(rot, petrol, step(.5, vc.b)), g) * mix(1., mix(.52, 1.12, h), nah * .9);
	NORMAL = normalize((VIEW_MATRIX * vec4(tb * n, 0.)).xyz); float rand = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 3.); ALBEDO = a * (1. + rand * .8) * mix(.6, 1., vc.r); ROUGHNESS = .95; SPECULAR = .1; AO = mix(.3, 1., vc.r); AO_LIGHT_AFFECT = .35; BACKLIGHT = a * .25;
}
