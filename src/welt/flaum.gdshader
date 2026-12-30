shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Dichter kurzer Haarteppich. Die Mähkarte sagt für jede Stelle, wie lang das Haar noch ist.
#include "boden_welle.gdshaderinc"
#include "haar_farbe.gdshaderinc"
global uniform vec2 wind_richtung;
global uniform float wind_staerke;
global uniform float wind_zeit;
global uniform vec4 spieler_ort;
uniform sampler2D maehkarte : filter_linear, repeat_disable;
uniform float karte_halb = 48.0;
varying float v_t;
varying float v_z;
varying float v_kurz;
void vertex() {
	vec3 w = MODEL_MATRIX[3].xyz;
	float rest = textureLod(maehkarte, w.xz / (2.0 * karte_halb) + 0.5, 0.0).r;
	rest = mix(0.09 + 0.05 * INSTANCE_CUSTOM.r, 1.0, smoothstep(0.15, 0.85, rest));
	float t = UV.y;
	vec3 v = (MODEL_MATRIX * vec4(VERTEX.x, VERTEX.y * rest, VERTEX.z * mix(0.3, 1.0, rest), 1.0)).xyz;
	float g = t * t * rest;
	float b1 = sin(wind_zeit * 1.1 - dot(w.xz, wind_richtung) * 0.16 + INSTANCE_CUSTOM.r);
	float b2 = sin(wind_zeit * 3.1 - dot(w.xz, wind_richtung) * 0.7 + INSTANCE_CUSTOM.r * 6.0);
	v.xz += wind_richtung * (0.5 + 0.5 * b1 + 0.15 * b2) * wind_staerke * g * 0.34;
	vec2 weg = v.xz - spieler_ort.xz;
	float nah = 1.0 - smoothstep(0.2, 1.3, length(weg));
	v.xz += normalize(weg + vec2(0.001)) * nah * 0.45 * t * rest;
	v.y -= nah * 0.3 * t * rest;
	v.y += boden_versatz(w.xz);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(v, 1.0)).xyz;
	// weiche Normale wie bei Gras: mischt die Bodenrichtung hinein
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.45));
	v_t = t; v_z = INSTANCE_CUSTOM.r; v_kurz = rest;
}
void fragment() {
	haar_oberflaeche(mix(0.12, 1.0, v_t), v_z, ALBEDO, ROUGHNESS, SPECULAR, BACKLIGHT);
	ALBEDO *= mix(0.45, 1.0, smoothstep(0.0, 0.5, v_t)); // unten dunkler, das macht den Teppich tief
}
