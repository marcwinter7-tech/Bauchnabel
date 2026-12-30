shader_type spatial;
// Ketten der Fundgrube: blankes Metall wie die Muenzen, macht den Roentgenblick mit
render_mode ambient_light_disabled, cull_back;
#include "gemeinsam.gdshaderinc"
#include "metall.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; instance uniform vec3 ton : source_color = vec3(.72, .76, .78); uniform bool pflaster = false; uniform vec3 grund : source_color = vec3(.95, .70, .25); // pflaster: Muenzen auf dem Weg, gehen mit dem Atem mit
varying vec3 wp; varying vec3 wn; varying float sch;
void vertex() { sch = pflaster ? COLOR.r : 1.; wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; if (pflaster) VERTEX += (inverse(MODEL_MATRIX) * vec4(0., boden_versatz(wp.xz), 0., 0.)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() { vec3 n = normalize(wn), v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.)).xyz); float ab = smoothstep(.40, .62, texture(rausch, wp * .9).r); vec3 c = (pflaster ? grund * .95 : ton) * mix(.62, 1., ab) * mix(.35, 1., sch), al = c * .42, e = metall_glanz(rausch, c, n, v, wp, .62 + .38 * clamp(n.y * .5 + .5, 0., 1.)); roentgen_an(al, e, n, v, .9, wp); ALBEDO = al; EMISSION = e; ROUGHNESS = mix(.42, .26, ab); }
void light() { float so = sonne_da(LIGHT_IS_DIRECTIONAL, wp.y); float n = dot(NORMAL, LIGHT); DIFFUSE_LIGHT += so * clamp(n, 0., 1.) * ATTENUATION * LIGHT_COLOR / PI; vec3 h = normalize(LIGHT + VIEW + 1e-5); float a2 = pow(ROUGHNESS, 4.), nh = clamp(dot(NORMAL, h), 0., 1.), q = nh * nh * (a2 - 1.) + 1.; SPECULAR_LIGHT += so * (1. - roentgen) * ALBEDO * 2.2 * min(a2 / (q * q) * .5, 8.) * max(n, 0.) * ATTENUATION * LIGHT_COLOR / PI; }
