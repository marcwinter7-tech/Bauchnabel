shader_type spatial;
// Runde, glaenzende Kulleraugen: Pupille, Iris und Lichtpunkte werden gerechnet und sind darum immer rund. Ursprung = Augenmitte, Blick nach +Z. Eckpunktfarbe r = Schatten
uniform vec3 weiss : source_color = vec3(.95, .91, .84); uniform vec3 iris : source_color = vec3(.07, .42, .46); uniform vec3 iris_hell : source_color = vec3(.42, .86, .80); uniform vec3 pupille : source_color = vec3(.035, .022, .02);
uniform float r_iris = .80; uniform float r_pupille = .60; varying vec3 op; varying float ao;
float kreis(vec3 d, vec3 m, float r) { float w = acos(clamp(dot(d, normalize(m)), -1., 1.)); float f = max(fwidth(w), .004); return 1. - smoothstep(r - f, r + f, w); }
void vertex() { op = VERTEX; ao = COLOR.r; }
void fragment() {
	vec3 d = normalize(op); float w = acos(clamp(d.z, -1., 1.)), f = max(fwidth(w), .004), a = atan(d.y, d.x);
	float fas = .5 + .25 * sin(a * 23. + sin(a * 7.) * 2.) + .25 * sin(a * 41. + 1.7); float in_ = 1. - smoothstep(r_iris - f, r_iris + f, w), pu = 1. - smoothstep(r_pupille - f, r_pupille + f, w);
	vec3 ir = mix(iris, iris_hell, smoothstep(.35, -.75, d.y / sin(r_iris)) * (.55 + .45 * fas)); ir *= mix(1., .30, smoothstep(r_iris - .07, r_iris, w)); ir *= mix(.62, 1., smoothstep(r_pupille, r_pupille + .08, w));
	vec3 pf = pupille + iris * .20 * smoothstep(.1, -.6, d.y / sin(r_pupille)); vec3 we = weiss * mix(vec3(1.), vec3(1., .84, .78), smoothstep(1.0, 1.9, w)); vec3 c = mix(we, mix(ir, pf, pu), in_);
	float li = max(kreis(d, vec3(.31, .34, 1.), .185), max(kreis(d, vec3(-.33, -.31, 1.), .085), kreis(d, vec3(-.17, -.44, 1.), .040) * .7));
	ALBEDO = mix(c, vec3(1.), li) * mix(.62, 1., ao); ROUGHNESS = .07; SPECULAR = .6; CLEARCOAT = 1.; CLEARCOAT_ROUGHNESS = .03; EMISSION = mix(c * .10, vec3(.85, .82, .78), li); AO = mix(.4, 1., ao); AO_LIGHT_AFFECT = .3;
}
