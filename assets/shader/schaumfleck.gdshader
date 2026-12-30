shader_type spatial;
// Schaumhaufen auf Schlamm. Netz: Look.schaumfleck_netz(). Je Instanz: r = Groesse 0..1, g = Alter 0..1 (sackt zusammen, wird braun), a = Zufall
render_mode ambient_light_disabled, cull_back;
#include "gemeinsam.gdshaderinc"
#include "schaum.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform vec3 weiss : source_color = vec3(.86, .88, .90); uniform vec3 braun : source_color = vec3(.42, .32, .27);
varying vec3 w; varying flat vec4 cu; varying float rand;
float hoch(vec2 p, vec4 c) { float r = length(p); float a = atan(p.y, p.x); float g = c.r * (.72 + .28 * sin(a * 3. + c.a * 20.) * .6 + .10 * sin(a * 7. + c.a * 50.)); float k = clamp(1. - r * r / max(g * g, .0001), 0., 1.); float l = textureLod(rausch, vec3(p * .55 + c.a * 9., .3), 0.).r; return pow(k, .55) * (.16 + .62 * smoothstep(.3, .7, l)) * c.r * (1. - .75 * c.g); }
void vertex() { cu = INSTANCE_CUSTOM; vec2 p = VERTEX.xz; float h = hoch(p, cu), e = .04; VERTEX.y = h - .03; rand = h; NORMAL = normalize(vec3(hoch(p - vec2(e, 0.), cu) - hoch(p + vec2(e, 0.), cu), 2. * e, hoch(p - vec2(0., e), cu) - hoch(p + vec2(0., e), cu))); w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; NORMAL = normalize(MODEL_NORMAL_MATRIX * NORMAL); NORMAL = normalize((inverse(mat3(MODEL_MATRIX)) * NORMAL)); }
void fragment() { vec3 b = schaumblaeschen(w.xz + w.y * .4, 3); if (rand < .035 + .05 * (1. - b.x)) discard; vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.)).xyz); n = normalize(n + vec3(b.y, 0., b.z) * .8); vec3 a = mix(weiss, braun, smoothstep(.2, 1., cu.g + (texture(rausch, w * .5).r - .5) * .5)) * mix(vec3(.60, .68, .74), vec3(1.), smoothstep(.15, .8, b.x)); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz); ALBEDO = a; ROUGHNESS = .38; SPECULAR = .5; EMISSION = a * umgebungslicht(w, n) * mix(.6, 1.1, b.x); }
