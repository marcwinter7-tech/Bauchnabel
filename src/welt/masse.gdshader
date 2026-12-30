shader_type spatial;
// Der Grund zwischen den Teilen einer Schicht. Die Höhe kommt aus einer Textur, die masse_bild.gd laufend füllt.
render_mode ambient_light_disabled;
#include "res://assets/shader/gemeinsam.gdshaderinc"
uniform sampler2D hoehen : filter_linear, repeat_disable;
uniform sampler2D haut : filter_linear, repeat_disable;
uniform sampler2D faser : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D faser_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tief : source_color = vec3(0.09, 0.22, 0.3);
uniform vec3 hell : source_color = vec3(0.25, 0.52, 0.62);
uniform float halb = 20.0;
uniform float schritt = 0.5;
uniform float kachel = 0.42;
varying vec3 wp; varying vec3 wn;
// Wo nichts mehr liegt, taucht der Grund unter die Haut, damit beide nicht flimmern
float h(vec2 p) { vec2 u = (p + halb + schritt * .5) / (2. * halb + schritt); float o = texture(hoehen, u).r; return o - .7 * (1. - smoothstep(.05, .55, o - texture(haut, u).r)); }
void vertex() {
	vec2 p = VERTEX.xz; VERTEX.y = h(p); wn = normalize(vec3(h(p - vec2(schritt, 0.)) - h(p + vec2(schritt, 0.)), 2. * schritt, h(p - vec2(0., schritt)) - h(p + vec2(0., schritt))));
	wp = VERTEX; NORMAL = wn; VERTEX.y += boden_versatz(p);
}
void fragment() {
	vec3 b = pow(abs(normalize(wn)), vec3(4.)); b /= b.x + b.y + b.z; vec3 p = wp * kachel;
	vec2 f = texture(faser, p.zy).rg * b.x + texture(faser, p.xz).rg * b.y + texture(faser, p.xy).rg * b.z;
	vec3 t = (texture(faser_n, p.zy).xyz * b.x + texture(faser_n, p.xz).xyz * b.y + texture(faser_n, p.xy).xyz * b.z) * 2. - 1.;
	vec3 n = normalize(wn + vec3(t.x, 0., t.y) * .9); float fleck = rau3(wp * .55); float knolle = rau3(wp * 1.7);
	vec3 a = mix(tief, hell, smoothstep(.25, .8, f.x * .6 + knolle * .5)) * mix(.75, 1.2, fleck);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz); ALBEDO = a; ROUGHNESS = .95; SPECULAR = .1; float ao = mix(.25, .8, f.x * knolle * 1.6); AO = ao; AO_LIGHT_AFFECT = .7;
	EMISSION = a * umgebungslicht(wp, n) * ao;
}
