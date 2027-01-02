shader_type spatial;
// Dichtes Fell: ein Netz = ein ganzes Bueschel aus Baendern (Look.bueschel). CUSTOM0 = Lage x/z, Laenge, Zufall; CUSTOM1 = Drehung cos/sin, Biegung, Breite. INSTANCE_CUSTOM wie in haar.gdshader (a = Laenge nach dem Schnitt).
render_mode ambient_light_disabled, cull_disabled, skip_vertex_transform;
#include "gemeinsam.gdshaderinc"
#include "haar_biegen.gdshaderinc"
#include "haar_farbe.gdshaderinc"
#include "glatthaut.gdshaderinc"
uniform float glanz = .55; uniform float steif = 1.; uniform float breite = .0125; uniform float dunkel = 1.; uniform float laengs_ab = .20;
varying float s; varying float z; varying vec3 wp; varying float q; varying vec3 seite; varying float buesch; varying vec2 stumpf; // x = 1 bei einer Stoppel, y = Lage auf ihr von Wurzel bis Spitze
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; z = fract(INSTANCE_CUSTOM.b + CUSTOM0.w); buesch = INSTANCE_CUSTOM.b; float ab = INSTANCE_CUSTOM.a <= 0. ? 1. : INSTANCE_CUSTOM.a; s = VERTEX.y * ab; stumpf = vec2(clamp(1.6 - 1.6 * ab, 0., 1.), VERTEX.y); q = VERTEX.x * 2.; mat3 M = mat3(MODEL_MATRIX);
	vec2 g = INSTANCE_CUSTOM.rg; g = vec2(g.x * CUSTOM1.x - g.y * CUSTOM1.y, g.x * CUSTOM1.y + g.y * CUSTOM1.x) * CUSTOM1.z; float gr = length(MODEL_MATRIX[1].xyz) * CUSTOM0.z;
	vec3 v = vec3(0., s, 0.), n = vec3(0., 1., 0.); haar_biegen(v, n, o.xz + CUSTOM0.xy, g, z, ab, steif);
	wp = o + M * (vec3(CUSTOM0.x, 0., CUSTOM0.y) / max(length(MODEL_MATRIX[1].xyz), .01) + v * CUSTOM0.z); wp.y += boden_versatz(o.xz); vec3 t = richtung(M * n, vec3(0., 1., 0.)), bl = normalize(CAMERA_POSITION_WORLD - wp); seite = richtung(cross(t, bl), vec3(1., 0., 0.));
	float d = length(CAMERA_POSITION_WORLD - wp); float b = glatt_haar((o + M * vec3(CUSTOM0.x, 0., CUSTOM0.y) / max(length(MODEL_MATRIX[1].xyz), .01)).xz) * max(breite * CUSTOM1.w * sqrt(gr) * COLOR.a * (1. - .4 * stumpf.x - pow(max(mix(s, stumpf.y, stumpf.x), 0.), 2.5) * (.92 - .47 * stumpf.x)), d * .00042);
	wp += seite * q * b; VERTEX = (VIEW_MATRIX * vec4(wp, 1.)).xyz; NORMAL = mat3(VIEW_MATRIX) * richtung(cross(seite, t), vec3(0., 0., 1.)); seite = mat3(VIEW_MATRIX) * seite;
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.);
}
void fragment() {
	vec3 a = haar_farbe(mix(laengs_ab + s * (1. - laengs_ab), mix(.40, .66, stumpf.y), stumpf.x), z) * mix(dunkel, 1.9, stumpf.x) * mix(.80, 1.15, fract(buesch * 5.7)); vec3 N = richtung(NORMAL * sqrt(max(1. - q * q * .8, .05)) + seite * q * .9, VIEW); if (dot(N, VIEW) < 0.) N = -N; NORMAL = N; ALBEDO = a; ROUGHNESS = .4; SPECULAR = .4;
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(N, 0.)).xyz); float dicht = mix(mix(.22, 1., smoothstep(0., .75, s)), mix(.9, 1., stumpf.y), stumpf.x); AO = dicht; AO_LIGHT_AFFECT = .8; EMISSION = a * umgebungslicht(wp, normalize(n + vec3(0., .6, 0.))) * dicht;
	ALBEDO = gueltig(ALBEDO); EMISSION = gueltig(EMISSION); if (!(dicht >= 0.)) AO = 1.;
}
void light() { DIFFUSE_LIGHT += gueltig(haar_streulicht(NORMAL, VIEW, LIGHT) * ATTENUATION * LIGHT_COLOR / PI); SPECULAR_LIGHT += gueltig(haar_glanz(NORMAL, VIEW, LIGHT) * glanz * ATTENUATION * LIGHT_COLOR / PI); }
