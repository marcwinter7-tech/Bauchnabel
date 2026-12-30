shader_type spatial;
// Glutkern: gluehende Mitte unter verkohltem Garn. Eckpunktfarbe r = Schatten, g = 0 Glut, 1 Garn. "heiss" 0 ruhiges Glimmen, 1 frisch gepresst
render_mode ambient_light_disabled;
#include "gemeinsam.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; instance uniform float heiss : hint_range(0., 1.) = .35;
varying vec3 op; varying vec3 wp; varying vec3 wn;
void vertex() { op = VERTEX; wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
vec3 glut(float t) { return mix(mix(vec3(.14, .006, .0), vec3(.95, .10, .006), smoothstep(0., .5, t)), vec3(1., .33, .035), smoothstep(.55, 1.15, t)) * (.22 + 1.15 * t); }
void fragment() {
	float n1 = texture(rausch, op * .9 + vec3(0., -TIME * .045, TIME * .02)).r, n2 = texture(rausch, op * 2.6 + vec3(TIME * .03, 0., 0.)).r; float puls = .5 + .5 * sin(TIME * 1.9 + n1 * 9.); vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.)).xyz), n = normalize(wn); float rand = pow(1. - clamp(dot(n, v), 0., 1.), 2.);
	float t = mix(.36, .85, heiss) + (n1 - .5) * 1.1 + (n2 - .5) * .5 + (puls - .5) * mix(.16, .10, heiss); vec3 e;
	if (COLOR.g < .5) { ALBEDO = vec3(.05, .01, 0.); e = glut(clamp(t, 0., 1.25)) * (1. - rand * .45) * mix(.9, 1.25, heiss); }
	else { float nah = pow(1. - COLOR.r, 1.8), ader = smoothstep(.70, .86, n2 * .75 + n1 * .5 + heiss * .12); vec3 kohle = mix(vec3(.030, .016, .015), vec3(.085, .042, .034), n2); ALBEDO = kohle; e = kohle * umgebungslicht(wp, n) * mix(.5, 1., COLOR.r) + glut(clamp(t + .1, 0., 1.2)) * (nah * mix(.55, .95, heiss) + ader * mix(.05, .40, heiss)) + vec3(1., .30, .06) * rand * mix(.05, .28, heiss); }
	ROUGHNESS = .9; SPECULAR = .1; EMISSION = e;
}
