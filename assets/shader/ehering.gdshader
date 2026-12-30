shader_type spatial;
// Brunos Ehering: echtes weiches Gold. Spiegelbild gemalt (kein Bildschirm-Spiegel noetig), feine Kratzer rundherum, innen die Gravur "Für immer, L."
// ORT im Modell: Ring um die y-Achse, innen Radius 4.12, Hoehe +-.6. warm 0..1 = wie hell es rundum schon ist (drei Akte), gravur_licht = Gravur glimmt beim Fund
render_mode ambient_light_disabled;
#include "gemeinsam.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform sampler2D gravur : filter_linear_mipmap_anisotropic, repeat_disable, hint_default_black;
uniform float warm : hint_range(0., 1.) = 0.; uniform float gravur_licht = 0.; uniform float gravur_breite = 9.4; uniform float staub = .35;
uniform vec3 gold_ : source_color = vec3(.98, .77, .42); uniform vec3 gold_tief : source_color = vec3(.52, .30, .11); uniform vec3 gold_hell : source_color = vec3(1., .93, .76);
varying float grv; varying vec3 op; varying vec3 on; varying vec3 wp; varying vec3 wn;
void vertex() { op = VERTEX; on = NORMAL; wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
float grav(float bog, float y) { return texture(gravur, vec2(.5 + bog / gravur_breite, .5 - y / (gravur_breite * .125))).r; }
// gemaltes Zimmer rund um den Ring: dunkler Boden, warme Kante, helles weiches Fenster oben
vec3 bild(vec3 r, float w) { float h = r.y + .10 * sin(r.x * 3. + 1.) + .07 * sin(r.z * 4.3); vec3 c = mix(gold_ * .55, gold_tief * .25, smoothstep(-.9, -.35, h)); c = mix(c, gold_tief, smoothstep(-.30, .02, h)); c = mix(c, gold_ * 1.05, smoothstep(.02, .22, h)); c = mix(c, gold_hell * 1.35, smoothstep(.34, .44, h) * smoothstep(.80, .62, h)); c = mix(c, gold_tief * .8, smoothstep(.80, .95, h)); float s = smoothstep(.80, .97, dot(normalize(r), normalize(vec3(-.55, .35, .75)))); return c + gold_hell * s * .9 * w; }
void fragment() {
	vec3 n = normalize(wn); vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.)).xyz); float wi = atan(-op.x, -op.z), r = length(op.xz); float innen = smoothstep(.2, .6, -dot(normalize(op.xz + 1e-4), normalize(on.xz + 1e-4))) * step(r, 4.4) * smoothstep(.5, .8, length(on.xz)); float g = 0.; vec3 k = vec3(0.);
	float bog = -wi * 4.12; if (innen > 0. && abs(bog) < gravur_breite * .5) { float e = max(.006, fwidth(op.y)); g = grav(bog, op.y); vec3 tang = normalize(MODEL_NORMAL_MATRIX * vec3(cos(wi), 0., -sin(wi))), auf = normalize(MODEL_NORMAL_MATRIX * vec3(0., 1., 0.)); k = (tang * (grav(bog + e, op.y) - g) + auf * (grav(bog, op.y + e) - g)) / e * .045; }
	float kr = texture(rausch, vec3(op.y * 5.5, r * 3., wi * .35)).r - .5; float kr2 = texture(rausch, vec3(op.y * 19., r * 9., wi * .8 + .4)).r - .5; n = normalize(n + normalize(MODEL_MATRIX[1].xyz) * (kr * .045 + kr2 * .03) + k * 1.0);
	vec3 rf = reflect(-v, n); float f = pow(1. - clamp(dot(n, v), 0., 1.), 5.); vec3 u = umgebungslicht(wp, normalize(n + rf)); float hell = dot(u, vec3(.33)); float st = smoothstep(.50, .72, texture(rausch, op * .33).r * .7 + texture(rausch, op * 2.1).r * .3 + .12 * n.y) * staub;
	vec3 b = bild(rf, warm); b = mix(b, gold_hell * dot(b, vec3(.4)), f * .6); float tie = mix(1., .16, g); grv = g; ALBEDO = mix(gold_, vec3(.55, .50, .46), st) * mix(1., .22, g); ROUGHNESS = .28 + .3 * st; SPECULAR = .5; METALLIC = 0.;
	EMISSION = b * (hell * 2.0 + .035 + .22 * warm) * mix(1., .55, st) * tie + gold_hell * g * innen * gravur_licht * 1.6; EMISSION = clamp(EMISSION, 0., 8.);
}
void light() { // breiter weicher Glanz und ein schmaler, Farbe vom Gold; etwas Streulicht vom Staub
	vec3 lk = ATTENUATION * LIGHT_COLOR / PI; lk /= 1. + .16 * max(lk.r, max(lk.g, lk.b)); vec3 h = normalize(LIGHT + VIEW); float nh = max(dot(NORMAL, h), 0.), nl = dot(NORMAL, LIGHT); float da = smoothstep(-.05, .25, nl);
	DIFFUSE_LIGHT += lk * clamp((nl + .3) / 1.3, 0., 1.) * .24; SPECULAR_LIGHT += lk * da * (1. - .8 * grv) * gold_ * (pow(nh, 14.) * .50 + pow(nh, 70.) * 1.2) + lk * da * (1. - grv) * gold_hell * pow(nh, 600.) * 4.; }
