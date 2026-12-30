shader_type spatial;
// Schicht 12: der rostige Bogen, Scheitel des Piercingrings. Alter Rost in Schollen, oben laeuft Glitzermoor darueber. trocken 0..1 = das Moor darauf ist getrocknet (wie am Boden)
render_mode ambient_light_disabled;
#include "gemeinsam.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable;
#include "moor.gdshaderinc"
uniform vec3 rost_dunkel : source_color = vec3(.16, .095, .13); uniform vec3 rost : source_color = vec3(.33, .185, .19); uniform vec3 rost_hell : source_color = vec3(.55, .36, .33); uniform vec3 stahl : source_color = vec3(.36, .34, .42); uniform float trocken : hint_range(0., 1.) = 0.;
varying vec3 wp; varying vec3 wn; varying vec4 co; varying vec2 me; varying vec3 fl_n; varying float fl_a; varying float glatt_;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); co = COLOR; me = UV; VERTEX.y += boden_versatz(wp.xz); }
const mat3 RD = mat3(vec3(.36, .48, -.80), vec3(-.80, .60, 0.), vec3(.48, .64, .60)); // gedreht, sonst sieht man das Raster des Rauschens
float narbe(vec3 p) { p = RD * p; return texture(rausch, p * .55).r * .5 + texture(rausch, (RD * p) * 1.3 + .2).r * .3 + texture(rausch, (RD * RD * p) * 2.9 + .6).r * .2; }
void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp); vec3 n0 = normalize(wn); float f1 = texture(rausch, wp * .9).r - .5, f2 = texture(rausch, wp * 2.7 + .3).r - .5; float s = (co.r - .5) + f1 * .10 + f2 * .03; float px = fwidth(s); float mo = smoothstep(-px, px, s);
	// Rost: Schollen in drei Toenen, Narben, an den Kanten blanker Stahl
	float e = .05; float b0 = narbe(wp); vec3 g = vec3(narbe(wp + vec3(e, 0., 0.)), narbe(wp + vec3(0., e, 0.)), narbe(wp + vec3(0., 0., e))) - b0; vec3 nr = normalize(n0 - (g - n0 * dot(g, n0)) * 2.6);
	float t = clamp(co.g * .75 + (b0 - .5) * 1.8 + .22, 0., 1.); vec3 ar = mix(rost_dunkel, rost, smoothstep(.10, .55, t)); ar = mix(ar, rost_hell, smoothstep(.62, .98, t) * .6); float blank = smoothstep(.60, .68, texture(rausch, wp * .33 + .6).r + f2 * .35) * (1. - mo); ar = mix(ar, stahl * (.8 + .5 * f1), blank * .8);
	vec2 sl = schlieren(wp * 1.4); vec3 am = moorfarbe(sl); vec3 gm = vec3(texture(rausch, (wp + vec3(.1, 0., 0.)) * .5).r, texture(rausch, (wp + vec3(0., .1, 0.)) * .5).r, texture(rausch, (wp + vec3(0., 0., .1)) * .5).r) - texture(rausch, wp * .5).r; vec3 nm = normalize(n0 - (gm - n0 * dot(gm, n0)) * 1.6); float pu = smoothstep(.1, .7, trocken + f1 * .4); am = mix(am, moor_trocken * .95, pu);
	vec3 a = mix(ar, am, mo); vec3 n = normalize(mix(nr, nm, mo)); glatt_ = mo * (1. - pu); vec3 u = umgebungslicht(wp, n); vec3 mn; float da; vec3 gl = glitzern(wp, n, v, .017, .85, u + hell * .1, mn, da); float lose = step(.72, texture(rausch, wp * .7 + .9).r + f2 * .3) * .5; fl_n = mn; fl_a = da * max(mo, lose); vec3 r = reflect(-v, n); float nv = clamp(dot(n, v), 0., 1.), fr = .045 + .955 * pow(1. - nv, 5.); float st = smoothstep(.47, .60, texture(rausch, r * .24 + .5).r);
	vec3 em = a * u * co.b * mix(1., 1.05, mo); em += gl * fl_a * .9; em += glatt_ * (disco(r) * min(fr * 1.4 + .05, .8) + (u * .6 + .035) * st * (.12 + fr)); em += blank * .8 * (disco(r) * .25 + u * st * .5) * co.b + moor_hell * moor_rosa * hell * .12 * mo;
	ALBEDO = a; ROUGHNESS = mix(mix(.85, .4, blank), mix(.14, .85, pu), mo); METALLIC = 0.; SPECULAR = .4; AO = co.b; AO_LIGHT_AFFECT = .6; NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz); EMISSION = clamp(em, 0., 7.); roentgen_an(ALBEDO, EMISSION, n, v, 0., wp); }
void light() { vec3 lk = ATTENUATION * LIGHT_COLOR / PI; lk /= 1. + .20 * max(lk.r, max(lk.g, lk.b)); vec3 hv = normalize(LIGHT + VIEW + 1e-5); float nh = clamp(dot(NORMAL, hv), 0., 1.), nl = dot(NORMAL, LIGHT); DIFFUSE_LIGHT += lk * clamp((nl + .15) / 1.15, 0., 1.); vec3 fv = normalize((VIEW_MATRIX * vec4(fl_n, 0.)).xyz + 1e-5); SPECULAR_LIGHT += lk * step(0., nl) * (glatt_ * (pow(nh, 45.) * .16 + pow(nh, 420.) * 1.2) + (1. - ROUGHNESS) * (1. - glatt_) * pow(nh, 18.) * .3 + fl_a * pow(clamp(dot(fv, hv), 0., 1.), 60.) * 5.); }
