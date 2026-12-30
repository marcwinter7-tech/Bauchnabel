shader_type spatial;
// Schicht 13: Rostplatten, Rostfelsen, Kruemel und Schuppen. INSTANCE_CUSTOM: r = Risse 0..1, g = Surren 0..1 (Rand zittert, am Rand rieselt es hell), b = Abtrag 0..1 (blaettert in Schollen von aussen nach innen ab), a = Zufall. INSTANCE_COLOR faerbt leicht
render_mode ambient_light_disabled, cull_disabled;
#include "gemeinsam.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable;
#include "rost.gdshaderinc"
uniform vec3 bruch : source_color = vec3(.76, .54, .43); uniform vec3 silber_blitz : source_color = vec3(1., .95, .90); uniform float mass = 1.35; uniform bool boden_folgen = false; uniform float flach = 0.;
varying vec3 wp; varying vec3 wn; varying vec3 op; varying vec2 uv_; varying float oben_; varying vec4 zu; varying vec3 ton_; varying float nass;
void vertex() { zu = INSTANCE_CUSTOM; ton_ = COLOR.rgb; oben_ = COLOR.r; ton_ = vec3(1.); uv_ = UV; op = VERTEX + zu.a * 17.; vec3 p = VERTEX; float r = UV.x; float w = atan(p.z, p.x); float stk = fract(sin(floor(w * 2.2 + zu.a * 9.) * 12.99) * 43758.5);
	p.y += zu.g * r * r * mass * (.022 * sin(TIME * 83. + w * 5. + zu.a * 40.) + .012 * sin(TIME * 127. + w * 9.)); p.xz *= 1. + zu.g * .008 * sin(TIME * 61. + zu.a * 9.); p.y += zu.r * r * r * .10 * mass * stk; // Risse heben die Schollen am Rand leicht an
	wp = (MODEL_MATRIX * vec4(p, 1.)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); VERTEX = p; if (boden_folgen) { vec4 o = MODEL_MATRIX * vec4(0., 0., 0., 1.); VERTEX += (inverse(MODEL_MATRIX) * vec4(0., boden_versatz(o.xz), 0., 0.)).xyz; } }
void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp); vec3 g = normalize(wn); if (!FRONT_FACING) g = -g; float weit = length(VERTEX); vec3 p = op; vec3 kl = rissnetz(p * 1.9 / mass + (texture(rausch, p * .5).r - .5) * .9); 
	if (zu.b > .001) { float gr = 1.25 - zu.b * 1.45; float ab = uv_.x + (kl.y - .5) * .55 - uv_.y * 1.2; if (ab > gr) discard; }
	float sg = schuppe(p), fein = texture(rausch, p * 3.7).r - .5; float nah = smoothstep(26., 6., weit); float e = .045; vec3 gr = vec3(schuppe(p + vec3(e, 0., 0.)), schuppe(p + vec3(0., e, 0.)), schuppe(p + vec3(0., 0., e))) - sg; gr = MODEL_NORMAL_MATRIX * gr; vec3 n = normalize(g - (gr - g * dot(gr, g)) * mix(1.2, 3.6, oben_) * nah);
	vec3 a = mix(rost_tief, rost, smoothstep(.26, .50, sg + fein * .12)); a = mix(a, rost_hell, smoothstep(.54, .80, sg + fein * .22) * .5); a = mix(a, rost_hell * 1.1, smoothstep(.03, .12, length(gr)) * .35 * nah); a *= .74 + .6 * smoothstep(.32, .68, texture(rausch, p * .16 + zu.a).r); a = mix(a, a * vec3(1.2, .95, .85), uv_.y * 2.); vec3 art = zu.a < .3 ? vec3(1.0, 1.16, 1.04) : zu.a < .55 ? vec3(.82, .74, .86) : zu.a < .8 ? vec3(1.) : vec3(1.14, 1.08, 1.06); a *= art;
	// Bruchkanten: feine Lagen wie Blaetterteig, heller und frischer
	float lage = texture(rausch, RD * vec3(p.x * .55, p.y * 4.2 + fein * .10, p.z * .55)).r * .6 + texture(rausch, RD * vec3(p.x * .9, p.y * 11., p.z * .9)).r * .4; vec3 ak = mix(rost_tief * 1.6, bruch * .95, smoothstep(.34, .66, lage)); ak *= .82 + .4 * smoothstep(.35, .65, texture(rausch, p * .9).r); ak *= mix(vec3(1.), art, .5); a = mix(ak, a, smoothstep(.02, .5, oben_)); float saum = smoothstep(.80, .97, uv_.x + (sg - .5) * .25) * oben_; a = mix(a, bruch * .8, saum * .35);
	// Risse mit einem Hauch Silber darunter
	float br = zu.r * .085; float ri = zu.r > .01 ? smoothstep(br + .02, br * .35, kl.z) * smoothstep(0., .12, zu.r) : 0.; float ru = zu.r > .01 ? smoothstep(br + .12, br, kl.z) * (1. - ri) : 0.; a = mix(a, bruch, ru * .55 * zu.r); a = mix(a, vec3(.03, .012, .015), ri);
	vec3 u = umgebungslicht(wp, n); vec3 em = a * u * mix(.70, 1.12, smoothstep(.3, .7, sg)); em += silber_blitz * ri * smoothstep(.55, 1., zu.r) * (.10 + .22 * zu.g) * smoothstep(br * .4, 0., kl.z); em += bruch * zu.g * saum * .10;
	ALBEDO = a; ROUGHNESS = .88; SPECULAR = .25; NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz); EMISSION = clamp(em, 0., 6.); roentgen_an(ALBEDO, EMISSION, n, v, 0., wp); }
void light() { vec3 lk = ATTENUATION * LIGHT_COLOR / PI; lk /= 1. + .16 * max(lk.r, max(lk.g, lk.b)); float nl = dot(NORMAL, LIGHT); vec3 h = normalize(LIGHT + VIEW + 1e-5); DIFFUSE_LIGHT += lk * clamp((nl + .10) / 1.10, 0., 1.); SPECULAR_LIGHT += lk * step(0., nl) * .06 * pow(clamp(dot(NORMAL, h), 0., 1.), 14.); }
