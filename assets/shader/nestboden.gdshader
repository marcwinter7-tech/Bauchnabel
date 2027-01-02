shader_type spatial;
// Boden des Nestes: verfilztes Fell, plattgelegen, mit bunten Faeden und Resten aus allen Schichten. gold 0..1 = Schein des Rings aus der Mitte
render_mode ambient_light_disabled;
#include "gemeinsam.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform sampler2D fnormal : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D fhoehe : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D hoehen : filter_linear, repeat_disable; uniform float halb = 20.; uniform float schritt = .5; uniform bool hoehenfeld = true;
uniform float gold : hint_range(0., 1.) = 0.; uniform vec3 schein_ort = vec3(0., -139., 0.); uniform vec3 schein_farbe : source_color = vec3(1., .78, .50);
uniform vec3 dunkel : source_color = vec3(.17, .150, .160); uniform vec3 hell : source_color = vec3(.40, .385, .41); uniform vec3 faeden[7] : source_color;
varying vec3 wp; varying vec3 wn; varying float buckel;
float h(vec2 p) { return texture(hoehen, (p + halb + schritt * .5) / (2. * halb + schritt)).r; }
void vertex() { buckel = 0.; if (hoehenfeld) { vec2 p = VERTEX.xz; VERTEX.y = h(p); NORMAL = normalize(vec3(h(p - vec2(schritt, 0.)) - h(p + vec2(schritt, 0.)), 2. * schritt, h(p - vec2(0., schritt)) - h(p + vec2(0., schritt)))); buckel = clamp((h(p) * 4. - h(p + vec2(1., 0.)) - h(p - vec2(1., 0.)) - h(p + vec2(0., 1.)) - h(p - vec2(0., 1.))) * .8, -1., 1.); }
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); if (hoehenfeld) VERTEX.y += boden_versatz(wp.xz); }
vec3 nrm(vec2 t) { t = t * 2. - 1.; return vec3(t, sqrt(max(0., 1. - dot(t, t)))); }
// Einzelne lange Faeden: Linien eines verzerrten Feldes. Rueckgabe x = da, y = rund, z = Nummer
vec3 faden(vec2 p, float dreh, float mass, float dick) { float c = cos(dreh), s = sin(dreh); p = mat2(vec2(c, s), vec2(-s, c)) * p; float a = texture(rausch, vec3(p * .035, dreh)).r - .5, b = texture(rausch, vec3(p * .12, dreh + .3)).r - .5; float v = (p.y + a * 9. + b * 2.) / mass; float i = floor(v); float f = abs(fract(v) - .5) * mass; float da = step(.45, texture(rausch, vec3(p.x * .05 + i * .37, i * .61, dreh)).r); float px = fwidth(v) * mass; return vec3((1. - smoothstep(dick - px, dick + px, f)) * da * step(px, dick * 3.), sqrt(max(1. - f * f / (dick * dick), 0.)), i); }
void fragment() {
	vec3 n = normalize(wn); vec2 p = wp.xz; float d = length(VERTEX); float r = length(p); float w1 = texture(rausch, wp * .05).r, w2 = texture(rausch, wp * .17 + .3).r;
	// Filz: zwei verdrehte Lagen Fasern, dem Kreis nach gestrichen, weil er sich hier seit Jahren dreht
	float wi = atan(p.y, p.x); vec2 pol = vec2(wi * 3.0, r * .16); vec2 q1 = p * .55 + (w1 - .5) * 1.4, q2 = mat2(vec2(.6, .8), vec2(-.8, .6)) * p * .23 + (w2 - .5) * .8;
	vec2 h1 = texture(fhoehe, q1).rg, h2 = texture(fhoehe, q2).rg, h3 = texture(fhoehe, vec2(pol.x * 1.5, pol.y * 6.) * .35).rg; vec3 m = nrm(texture(fnormal, q1).xy) + nrm(texture(fnormal, q2).xy) * vec3(1.3, 1.3, 1.);
	float hoch = h1.x * .45 + h2.x * .55; vec3 a = mix(dunkel, hell, smoothstep(.25, .85, hoch) * .75 + .25 * h1.y); a *= mix(.72, 1.18, smoothstep(.35, .65, w1)); a = mix(a, a * vec3(1.12, .96, .82), smoothstep(.45, .65, w2)); a *= .85 + .3 * h3.x;
	float tie = mix(.45, 1., smoothstep(.15, .7, hoch)) * mix(.62, 1.12, smoothstep(-.5, .5, buckel)); vec3 k = vec3(m.x, 0., m.y) * .42;
	for (int i = 0; i < 4; i++) { float fi = float(i); vec3 f = faden(p + fi * 3.7, fi * 1.31 + .4, 2.3 + fi * .45, .022 + .012 * fract(fi * .37)); float nr = floor(1. + 6. * fract(sin(f.z * 12.98 + fi * 78.2) * 4375.8)); vec3 fc = faeden[int(clamp(nr, 1., 6.))]; float unter = smoothstep(.72, .55, hoch); f.x *= unter * smoothstep(24., 10., d); a = mix(a, fc * (.35 + .55 * f.y), f.x * .85); tie = mix(tie, .95, f.x); }
	n = normalize(n + k); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz); ALBEDO = a; ROUGHNESS = .92; SPECULAR = .12; AO = tie; AO_LIGHT_AFFECT = .8;
	vec3 zr = schein_ort - wp; float zd = length(zr); zr /= max(zd, .01); vec3 sch = schein_farbe * gold * (clamp(dot(n, zr) * .8 + .35, 0., 1.)) * 12. / (12. + zd * zd);
	EMISSION = a * (umgebungslicht(wp, n) + sch) * tie; }
void light() { vec3 lk = ATTENUATION * LIGHT_COLOR / PI; lk /= 1. + .16 * max(lk.r, max(lk.g, lk.b)); float n = dot(NORMAL, LIGHT); float fl = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 3.) * .35; DIFFUSE_LIGHT += (clamp((n + .25) / 1.25, 0., 1.) + fl * max(n + .3, 0.)) * lk; }
