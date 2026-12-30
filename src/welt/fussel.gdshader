shader_type spatial;
render_mode diffuse_burley, specular_disabled;
// Einfache Fussel-Oberfläche, bis die Fassung aus assets/shader da ist (gleiche Schnittstelle).
#include "boden_welle.gdshaderinc"
varying vec3 v_farbe;
varying vec3 v_licht;
varying float v_rand;
void vertex() {
	v_farbe = COLOR.rgb;
	v_licht = INSTANCE_CUSTOM.rgb;
	vec3 welt = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	welt.y += boden_versatz(MODEL_MATRIX[3].xz);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(welt, 1.0)).xyz;
}
void fragment() {
	float rand = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = v_farbe * mix(0.75, 1.5, pow(rand, 2.0));
	ROUGHNESS = 1.0;
	EMISSION = v_farbe * v_licht * 0.12;
}
