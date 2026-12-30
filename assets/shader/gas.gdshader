shader_type spatial;
// Weiches Gas: ein Quadrat je Wolke, darin wird eine Kugel aus Rauschen durchlaufen. Weiche Raender an Haut und Kruste ueber die Tiefe.
// MultiMesh aus QuadMesh 2 x 2, Groesse der Lage = Radius in m. INSTANCE_CUSTOM: r = Zufall, g = Dichte 0..1, b = rosa 0..1 (Lachgas), a = Glimmen 0..1 (kurz vor dem Zuenden)
render_mode unshaded, skip_vertex_transform, blend_mix, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
#include "gas.gdshaderinc"
uniform float dichte = 1.; uniform float rosa = 0.; uniform float glimmen = 0.; uniform vec3 wind = vec3(.4, 0., .2);
varying flat vec4 cu; varying flat vec3 mi; varying flat float ra;
void vertex() { cu = INSTANCE_CUSTOM; mi = (VIEW_MATRIX * MODEL_MATRIX * vec4(0., 0., 0., 1.)).xyz; ra = length(MODEL_MATRIX[0].xyz); float a = length(mi); vec3 v = normalize(mi), r = normalize(cross(v, vec3(0., 1., .001))), o = cross(r, v); float weite = ra * 1.12 / sqrt(max(1. - ra * ra * 1.25 / max(a * a, ra * ra * 1.3), .06)); vec3 q = mi + (r * VERTEX.x + o * VERTEX.y) * weite; if (a < ra * 1.6) q = vec3(VERTEX.xy * 6., -1.); POSITION = PROJECTION_MATRIX * vec4(q, 1.); VERTEX = q; }
// 0 aussen bis 1 im Kern, laeuft zum Rand ganz weich aus
float form(vec3 p, float z) { float r = length(p * vec3(1., 1.22, 1.)); vec3 q = p * .40 * (.6 + .12 * ra) + z * 11. - wind * TIME * .045 + vec3(0., -TIME * .02, 0.); float n = quell(q); float g = clamp((1. - r) * 1.15 + (n - .5) * 3.0 - .34, 0., 1.); return g * g * (3. - 2. * g) * smoothstep(1., .45, r); }
void fragment() {
	vec3 d = normalize(VERTEX); float b = dot(d, mi), c = dot(mi, mi) - ra * ra, h = b * b - c; if (h <= 0.) discard; h = sqrt(h); vec4 s = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2. - 1., textureLod(tiefe, SCREEN_UV, 0.).r, 1.); float weit = length(s.xyz / s.w); float t0 = max(b - h, .15), t1 = min(b + h, weit); if (t1 <= t0) discard;
	mat3 zu = mat3(INV_VIEW_MATRIX); const int N = 16; float dt = (t1 - t0) / float(N); float durch = 1.; vec3 f = vec3(0.); float ro = clamp(max(rosa, cu.b), 0., 1.), gl = clamp(max(glimmen, cu.a), 0., 1.); vec3 H = mix(hell, rosa_hell, ro), M = mix(mitte, rosa_mitte, ro), S = mix(schatten, rosa_schatten, ro); float stufe = gitter(FRAGCOORD.xy);
	for (int i = 0; i < N; i++) { float t = t0 + (float(i) + stufe) * dt; vec3 p = zu * (d * t - mi) / ra; float g = form(p, cu.r); if (g < .004) continue;
		float oben = form(p + vec3(.14, .30, .08), cu.r); float l = clamp(.80 + p.y * .32 - oben * 1.35 + (g - oben) * .55, 0., 1.); vec3 k = gasfarbe(l, H, M, S); // was ueber der Stelle liegt, wirft Schatten hinein
		k += (M * 1.4 + H * .5) * gl * (.35 + g); float al = 1. - exp(-g * dt * (.95 + 1.7 / ra) * dichte * cu.g * smoothstep(0., 1.3, weit - t) * smoothstep(.2, 2.2, t)); f += k * al * durch; durch *= 1. - al; if (durch < .03) break; }
	float a = 1. - durch; ALBEDO = f / max(a, .001); ALPHA = a * .92; }
