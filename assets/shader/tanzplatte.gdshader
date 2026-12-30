shader_type spatial;
// Schicht 12: einzelne Tanzplatte als eigenes Netz (Discozelt, Platten vor dem Lager). Lackglas mit Glitzer darin. Je Knoten: an 0..1 und ton als Instanzwerte. Die Tanzflaeche im Moor macht dagegen der Boden selbst (moor_boden)
render_mode ambient_light_disabled;
#include "gemeinsam.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable;
#include "moor.gdshaderinc"
instance uniform float an : hint_range(0., 1.) = 0.; instance uniform vec3 ton : source_color = vec3(1., .31, .66);
varying vec3 wp; varying vec3 wn; varying vec3 fl_n; varying float fl_a;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() { vec3 v = normalize(CAMERA_POSITION_WORLD - wp), n = normalize(wn); vec3 u = umgebungslicht(wp, n); vec3 a = mix(moor_hell * .55, moor_trocken * .62, .25) * (.86 + .3 * texture(rausch, wp * .7).r); a = mix(a, ton * ton * .45 + .02, an); vec3 mn; float da; vec3 gl = glitzern(wp - v * .03, n, v, .017, .55, u, mn, da); fl_n = mn; fl_a = da; vec3 r = reflect(-v, n); float fr = .045 + .955 * pow(1. - clamp(dot(n, v), 0., 1.), 5.);
	ALBEDO = a; ROUGHNESS = .08; SPECULAR = .5; NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz); EMISSION = clamp(a * u * 1.1 + gl * da * .9 + disco(r) * min(fr * 1.4 + .06, .8) + ton * ton * an * .85 * smoothstep(-.2, .6, n.y), 0., 7.); roentgen_an(ALBEDO, EMISSION, n, v, 0., wp); }
void light() { vec3 lk = ATTENUATION * LIGHT_COLOR / PI; lk /= 1. + .20 * max(lk.r, max(lk.g, lk.b)); vec3 hv = normalize(LIGHT + VIEW + 1e-5); float nh = clamp(dot(NORMAL, hv), 0., 1.), nl = dot(NORMAL, LIGHT); DIFFUSE_LIGHT += lk * clamp((nl + .25) / 1.25, 0., 1.); vec3 fv = normalize((VIEW_MATRIX * vec4(fl_n, 0.)).xyz + 1e-5); SPECULAR_LIGHT += lk * step(0., nl) * (pow(nh, 45.) * .16 + pow(nh, 420.) * 1.2 + fl_a * pow(clamp(dot(fv, hv), 0., 1.), 60.) * 5.); }
