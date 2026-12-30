shader_type spatial;
// Rasierschaum auf der Bauchhaut: Netz schaumdecke.res liegt genau auf der Haut, die Maske hebt es bis 16 cm an
render_mode ambient_light_disabled, cull_back;
#include "gemeinsam.gdshaderinc"
#include "glatthaut.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform float dicke = .17;
varying vec3 w; varying vec3 wn; varying float s_;
float wolke(vec2 p) { float a = textureLod(rausch, vec3(p * .085, .31), 0.).r, b = textureLod(rausch, vec3(p * .24, .62), 0.).r, c = textureLod(rausch, vec3(p * .62, .17), 0.).r; return a * .5 + b * .33 + c * .17; }
float wulst(float s) { float t = clamp((s - .30) / .55, 0., 1.); return sqrt(max(1. - (1. - t) * (1. - t), 0.)); } // runder Rand wie ein Tropfen
float menge(vec2 p) { vec2 g = glatt_weich(p); return g.g * smoothstep(.62, .30, g.r); }
float hoch(vec2 p) { float s = menge(p); return wulst(s) * dicke * (.12 + 1.75 * smoothstep(.25, .75, wolke(p))); }
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = NORMAL; s_ = glatt_wert(w.xz).g; float h = hoch(w.xz); if (s_ < .03 && glatt_wert(w.xz + vec2(.26, 0.)).g + glatt_wert(w.xz - vec2(.26, 0.)).g + glatt_wert(w.xz + vec2(0., .26)).g + glatt_wert(w.xz - vec2(0., .26)).g < .05) { VERTEX = vec3(0., -500., 0.); } else { VERTEX.y += boden_versatz(w.xz) - .035 + h; } w.y = VERTEX.y; }
void fragment() {
	float s = menge(w.xz); if (s < .30) discard; float d = length(VERTEX); float e = max(.05, d * .004); vec2 p = w.xz;
	vec2 g = vec2(hoch(p + vec2(e, 0.)) - hoch(p - vec2(e, 0.)), hoch(p + vec2(0., e)) - hoch(p - vec2(0., e))) / (2. * e);
	float nah = smoothstep(16., 2., d); vec3 bl = vec3(0.); float loch = 0.;
	if (nah > 0.) for (int k = 0; k < 2; k++) { float f = k == 0 ? 6.5 : 15.; vec2 q = p * f; vec2 z = floor(q); for (int i = -1; i < 2; i++) for (int j = -1; j < 2; j++) { vec2 c = z + vec2(float(i), float(j)); vec3 r = vec3(zufall3(vec3(c, 1.7 + float(k))), zufall3(vec3(c, 5.1)), zufall3(vec3(c, 8.3))); if (r.z > .34) continue; vec2 v = q - c - .2 - .6 * r.xy; float ra = .16 + .30 * r.x; float l = length(v) / ra; if (l < 1.) { bl.xy += v / ra * (1. - l * l) * (r.y > .45 ? 1.6 : -1.3) * (k == 0 ? 1. : .6); loch = max(loch, r.y > .45 ? 0. : (1. - l * l)); } } }
	vec3 N = normalize(wn + vec3(-g.x, 0., -g.y) * 1.7 + vec3(bl.x, 0., bl.y) * nah * .42);
	NORMAL = normalize((VIEW_MATRIX * vec4(N, 0.)).xyz); float tief = wolke(p); float rand = 1. - wulst(s); float sch = smoothstep(.0, .30, texture(rausch, vec3(p * 1.7, .4)).r - .42) * smoothstep(9., 3., d);
	vec3 a = mix(vec3(.60, .66, .73), vec3(.90, .895, .88), smoothstep(.30, .62, tief)); a = mix(a, vec3(.90, .74, .69), rand * .55); a *= 1. - .26 * loch * nah; a = mix(a, a * vec3(.93, .95, .99), sch);
	ALBEDO = a; ROUGHNESS = .42; SPECULAR = .4; SSS_STRENGTH = .22; EMISSION = a * umgebungslicht(w, N) * mix(.55, .95, smoothstep(.3, .65, tief)) * (1. - .30 * rand);
}
void light() { float n = dot(NORMAL, LIGHT); float d = clamp((n + .38) / 1.38, 0., 1.); DIFFUSE_LIGHT += d * mix(vec3(ATTENUATION), vec3(1.), .12) * .82 * vec3(1., .985, .96) * LIGHT_COLOR / PI; vec3 H = normalize(VIEW + LIGHT); SPECULAR_LIGHT += pow(clamp(dot(NORMAL, H), 0., 1.), 38.) * .55 * ATTENUATION * LIGHT_COLOR / PI; }
