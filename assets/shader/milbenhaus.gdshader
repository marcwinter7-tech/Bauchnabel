shader_type spatial;
// Milbenhaeuser. COLOR.rgb = Farbe, a = Umgebungsschatten; UV = Glanz, Metall; UV2 = Leuchten, Art / 8 (siehe bau/stadt.py)
// Zusatzwerte je Haus: r = Licht im Fenster, g = Staub, b = Wackeln (Haus schuettelt sich frei), a = Zufall (Farbe, Schornstein, Fahne)
render_mode ambient_light_disabled;
#include "gemeinsam.gdshaderinc"
#include "metall.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform float einzeln = 0.; uniform vec4 einzelwerte = vec4(1., 0., 0., .3);
uniform vec3 waende[8]; uniform vec3 staub : source_color = vec3(.42, .37, .42); uniform vec3 fensterlicht : source_color = vec3(1., .62, .24); uniform float kraft = 2.3; uniform float raumlicht_kraft = 2.4; uniform float zeit_faktor = 1.;
uniform sampler2D filz : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D filzrelief : filter_linear_mipmap_anisotropic, repeat_enable; // der Staub ist derselbe Filz wie die Kruste, sonst sind Daecher von nahem leere graue Flaechen
varying vec3 wp; varying vec3 op; varying vec3 on; varying mat3 tb; varying flat vec4 iw; varying flat float art; varying flat vec3 wand; varying vec4 vc;
const mat3 D1 = mat3(vec3(.36, .48, -.80), vec3(-.80, .60, 0.), vec3(.48, .64, .60)); const mat3 D2 = mat3(vec3(.60, 0., .80), vec3(-.64, .60, .48), vec3(-.48, -.80, .36));
float h1(float x) { return fract(sin(x * 91.7 + 3.1) * 4375.5453); }
void vertex() {
	iw = mix(INSTANCE_CUSTOM, einzelwerte, einzeln); art = floor(UV2.y * 8. + .5); vc = COLOR; op = VERTEX; on = NORMAL; wand = waende[int(floor(h1(iw.a) * 7.999))];
	if ((art == 4. && h1(iw.a + .31) > .75) || (art == 5. && h1(iw.a + .57) > .62)) VERTEX = vec3(0., .5, 0.);
	else { if (art == 5.) { float w = sin(TIME * 3.1 + op.x * 5. + op.z * 7. + iw.a * 40.) * .035 * smoothstep(1.4, 2.2, op.y); VERTEX.z += w; }
		float s = iw.b * max(VERTEX.y, 0.); VERTEX.x += sin(TIME * 41. + iw.a * 9.) * .035 * s; VERTEX.z += sin(TIME * 47. + 1.) * .028 * s; }
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	tb = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz));
}
float fbm(vec3 p) { return texture(rausch, D1 * p).r * .6 + texture(rausch, D2 * p * 2.13 + .3).r * .4; }
vec4 t3(float l, vec3 q) { return textureLod(rausch, q, l); }
float fbl(float l, vec3 p) { return t3(l, D1 * p).r * .6 + t3(l, D2 * p * 2.13 + .3).r * .4; } // feste Stufe: in Verzweigungen kennt die Grafikkarte keine Ableitungen, sonst Kloetzchen
void fragment() { vec3 dpx = dFdx(op) / 1.9, dpy = dFdy(op) / 1.9;
	vec3 n = normalize(on), p = op; float fern = length(VERTEX), lo = max(0., log2(fern * .0019 * 64. * 5.)), gross = fbm(p * .55 + iw.a * 5.), fein = fbm(p * 2.7), ao = vc.a; vec3 a = vc.rgb; float r = 1. - UV.x, me = UV.y, det = smoothstep(26., 7., fern);
	if (art == 1. || art == 6.) a *= wand; a *= mix(.86, 1.10, gross);
	float wi = atan(p.x, p.z), ra = length(p.xz);
	if (art == 1.) { float f = t3(lo, D1 * p * 7.).r * .6 + t3(lo, D2 * p * 11.).r * .4; a *= mix(1., mix(.82, 1.12, f), det); n = normalize(n + (vec3(fbl(lo, p * 6. + .1), fbl(lo, p * 6. + .4), fbl(lo, p * 6. + .7)) - .5) * .5 * det); r = max(r, .7); }
	else if (art == 2.) { // Noppen im Fingerhut, im Versatz um die Achse
		vec2 u = vec2(wi / TAU * 40., p.y * 6.4); u.x += .5 * mod(floor(u.y), 2.); vec2 q = fract(u) - .5; float d = length(q * vec2(1., 1.)), zone = step(.55, p.y) * step(p.y, 2.0); float m = smoothstep(.36, .10, d) * zone; vec3 e1 = normalize(vec3(p.z, 0., -p.x)); n = normalize(n + (e1 * q.x + vec3(0., q.y, 0.)) * 2.6 * smoothstep(.40, .30, d) * smoothstep(.02, .2, d) * zone * smoothstep(40., 14., fern)); a *= mix(1., .55, m); ao *= mix(1., .7, m); r = mix(r, .55, fein * .5); a *= mix(.75, 1.1, fbm(p * 1.4)); }
	else if (art == 3.) { // Strickmaschen
		vec2 u = vec2(wi / TAU * 46., p.y * 9.5); float s = abs(fract(u.x) - .5) * 2.; u.y += s * .55; float reihe = abs(fract(u.y) - .5) * 2., nah = smoothstep(24., 8., fern); float m = (1. - reihe) * (1. - pow(abs(s - .5) * 2., 2.)); a *= mix(1., mix(.45, 1.18, smoothstep(.0, .6, m)), nah); n = normalize(n + vec3(0., 1., 0.) * (fract(u.y) - .5) * -.8 * nah); r = 1.; }
	else if (art == 6.) { vec2 u = vec2(wi, p.y * 19.35); float f = abs(fract(u.y) - .5) * 2.; a *= mix(1., mix(1.12, .50, smoothstep(.45, 1., f)), smoothstep(30., 9., fern)); a *= .86 + .28 * t3(lo, vec3(wi * 6. + p.y * 60., p.y * 4., 0.)).r; r = 1.; }
	else if (art == 7.) { float l = smoothstep(.43, .36, fbl(lo, D2 * p * vec3(1.6, 1.0, 1.6))) + smoothstep(.36, .30, t3(lo, D1 * p * vec3(4.2, 2.8, 4.2) + .3).r) * .7; a *= mix(1., .42, clamp(l, 0., 1.)) * mix(.85, 1.15, fbl(lo, p * 3.1)); r = .92; }
	else if (art == 8.) { vec3 q = p * vec3(2.6, .5, 2.6); float m = t3(lo, q + fbl(lo, p * .8) * .4).r; a = mix(a, a * a * 1.3, smoothstep(.46, .62, m) * .75); r = mix(r, .8, .5); }
	else if (art == 9.) { float f = fbl(lo, p * 5.) * .6 + t3(lo, D1 * p * 15.).r * .4; a *= mix(.75, 1.2, smoothstep(.3, .7, mix(.5, f, det))) * mix(.8, 1.12, fbl(lo, p * .7)); n = normalize(n + (vec3(fbl(lo, p * 7. + .1), fbl(lo, p * 7. + .4), fbl(lo, p * 7. + .7)) - .5) * .9 * det); r = 1.; }
	else if (art == 10.) { vec2 u = p.xz * 26. + p.y * 9.; float g = abs(fract(u.x) - .5) + abs(fract(u.y + p.z * 0.) - .5); a *= mix(1., mix(.84, 1.08, g), smoothstep(16., 5., fern)) * mix(.88, 1.06, fbl(lo, p * 1.1)); r = .8; }
	else if (me > .5) { a *= mix(.72, 1.08, fbl(lo, p * 1.8)); r = clamp(r * mix(.7, 1.8, fein), .12, .7); }
	// Staub liegt oben und in den Ecken
	float o = n.y * .55 + .45, st = iw.g * 1.35 - .28 + (o - .55) * .9 * iw.g + (1. - ao) * .35 * iw.g + (gross - .5) * .8 * step(.01, iw.g) + (fein - .5) * .5 * step(.01, iw.g), s = smoothstep(.28, .52, st) * step(.02, iw.g); vec3 sf = staub * mix(.66, 1.2, mix(gross, s > .004 ? fbl(lo, p * 2.3) : gross, det)); vec3 fk = vec3(0.); float fz_ = smoothstep(46., 20., fern) * s;
	if (fz_ > .01) { vec3 b = pow(abs(n), vec3(4.)); b = max(b / (b.x + b.y + b.z) - .14, 0.); b /= b.x + b.y + b.z; // meist nur eine Richtung, das spart Texturzugriffe
	 vec3 q = p / 1.9 + iw.a * 3.; vec4 f = vec4(0.);
		if (b.x > 0.) { f += textureGrad(filz, q.zy, dpx.zy, dpy.zy) * b.x; vec2 k = textureGrad(filzrelief, q.zy, dpx.zy, dpy.zy).rg; fk += vec3(0., 1. - 2. * k.g, k.r * 2. - 1.) * b.x; }
		if (b.y > 0.) { f += textureGrad(filz, q.xz, dpx.xz, dpy.xz) * b.y; vec2 k = textureGrad(filzrelief, q.xz, dpx.xz, dpy.xz).rg; fk += vec3(k.r * 2. - 1., 0., 1. - 2. * k.g) * b.y; }
		if (b.z > 0.) { f += textureGrad(filz, q.xy, dpx.xy, dpy.xy) * b.z; vec2 k = textureGrad(filzrelief, q.xy, dpx.xy, dpy.xy).rg; fk += vec3(k.r * 2. - 1., 1. - 2. * k.g, 0.) * b.z; }
		float hl = dot(f.rgb, vec3(.35, .45, .2)); sf *= mix(1., .42 + 1.6 * hl, fz_); sf = mix(sf, f.rgb * .8, fz_ * .16 * smoothstep(.50, .62, gross)); fk *= fz_; }
	if (s > .004) { a = mix(a, sf, s); r = mix(r, 1., s); me *= 1. - s; n = normalize(n + (vec3(fbl(lo, p * 1.9 + .2), fbl(lo, p * 1.9 + .5), fbl(lo, p * 1.9 + .8)) - .5) * 1.3 * s * mix(.25, 1., det) + fk * .5); }
	float le = UV2.x, raumlicht = le < .3 ? le / .28 : 0., an = clamp(iw.r, 0., 1.) * (1. - s * .85), fl = .92 + .08 * sin(TIME * (2.1 + iw.a) + iw.a * 50.) * sin(TIME * 5.3 + iw.a * 20.); vec3 em = a * fensterlicht * raumlicht * raumlicht_kraft * iw.r * fl;
	if (le > .3) { vec3 aus = vec3(.05, .07, .10) * mix(.7, 1.3, gross); float raum = mix(.45, 1.3, smoothstep(.36, .62, fbl(lo - 2., p * vec3(1.3, 1.9, 1.3) + iw.a * 3.))); a = mix(mix(aus, sf, s), vec3(.25, .13, .05), an); em = (le > .85 ? fensterlicht * raum : fensterlicht * vec3(1., .92, .80) * .95) * kraft * an * fl; r = mix(.18, .5, an); r = mix(r, 1., s); ao = 1.; }
	vec3 wn = normalize(tb * n); if (!FRONT_FACING) wn = -wn; vec3 vw = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.)).xyz); NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.)).xyz); float ra_ = pow(1. - clamp(dot(wn, vw), 0., 1.), 3.); bool st_ = art == 1. || art == 3. || art == 6. || art > 8.5;
	em += mix(a * umgebungslicht(wp, wn) * mix(.22, 1.06, ao) * (1. + (st_ ? ra_ * 1.4 : 0.)) + (st_ ? 0. : 1.) * umgebungslicht(wp, reflect(-vw, wn)) * (.03 + .5 * ra_) * (1. - r) * ao, metall_glanz(rausch, a, wn, vw, wp, ao), me);
	ALBEDO = a * (1. - .55 * me); ROUGHNESS = clamp(r, .06, 1.); SPECULAR = .5; AO = mix(.3, 1., ao); AO_LIGHT_AFFECT = .6; EMISSION = em; BACKLIGHT = (art == 5. ? .5 : art == 10. ? .35 : 0.) * a;
}
void light() { float so = sonne_da(LIGHT_IS_DIRECTIONAL, wp.y); float n = dot(NORMAL, LIGHT); DIFFUSE_LIGHT += so * (clamp((n + .15) / 1.15, 0., 1.) + BACKLIGHT * clamp(-n, 0., 1.)) * ATTENUATION * LIGHT_COLOR / PI; vec3 h = normalize(LIGHT + VIEW + 1e-5); float a2 = pow(ROUGHNESS, 4.), nh = clamp(dot(NORMAL, h), 0., 1.), q = nh * nh * (a2 - 1.) + 1.; SPECULAR_LIGHT += so * min(SPECULAR_AMOUNT * .25 * a2 / (q * q), 2.) * max(n, 0.) * ATTENUATION * LIGHT_COLOR / PI; }
