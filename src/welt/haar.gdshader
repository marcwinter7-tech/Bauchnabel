shader_type spatial;
render_mode ambient_light_disabled, cull_back;
// Ein Haar entlang von 12 Kurvenpunkten. Steht, fällt, liegt oder flutscht in den Sauger.
// Die Punkte stehen in einer Textur: eine Zeile je Haar, Ort relativ zur Wurzel, im Alpha-Kanal
// 0 Dicke, 1 Zufall, 2 Windanteil, 3 Einzug (Anfang steckt in der Düse), 4 erstes sichtbares Stück, 5 Markierung, 6 Schütteln
// Farbe, Licht und Wind kommen aus assets/shader, damit alle Haarsorten gleich aussehen und gleich schwingen.
#include "res://assets/shader/gemeinsam.gdshaderinc"
#include "res://assets/shader/haar_biegen.gdshaderinc"
#include "res://assets/shader/haar_farbe.gdshaderinc"

global uniform vec4 spieler_ort;
uniform sampler2D punkte : filter_nearest, repeat_disable;

varying float v_laengs;
varying float v_zufall;
varying float v_markiert;
varying vec3 v_ort;
varying float v_dick; // 1 bei den Baumhaaren
varying vec2 v_quer;

vec3 kurve(int zeile, float t, out vec3 richtung) {
	float x = clamp(t, 0.0, 1.0) * 11.0;
	int i = min(int(x), 10);
	float f = x - float(i);
	vec3 b = texelFetch(punkte, ivec2(i, zeile), 0).xyz;
	vec3 c = texelFetch(punkte, ivec2(i + 1, zeile), 0).xyz;
	vec3 a = i > 0 ? texelFetch(punkte, ivec2(i - 1, zeile), 0).xyz : b * 2.0 - c;
	vec3 d = i < 10 ? texelFetch(punkte, ivec2(i + 2, zeile), 0).xyz : c * 2.0 - b;
	vec3 m1 = (c - a) * 0.5; vec3 m2 = (d - b) * 0.5;
	vec3 k2 = 3.0 * (c - b) - 2.0 * m1 - m2;
	vec3 k3 = 2.0 * (b - c) + m1 + m2;
	richtung = m1 + f * (2.0 * k2 + 3.0 * f * k3);
	return b + f * (m1 + f * (k2 + f * k3));
}
void vertex() {
	int zeile = int(INSTANCE_CUSTOM.x + 0.5) + int(INSTANCE_CUSTOM.y + 0.5) * 64;
	float dicke = texelFetch(punkte, ivec2(0, zeile), 0).a;
	float zufall = texelFetch(punkte, ivec2(1, zeile), 0).a;
	float wind = texelFetch(punkte, ivec2(2, zeile), 0).a;
	float einzug = texelFetch(punkte, ivec2(3, zeile), 0).a;
	float ab = texelFetch(punkte, ivec2(4, zeile), 0).a;
	float schuettel = texelFetch(punkte, ivec2(6, zeile), 0).a;
	v_markiert = texelFetch(punkte, ivec2(5, zeile), 0).a;
	float t = UV.y;
	vec3 r;
	vec3 wurzel = MODEL_MATRIX[3].xyz;
	vec3 mitte = kurve(zeile, t, r) + wurzel;
	float l = length(r);
	r = l > 0.0001 ? r / l : vec3(0.0, 1.0, 0.0);
	vec3 seite = abs(r.y) < 0.98 ? normalize(cross(r, vec3(0.0, 1.0, 0.0))) : vec3(1.0, 0.0, 0.0);
	vec3 vorn = cross(seite, r);
	float eng = mix(1.0, smoothstep(-0.02, 0.08, t), einzug);
	v_dick = smoothstep(0.10, 0.22, dicke);
	// direkt vor den Augen werden stehende Haare dünn, sonst verdecken sie alles
	float auge = length(mitte + vec3(0.0, boden_versatz(mitte.xz), 0.0) - CAMERA_POSITION_WORLD);
	dicke *= mix(1.0, smoothstep(0.5, 2.6, auge), step(0.01, wind));
	vec3 v = mitte + (seite * VERTEX.x + vorn * VERTEX.z) * dicke * eng;
	vec2 bg = wind_biegung(wurzel.xz, zufall, t) * wind * t * t * 2.1;
	v.xz += bg;
	v.y -= dot(bg, bg) * 0.12;
	// Vorbeilaufen drückt stehende Haare zur Seite
	vec3 weg = v - (spieler_ort.xyz + vec3(0.0, 1.2, 0.0));
	float nah = 1.0 - smoothstep(0.3, 1.5, length(weg * vec3(1.0, 0.6, 1.0)));
	v += normalize(weg * vec3(1.0, 0.3, 1.0) + vec3(0.001)) * nah * 0.85 * smoothstep(0.01, 0.2, t) * step(0.01, wind);
	v += seite * sin(TIME * 70.0 + t * 9.0) * schuettel * 0.14 * smoothstep(0.0, 0.4, t);
	v.y += boden_versatz(v.xz);
	v_ort = v;
	VERTEX = v - wurzel;
	v_quer = NORMAL.xz;
	NORMAL = normalize(seite * NORMAL.x + vorn * NORMAL.z + r * NORMAL.y);
	v_laengs = mix(ab, 1.0, t);
	v_zufall = zufall;
}
void fragment() {
	vec3 a = haar_farbe(v_laengs, v_zufall);
	if (v_dick > 0.01) { // Baumhaare waren im Schatten nur noch schwarze Streifen: heller, dazu Längsfasern wie in assets/shader/haar.gdshader
		float w = atan(v_quer.y, v_quer.x + 0.00001);
		float faser = rau3(vec3(w * 6.0, v_laengs * 7.0 + v_zufall * 40.0, v_zufall * 9.0)) * 0.6 + rau3(vec3(w * 15.0, v_laengs * 16.0, v_zufall * 5.0)) * 0.4;
		a = mix(a, (a + haar_mitte.rgb * 0.55 + vec3(0.05, 0.022, 0.010)) * mix(0.6, 1.35, faser), v_dick);
	}
	if (UV.y < 0.004 && v_laengs > 0.02) { a = vec3(0.9, 0.48, 0.17); } // helle Schnittfläche
	ALBEDO = a;
	ROUGHNESS = 0.34;
	SPECULAR = 0.5;
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float dicht = mix(0.25, 1.0, smoothstep(0.0, 0.6, v_laengs));
	AO = dicht;
	AO_LIGHT_AFFECT = 0.5;
	float rand = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float saum = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0) * v_dick;
	EMISSION = (a * dicht * 1.05 + (haar_mitte.rgb * 0.5 + 0.03) * saum) * umgebungslicht(v_ort, n) + vec3(1.0, 0.72, 0.4) * v_markiert * (0.05 + rand * 0.5);
}
void light() {
	DIFFUSE_LIGHT += haar_streulicht(NORMAL, VIEW, LIGHT) * ATTENUATION * LIGHT_COLOR / PI;
	SPECULAR_LIGHT += haar_glanz(NORMAL, VIEW, LIGHT) * ATTENUATION * LIGHT_COLOR / PI;
}
