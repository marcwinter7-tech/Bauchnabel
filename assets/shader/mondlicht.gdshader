shader_type spatial;
// Schicht 15: der Mond, Hauptscheinwerfer der Buehne, von Hand bemalt. Kugel beliebiger Groesse um den Ursprung. kraft 0..1 (0 von den Fluegeln zugedeckt, nur ein Schimmer)
// hof 1: dasselbe Material auf einem Viereck, das zur Kamera schaut, zeichnet den weichen Schein darum
render_mode unshaded, shadows_disabled;
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform float kraft : hint_range(0., 1.) = 1.;
varying vec3 op; varying vec3 wp; varying vec3 wn;
void vertex() { op = normalize(VERTEX + 1e-6); wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
float krater(vec3 p, vec3 m, float r, out float rand) { float d = acos(clamp(dot(p, normalize(m)), -1., 1.)) / r + (texture(rausch, p * .7 + m).r - .5) * .9; rand = smoothstep(.72, .92, d) * smoothstep(1.16, .96, d); return smoothstep(1., .45, d); }
void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp); float nv = clamp(dot(normalize(wn), v), 0., 1.); float f = texture(rausch, op * .55).r, g = texture(rausch, op * 2.3 + 3.).r; float meer = smoothstep(.50, .62, f + (g - .5) * .16);
	vec3 a = mix(vec3(1., .93, .74), vec3(.93, .74, .56), meer * .75); a *= .93 + .14 * g; float k = 0., r0, ra = 0.; vec3 M[9] = vec3[](vec3(.3, .5, .8), vec3(-.6, .1, .8), vec3(.1, -.5, .85), vec3(.75, -.2, .6), vec3(-.35, .75, .5), vec3(-.7, -.5, .4), vec3(.5, .2, -.8), vec3(-.5, .4, -.7), vec3(.0, -.7, -.6)); float R[9] = float[](.30, .24, .20, .17, .16, .22, .30, .22, .26);
	for (int i = 0; i < 9; i++) { k = max(k, krater(op, M[i], R[i], r0)); ra = max(ra, r0); } a = mix(a, vec3(.70, .46, .36), k * .55); a = mix(a, vec3(1., .97, .86), ra * .75);
	a = mix(a, vec3(1., .62, .42), pow(1. - nv, 2.6) * .55); ALBEDO = a * a * mix(.10, .98, kraft); }
