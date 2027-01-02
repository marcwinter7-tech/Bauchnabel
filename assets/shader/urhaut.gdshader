shader_type spatial;
// Nackte Haut des Urfussels: rosig, weich, ein Hauch Flaum am Rand. UV + UV2.x = Ort in Ruhe (damit nichts schwimmt), UV2.y = 1 Lid. Eckpunktfarbe: r Schatten, g Roete, b Feuchte, a Rachen
render_mode ambient_light_disabled;
#include "gemeinsam.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable;
uniform vec3 haut : source_color = vec3(.76, .655, .625); uniform vec3 hell : source_color = vec3(.86, .77, .73); uniform vec3 rosig : source_color = vec3(.80, .50, .49); uniform vec3 rachen : source_color = vec3(.34, .07, .08);
uniform float skala = 1.; uniform float falten = .42; instance uniform float leuchten : hint_range(0., 1.) = 0.;
varying float lid; varying vec3 op; varying vec3 wp; varying vec3 wn; varying float ao;
float fbm(vec3 p) { return texture(rausch, p).r * .6 + texture(rausch, p * 2.13 + .3).r * .4; }
float runzel(vec3 p) { vec3 q = mat3(vec3(.8, .36, .48), vec3(-.6, .48, .64), vec3(0., -.8, .6)) * p; q += (texture(rausch, p * 1.3).r - .5) * .12; float a = texture(rausch, q * vec3(5., 8.5, 5.)).r, b = texture(rausch, q.zxy * vec3(13., 21., 13.) + .4).r, c = texture(rausch, q * 40.).r; return abs(a - .5) * .45 + abs(b - .5) * .30 + c * .10; }
void vertex() { op = vec3(UV, UV2.x); lid = UV2.y; wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() {
	vec3 n = normalize(wn); float g = COLOR.g, nass = COLOR.b, ra = COLOR.a; float m = fbm(op * 1.7), k = fbm(op * 6.);
	vec3 a = mix(haut, hell, smoothstep(.38, .62, m) * .7 + .35 * smoothstep(.10, .24, op.z) * smoothstep(.42, .30, op.y)); a *= mix(vec3(1.), vec3(1.02, .90, .88), smoothstep(.50, .66, k) * .6);
	a = mix(a, rosig, clamp(g, 0., 1.) * .62); float s = COLOR.r; a = mix(a, a * vec3(1., .72, .66), (1. - s) * .8); a = mix(a, mix(rachen, vec3(.86, .30, .33), g), ra);
	float e = .0035; float r0 = runzel(op); vec3 gr = vec3(runzel(op + vec3(e, 0., 0.)), runzel(op + vec3(0., e, 0.)), runzel(op + vec3(0., 0., e))) - r0; float nah = smoothstep(9., 2., length(VERTEX) / max(length(MODEL_MATRIX[0].xyz), .001)); n = normalize(n - gr * falten * nah * (1. - ra)); a *= mix(1., .90 + .5 * r0, nah * .6);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz); ALBEDO = a; ao = mix(.30, 1., s); ROUGHNESS = mix(.52, .16, nass); SPECULAR = .42; float rand = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 3.) * (1. - lid);
	vec3 irr = umgebungslicht(wp, n); irr = mix(irr, vec3(dot(irr, vec3(.33))) * vec3(1.18, 1., .88), .65);
	EMISSION = a * irr * ao + mix(a, vec3(1., .9, .82), .5) * rand * .30 * irr * ao + mix(a, vec3(1., .62, .30), .4) * leuchten * (.4 + rand); 
}
void light() {
	vec3 lk = LIGHT_COLOR / PI; lk /= 1. + .40 * ATTENUATION * max(lk.r, max(lk.g, lk.b)); // sehr nahe Lampen ueberstrahlen nicht
	float n = dot(NORMAL, LIGHT); vec3 wr = vec3(.36, .22, .19); vec3 d = clamp((n + wr) / (1. + wr), 0., 1.); float r = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 3.) * (1. - lid);
	vec3 sch = vec3(pow(ATTENUATION, .7), pow(ATTENUATION, .95), ATTENUATION); DIFFUSE_LIGHT += (d + r * .35 * max(n + .4, 0.)) * sch * lk * mix(.5, 1., ao);
	vec3 H = normalize(VIEW + LIGHT); float nh = max(dot(NORMAL, H), 0.), a2 = pow(ROUGHNESS, 4.), q = nh * nh * (a2 - 1.) + 1.; SPECULAR_LIGHT += lk * ATTENUATION * max(n, 0.) * a2 / (4. * q * q * mix(.25, 1., ROUGHNESS * ROUGHNESS)) * (.035 + .965 * pow(1. - clamp(dot(VIEW, H), 0., 1.), 5.));
}
