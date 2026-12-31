shader_type spatial;
// Schicht 12: Pailletten, Sterne und Haufen daraus. Folie mit Farbspiel, kippt sacht und blitzt dabei auf. Vertex: UV = (Rand 0..1, Nummer im Haufen, 0 = einzeln), COLOR a und UV2 = Mitte des Plaettchens (y / 2 + .5, x, z), COLOR rgb weiss
// COLOR der Instanz faerbt einzelne Pailletten; im Haufen waehlt die Nummer aus sechs Toenen. INSTANCE_CUSTOM a = Zufall
render_mode ambient_light_disabled, cull_disabled;
#include "gemeinsam.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform vec3 toene[6] : source_color; uniform bool boden_folgen = false; uniform float kippen = 1.; uniform float hell = 0.;
varying vec3 wp; varying vec3 wn; varying flat vec4 cu; varying vec2 co; varying flat vec3 to; varying flat float kern;
void vertex() { cu = INSTANCE_CUSTOM; co = UV; int nr = int(floor(UV.y + .5)); kern = nr == 63 ? .12 : 1.; float zu = fract(cu.a * 7.3 + float(nr) * .618); to = nr == 0 ? vec3(1.) : nr == 63 ? vec3(.10, .03, .18) : toene[int(floor(zu * 5.999))]; vec3 m = nr == 0 ? vec3(0.) : vec3(UV2.x, COLOR.a * 2. - 1., UV2.y); float w = sin(TIME * (.7 + zu) + zu * 40.) * .10 * kippen; float w2 = cos(TIME * (.5 + zu * .7) + zu * 17.) * .08 * kippen; vec3 p = VERTEX - m; mat3 k = mat3(vec3(1., w, 0.), vec3(-w, 1., -w2), vec3(0., w2, 1.)); VERTEX = m + k * p; NORMAL = normalize(k * NORMAL);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); if (boden_folgen) VERTEX += (inverse(MODEL_MATRIX) * vec4(0., boden_versatz(MODEL_MATRIX[3].xz), 0., 0.)).xyz; }
vec3 spektrum(float t) { return .55 + .45 * cos(6.2832 * (t + vec3(0., .33, .67))); }
void fragment() { vec3 v = normalize(CAMERA_POSITION_WORLD - wp); vec3 n = normalize(wn); if (dot(n, v) < 0.) n = -n; vec3 c = to * COLOR.rgb;
	float nv = clamp(dot(n, v), 0., 1.); vec3 r = reflect(-v, n); float fa = texture(rausch, wp * .6 + cu.a).r; vec3 sp = spektrum(nv * 1.6 + dot(r, vec3(.5, .3, .8)) * .8 + fa * .5); vec3 a = c * mix(vec3(1.), sp * 1.35, .38); a = mix(a, a * 1.25 + .05, smoothstep(.55, 1., co.x) * .5);
	vec3 u = umgebungslicht(wp, n); vec3 ur = umgebungslicht(wp, r); float st = smoothstep(.45, .58, texture(rausch, r * .5 + cu.a * 3.).r); float bl = pow(clamp(sin(dot(r, vec3(9., 7., 11.)) + cu.a * 30.), 0., 1.), 22.);
	ALBEDO = a * .75; METALLIC = 0.; ROUGHNESS = .2; NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz); EMISSION = clamp(a * (u * .55 + ur * st * 1.3) + (a * .6 + .4) * bl * (.9 + hell) + a * pow(1. - nv, 4.) * (u + .05), 0., 6.) * kern; roentgen_an(ALBEDO, EMISSION, n, v, 0., wp); }
void light() { vec3 lk = ATTENUATION * LIGHT_COLOR / PI; lk /= 1. + .20 * max(lk.r, max(lk.g, lk.b)); vec3 hv = normalize(LIGHT + VIEW + 1e-5); float nh = clamp(dot(NORMAL, hv), 0., 1.), nl = dot(NORMAL, LIGHT); DIFFUSE_LIGHT += lk * clamp(abs(nl) * .8 + .1, 0., 1.); SPECULAR_LIGHT += lk * (ALBEDO + .25) * (pow(nh, 24.) * .8 + pow(nh, 160.) * 3.); }
