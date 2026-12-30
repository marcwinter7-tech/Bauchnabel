shader_type spatial;
// Platzhalter für einzelne Dinge im Boxengraben. Farbe aus den Eckpunkten, UV2 = (leuchtet, Filz)
render_mode ambient_light_disabled, diffuse_burley;
#include "res://assets/shader/gemeinsam.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable;
uniform sampler2D faser_hoehe : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D faser_normal : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 op;
varying vec3 on;
varying float filz;
varying vec3 wp;
varying vec3 wn;
varying float leucht;

void vertex() {
	leucht = UV2.x;
	filz = UV2.y;
	op = VERTEX;
	on = NORMAL;
	vec4 w = MODEL_MATRIX * vec4(VERTEX, 1.0);
	w.y += boden_versatz(w.xz);
	wp = w.xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	VERTEX = (inverse(MODEL_MATRIX) * w).xyz;
}

void fragment() {
	vec3 n = normalize(wn);
	vec3 a = COLOR.rgb * (0.86 + 0.28 * texture(rausch, wp * 0.9).r);
	if (filz > 0.5) { // verfilzte Fasern, von drei Seiten am Netz selbst festgemacht
		vec3 q = op * 1.7;
		vec3 b = pow(abs(on), vec3(4.0));
		b /= b.x + b.y + b.z;
		vec3 tn = texture(faser_normal, q.zy).xyz * b.x + texture(faser_normal, q.xz).xyz * b.y + texture(faser_normal, q.xy).xyz * b.z;
		n = normalize(n + (vec3(tn.x, tn.y, tn.x - tn.y + 0.5) - 0.5) * 0.85);
		a *= mix(0.45, 1.15, texture(faser_hoehe, q.zy).g * b.x + texture(faser_hoehe, q.xz).g * b.y + texture(faser_hoehe, q.xy).g * b.z);
	}
	ROUGHNESS = COLOR.a < 0.98 ? 0.78 : 0.36;
	SPECULAR = 0.45;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float rand = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 2.6);
	ALBEDO = a;
	EMISSION = umgebungslicht(wp, n) * (a * 1.05 + rand * 0.10) + a * leucht * 1.1;
}

void light() {
	float so = sonne_da(LIGHT_IS_DIRECTIONAL, wp.y);
	float d = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += so * clamp((d + 0.10) / 1.10, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW + 1e-5);
	float a2 = pow(ROUGHNESS, 4.0);
	float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float q = nh * nh * (a2 - 1.0) + 1.0;
	SPECULAR_LIGHT += so * SPECULAR_AMOUNT * 0.10 * min(a2 / (q * q + 1e-4), 6.0) * clamp(d, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR;
}
