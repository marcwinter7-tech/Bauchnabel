shader_type spatial;
// Platzhalter für Boxen und Kleinkram im Boxengraben. Farbe aus den Eckpunkten, Zusatzwerte wie bei den echten Modellen:
// r = Staubmantel (0 dick, 1 blank), g = Membran spielt mit, b = Glut, a = Zufall. Eckpunkt a = 1 minus Membran, UV2.x = leuchtet
render_mode ambient_light_disabled, diffuse_burley;
#include "res://assets/shader/gemeinsam.gdshaderinc"
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable;
uniform sampler2D faser_hoehe : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D faser_normal : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float schlag = 0.0;         // 1 auf dem Schlag, klingt ab
uniform float bebt = 0.0;           // Finger, Durchbruch: alles zittert
uniform bool mantel = false;        // die Filzhülle statt der Box
uniform bool instanz = true;        // aus für einzelne Dinge ohne Zusatzwerte
uniform bool kram = false;          // loses Zeug: kein Staub, keine Membran
varying vec3 wp;
varying vec3 wn;
varying vec3 op;
varying flat vec4 z;
varying float leucht;
varying float filz;                 // Staubflocken und Mantel: verfilzte Fasern
varying vec3 on;

void vertex() {
	z = instanz ? INSTANCE_CUSTOM : vec4(1.0, 1.0, 0.0, 0.5);
	op = VERTEX;
	leucht = UV2.x;
	filz = mantel ? 1.0 : UV2.y;
	on = NORMAL;
	vec3 p = VERTEX;
	if (mantel) {
		float beule = textureLod(rausch, p * 0.42 + z.a * 7.0, 0.0).r;
		float klein = textureLod(rausch, p * 1.3 + z.a * 3.0, 0.0).r;
		p += NORMAL * ((beule - 0.45) * 0.42 + (klein - 0.45) * 0.14 + 0.05 + 0.05 * sin(TIME * 2.2 + z.a * 30.0) * z.r * (1.0 - z.r) * 4.0 + 0.10 * z.b);
	} else {
		if (!kram) p.z += (1.0 - COLOR.a) * z.g * (schlag * 0.075 - 0.02);
	}
	vec4 w = MODEL_MATRIX * vec4(p, 1.0);
	float hopp = instanz && !kram ? z.g * schlag * 0.05 * (0.6 + 0.8 * z.a) : 0.0;
	w.y += boden_versatz(w.xz) + hopp;
	w.xz += bebt * 0.05 * vec2(sin(TIME * 71.0 + z.a * 40.0), cos(TIME * 63.0 + z.a * 31.0));
	wp = w.xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	VERTEX = (inverse(MODEL_MATRIX) * w).xyz;
}

void fragment() {
	vec3 n = normalize(wn);
	vec3 a = COLOR.rgb;
	float faser = 0.6;
	if (filz > 0.5) { // drei Seiten, am Netz selbst festgemacht, sonst rutscht der Filz beim Umziehen
		float dicht = mantel ? 1.15 : 1.7;
		vec3 q = op * dicht + z.a * 3.0;
		vec3 b = pow(abs(on), vec3(4.0));
		b /= b.x + b.y + b.z;
		faser = texture(faser_hoehe, q.zy).g * b.x + texture(faser_hoehe, q.xz).g * b.y + texture(faser_hoehe, q.xy).g * b.z;
		vec3 tn = texture(faser_normal, q.zy).xyz * b.x + texture(faser_normal, q.xz).xyz * b.y + texture(faser_normal, q.xy).xyz * b.z;
		n = normalize(n + (vec3(tn.x, tn.y, tn.x - tn.y + 0.5) - 0.5) * 0.85);
		a *= mix(0.45, 1.15, faser);
	}
	float staub = texture(rausch, wp * 0.9).r;
	if (mantel) {
		float gross = texture(rausch, op * 0.42 + z.a * 5.0).r;
		float fein = texture(rausch, op * 1.7 + z.a * 3.0).r;
		float riss = gross * 0.65 + fein * 0.35;
		if (riss < smoothstep(0.02, 1.0, z.r) * 0.9 - 0.02 || z.r > 0.985) discard; // erst Risse, dann fehlen ganze Fladen
		float kante = 1.0 - smoothstep(0.0, 0.07, riss - smoothstep(0.02, 1.0, z.r) * 0.9 + 0.02);
		a = mix(vec3(0.085, 0.074, 0.085), vec3(0.245, 0.215, 0.225), clamp(faser * 0.75 + (gross - 0.45) * 1.6, 0.0, 1.0));
		a = mix(a, vec3(0.34, 0.30, 0.30), clamp(n.y, 0.0, 1.0) * 0.45 * faser);
		a *= 1.0 - 0.45 * kante * step(0.03, z.r);
		ROUGHNESS = 1.0;
		SPECULAR = 0.05;
	} else {
		a *= 0.86 + 0.28 * staub;
		if (instanz && !kram) a = mix(mix(vec3(0.30, 0.28, 0.29), a, 0.25 + 0.75 * smoothstep(0.55, 1.0, z.r)), a, step(1.5, z.r));
		ROUGHNESS = mix(0.78, 0.36, COLOR.a < 0.98 ? 0.0 : smoothstep(0.4, 1.0, z.r));
		SPECULAR = 0.45;
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float rand = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 2.6);
	ALBEDO = a;
	EMISSION = a * umgebungslicht(wp, n) * 1.05 + umgebungslicht(wp, n) * rand * (mantel ? 0.22 : 0.10);
	EMISSION += kram ? a * z.g * 0.8 : a * leucht * z.g * (1.1 + 0.5 * schlag);
}

void light() {
	float so = sonne_da(LIGHT_IS_DIRECTIONAL, wp.y);
	float d = dot(NORMAL, LIGHT);
	float weich = mantel ? 0.35 : 0.10;
	DIFFUSE_LIGHT += so * clamp((d + weich) / (1.0 + weich), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW + 1e-5);
	float a2 = pow(ROUGHNESS, 4.0);
	float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float q = nh * nh * (a2 - 1.0) + 1.0;
	SPECULAR_LIGHT += so * SPECULAR_AMOUNT * 0.10 * min(a2 / (q * q + 1e-4), 6.0) * clamp(d, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR;
}
