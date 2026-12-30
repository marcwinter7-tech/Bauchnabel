shader_type spatial;
// Lider der grossen Augen im Dunkeln: fast schwarz und flauschig, nur am Rand ein Hauch Licht, damit man die Augen ahnt, aber nicht, wem sie gehoeren
render_mode ambient_light_disabled;
#include "gemeinsam.gdshaderinc"
uniform vec3 farbe : source_color = vec3(.20, .17, .19); uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; varying vec3 wp; varying vec3 op;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; op = VERTEX; }
void fragment() { float s = texture(rausch, vec3(op.x * 2.2, op.y * .7, op.z * 2.2)).r * .5 + texture(rausch, vec3(op.x * 7., op.y * 1.6, op.z * 7.)).r * .5; float r = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 2.5); vec3 n = (INV_VIEW_MATRIX * vec4(NORMAL, 0.)).xyz; ALBEDO = farbe * mix(.5, 1.3, smoothstep(.35, .65, s)); EMISSION = ALBEDO * umgebungslicht(wp, n) * (.35 + r) * .6; ROUGHNESS = 1.; SPECULAR = 0.; }
void light() { DIFFUSE_LIGHT += sonne_da(LIGHT_IS_DIRECTIONAL, wp.y) * clamp((dot(NORMAL, LIGHT) + .3) / 1.3, 0., 1.) * ATTENUATION * LIGHT_COLOR / PI; }
