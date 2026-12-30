shader_type spatial;
// Schicht 16: der Ohrwurm, rosa Knete, weich und freundlich. prall 0..1 = voller Luft. ton 0..1 leuchtet beim Singen. glitzer 0..1 = Jacke
render_mode ambient_light_disabled;
#include "gemeinsam.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable;
uniform vec3 farbe : source_color = vec3(1., .60, .655); uniform vec3 hell : source_color = vec3(1., .80, .79); uniform vec3 tief : source_color = vec3(.88, .40, .48); instance uniform float ton = 0.; instance uniform float glitzer = 0.; instance uniform float bauch = 1.;
varying vec3 wp; varying vec3 wn; varying vec3 op; varying vec3 on;
void vertex() { op = VERTEX; on = NORMAL; wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() {
	vec3 n = normalize(wn), v = normalize(CAMERA_POSITION_WORLD - wp); float a1 = texture(rausch, op * .35 + .2).r - .5, a2 = texture(rausch, op * 1.6).r - .5; vec3 nn = normalize(n + (vec3(texture(rausch, op * .8).r, texture(rausch, op * .8 + .3).r, texture(rausch, op * .8 + .6).r) - .5) * .16);
	vec3 a = mix(farbe, hell, smoothstep(.25, -.75, on.y) * .8 * bauch + a1 * .25); a = mix(a, tief, smoothstep(.25, .9, on.y) * .22 + max(0., a2) * .15);
	a *= mix(vec3(.62, .40, .46), vec3(1.), smoothstep(0., .85, COLOR.r)); vec3 u = umgebungslicht(wp, nn); float f = pow(1. - clamp(dot(nn, v), 0., 1.), 2.6); a *= mix(.80, 1., smoothstep(-.9, .5, on.y)); vec3 e = mix(a, hell * vec3(1., .82, .80), .48) * (u * 1.12 + .06) + hell * vec3(1., .55, .5) * f * .22 + farbe * .035 + vec3(1., .75, .55) * ton * (.10 + .35 * f);
	if (glitzer > .01) { // Pailletten in versetzten Reihen rund um das Glied
		float w = atan(op.x, op.y) / TAU, reihe = floor(op.z * 17.); vec2 q = vec2(w * 100. + .5 * mod(reihe, 2.), op.z * 17.); vec2 i = floor(q), r = fract(q) - .5; float z = zufall3(vec3(i, 3.)); float rund = smoothstep(.52, .40, length(r * vec2(1., .92))); float weit = smoothstep(40., 10., length(VERTEX)); rund = mix(.75, rund, weit);
		vec3 g = mix(vec3(1., .62, .10), vec3(1., .22, .55), step(.86, z)); float fl = pow(max(0., sin(z * 50. + dot(v, vec3(9., 7., 11.)) * 3. + TIME * (1. + z))), 12.); g *= .55 + .45 * z; a = mix(a, mix(vec3(.30, .10, .04), g, rund) * .8, glitzer); e = mix(e, (g * u * .7 + g * fl * 1.9 + g * f * .25) * rund, glitzer); }
	ALBEDO = a; ROUGHNESS = mix(.55, .3, glitzer); SPECULAR = .4; NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.)).xyz); EMISSION = clamp(e, 0., 5.); roentgen_an(ALBEDO, EMISSION, n, v, 0., wp);
}
void light() { vec3 lk = ATTENUATION * LIGHT_COLOR / PI; lk /= 1. + .22 * max(lk.r, max(lk.g, lk.b)); float nl = dot(NORMAL, LIGHT); DIFFUSE_LIGHT += lk * clamp((nl + .35) / 1.35, 0., 1.); vec3 h = normalize(LIGHT + VIEW); SPECULAR_LIGHT += lk * step(0., nl) * pow(max(dot(NORMAL, h), 0.), 24.) * .14; }
