shader_type spatial;
// Sparsames Haar als Band, das sich immer zur Kamera dreht (Netz HaarBand, 7 Dreiecke). INSTANCE_CUSTOM wie in haar.gdshader.
render_mode ambient_light_disabled, cull_disabled, skip_vertex_transform;
#include "gemeinsam.gdshaderinc"
#include "haar_biegen.gdshaderinc"
#include "haar_farbe.gdshaderinc"
#include "glatthaut.gdshaderinc"
uniform float glanz = .6; uniform float steif = 1.; uniform float breite = .0095;
varying float s; varying float z; varying vec3 wp; varying float q; varying vec3 seite;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; z = INSTANCE_CUSTOM.b; float ab = INSTANCE_CUSTOM.a <= 0. ? 1. : INSTANCE_CUSTOM.a; s = min(VERTEX.y, ab); q = VERTEX.x * 2.;
	vec3 v = vec3(0., s, 0.), n = vec3(0., 1., 0.); haar_biegen(v, n, o.xz, INSTANCE_CUSTOM.rg, z, ab, steif);
	wp = (MODEL_MATRIX * vec4(v, 1.)).xyz; wp.y += boden_versatz(o.xz); vec3 t = richtung(mat3(MODEL_MATRIX) * n, vec3(0., 1., 0.)), bl = normalize(CAMERA_POSITION_WORLD - wp); seite = richtung(cross(t, bl), vec3(1., 0., 0.));
	float gr = length(MODEL_MATRIX[1].xyz), d = length(CAMERA_POSITION_WORLD - wp); float b = glatt_haar(o.xz) * max(breite * gr * COLOR.a * (1. - pow(max(s, 0.), 2.5) * .9), d * .00045); // nie duenner als ein Bildpunkt
	wp += seite * q * b; VERTEX = (VIEW_MATRIX * vec4(wp, 1.)).xyz; NORMAL = mat3(VIEW_MATRIX) * richtung(cross(seite, t), vec3(0., 0., 1.)); seite = mat3(VIEW_MATRIX) * seite;
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.);
}
void fragment() {
	vec3 a = haar_farbe(.22 + s * .78, z); vec3 N = richtung(NORMAL * sqrt(max(1. - q * q * .8, .05)) + seite * q * .9, VIEW); if (dot(N, VIEW) < 0.) N = -N; NORMAL = N; ALBEDO = a; ROUGHNESS = .4; SPECULAR = .4;
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(N, 0.)).xyz); float dicht = mix(.62, 1., smoothstep(0., .6, s)); AO = dicht; AO_LIGHT_AFFECT = .5; EMISSION = a * umgebungslicht(wp, normalize(n + vec3(0., .6, 0.))) * dicht;
}
void light() { DIFFUSE_LIGHT += haar_streulicht(NORMAL, VIEW, LIGHT) * ATTENUATION * LIGHT_COLOR / PI; SPECULAR_LIGHT += haar_glanz(NORMAL, VIEW, LIGHT) * glanz * ATTENUATION * LIGHT_COLOR / PI; }
