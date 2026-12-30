shader_type spatial;
// Hohe Gassaeule beim Orgelakkord: Quadrat 1 x 1 (Mitte unten am Ursprung ist Sache des Codes: Lage = Fuss, Groesse x = Breite, y = Hoehe), dreht sich um die Hochachse zur Kamera
render_mode unshaded, skip_vertex_transform, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform sampler2D tiefe : hint_depth_texture, filter_nearest; uniform float kraft : hint_range(0., 1.) = 1.;
uniform vec3 hell : source_color = vec3(.88, .98, .60); uniform vec3 mitte : source_color = vec3(.46, .80, .26); uniform vec3 rand_ : source_color = vec3(.08, .36, .24); instance uniform float einzeln : hint_range(0., 1.) = 1.; instance uniform float zufall = 0.;
varying float br; varying float ho; varying float bw;
void vertex() { vec3 m = MODEL_MATRIX[3].xyz; br = length(MODEL_MATRIX[0].xyz); ho = length(MODEL_MATRIX[1].xyz); vec3 z = CAMERA_POSITION_WORLD - m; z.y = 0.; z = normalize(z + 1e-4); vec3 r = vec3(z.z, 0., -z.x); float u = VERTEX.y + .5; float k = kraft * einzeln; bw = br * (1.15 + 1.5 * sqrt(u) + 1.2 * u); vec3 q = m + r * VERTEX.x * bw + vec3(0., u * ho * k, 0.) + r * sin(u * 5. - TIME * 2.6 + zufall * 7.) * .45 * br * u; VERTEX = (VIEW_MATRIX * vec4(q, 1.)).xyz; POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.); }
// quellender Rauch in Metern: grosse Ballen steigen langsam, kleine schneller; die Tiefe woelbt sich wie ein Rohr nach vorn
float ballen(vec2 m, float rund) { vec3 p = vec3(m.x * .105, m.y * .075 - TIME * .42, zufall * 3.7 + rund * .16); return texture(rausch, p).r * .58 + texture(rausch, p * vec3(2.3, 2.5, 2.) + vec3(.3, -TIME * .22, .4)).r * .29 + texture(rausch, p * 5.3 - vec3(0., TIME * .5, 0.)).r * .13; }
void fragment() {
	float x = UV.x * 2. - 1., u = 1. - UV.y; float k = kraft * einzeln; vec2 m = vec2(x * bw * .5, u * ho * k); float rund = sqrt(max(1. - x * x, 0.)); float n = ballen(m, rund), o = ballen(m + vec2(.28, .42), rund);
	float f = smoothstep(.0, .30, rund - .50 + (n - .5) * (4.2 + 1.6 * u)) * smoothstep(1., .5, u + (n - .5) * .9) * smoothstep(0., .012, u) * smoothstep(1., .82, abs(x));
	float l = clamp(.40 + x * .26 + (n - o) * 8. + (n - .5) * 2.6, 0., 1.); vec3 a = l < .5 ? mix(rand_, mitte, l * 2.) : mix(mitte, hell, l * 2. - 1.); float kern = smoothstep(.55, 1., rund) * smoothstep(.40, .0, u); a = mix(a, hell * 1.35, kern * .6); // unten faucht es hell heraus
	vec4 s = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2. - 1., texture(tiefe, SCREEN_UV).r, 1.); float w = -s.z / s.w + VERTEX.z;
	ALBEDO = a; ALPHA = clamp(f * .93 * smoothstep(0., 2.6, w) * smoothstep(0., .12, k), 0., 1.);
}
