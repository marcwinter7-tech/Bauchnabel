shader_type spatial;
// Fell des Urfussels, auch lose Urflusen und Nestknaeuel. Netze aus bau/urfell.py: Straehnen sind Baender aus Mittelpunkten (NORMAL = Richtung), hier zur Kamera gedreht. Aufbau wie im Haardschungel, nur silbrig, weich und in Locken.
// INSTANCE_CUSTOM: r = gelockert 0..1 (straeubt sich und zittert), g = Wind 0..1 (legt sich), a = Zufall
render_mode ambient_light_disabled, cull_disabled, skip_vertex_transform;
#include "gemeinsam.gdshaderinc"
#include "haar_biegen.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform sampler2D fhoehe : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tief : source_color = vec3(.17, .165, .19); uniform vec3 mitte : source_color = vec3(.43, .43, .48); uniform vec3 spitze : source_color = vec3(.74, .75, .80); uniform vec3 warm_ton : source_color = vec3(.80, .74, .66);
uniform vec3 faeden[7] : source_color; uniform float glanz = .55; uniform float atem = 0.; uniform vec3 schein_ort = vec3(0., -139., 0.); uniform vec3 schein_farbe : source_color = vec3(1., .72, .34); uniform float schein = 0.; uniform vec3 wind_hin = vec3(1., 0., 0.);
varying vec3 wp; varying vec3 ta; varying vec3 seite; varying float s; varying float q; varying float rnd; varying float licht_; varying flat float art; varying flat float fa; varying vec3 op;
void vertex() {
	art = COLOR.b; fa = floor(COLOR.g * 16. + .5); licht_ = COLOR.r; s = UV.y; q = UV.x; rnd = UV2.x; op = VERTEX; mat3 M = mat3(MODEL_MATRIX); float gr = length(M[1]); vec3 o = MODEL_MATRIX[3].xyz; float lo = clamp(INSTANCE_CUSTOM.r, 0., 1.), wi = clamp(INSTANCE_CUSTOM.g, 0., 1.), za = INSTANCE_CUSTOM.a;
	vec3 p = VERTEX; p.xz *= 1. + .30 * lo * min(p.y + .2, 1.); p.y += lo * (.10 + .34 * s) * step(.5, art); p += vec3(sin(TIME * 31. + za * 40. + rnd * 9.), 0., cos(TIME * 27. + rnd * 7.)) * .022 * lo * s;
	wp = o + M * p; vec3 t = normalize(M * NORMAL); float d = length(CAMERA_POSITION_WORLD - wp);
	// Wind und Atem laufen als Wellen durch das Fell, die Spitzen folgen spaeter
	vec2 w2 = wind_biegung(wp.xz, fract(za + rnd * .15), s); float we = s * s * gr; float bo = texture(rausch, wp * .045 - vec3(TIME * .10, 0., TIME * .06)).r - .5; vec3 v = vec3(w2.x, 0., w2.y) * .32 + wind_hin * wi * (.55 + 1.3 * bo + .10 * sin(TIME * 9. + rnd * 20.)) + vec3(0., -.25 * wi, 0.); v += normalize(M[1]) * atem * .10 * (.6 + bo); v -= t * dot(v, t) * .7; wp += v * we; t = normalize(t + v * s * 1.2);
	ta = t; vec3 bl = normalize(CAMERA_POSITION_WORLD - wp + 1e-5); seite = cross(t, bl); float sl = length(seite); seite = sl > 1e-3 ? seite / sl : vec3(1., 0., 0.);
	if (art > .5) { float br = max(UV2.y * gr * (1. - s * s * .9) * mix(.75, 1., smoothstep(0., .25, s)), d * .00050); wp += seite * q * br; } else { ta = normalize(M * vec3(.2, -.2, 1.)); }
	VERTEX = (VIEW_MATRIX * vec4(wp, 1.)).xyz; vec3 n = art > .5 ? normalize(cross(seite, t)) : normalize(M * NORMAL); if (art > .5 && dot(n, bl) < 0.) n = -n; NORMAL = normalize(mat3(VIEW_MATRIX) * n); POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.);
}
void fragment() {
	vec3 a; vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.)).xyz); vec3 vw = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.)).xyz);
	if (art > .5) { a = s < .45 ? mix(tief, mitte, smoothstep(0., .45, s)) : mix(mitte, spitze, smoothstep(.45, 1., s)); a = mix(a, warm_ton * dot(a, vec3(.4)) * 2.0, .55 * smoothstep(.55, .95, fract(rnd * 5.3))); a *= .72 + .55 * fract(rnd * 13.7); if (fa > .5) a = faeden[int(fa)] * mix(.55, 1.1, s) * (.8 + .4 * fract(rnd * 3.1)); n = normalize(n * sqrt(max(1. - q * q * .8, .05)) + seite * q * .85); }
	else { float h = texture(fhoehe, (op.xz + op.xy) * 1.1).r; a = mix(tief * .7, mitte * 1.05, h); if (!FRONT_FACING) n = -n; if (dot(n, vw) < 0.) n = -n; }
	if (!(dot(n, n) > .2)) n = vw; NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz); ALBEDO = clamp(a, 0., 2.); ROUGHNESS = .5; SPECULAR = .3; vec3 u = umgebungslicht(wp, normalize(n + vec3(0., .5, 0.)));
	vec3 zr = schein_ort - wp; float zd = length(zr); zr /= max(zd, .01); vec3 sch = schein_farbe * schein * (clamp(dot(n, zr) * .6 + .55, 0., 1.) + 1.2 * s * pow(clamp(dot(-vw, zr), 0., 1.), 3.)) * 14. / (14. + zd * zd); // Gold vom Ring, scheint durch die Spitzen
	EMISSION = clamp(a * (u + sch) * licht_, 0., 6.);
}
void light() { // Seidiger Glanz quer zur Straehne, zwei Streifen, dazu Licht, das durch die Spitzen scheint
	vec3 lk = ATTENUATION * LIGHT_COLOR / PI; lk /= 1. + .16 * max(lk.r, max(lk.g, lk.b)); // sehr nahe Lampen ueberstrahlen nicht
	vec3 T = normalize((VIEW_MATRIX * vec4(ta, 0.)).xyz); float nl = dot(NORMAL, LIGHT); float tl = sqrt(max(1. - dot(T, LIGHT) * dot(T, LIGHT), 0.)); float di = mix(clamp((nl + .35) / 1.35, 0., 1.), tl * .8, .45 * art); float geg = pow(clamp(dot(VIEW, -LIGHT), 0., 1.), 4.); vec3 at = lk * mix(.12, 1., licht_);
	DIFFUSE_LIGHT += (di + geg * 1.3 * s * art) * at; vec3 h = normalize(LIGHT + VIEW + 1e-5); float th = dot(T, h); float a1 = sqrt(max(1. - (th + .10) * (th + .10), 0.)), a2 = sqrt(max(1. - (th - .14) * (th - .14), 0.)); SPECULAR_LIGHT += (pow(a1, 90.) * .55 + pow(a2, 22.) * .30) * glanz * smoothstep(-.1, .5, nl) * art * smoothstep(.05, .5, s) * at * (.6 + .8 * fract(rnd * 9.1)); }
