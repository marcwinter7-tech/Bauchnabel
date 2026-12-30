shader_type spatial;
// Keks- und Brotkruemel. Farbe je Instanz, INSTANCE_CUSTOM.a = Zufall
render_mode ambient_light_disabled;
#include "gemeinsam.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform bool boden_folgen = true;
varying vec3 op; varying vec3 on; varying vec3 of; varying mat3 tb; varying vec3 wp;
float fbm(vec3 p) { return texture(rausch, p).r * .55 + texture(rausch, p * 2.07 + .3).r * .27 + texture(rausch, p * 4.3 + .7).r * .18; }
void vertex() { op = VERTEX * 2.; on = NORMAL; of = vec3(INSTANCE_CUSTOM.a * 3.7); tb = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz)); wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; if (boden_folgen) VERTEX += (inverse(MODEL_MATRIX) * vec4(0., boden_versatz(MODEL_MATRIX[3].xz), 0., 0.)).xyz; }
float re(vec3 p) { return fbm(p * .16 + of) * .34 + texture(rausch, p * 1.7 + of).r * .05 + texture(rausch, p * 3.9).r * .02; }
void fragment() { float e = .025, b = re(op); vec3 g = (vec3(re(op + vec3(e, 0, 0)), re(op + vec3(0, e, 0)), re(op + vec3(0, 0, e))) - b) / e; vec3 n = normalize(on); n = normalize(n - 1.1 * (g - dot(g, n) * n)); vec3 wn = normalize(tb * n); NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.)).xyz);
	vec3 a = mix(COLOR.rgb, vec3(.105, .025, .005), .8 * smoothstep(.52, .68, fbm(op * .13 + of + .4))); float ao = smoothstep(.1, .3, b); ALBEDO = a; ROUGHNESS = .85; SPECULAR = .3; EMISSION = a * umgebungslicht(wp, wn) * mix(.55, 1.05, ao); }
void light() { float n = dot(NORMAL, LIGHT); DIFFUSE_LIGHT += clamp((n + vec3(.2, .1, .05)) / 1.15, 0., 1.) * ATTENUATION * LIGHT_COLOR / PI; }
