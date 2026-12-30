shader_type spatial;
// Russdiamant: geschliffener dunkler Stein, innen zieht Rauch. Undurchsichtig gerechnet, die Tiefe ist vorgetaeuscht
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform vec3 tief : source_color = vec3(.035, .032, .055); uniform vec3 rauch : source_color = vec3(.52, .50, .62); uniform vec3 glut : source_color = vec3(1., .50, .22); uniform vec3 licht : source_color = vec3(.80, .92, 1.);
varying vec3 op; varying vec3 sicht; varying flat vec3 fl;
void vertex() { op = VERTEX; vec3 k = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.)).xyz; sicht = VERTEX - k; fl = NORMAL; }
void fragment() {
	vec3 v = normalize(sicht), n = normalize(fl), r = refract(v, n, .62); if (dot(r, r) < .01) r = v; float a = 0.; vec3 p = op;
	for (int i = 0; i < 9; i++) { p += r * .085; vec3 w = p * .85 + vec3(sin(p.y * 6. + TIME * .3) * .05, -TIME * .05, TIME * .02); float d = smoothstep(.42, .66, texture(rausch, w).r) * smoothstep(.52, .20, length(p)); a += d * .20 * (1. - a); }
	vec3 r2 = reflect(r, normalize(vec3(sign(n.x) * .5, -.7, sign(n.z) * .5))); float fu = pow(max(0., sin(dot(n, vec3(12.9, 7.2, 5.1)) + dot(r2, vec3(9., 5., 7.)) * 1.6)), 14.); float c = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0., 1.); float rand = pow(1. - c, 3.);
	float kern = smoothstep(.34, .0, length(p * vec3(1., 1.4, 1.) + vec3(0., .12, 0.)));
	ALBEDO = mix(tief, rauch * .55, a); EMISSION = rauch * a * .55 + licht * fu * .55 + glut * kern * (.18 + a * .7) + licht * rand * .16; METALLIC = .0; ROUGHNESS = .04; SPECULAR = .35; CLEARCOAT = .25; CLEARCOAT_ROUGHNESS = .02;
}
