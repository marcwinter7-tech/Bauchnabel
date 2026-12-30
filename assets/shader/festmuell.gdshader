shader_type spatial;
// Schicht 15: gestein_festmuell.glb. INSTANCE_CUSTOM.a = Zufall (Farben), COLOR wird nicht gebraucht. UV = (Umgebungsschatten, Kante), UV2.x = Stoffnummer (festmuell.py)
// nass 0..1 vom Festivalregen, abend 0..1 wie samtwiese
render_mode ambient_light_disabled, cull_disabled;
#include "gemeinsam.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform float nass : hint_range(0., 1.) = 0.; uniform float schlag = -1.; uniform float huepf_hoehe = 0.;
varying vec3 wp; varying vec3 wn; varying vec3 op; varying vec2 ak; varying float nr; varying flat float zu;
const vec3 BUNT[6] = vec3[](vec3(.78, .055, .075), vec3(.90, .43, .04), vec3(.035, .36, .36), vec3(.86, .16, .34), vec3(.06, .16, .42), vec3(.36, .10, .44));
const vec3 ZWEIT[6] = vec3[](vec3(.92, .50, .08), vec3(.05, .38, .40), vec3(.90, .26, .20), vec3(.93, .62, .20), vec3(.88, .22, .36), vec3(.30, .62, .46));
const mat3 RD = mat3(vec3(.36, .48, -.80), vec3(-.80, .60, 0.), vec3(.48, .64, .60));
void vertex() { zu = INSTANCE_CUSTOM.a; op = VERTEX; ak = UV; nr = UV2.x; vec3 hoch = vec3(0.); if (huepf_hoehe > 0. && schlag >= 0.) { float t = clamp((schlag - .04 * zu) / .35, 0., 1.); hoch.y = huepf_hoehe * (.45 + .9 * fract(zu * 13.7)) * 4. * t * (1. - t); }
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz + hoch; VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp), g = normalize(wn); if (!FRONT_FACING) g = -g; int id = int(nr + .02), z6 = int(fract(zu * 7.31) * 5.999); vec3 c1 = BUNT[z6], c2 = ZWEIT[z6]; float weit = length(VERTEX), nah = smoothstep(9., 3., weit), fe = texture(rausch, op * 1.7 + zu * 7.).r, fein = texture(rausch, RD * op * 7.).r; vec3 a, n = g; float rau = .75, blank = .12, durch = 0.;
	if (id == 0) { a = c1; rau = .55; blank = .3; }
	else if (id == 1) { a = vec3(.88, .80, .66); rau = .7; durch = .25; }
	else if (id == 2) { a = vec3(.09, .04, .06); }
	else if (id == 3) { a = c2; rau = .55; blank = .3; }
	else if (id == 4) { a = mix(vec3(.93, .72, .36), vec3(1., .93, .78), smoothstep(.15, .85, ak.x * .8 + fe * .4)); rau = .9; durch = .55; blank = .05; n = normalize(g + (vec3(fein, texture(rausch, RD * op * 7. + .4).r, texture(rausch, RD * op * 7. + .7).r) - .5) * .5 * nah); }
	else if (id == 5) { a = vec3(.70, .70, .74); rau = .25; blank = 1.2; }
	else if (id == 6) { a = vec3(.95, .48, .06); rau = .35; blank = .7; }
	else { a = id == 7 ? c1 : id == 8 ? vec3(.90, .80, .62) : vec3(.86, .66, .36); if (id == 8 && zu > .66) a = c2; rau = .97; blank = 0.; float gew = sin(op.x * 95. + fe * 5.) * sin(op.y * 95.) * sin(op.z * 95. + 1.); a *= .86 + .28 * fe + gew * .10 * smoothstep(5., 1.5, weit); n = normalize(g + (vec3(fein, texture(rausch, RD * op * 7. + .4).r, texture(rausch, RD * op * 7. + .7).r) - .5) * .35 * nah); }
	a *= mix(.86, 1.10, fe); a = mix(a, a * 1.35 + .03, smoothstep(.62, .75, ak.y + (fein - .5) * .4) * .6); a *= 1. - .30 * nass; rau = mix(rau, .22, nass * .8); blank += nass * .5;
	vec3 u = umgebungslicht(wp, n), r = reflect(-v, n); float fr = pow(1. - clamp(dot(n, v), 0., 1.), 4.); vec3 e = a * u * (.35 + .65 * ak.x) + a * vec3(1., .70, .42) * durch * .16; e += (id >= 7 ? a * u * fr * .9 : vec3(0.)); e += vec3(1., .72, .46) * smoothstep(.80, .98, sin(r.x * 7. + 1.) * .5 + .5) * smoothstep(.25, .6, r.y) * blank * .16;
	ALBEDO = a; ROUGHNESS = rau; SPECULAR = .2 + .4 * min(blank, 1.); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz); EMISSION = e; roentgen_an(ALBEDO, EMISSION, n, v, 0., wp); }
void light() { vec3 lk = ATTENUATION * LIGHT_COLOR / PI; lk /= 1. + .16 * max(lk.r, max(lk.g, lk.b)); float nl = dot(NORMAL, LIGHT); vec3 h = normalize(LIGHT + VIEW + 1e-5); DIFFUSE_LIGHT += lk * clamp((nl + .25) / 1.25, 0., 1.); SPECULAR_LIGHT += lk * step(0., nl) * pow(clamp(dot(NORMAL, h), 0., 1.), mix(160., 8., ROUGHNESS)) * (1. - ROUGHNESS) * .6; }
