shader_type spatial;
// Boden der Salzkathedrale: glatt wie gefrorenes Wasser. Spiegelt schwach (gemalter Raum und die Karte der Kristalle, keine zweite Kamera), darunter Tiefe und der Schatten des Urfussels
render_mode ambient_light_disabled;
#include "gemeinsam.gdshaderinc"
#include "salzraum.gdshaderinc"
uniform sampler2D hoehen : filter_linear, repeat_disable; uniform float halb = 20.; uniform float schritt = .5; uniform bool hoehenfeld = true;
uniform sampler2D karte : source_color, filter_linear_mipmap, repeat_disable, hint_default_transparent; // 40 x 40 m, Farbe der Kristalle, A = Hoehe / 12 m
uniform vec4 schatten = vec4(0., 0., 5., 0.); // Ort x, z, Halbmesser in m, Staerke 0..1 (der Urfussel liegt rund 4 m tief unter dem Salz)
uniform float hell_unten = 0.; // 0..1: vor dem Durchbruch wird es in der Mitte unter dem Boden hell
uniform vec3 tief : source_color = vec3(.12, .38, .52); uniform vec3 flach_ : source_color = vec3(.62, .88, .93); uniform vec3 frost : source_color = vec3(.93, .94, .97);
varying vec3 wp; varying vec3 wn; varying float matt;
float h(vec2 p) { return texture(hoehen, (p + halb + schritt * .5) / (2. * halb + schritt)).r; }
void vertex() { if (hoehenfeld) { vec2 p = VERTEX.xz; VERTEX.y = h(p); NORMAL = normalize(vec3(h(p - vec2(schritt, 0.)) - h(p + vec2(schritt, 0.)), 2. * schritt, h(p - vec2(0., schritt)) - h(p + vec2(0., schritt)))); } wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); if (hoehenfeld) VERTEX.y += boden_versatz(wp.xz); }
vec2 z2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
// Waben wie auf einem Salzsee: x = Abstand zum Rand, y = Zufall der Wabe
vec2 waben(vec2 p) { vec2 i = floor(p), f = fract(p); vec2 mr = vec2(0.); float m = 9., id = 0.; for (int y = -1; y < 2; y++) for (int x = -1; x < 2; x++) { vec2 g = vec2(float(x), float(y)); vec2 o = z2(i + g) * .8 + .1; vec2 r = g + o - f; float d = dot(r, r); if (d < m) { m = d; mr = r; id = o.x; } } float e = 9.; for (int y = -2; y < 3; y++) for (int x = -2; x < 3; x++) { vec2 g = vec2(float(x), float(y)); vec2 r = g + z2(i + g) * .8 + .1 - f; if (dot(mr - r, mr - r) > 1e-4) e = min(e, dot(.5 * (mr + r), normalize(r - mr))); } return vec2(e, id); }
void fragment() {
	vec3 gn = normalize(wn), v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.)).xyz); float d = length(VERTEX); vec2 ab = -v.xz / max(v.y, .22); // Blick laeuft unter die Oberflaeche weiter (Brechung schon eingerechnet)
	vec2 bl = ab * .70; float r1 = texture(rausch, wp * .055).r, r2 = texture(rausch, wp * .21 + .4).r; float fr = smoothstep(.55, .74, r1 * .72 + r2 * .28); // Reif in Flecken
	vec2 wv = waben(wp.xz * .42 + .35 * (vec2(r1, r2) - .5)); float px = fwidth(wv.x) + .004; float grat = 1. - smoothstep(.006, .016 + px, wv.x); grat *= .7 * smoothstep(.44, .62, texture(rausch, wp * .09 + .7).r) * smoothstep(26., 10., d);
	float dunkel_ = 0.;
	// Schichten in der Tiefe: Wolken, Risse und Luftblasen
	vec3 c = tief; float s3 = texture(rausch, vec3(wp.xz + bl * 3.4, 3.).xzy * vec3(.06, 1., .06)).r; c = mix(c, tief * 2.1, smoothstep(.38, .66, s3)); float mi = smoothstep(9., 0., length(wp.xz + bl * 4.)) * hell_unten; c += vec3(1.3, 1.2, 1.05) * mi;
	if (schatten.w > 0.) { vec2 q = wp.xz + bl * 4. - schatten.xy; q += (vec2(texture(rausch, vec3(q * .16, TIME * .010)).r, texture(rausch, vec3(q * .16, TIME * .010 + 5.)).r) - .5) * 1.6; float fl = texture(rausch, vec3(atan(q.y, q.x) * 1.6, length(q) * .05, 1.)).r; float s = smoothstep(1.18, .62, length(q) / schatten.z + (fl - .5) * .5); c = mix(c, vec3(.012, .016, .030), s * schatten.w); dunkel_ = s * schatten.w; }
	{ vec2 q = wp.xz + bl * 1.3; float w = smoothstep(.50, .72, texture(rausch, vec3(q * .13, .5)).r * .65 + texture(rausch, vec3(q * .42, 2.)).r * .35); c = mix(c, flach_ * .62, w * mix(.42, .22, dunkel_)); vec2 k = waben(q * .21 + 7. + .5 * (vec2(texture(rausch, vec3(q * .16, 1.)).r, texture(rausch, vec3(q * .16, 4.)).r) - .5)); float ri = smoothstep(.030, .0, k.x) + .35 * smoothstep(.16, .0, k.x) * step(.45, k.y); c += flach_ * ri * .42; }
	{ vec2 q = wp.xz + bl * .35; vec2 b = floor(q * 5.), e = fract(q * 5.) - .2 - .6 * z2(b); float gr = .03 + .11 * z2(b + 3.).x; float bla = step(.86, z2(b + 9.).y) * smoothstep(gr, gr * .75, length(e)) * smoothstep(12., 4., d); c += flach_ * bla * (.25 + .6 * smoothstep(gr * .4, gr * .95, length(e))); }
	vec3 um = umgebungslicht(wp, vec3(0., 1., 0.)); c *= dot(um, vec3(.33)) * 2.1;
	// Oberflaeche
	vec3 n = gn; { float e = .12; vec3 q = wp * .23; float a0 = texture(rausch, q).r; n = normalize(n + vec3(a0 - texture(rausch, q + vec3(e, 0., 0.)).r, 0., a0 - texture(rausch, q + vec3(0., 0., e)).r) * (.10 + .35 * fr)); }
	matt = clamp(fr * .9 + grat, 0., 1.); float fre = .05 + .95 * pow(1. - clamp(dot(n, v), 0., 1.), 5.); vec3 rd = reflect(-v, n); rd.y = max(rd.y, .02); vec3 sp = min(raum(rd, wp), vec3(1.6)); float kris = 0.;
	{ float jit = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(.06711056, .00583715)))); float t = .3 * (1. + .16 * jit); vec3 tr = vec3(0.); float da = 1.; for (int i = 0; i < 26; i++) { vec3 p = wp + rd * t; vec4 k = textureLod(karte, (p.xz + 20.) / 40., clamp(log2(1. + t * .5), .6, 3.4)); float hh = k.a * 12.; float tr_ = smoothstep(-.3 - t * .06, .7 + t * .14, hh - (p.y - wp.y)) * smoothstep(.02, .10, k.a); tr += da * tr_ * k.rgb / max(k.a, .02) * k.a * mix(.55, 1.25, clamp((p.y - wp.y) / max(hh, .1), 0., 1.)); da *= 1. - tr_; t *= 1.16; if (da < .05) break; } sp = mix(tr * mix(1., .25, nacht) * 1.1, sp, da); kris = 1. - da; }
	c = mix(c, sp, clamp(fre * 1.25 + .03 + .26 * kris, 0., 1.) * (1. - matt * .72));
	vec3 fro = frost * um * mix(.62, .92, r2); EMISSION = c * (1. - matt * .62) * mix(1., .72, dunkel_) + fro * matt * .62; ALBEDO = mix(vec3(.03, .05, .06), frost * .82, matt * .6 + .03);
	{ vec3 g = floor(wp * 22.); vec3 q = fract(sin(vec3(dot(g, vec3(12.9, 78.2, 37.7)), dot(g, vec3(39.3, 11.1, 83.1)), dot(g, vec3(73.1, 52.2, 9.1)))) * 43758.5); EMISSION += step(.985, q.x) * smoothstep(.45, .1, length(fract(wp.xz * 22.) - .5)) * pow(clamp(dot(normalize(q.yzx - vec3(.5, .1, .5)), normalize(v + vec3(.2, .7, .1))), 0., 1.), 30.) * 2.2 * smoothstep(12., 4., d) * max(1. - nacht * .93, 0.); }
	EMISSION *= mix(1., kathedralenlicht(wp + vec3(0., 4., 0.)), .8); EMISSION = mix(EMISSION, dunst * mix(1., .1, nacht), 1. - exp(-max(length(VERTEX) - 4., 0.) * dunst_dichte)); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz); ROUGHNESS = mix(.10, .62, matt); SPECULAR = mix(.5, .25, matt) * max(1. - nacht, 0.); EMISSION = clamp(EMISSION, 0., 8.); ALBEDO = clamp(ALBEDO, 0., 1.);
}
void light() { float at = clamp(ATTENUATION, 0., 3.) * sonne_da(LIGHT_IS_DIRECTIONAL, wp.y); float n = max(dot(NORMAL, LIGHT), 0.); DIFFUSE_LIGHT += n * at * LIGHT_COLOR / PI; vec3 q = normalize(LIGHT + VIEW + 1e-5); float nh = clamp(dot(NORMAL, q), 0., 1.); SPECULAR_LIGHT += (pow(nh, 260.) * 2.2 * (1. - matt) + pow(nh, 24.) * .07) * at * LIGHT_COLOR / PI; }
