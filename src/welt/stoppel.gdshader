shader_type spatial;
#include "boden_welle.gdshaderinc"
#include "haar_farbe.gdshaderinc"
varying float v_z;
varying float v_oben;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w.y += boden_versatz(MODEL_MATRIX[3].xz);
	v_oben = step(0.9, NORMAL.y);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	v_z = INSTANCE_CUSTOM.r;
}
void fragment() {
	haar_oberflaeche(0.12, v_z, ALBEDO, ROUGHNESS, SPECULAR, BACKLIGHT);
	ALBEDO = mix(ALBEDO * 1.6, vec3(0.75, 0.42, 0.2), v_oben); // helle Schnittfläche
}
