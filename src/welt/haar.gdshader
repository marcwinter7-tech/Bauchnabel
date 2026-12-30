shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Ein Haar entlang von 12 Kurvenpunkten. Steht, fällt, liegt oder flutscht in den Sauger.
// Die Punkte stehen in einer Textur: eine Zeile je Haar, Ort relativ zur Wurzel, im Alpha-Kanal
// 0 Dicke, 1 Zufall, 2 Windanteil, 3 Einzug (Anfang steckt in der Düse), 4 erstes sichtbares Stück, 5 Markierung, 6 Schütteln
#include "boden_welle.gdshaderinc"
#include "haar_farbe.gdshaderinc"

global uniform vec2 wind_richtung;
global uniform float wind_staerke;
global uniform float wind_zeit;
global uniform vec4 spieler_ort;
uniform sampler2D punkte : filter_nearest, repeat_disable;

varying float v_laengs;
varying float v_zufall;
varying float v_markiert;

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
	// direkt vor den Augen werden stehende Haare dünn, sonst verdecken sie alles
	float auge = length(mitte + vec3(0.0, boden_versatz(mitte.xz), 0.0) - CAMERA_POSITION_WORLD);
	dicke *= mix(1.0, smoothstep(0.5, 2.6, auge), step(0.01, wind));
	vec3 v = mitte + (seite * VERTEX.x + vorn * VERTEX.z) * dicke * eng;
	// Wind: durchlaufende Böen, dazu feines Zittern
	float g = t * t * wind;
	vec2 wd = wind_richtung;
	float b1 = sin(wind_zeit * 1.1 - dot(wurzel.xz, wd) * 0.16 + zufall * 1.4);
	float b2 = sin(wind_zeit * 2.7 - dot(wurzel.xz, wd) * 0.4 + zufall * 6.0);
	v.xz += (wd * (0.55 + 0.45 * b1) + vec2(-wd.y, wd.x) * b2 * 0.2) * wind_staerke * g * 0.7;
	v.y += (b1 * 0.16 + b2 * 0.05) * wind_staerke * g;
	// Vorbeilaufen drückt stehende Haare zur Seite
	vec3 weg = v - (spieler_ort.xyz + vec3(0.0, 1.2, 0.0));
	float nah = 1.0 - smoothstep(0.3, 1.5, length(weg * vec3(1.0, 0.6, 1.0)));
	v += normalize(weg * vec3(1.0, 0.3, 1.0) + vec3(0.001)) * nah * 0.85 * smoothstep(0.01, 0.2, t) * step(0.01, wind);
	v += seite * sin(TIME * 70.0 + t * 9.0) * schuettel * 0.14 * smoothstep(0.0, 0.4, t);
	v.y += boden_versatz(v.xz);
	VERTEX = v - wurzel;
	NORMAL = normalize(seite * NORMAL.x + vorn * NORMAL.z + r * NORMAL.y);
	v_laengs = mix(ab, 1.0, t);
	v_zufall = zufall;
}
void fragment() {
	haar_oberflaeche(v_laengs, v_zufall, ALBEDO, ROUGHNESS, SPECULAR, BACKLIGHT);
	float rand = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = vec3(1.0, 0.72, 0.4) * v_markiert * (0.05 + rand * 0.5);
}
