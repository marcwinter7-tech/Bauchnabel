shader_type canvas_item;
// Der Filz der Knopftafel: Grundstoff, Bauch und die ausgeschnittenen Ringe des Nabels mit Dicke und Schatten.
uniform sampler2D filz : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec2 mitte;            // Bildpunkt der Tafelmitte
uniform float px = 60.0;       // Bildpunkte je Einheit
uniform vec2 bild = vec2(1920.0, 1080.0);
uniform float kante[13];
uniform int anzahl = 2;
uniform float bauch = 10.0;
uniform vec3 farbe[14] : source_color;   // 0 Grund, 1 Bauch, 2.. Ringe
uniform vec4 delle[6];         // xy Ort, z Stärke, w Radius
uniform float hell = 1.0;
const vec2 LICHT = vec2(-0.62, -0.78);

float schnitt(float r, float w, float n) {
	return r * (1.0 + 0.013 * sin(w * 3.0 + n * 1.7) + 0.008 * sin(w * 7.0 + n * 2.9)) + 0.035 * sin(w * 23.0 + n);
}
float zufall(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float wolke(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(zufall(i), zufall(i + vec2(1, 0)), f.x), mix(zufall(i + vec2(0, 1)), zufall(i + vec2(1, 1)), f.x), f.y);
}
float stoff(vec2 p, float n) {
	float w = n * 1.3; mat2 m = mat2(vec2(cos(w), sin(w)), vec2(-sin(w), cos(w)));
	return texture(filz, m * p / 5.2 + n * 0.37).r;
}
vec3 filzbild(vec2 p, out float kantennah) {
	kantennah = 9.0;
	float r = length(p), w = atan(p.y, p.x);
	int lage = 0;
	float flaus = (stoff(p * 1.7, 3.0) - 0.5) * 0.09;
	float db = r - schnitt(bauch, w, 40.0) + flaus;          // < 0 = auf dem Bauch
	kantennah = abs(db);
	float licht = 1.0;
	if (db < 0.0) { lage = 1; }
	else {
		vec2 q = p - LICHT * -0.16; float dq = length(q) - schnitt(bauch, atan(q.y, q.x), 40.0);
		licht *= mix(0.42, 1.0, smoothstep(-0.12, 0.34, dq)) * mix(0.75, 1.0, smoothstep(0.0, 1.4, db));
	}
	vec2 richt = p / max(r, 0.001);
	if (lage == 1) {
		licht += smoothstep(0.13, 0.0, -db) * dot(richt, LICHT) * 0.42;
		for (int i = 0; i < anzahl; i++) {
			float d = r - schnitt(kante[i], w, float(i)) + flaus; // < 0 = im Loch
			kantennah = min(kantennah, abs(d));
			if (d < 0.0) {
				lage = i + 2;
				vec2 q = p + LICHT * 0.2; float dq = length(q) - schnitt(kante[i], atan(q.y, q.x), float(i));
				licht = mix(1.0, 0.4, smoothstep(-0.26, 0.1, dq)) * mix(0.72, 1.0, smoothstep(0.0, 1.1, -d));
			} else {
				licht += smoothstep(0.13, 0.0, d) * dot(-richt, LICHT) * 0.42;
				break;
			}
		}
	}
	float n = float(lage);
	float s = stoff(p, n);
	float gross = wolke(p * 0.55 + n * 7.0) * 0.6 + wolke(p * 1.7 + n * 3.0) * 0.4;
	vec3 f = farbe[lage] * (0.86 + 0.28 * gross);
	f = mix(f, f * f * 1.6 + f * 0.1, 0.25 * (1.0 - gross));
	float korn = (s - 0.5) * mix(1.15, 0.75, smoothstep(60.0, 130.0, px));
	f *= 1.0 + korn;
	f += max(korn, 0.0) * 0.045;                              // helle Fasern fangen Licht
	return f * licht;
}
void fragment() {
	vec2 p = (UV * bild - mitte) / px;
	vec2 schub = vec2(0.0); float beule = 0.0;
	for (int i = 0; i < 6; i++) {
		if (delle[i].z != 0.0) {
			vec2 d = p - delle[i].xy; float l = length(d); float g = exp(-l * l / (delle[i].w * delle[i].w));
			schub += d * g * delle[i].z * 0.35;
			beule += dot(d / max(l, 0.001), LICHT) * -g * delle[i].z * min(1.0, l * 2.0);
		}
	}
	p += schub;
	float nah, egal;
	vec3 f = filzbild(p, nah);
	if (nah < 1.6 / px) {   // Schnittkanten glätten
		float e = 0.35 / px;
		f = (f + filzbild(p + vec2(e, 0.4 * e), egal) + filzbild(p + vec2(-0.4 * e, e), egal) + filzbild(p + vec2(-e, -0.4 * e), egal) + filzbild(p + vec2(0.4 * e, -e), egal)) * 0.2;
	}
	f *= 1.0 + beule * 0.7;
	// warmes Licht von links oben, dunkle Ecken
	vec2 b = UV - vec2(0.42, 0.36); b.x *= bild.x / bild.y;
	f *= mix(1.14, 0.55, smoothstep(0.15, 1.25, length(b)));
	f *= mix(vec3(0.94, 0.97, 1.06), vec3(1.06, 1.0, 0.92), smoothstep(1.1, 0.1, length(b)));
	COLOR = vec4(f * hell, 1.0);
}
