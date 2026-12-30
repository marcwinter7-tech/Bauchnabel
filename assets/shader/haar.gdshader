shader_type spatial;
// Koerperhaar. INSTANCE_CUSTOM: r,g = eigene Kruemmung x,z / b = Zufall / a = Laenge nach dem Schnitt (1 = ganz). INSTANCE_COLOR.a = Dicke (1 = normal)
render_mode ambient_light_disabled, cull_disabled;
#include "gemeinsam.gdshaderinc"
#include "haar_biegen.gdshaderinc"
#include "haar_farbe.gdshaderinc"
uniform vec3 innen : source_color = vec3(.95, .72, .45);
uniform float glanz = 1.; uniform float steif = 1.; uniform float dichte_schatten = .75;
varying float s; varying float z; varying float schnitt; varying vec3 wp; varying vec3 wt;
void vertex() {
	vec3 wurzelort = MODEL_MATRIX[3].xyz; z = INSTANCE_CUSTOM.b; s = VERTEX.y; float ab = INSTANCE_CUSTOM.a <= 0. ? 1. : INSTANCE_CUSTOM.a;
	schnitt = COLOR.g; if (s > ab && COLOR.g < .5) s = ab;
	float dicke = COLOR.a; VERTEX.xz *= dicke;
	vec3 v = VERTEX, n = NORMAL; haar_biegen(v, n, wurzelort.xz, INSTANCE_CUSTOM.rg, z, ab, steif); VERTEX = v; NORMAL = n;
	mat4 inv = inverse(MODEL_MATRIX); VERTEX += (inv * vec4(0., boden_versatz(wurzelort.xz), 0., 0.)).xyz; wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; s = min(UV.y > 0. ? 1. - UV.y : 1., ab);
}
void fragment() {
	vec3 a = haar_farbe(s, z);
	if (schnitt > .5) a = mix(innen, innen * .55, smoothstep(.55, 1., length(UV - .5) * 2.));
	ALBEDO = a; ROUGHNESS = .34; SPECULAR = .5; vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.)).xyz);
	float dicht = mix(1. - dichte_schatten, 1., smoothstep(0., .6, s)); AO = dicht; AO_LIGHT_AFFECT = .5;
	EMISSION = a * umgebungslicht(wp, n) * dicht * 1.05;
}
void light() { DIFFUSE_LIGHT += haar_streulicht(NORMAL, VIEW, LIGHT) * ATTENUATION * LIGHT_COLOR / PI * vec3(1.); SPECULAR_LIGHT += haar_glanz(NORMAL, VIEW, LIGHT) * glanz * ATTENUATION * LIGHT_COLOR / PI; }
