shader_type spatial;
// Sternstaub: kleine, zart leuchtende Körner. Und Mondstein: dieselben Netze ohne Licht von innen, dafür mit Kratern.
render_mode ambient_light_disabled, cull_back;
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform sampler2D bild : source_color, filter_linear_mipmap, repeat_enable; uniform float leuchtet = 1.; uniform float boden_folgen = 0.; uniform float schwebt = 0.;
varying vec3 op; varying vec3 fa;
void vertex() { op = VERTEX; fa = COLOR.rgb; }
void fragment() {
	vec3 n = normalize(NORMAL); float r = texture(rausch, op * .7).r; float rand = pow(1. - clamp(dot(n, VIEW), 0., 1.), 2.); vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.)).xyz; float weit = length(VERTEX);
	vec3 w = abs(normalize(op)); w /= w.x + w.y + w.z; vec3 t = texture(bild, op.zy * .9).rgb * w.x + texture(bild, op.xz * .9).rgb * w.y + texture(bild, op.xy * .9).rgb * w.z; float he = dot(t, vec3(.33));
	vec3 stein = mix(vec3(.50, .49, .50), vec3(.80, .78, .74), smoothstep(.2, .7, r)) * (.55 + .75 * he) * mix(vec3(1.), fa, .28);
	vec3 c = mix(stein, fa * (.55 + .5 * he), leuchtet); vec3 um = mix(vec3(.035, .040, .075), vec3(.085, .09, .15), wn.y * .5 + .5);
	float funk = pow(max(0., sin(r * 60. + dot(VIEW, vec3(31., 17., 23.)) * 3. + TIME)), 20.);
	ALBEDO = c; ROUGHNESS = .8; SPECULAR = .25;
	EMISSION = c * um * 1.6 + leuchtet * fa * (.16 + .42 * rand + .5 * funk * smoothstep(25., 4., weit)) + (1. - leuchtet) * vec3(.5, .6, 1.) * rand * .10; }
