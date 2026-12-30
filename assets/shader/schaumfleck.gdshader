shader_type spatial;
// Schaumhaufen auf Schlamm. Netz: Look.schaumfleck_netz(). Je Instanz: r = Groesse 0..1, g = Alter 0..1 (sackt zusammen, wird braun), a = Zufall
render_mode ambient_light_disabled, cull_back;
#include "gemeinsam.gdshaderinc"
#include "schaum.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform vec3 weiss : source_color = vec3(.925, .886, .824); uniform vec3 braun : source_color = vec3(.29, .225, .19);
varying vec3 w; varying flat vec4 cu; varying float rand; varying vec2 op;
float hoch(vec2 p, vec4 c) { float r = length(p); float a = atan(p.y, p.x); float g = c.r * (.84 + .09 * sin(a * 3. + c.a * 20.) + .06 * sin(a * 5. + c.a * 50.)); float k = clamp(1. - r * r / max(g * g, .0001), 0., 1.); float l = schaumhauben(p * 1.5 + c.a * 9.).x; return pow(k, .5) * (.10 + .62 * l) * c.r * (1. - .75 * c.g); }
void vertex() { cu = INSTANCE_CUSTOM; vec2 p = VERTEX.xz; op = p; float h = hoch(p, cu), e = .04; VERTEX.y = h - .03; rand = h; NORMAL = normalize(vec3(hoch(p - vec2(e, 0.), cu) - hoch(p + vec2(e, 0.), cu), 2. * e, hoch(p - vec2(0., e), cu) - hoch(p + vec2(0., e), cu))); w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; NORMAL = normalize(MODEL_NORMAL_MATRIX * NORMAL); NORMAL = normalize((inverse(mat3(MODEL_MATRIX)) * NORMAL)); }
void fragment() { vec3 b = schaumblaeschen(op * 11., 2); float in_ = rand / max(cu.r, .1) / (1. - .7 * cu.g); if (in_ < .05 + .05 * (1. - b.x)) discard; vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.)).xyz); n = normalize(n + vec3(b.y, 0., b.z) * .09); vec3 a = schaumton(weiss, b.x, smoothstep(.1, .6, in_), smoothstep(.05, .30, in_)); a = mix(a, braun * mix(.95, 1.08, b.x), smoothstep(.2, 1., cu.g + (texture(rausch, w * .5).r - .5) * .5)); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz); ALBEDO = a; ROUGHNESS = .8; SPECULAR = .2; EMISSION = a * umgebungslicht(w, n) * mix(.85, 1.35, smoothstep(.05, .5, in_)); }
void light() { float n = dot(NORMAL, LIGHT); vec3 wr = vec3(.75, .68, .60); DIFFUSE_LIGHT += .72 * clamp((n + wr) / (1.1 + wr), 0., 1.) * ATTENUATION * LIGHT_COLOR / PI; }
