shader_type spatial;
// Eigene Fassung von assets/shader/flaum.gdshader: dazu kommen Mähkarte und Platzmachen für den Spieler.
// Sparsames Haar als Band, das sich immer zur Kamera dreht (Netz HaarBand, 7 Dreiecke). INSTANCE_CUSTOM wie in haar.gdshader.
render_mode ambient_light_disabled, cull_disabled, skip_vertex_transform;
#include "res://assets/shader/gemeinsam.gdshaderinc"
#include "res://assets/shader/haar_biegen.gdshaderinc"
#include "res://assets/shader/haar_farbe.gdshaderinc"
uniform float glanz = .6; uniform float steif = 1.; uniform float breite = .0095;
global uniform vec4 spieler_ort;
uniform sampler2D maehkarte : filter_linear, repeat_disable; uniform float karte_halb = 48.0;
varying float s; varying float z; varying vec3 wp; varying float q; varying vec3 seite;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; z = INSTANCE_CUSTOM.b; float steht = smoothstep(.15, .85, textureLod(maehkarte, o.xz / (2. * karte_halb) + .5, 0.).r); float ab = mix(.12 + .08 * INSTANCE_CUSTOM.b, 1., steht); s = min(VERTEX.y, ab); q = VERTEX.x * 2.;
	vec3 v = vec3(0., s, 0.), n = vec3(0., 1., 0.); haar_biegen(v, n, o.xz, INSTANCE_CUSTOM.rg, z, ab, steif);
	wp = (MODEL_MATRIX * vec4(v, 1.)).xyz; { vec2 weg = wp.xz - spieler_ort.xz; float nah = 1. - smoothstep(.2, 1.3, length(weg)); wp.xz += normalize(weg + vec2(.001)) * nah * .4 * s; wp.y -= nah * .25 * s; } wp.y += boden_versatz(o.xz); vec3 t = normalize(mat3(MODEL_MATRIX) * n), bl = normalize(CAMERA_POSITION_WORLD - wp); seite = normalize(cross(t, bl));
	float gr = length(MODEL_MATRIX[1].xyz), d = length(CAMERA_POSITION_WORLD - wp); float b = max(breite * gr * COLOR.a * (1. - pow(s, 2.5) * .9), d * .00045); // nie duenner als ein Bildpunkt
	wp += seite * q * b; VERTEX = (VIEW_MATRIX * vec4(wp, 1.)).xyz; NORMAL = normalize(mat3(VIEW_MATRIX) * normalize(cross(seite, t))); seite = mat3(VIEW_MATRIX) * seite;
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.);
}
void fragment() {
	vec3 a = haar_farbe(.22 + s * .78, z); vec3 N = normalize(NORMAL * sqrt(max(1. - q * q * .8, .05)) + seite * q * .9); if (dot(N, VIEW) < 0.) N = -N; NORMAL = N; ALBEDO = a; ROUGHNESS = .4; SPECULAR = .4;
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(N, 0.)).xyz); float dicht = mix(.62, 1., smoothstep(0., .6, s)); AO = dicht; AO_LIGHT_AFFECT = .5; EMISSION = a * umgebungslicht(wp, normalize(n + vec3(0., .6, 0.))) * dicht;
}
void light() { DIFFUSE_LIGHT += haar_streulicht(NORMAL, VIEW, LIGHT) * ATTENUATION * LIGHT_COLOR / PI; SPECULAR_LIGHT += haar_glanz(NORMAL, VIEW, LIGHT) * glanz * ATTENUATION * LIGHT_COLOR / PI; }
