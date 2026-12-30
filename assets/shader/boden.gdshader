shader_type spatial;
// Boden der tiefen Schichten auf dem Hoehenfeld: gerenderte Kacheln, zweifach gedreht gemischt gegen Wiederholung. Hoehe wie in masse.gdshader (hoehen, halb, schritt)
render_mode ambient_light_disabled;
#include "gemeinsam.gdshaderinc"
uniform sampler2D hoehen : filter_linear, repeat_disable; uniform float halb = 20.; uniform float schritt = .5; uniform bool hoehenfeld = true;
uniform sampler2D bild : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D relief : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler3D rausch : filter_linear_mipmap, repeat_enable;
uniform float kachel = 6.; uniform float tiefe_m = .5; uniform bool ballenfarben = false; uniform vec3 farben[6] : source_color; uniform vec3 tonung : source_color = vec3(1.); uniform float weich = .0; uniform float mulden = .72; uniform float glatt_rau = .3;
varying vec3 wp; varying vec3 wn; varying vec3 on;
float h(vec2 p) { return texture(hoehen, (p + halb + schritt * .5) / (2. * halb + schritt)).r; }
void vertex() { if (hoehenfeld) { vec2 p = VERTEX.xz; VERTEX.y = h(p); NORMAL = normalize(vec3(h(p - vec2(schritt, 0.)) - h(p + vec2(schritt, 0.)), 2. * schritt, h(p - vec2(0., schritt)) - h(p + vec2(0., schritt)))); }
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); if (hoehenfeld) VERTEX.y += boden_versatz(wp.xz); }
struct Lage { vec3 a; vec3 n; float ao; float h; float g; };
vec3 ballen(vec3 a, float z) { float t = fract(floor(z * 24. + .5) * .2971 + .013); int i = t < .38 ? 0 : (t < .68 ? 1 : (t < .90 ? 2 : (t < .94 ? 3 : (t < .97 ? 4 : 5)))); return a * farben[i] * 2.1; }
Lage lage(vec2 uv, mat2 dr, vec2 blick, vec3 p) { vec2 u = dr * uv / kachel; mat2 rueck = transpose(dr); u += dr * blick * (textureLod(relief, u, 4.5).b - .55) * tiefe_m / kachel; vec4 r = texture(relief, u); vec4 f = texture(bild, u); Lage l; vec2 n = rueck * vec2(r.r * 2. - 1., -(r.g * 2. - 1.)); l.n = vec3(n.x, sqrt(max(.06, 1. - dot(n, n))), n.y); l.a = ballenfarben ? ballen(f.rgb, r.a) : f.rgb; l.ao = f.a; l.h = r.b; l.g = ballenfarben ? 0. : r.a; return l; }
void fragment() {
	vec3 gn = normalize(wn), v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.)).xyz); vec3 b = pow(abs(gn), vec3(6.)); b /= b.x + b.y + b.z; float d = length(VERTEX); float par = smoothstep(26., 8., d);
	vec2 blick = -v.xz / max(v.y, .6) * par * smoothstep(.75, .95, b.y); float m = texture(rausch, wp * .05).r * .7 + texture(rausch, wp * .16 + .3).r * .3;
	Lage a = lage(wp.xz, mat2(1.), blick, wp), c = lage(wp.xz + vec2(3.7, 1.3), mat2(vec2(.588, .809), vec2(-.809, .588)), blick, wp); float w = smoothstep(-.12, .12, (c.h - a.h) * .6 + (m - .5) * 2.4);
	vec3 al = mix(a.a, c.a, w), n = mix(a.n, c.n, w); float ao = mix(a.ao, c.ao, w), gl = mix(a.g, c.g, w), hh = mix(a.h, c.h, w);
	if (b.y < .93) { Lage s = b.x > b.z ? lage(wp.zy, mat2(1.), vec2(0.), wp) : lage(wp.xy, mat2(1.), vec2(0.), wp); vec3 sn = b.x > b.z ? vec3(s.n.y * sign(gn.x), -s.n.z, s.n.x) : vec3(s.n.x, -s.n.z, s.n.y * sign(gn.z)); float k = smoothstep(.35, .65, (1. - b.y) + (s.h - hh) * .4); al = mix(al, s.a, k); ao = mix(ao, s.ao, k); gl = mix(gl, s.g, k); hh = mix(hh, s.h, k); n = normalize(mix(normalize(vec3(n.x, 0., n.z) + gn * n.y), sn, k)); } else n = normalize(vec3(n.x, 0., n.z) + gn * n.y);
	al *= tonung * mix(.78, 1.18, m) * mix(mulden, 1.08, smoothstep(.1, .85, hh)); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz); ALBEDO = al; ROUGHNESS = mix(.92, glatt_rau, gl); SPECULAR = mix(.15, .5, gl); float rand = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 2.5);
	AO = ao; AO_LIGHT_AFFECT = .5; EMISSION = al * umgebungslicht(wp, n) * mix(.30, 1.08, ao) * (1. + weich * rand * 1.2);
}
void light() { float n = dot(NORMAL, LIGHT); vec3 wr = vec3(.10, .08, .06) + weich * .35; DIFFUSE_LIGHT += clamp((n + wr) / (1. + wr), 0., 1.) * ATTENUATION * LIGHT_COLOR / PI; vec3 hv = normalize(LIGHT + VIEW); float a2 = pow(ROUGHNESS, 4.), nh = clamp(dot(NORMAL, hv), 0., 1.), q = nh * nh * (a2 - 1.) + 1.; SPECULAR_LIGHT += SPECULAR_AMOUNT * .25 * a2 / (q * q) * max(n, 0.) * ATTENUATION * LIGHT_COLOR / PI; }
