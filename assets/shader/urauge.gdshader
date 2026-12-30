shader_type spatial;
// Bernsteinaugen des Urfussels: Tiefe in der Iris, Glanzpunkte bleiben beim Betrachter stehen. UV + UV2.x = Blickrichtung im Auge
uniform vec3 weiss : source_color = vec3(.97, .93, .87); uniform vec3 iris : source_color = vec3(.80, .38, .05); uniform vec3 iris_hell : source_color = vec3(1., .74, .22); uniform vec3 iris_rand : source_color = vec3(.24, .09, .03); uniform vec3 pupille : source_color = vec3(.03, .016, .014);
uniform float r_iris = .66; instance uniform float pupillenweite : hint_range(.15, .60) = .45; instance uniform float leuchten : hint_range(0., 1.) = 0.;
varying vec3 d0;
void vertex() { d0 = vec3(UV, UV2.x); }
float fleck(vec3 n, vec3 m, float r) { float w = acos(clamp(dot(n, normalize(m)), -1., 1.)); float f = max(fwidth(w), .005); return 1. - smoothstep(r - f, r + f, w); }
void fragment() {
	vec3 d = normalize(d0); float w = acos(clamp(d.z, -1., 1.)), f = max(fwidth(w), .004), a = atan(d.y, d.x);
	float fa = .5 + .22 * sin(a * 31. + sin(a * 9.) * 2.2) + .18 * sin(a * 53. + 1.7) + .10 * sin(a * 87. + w * 20.); float q = clamp((w - pupillenweite) / (r_iris - pupillenweite), 0., 1.);
	vec3 ir = mix(iris, iris_hell, clamp(smoothstep(.45, -.85, d.y / sin(r_iris)) * .85 + (fa - .5) * .7 * (1. - q), 0., 1.)); ir = mix(ir * .55, ir, smoothstep(0., .22, q)); ir = mix(ir, iris_rand, smoothstep(.66, 1., q) * .85);
	vec3 we = weiss * mix(vec3(1.), vec3(1., .74, .68), smoothstep(.85, 1.5, w)); we *= mix(.80, 1., smoothstep(r_iris, r_iris + .10, w));
	vec3 c = mix(ir, we, smoothstep(r_iris - f * 1.5, r_iris + f * 1.5, w)); c = mix(pupille, c, smoothstep(pupillenweite - f - .012, pupillenweite + f, w));
	vec3 n = normalize(NORMAL); float li = fleck(n, vec3(-.32, .30, .88), .145) + fleck(n, vec3(-.12, .16, .95), .045) * .8 + fleck(n, vec3(.34, -.30, .90), .075) * .55; li = clamp(li, 0., 1.);
	ALBEDO = mix(c, vec3(1.), li); ROUGHNESS = .06; SPECULAR = .55; CLEARCOAT = 1.; CLEARCOAT_ROUGHNESS = .03; EMISSION = mix(c * .16, vec3(.95, .92, .86), li) + c * leuchten * .8; AO = COLOR.r; AO_LIGHT_AFFECT = .3;
}
