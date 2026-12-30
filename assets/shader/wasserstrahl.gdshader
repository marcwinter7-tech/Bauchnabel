shader_type spatial;
// Duenner Wasserbogen: klar, mit laufenden Verdickungen und hellen Glanzlichtern. Fliesst von der Modellmitte nach aussen (Radius im Modell)
render_mode ambient_light_disabled, cull_back;
#include "gemeinsam.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform vec3 klar : source_color = vec3(.80, .93, .95); uniform float tempo = 1.6; varying vec3 wp; varying vec3 wn; varying float r;
void vertex() { r = length(VERTEX.xz); float a = atan(VERTEX.z, VERTEX.x); float f = texture(rausch, vec3(r * .55 - TIME * tempo * .55, a * .3, .1)).r - .5; VERTEX += NORMAL * (f * .07 - .004 * r); wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() { vec3 n = normalize(wn); float w = texture(rausch, vec3(r * 1.5 - TIME * tempo * 1.4, wp.xz * .9)).r - .5; n = normalize(n + vec3(w, w * .5, -w) * .8); vec3 v = normalize(CAMERA_POSITION_WORLD - wp); float f = pow(1. - clamp(dot(n, v), 0., 1.), 2.); vec3 u = umgebungslicht(wp, normalize(n + vec3(0., .4, 0.))); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz); ALBEDO = klar * .35; ROUGHNESS = .08; SPECULAR = .6; EMISSION = klar * u * mix(.45, 1.5, f); ALPHA = clamp(mix(.30, .92, f) + w * .3, .2, 1.); }
