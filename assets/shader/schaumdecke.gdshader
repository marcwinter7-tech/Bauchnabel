shader_type spatial;
// Rasierschaum auf der Bauchhaut: Netz schaumdecke.glb liegt genau auf der Haut, die Maske hebt es bis etwa 45 cm an.
// Aufbau: runder Wulst am Rand, darauf dicke weiche Hauben in zwei Groessen, darin einzelne Blaeschen
render_mode ambient_light_disabled, cull_back;
#include "gemeinsam.gdshaderinc"
#include "glatthaut.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform float dicke = .30;
varying vec3 w; varying vec3 wn; varying float s_;
vec2 z2(vec2 c) { vec3 p = fract(vec3(c.xyx) * vec3(.1031, .1030, .0973)); p += dot(p, p.yzx + 33.33); return fract((p.xx + p.yz) * p.zy); }
// Hauben: weich verschmolzene Kuppeln, zwischen ihnen bleiben Taeler
float hauben(vec2 q) { vec2 g = floor(q), f = fract(q); float su = 0.; for (int i = -1; i < 2; i++) for (int j = -1; j < 2; j++) { vec2 c = vec2(float(i), float(j)); vec2 h = z2(g + c); float l = length(c + .15 + .7 * h - f); su += exp(11. * (1. - l * l / (.42 + .55 * h.x))); } return clamp(sqrt(max(log(su + 1.) / 11., 0.)), 0., 1.); }
float menge(vec2 p) { vec2 g = glatt_weich(p); return g.g * smoothstep(.62, .30, g.r); }
float wulst(float s) { float t = clamp((s - .28) / .62, 0., 1.); return sqrt(max(1. - (1. - t) * (1. - t), 0.)); } // runder Rand wie ein Tropfen
vec2 form(vec2 p) { vec2 v = vec2(textureLod(rausch, vec3(p * .16, .31), 0.).r, textureLod(rausch, vec3(p * .16, .77), 0.).r) - .5; vec2 q = p + v * 1.1; return vec2(hauben(q * .95), hauben(q * 2.1 + 7.)); }
float hoch(vec2 p) { float s = menge(p); if (s < .28) return 0.; vec2 h = form(p); return wulst(s) * dicke * (.10 + .85 * h.x + .52 * h.y); }
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = NORMAL; s_ = glatt_wert(w.xz).g;
	if (s_ < .03 && glatt_wert(w.xz + vec2(.26, 0.)).g + glatt_wert(w.xz - vec2(.26, 0.)).g + glatt_wert(w.xz + vec2(0., .26)).g + glatt_wert(w.xz - vec2(0., .26)).g < .05) { VERTEX = vec3(0., -500., 0.); } else { float m_ = menge(w.xz); VERTEX.y += boden_versatz(w.xz) - mix(.30, .02, smoothstep(.10, .34, m_)) + hoch(w.xz); } w.y = VERTEX.y; }
void fragment() {
	float s = menge(w.xz); if (s < .04) discard; float d = length(VERTEX); float e = max(.035, d * .004); vec2 p = w.xz; vec2 h = form(p); float wu = wulst(s);
	vec2 g = vec2(hoch(p + vec2(e, 0.)) - hoch(p - vec2(e, 0.)), hoch(p + vec2(0., e)) - hoch(p - vec2(0., e))) / (2. * e); g *= 1.35; g *= min(1., 2.4 / (length(g) + 1e-4));
	float nah = smoothstep(14., 2., d); vec2 bl = vec2(0.); float loch = 0.; float licht = 0.; // Blaeschen: wenige grosse, viele kleine, unregelmaessig verteilt
	if (nah > 0.) for (int k = 0; k < 2; k++) { float f = k == 0 ? 5.5 : 17.; vec2 q = p * f; vec2 z = floor(q); float dichter = smoothstep(.42, .62, texture(rausch, vec3(p * .55, .3 + float(k) * .4)).r);
		for (int i = -1; i < 2; i++) for (int j = -1; j < 2; j++) { vec2 c = z + vec2(float(i), float(j)); vec2 r = z2(c + 3.1 * float(k)); vec2 r2 = z2(c + 41.7); if (r2.x > (k == 0 ? .10 + .16 * dichter : .12 + .45 * dichter)) continue; vec2 v = q - c - .22 - .56 * r; float ra = .14 + .24 * r2.y; float l = length(v) / ra; if (l < 1.) { bl += v / ra * (1. - l * l) * -1.7; loch = max(loch, smoothstep(1., .55, l)); licht += smoothstep(.32, .0, length(v / ra - vec2(-.42, -.40))) * (k == 0 ? 1. : .5); } } }
	vec3 N = normalize(wn + vec3(-g.x, 0., -g.y) + vec3(bl.x, 0., bl.y) * nah * .40); { vec2 gm = vec2(menge(p + vec2(.06, 0.)) - menge(p - vec2(.06, 0.)), menge(p + vec2(0., .06)) - menge(p - vec2(0., .06))); N = normalize(mix(N, normalize(vec3(-gm.x, .35 * length(gm) + 1e-4, -gm.y)), smoothstep(.52, .30, s) * smoothstep(.06, .22, length(gm)))); } /* der Fuss rundet sich nach aussen */ NORMAL = normalize((VIEW_MATRIX * vec4(N, 0.)).xyz);
	float tal = 1. - smoothstep(.45, .93, h.x * .55 + h.y * .45); float rand = 1. - wu; // Taeler und der Fuss des Wulstes liegen im Schatten
	vec3 a = mix(vec3(.86, .835, .80), vec3(.60, .515, .52), tal * .80); a = mix(a, vec3(.70, .52, .47), rand * rand * .7); a *= 1. - .09 * loch * nah;
	ALBEDO = a; ROUGHNESS = .5; SPECULAR = .35; SSS_STRENGTH = .30; EMISSION = a * umgebungslicht(w, N) * (.42 + .62 * clamp(dot(N, normalize(vec3(-.45, .80, -.40))), 0., 1.)) * mix(1., .55, tal) * (1. - .38 * rand) + vec3(.30) * licht * nah;
}
void light() { float n = dot(NORMAL, LIGHT); float d = clamp((n + .22) / 1.22, 0., 1.); DIFFUSE_LIGHT += d * d * mix(vec3(ATTENUATION), vec3(1.), .05) * .62 * vec3(1., .985, .95) * LIGHT_COLOR / PI; vec3 H = normalize(VIEW + LIGHT); SPECULAR_LIGHT += pow(clamp(dot(NORMAL, H), 0., 1.), 26.) * .30 * ATTENUATION * LIGHT_COLOR / PI; }
