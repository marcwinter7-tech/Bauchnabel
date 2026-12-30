shader_type spatial;
// Die größte Pfütze der Welt: glatt wie Glas, spiegelt nur gemalt. Darin Sterne, die oben niemand sieht. Sie wackeln nicht mit den Ringen.
render_mode unshaded, cull_disabled, shadows_disabled;
#include "wolkenhimmel.gdshaderinc"
uniform float da = 0.; uniform float sterne = 0.; uniform vec4 ringe[6]; // x, z, Alter in s, Stärke
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	vec3 b = normalize(wp - CAMERA_POSITION_WORLD); vec3 n = vec3(0., 1., 0.); float ringlicht = 0.;
	for (int i = 0; i < 6; i++) if (ringe[i].w > 0.) { vec2 q = wp.xz - ringe[i].xy; float l = length(q); float r = ringe[i].z * 3.2; float z = exp(-pow((l - r) * 1.3, 2.)) * exp(-ringe[i].z * .45) * ringe[i].w; n.xz -= q / max(l, .01) * z * .16 * cos((l - r) * 5.); ringlicht += z; }
	n = normalize(n); vec3 s = reflect(b, n); vec3 c = weiter_himmel(normalize(vec3(s.x, abs(s.y), s.z)), 0.) * .82; float f = pow(1. - clamp(dot(-b, n), 0., 1.), 3.); c *= mix(.42, 1., f);
	vec3 k = reflect(b, vec3(0., 1., 0.)); vec2 p = k.xz / (k.y + .25) * 26.; vec2 i = floor(p); vec2 o = fract(p) - .5; float z = whz(i); vec2 v = (vec2(whz(i + 3.1), whz(i + 8.7)) - .5) * .7; float st = smoothstep(.86, 1., z) * exp(-dot(o - v, o - v) * 160.) * (.75 + .25 * sin(TIME * (1. + z * 2.) + z * 40.));
	c += vec3(.85, .92, 1.) * st * 2.2 * sterne; c += vec3(.5, .55, .7) * ringlicht * .10;
	ALBEDO = c; ALPHA = da; }
