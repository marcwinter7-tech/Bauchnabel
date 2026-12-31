shader_type spatial;
// Koerperhaar. INSTANCE_CUSTOM: r,g = eigene Kruemmung x,z / b = Zufall / a = Laenge nach dem Schnitt (1 = ganz). INSTANCE_COLOR.a = Dicke (1 = normal)
render_mode ambient_light_disabled, cull_disabled;
#include "gemeinsam.gdshaderinc"
#include "haar_biegen.gdshaderinc"
#include "haar_farbe.gdshaderinc"
uniform vec3 innen : source_color = vec3(.95, .72, .45);
uniform float glanz = 1.; uniform float steif = 1.; uniform float dichte_schatten = .75;
uniform float beiseite = 0.; // Fahrt nach oben: Halme biegen sich von der Schachtmitte weg
varying vec2 quer; varying float dk; varying float s; varying float z; varying float schnitt; varying vec3 wp; varying vec3 wt;
void vertex() {
	vec3 wurzelort = MODEL_MATRIX[3].xyz; z = INSTANCE_CUSTOM.b; s = VERTEX.y; float ab = INSTANCE_CUSTOM.a <= 0. ? 1. : INSTANCE_CUSTOM.a;
	schnitt = COLOR.g; if (s > ab && COLOR.g < .5) s = ab;
	quer = normalize(VERTEX.xz + vec2(1e-6)); dk = length(MODEL_MATRIX[1].xyz); float dicke = COLOR.a; VERTEX.xz *= dicke;
	vec3 v = VERTEX, n = NORMAL; haar_biegen(v, n, wurzelort.xz, INSTANCE_CUSTOM.rg, z, ab, steif); VERTEX = v; NORMAL = n;
	mat4 inv = inverse(MODEL_MATRIX); VERTEX += (inv * vec4(0., boden_versatz(wurzelort.xz), 0., 0.)).xyz; wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; s = min(UV.y > 0. ? 1. - UV.y : 1., ab);
	if (beiseite > 0.) { float r_ = length(wp.xz); wp.xz *= 1. + beiseite * s * s * max(0., 12.5 - r_) / max(r_, 1.); VERTEX = (inv * vec4(wp, 1.)).xyz; }
}
void fragment() {
	vec3 a = haar_farbe(s, z);
	a += haar_mitte.rgb * .22 * smoothstep(2., 5., dk); // dicke Halme stehen nah vor der Kamera und waren im Schatten nur noch schwarze Streifen
	if (schnitt > .5) a = mix(innen, innen * .55, smoothstep(.55, 1., length(UV - .5) * 2.));
	// feine Laengsrillen und Schuppen wie bei echtem Haar, nur an dicken nahen Halmen
	float w = atan(quer.y, quer.x + 1e-5), nah = smoothstep(26., 6., length(VERTEX)) * smoothstep(2., 5., dk); float ri = rau3(vec3(w * 7., s * 5. + z * 40., z * 9.)) * .6 + rau3(vec3(w * 17., s * 14., z * 5.)) * .4; float sch = smoothstep(.55, .95, fract(s * dk * 2.6 + rau3(vec3(w * 3., s * 9., z)) * .8)) ;
	a *= mix(1., mix(.72, 1.22, ri) * (1. - .09 * sch), nah); ALBEDO = a; ROUGHNESS = mix(.42, .62, nah * (1. - ri)); SPECULAR = .4; NORMAL = normalize(NORMAL + (ri - .5) * .55 * nah * normalize(cross(NORMAL, vec3(0., 1., 0.)) + 1e-4)); vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.)).xyz);
	float dicht = mix(1. - dichte_schatten, 1., smoothstep(0., .6, s)); AO = dicht; AO_LIGHT_AFFECT = .5;
	EMISSION = gueltig((a * dicht * 1.05 + (haar_mitte.rgb * .5 + .03) * pow(1. - clamp(abs(dot(NORMAL, VIEW)), 0., 1.), 2.) * smoothstep(2., 5., dk)) * umgebungslicht(wp, n)); ALBEDO = gueltig(ALBEDO);
}
void light() { DIFFUSE_LIGHT += gueltig(haar_streulicht(NORMAL, VIEW, LIGHT) * ATTENUATION * LIGHT_COLOR / PI); SPECULAR_LIGHT += gueltig(haar_glanz(NORMAL, VIEW, LIGHT) * glanz * mix(1., .35, smoothstep(2., 5., dk)) * ATTENUATION * LIGHT_COLOR / PI); }
