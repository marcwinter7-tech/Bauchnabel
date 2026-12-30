shader_type spatial;
// Keks, Chip, Zwieback. bruch = kruemelige Bruchflaeche, rinde = gebackene Oberflaeche (R, G Relief, B Hoehe, von drei Seiten aufgelegt).
// Eckpunktfarbe: r = Umgebungsschatten, g = Kante, b = Kruste (0 = Bruch, 1 = dunkel gebacken), a = 1 - Glut (nur Risse)
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform sampler2D bruch : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D rinde : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 farbe : source_color = vec3(.80, .55, .27); uniform vec3 kruste : source_color = vec3(.50, .23, .08); uniform vec3 hell : source_color = vec3(.95, .80, .55); uniform vec3 glut : source_color = vec3(1., .24, .02);
uniform float skala = 1.; uniform float relief = 1.; uniform float relief_rinde = 1.; uniform float rau = .92; uniform float rau_rinde = .72; uniform float glanz = .25; uniform float durchschein = .05; uniform float fleck = 1.; uniform float glut_kraft = 2.8; uniform float rillen = 1.;
varying vec3 op; varying vec3 on; varying vec4 vc; varying mat3 tb;
void vertex() { op = VERTEX * skala; on = NORMAL; vc = COLOR; tb = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz)); }
vec4 auflegen(sampler2D t, vec3 p, vec3 w) { // xyz = Neigung, w = Hoehe
	vec3 x = texture(t, p.yz + .37).xyz, y = texture(t, p.zx + .71).xyz, z = texture(t, p.xy).xyz; x.xy = x.xy * 2. - 1.; y.xy = y.xy * 2. - 1.; z.xy = z.xy * 2. - 1.;
	return vec4(vec3(0., x.y, x.x) * w.x + vec3(y.x, 0., y.y) * w.y + vec3(z.y, z.x, 0.) * w.z, dot(w, vec3(x.z, y.z, z.z))); }
void fragment() {
	vec3 n = normalize(on), w = pow(abs(n), vec3(5.)); w /= w.x + w.y + w.z; vec4 b = auflegen(bruch, op, w), r = auflegen(rinde, op, w);
	float ge = texture(rausch, op * .23).r * .6 + texture(rausch, op.zxy * .61 + .4).r * .4, kr = clamp(vc.b + (ge - .5) * .7 * fleck, 0., 1.), k = smoothstep(.36, .50, vc.b + (b.w - .5) * .22 + (ge - .5) * .25);
	n = normalize(n + b.xyz * relief * (1. - k) + r.xyz * relief_rinde * k);
	float tief = 1. - smoothstep(.04, .42, b.w), ri = (1. - smoothstep(.15, .62, r.w)) * rillen;
	vec3 tg = mix(farbe, hell, smoothstep(.22, .72, b.w + (ge - .5) * .5)); tg = mix(tg, farbe * mix(vec3(1.), farbe, .8) * .72, tief * .75);
	vec3 rg = mix(farbe, kruste, smoothstep(.50, 1.05, kr)); rg = mix(rg, mix(rg, hell, .55), smoothstep(.45, 1., r.w) * .35 * (1. - kr * .5)); rg = mix(rg, rg * rg * .6, ri * .75);
	vec3 a = mix(tg, rg, k); a = mix(a, hell, smoothstep(.66, .88, vc.g) * .30); a *= mix(.40, 1., smoothstep(.05, .75, vc.r));
	float gl = 1. - vc.a, puls = .82 + .18 * sin(TIME * 1.7 + ge * 14.); gl = smoothstep(.0, 1., gl + (b.w - .55) * .5 * gl);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(tb * n), 0.)).xyz); if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = a * (1. - .7 * gl); ROUGHNESS = mix(rau, rau_rinde + (ge - .5) * .3, k); SPECULAR = mix(.12, glanz, k); AO = mix(.25, 1., vc.r) * (1. - .45 * mix(tief, ri, k)); AO_LIGHT_AFFECT = .45; BACKLIGHT = a * durchschein;
	EMISSION = mix(glut * glut, glut + vec3(.0, .20, .02) * gl, gl) * gl * gl * glut_kraft * puls;
}
