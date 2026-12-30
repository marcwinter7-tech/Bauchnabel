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
uniform vec3 sorten[8]; // Farben der Teile dieser Schicht, damit der Grund wie noch mehr davon aussieht
uniform float knubbel = 1.5; // Teile je Meter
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
vec3 streu(vec3 c) { return fract(sin(vec3(dot(c, vec3(127.1, 311.7, 74.7)), dot(c, vec3(269.5, 183.3, 246.1)), dot(c, vec3(113.5, 271.9, 124.6)))) * 43758.5453); }
void fragment() {
	vec3 b = pow(abs(normalize(wn)), vec3(4.)); b /= b.x + b.y + b.z; vec3 p = wp * kachel;
	vec2 f = texture(faser, p.zy).rg * b.x + texture(faser, p.xz).rg * b.y + texture(faser, p.xy).rg * b.z;
	vec3 t = (texture(faser_n, p.zy).xyz * b.x + texture(faser_n, p.xz).xyz * b.y + texture(faser_n, p.xy).xyz * b.z) * 2. - 1.;
	// dicht gepackte Knubbel: nächster und zweitnächster Mittelpunkt
	vec3 q = wp * knubbel; vec3 c0 = floor(q - .5); float d1 = 9.; float d2 = 9.; vec3 zu = vec3(0.); vec3 wer = vec3(0.);
	for (int k = 0; k < 8; k++) {
		vec3 c = c0 + vec3(float(k & 1), float((k >> 1) & 1), float(k >> 2)); vec3 z = streu(c); vec3 w = c + .25 + .5 * z - q; float d = dot(w, w);
		if (d < d1) { d2 = d1; d1 = d; zu = w; wer = z; } else if (d < d2) { d2 = d; }
	}
	float spalt = smoothstep(.02, .42, sqrt(d2) - sqrt(d1));
	vec3 n = normalize(wn + vec3(t.x, 0., t.y) * .9 - (zu - wn * dot(zu, wn)) * 1.3 * (1. - .4 * spalt));
	float fleck = rau3(wp * .55); vec3 farbe = sorten[int(wer.x * 7.99)] * mix(.8, 1.1, wer.y);
	vec3 a = mix(tief, farbe, .45 + .55 * spalt) * mix(.62, 1.12, smoothstep(.2, .8, f.x)) * mix(.78, 1.1, fleck);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz); ALBEDO = a; ROUGHNESS = .95; SPECULAR = .1; float ao = mix(.4, .95, f.x * .5 + .5 * spalt); AO = ao; AO_LIGHT_AFFECT = .5;
	vec3 u = umgebungslicht(wp, n); EMISSION = (a + vec3(.03, .035, .045)) * max(u, vec3(.32)) * mix(.45, 1.9, smoothstep(.15, .85, f.x)) * mix(.8, 1.2, spalt);
}
