shader_type spatial;
// Hohe Gassaeule beim Orgelakkord: ein Quadrat zur Kamera, darin wird ein aufquellender Schlauch durchlaufen (wie bei gas). Lage = Fuss, Groesse x = Breite, y = Hoehe
render_mode unshaded, skip_vertex_transform, blend_mix, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
#include "gas.gdshaderinc"
uniform float kraft : hint_range(0., 1.) = 1.; uniform float leuchten = 1.3; instance uniform float einzeln : hint_range(0., 1.) = 1.; instance uniform float zufall = 0.;
varying flat vec3 fuss; varying flat float br; varying flat float ho; varying flat float k;
float weite(float u) { return br * (.50 + .95 * sqrt(u) + .75 * u); } // Radius in der Hoehe u 0 bis 1
vec2 mitte_(float u) { return vec2(sin(u * 6. - TIME * 1.7 + zufall * 7.), cos(u * 5. - TIME * 1.3 + zufall * 4.)) * .30 * br * u; }
void vertex() { fuss = MODEL_MATRIX[3].xyz; br = length(MODEL_MATRIX[0].xyz); ho = length(MODEL_MATRIX[1].xyz); k = kraft * einzeln; vec3 z = CAMERA_POSITION_WORLD - fuss; z.y = 0.; z = normalize(z + 1e-4); vec3 r = vec3(z.z, 0., -z.x); float R = weite(1.) + .4 * br; vec3 q = fuss + z * R + r * VERTEX.x * R * 3.2 + vec3(0., (VERTEX.y + .5) * ho * k * 1.02, 0.); VERTEX = (VIEW_MATRIX * vec4(q, 1.)).xyz; POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.); }
float form(vec3 p, out float kern) { float u = clamp(p.y / max(ho * k, .01), 0., 1.); vec2 m = mitte_(u); float r = length(p.xz - m) / weite(u); vec3 q = vec3(p.x, p.y * .62 - TIME * 5.2, p.z) * .115 + zufall * 5.3; float n = quell(q); float g = clamp((1. - r) * 1.3 + (n - .5) * 3.7 - .30, 0., 1.); kern = smoothstep(.85, .1, r) * smoothstep(.55, .0, u); return g * g * (3. - 2. * g) * smoothstep(1.35, .55, r) * smoothstep(1., .55, u + (n - .5) * .8) * smoothstep(0., .015, u); }
void fragment() {
	vec3 o = CAMERA_POSITION_WORLD - fuss, d = normalize((INV_VIEW_MATRIX * vec4(normalize(VERTEX), 0.)).xyz); float R = weite(1.) * 1.15 + .3 * br; float A = dot(d.xz, d.xz), B = dot(o.xz, d.xz), C = dot(o.xz, o.xz) - R * R, D = B * B - A * C; if (D <= 0. || k < .003) discard; D = sqrt(D);
	vec4 s = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2. - 1., textureLod(tiefe, SCREEN_UV, 0.).r, 1.); float weit = length(s.xyz / s.w); float t0 = max((-B - D) / max(A, 1e-5), .2), t1 = min((-B + D) / max(A, 1e-5), weit); float ta = -o.y / (abs(d.y) < 1e-4 ? 1e-4 : d.y), tb = (ho * k - o.y) / (abs(d.y) < 1e-4 ? 1e-4 : d.y); t0 = max(t0, min(ta, tb)); t1 = min(t1, max(ta, tb)); if (t1 <= t0) discard;
	const int N = 20; float dt = (t1 - t0) / float(N), durch = 1., stufe = gitter(FRAGCOORD.xy); vec3 f = vec3(0.);
	for (int i = 0; i < N; i++) { float t = t0 + (float(i) + stufe) * dt; vec3 p = o + d * t; float ke, k2; float g = form(p, ke); if (g < .004) continue;
		float oben = form(p + vec3(.35, .75, .20), k2); vec3 c = gasfarbe(clamp(.74 - oben * 1.45 + (g - oben) * 1.1, 0., 1.), hell, mitte, schatten); c += (hell * vec3(1.15, 1.1, .7) * ke * 1.15 * (.35 + 1.3 * smoothstep(.2, .9, g)) + mitte * .30) * leuchten; // Glut aus dem Schlot scheint von innen durch
		float al = 1. - exp(-g * dt * (.95 / br + .16) * smoothstep(0., 1.2, weit - t)); f += c * al * durch; durch *= 1. - al; if (durch < .03) break; }
	float a = 1. - durch; ALBEDO = f / max(a, .001); ALPHA = a * .95 * smoothstep(0., .12, k);
}
