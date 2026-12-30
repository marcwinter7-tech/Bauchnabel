shader_type spatial;
render_mode ambient_light_disabled;
#include "res://assets/shader/gemeinsam.gdshaderinc"
#include "res://assets/shader/haar_farbe.gdshaderinc"
#include "res://assets/shader/glatthaut.gdshaderinc"
varying float v_z;
varying float v_oben;
varying vec3 v_ort;
void vertex() {
	VERTEX *= glatt_haar(MODEL_MATRIX[3].xz);
	v_ort = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_ort.y += boden_versatz(MODEL_MATRIX[3].xz);
	v_oben = step(0.9, NORMAL.y);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(v_ort, 1.0)).xyz;
	v_z = INSTANCE_CUSTOM.r;
}
void fragment() {
	vec3 a = mix(haar_farbe(0.16, v_z) * 1.2, vec3(0.88, 0.48, 0.17), v_oben); // helle Schnittfläche
	ALBEDO = a;
	ROUGHNESS = 0.4;
	EMISSION = a * umgebungslicht(v_ort, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz)) * mix(0.5, 1.0, v_oben);
}
void light() {
	DIFFUSE_LIGHT += haar_streulicht(NORMAL, VIEW, LIGHT) * ATTENUATION * LIGHT_COLOR / PI;
}
