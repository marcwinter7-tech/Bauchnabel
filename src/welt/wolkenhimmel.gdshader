shader_type spatial;
// Wolkendecke über Schicht 19: ein Ring mit Loch in der Mitte, der von unten wie der weite Himmel aussieht und den Bauch darüber verdeckt.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "wolkenhimmel.gdshaderinc"
uniform float loch = 16.; varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	vec3 d = normalize(wp - CAMERA_POSITION_WORLD); vec3 c = weiter_himmel(d, TIME); float r = length(wp.xz); float w = atan(wp.z, wp.x);
	float saum = loch + 1.6 + .7 * sin(w * 7.) + .35 * sin(w * 19. + 1.) + .15 * sin(w * 47.); // ausgefranster Rand der Lücke, von der Sonne durchschienen
	c = mix(c, mix(vec3(1.25, 1.12, .92), vec3(1.4, .86, .52), tag) * (1. - .8 * dunkel), smoothstep(saum + 1.4, saum - .8, r));
	c += mix(vec3(.5, .46, .36), vec3(.6, .3, .12), tag) * exp(-max(r - saum, 0.) * .16) * (1. - dunkel) * .5;
	ALBEDO = c; }
