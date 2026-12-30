shader_type spatial;
// Alles Leuchtende der Wolkenwolle: Blitzwurzeln, Schweife, Regen. Verglüht weich und wird nie heller als der Himmel dahinter.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 farbe : source_color = vec4(.55, .72, 1., 1.); uniform float waechst = 1.; uniform float glut = 1.; uniform bool regen = false; uniform float unten = 0.;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	float quer = 1. - abs(UV.x * 2. - 1.); float f = pow(quer, regen ? 1. : 1.6);
	if (regen) { float t = fract(UV.y * 5. + TIME * (1.6 + COLOR.r) + COLOR.g * 7.); f *= smoothstep(0., .5, t) * smoothstep(1., .7, t) * smoothstep(0., .06, UV.y) * smoothstep(1., .94, UV.y); }
	else { f *= smoothstep(waechst + .02, waechst - .10, UV.y); }
	ALBEDO = farbe.rgb * (regen ? 1. : mix(1., 1.7, quer)); ALPHA = clamp(f * farbe.a * glut * COLOR.a, 0., 1.); }
