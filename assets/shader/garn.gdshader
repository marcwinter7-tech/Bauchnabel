shader_type spatial;
// Gedrehtes Wollgarn. UV.x = Meter entlang des Strangs, UV.y = Umfang 0..1, mit der Drehung mitgefuehrt (die drei Litzen stehen darin still)
// Eckpunktfarbe wie bei stoff: r = Umgebungsschatten, b = Zufall
uniform sampler2D fnormal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D fhoehe : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler3D rausch : filter_linear_mipmap, repeat_enable;
uniform vec3 farbe : source_color = vec3(.85, .32, .18); uniform float faeden = 27.; uniform float schraege = 1.55; uniform float relief = 1.; uniform float flaum = .5; uniform float dicke = .56;
varying vec4 vc; varying vec3 op;
uniform bool werkzeug = false; uniform float sichtfeld = 55.; uniform float druecken = .12;
void vertex() { vc = COLOR; op = VERTEX;
	if (werkzeug) { Z_CLIP_SCALE = druecken; if (!IN_SHADOW_PASS) { float f = sign(PROJECTION_MATRIX[1][1]) / tan(sichtfeld * PI / 360.); float seite = PROJECTION_MATRIX[1][1] / PROJECTION_MATRIX[0][0]; PROJECTION_MATRIX[0][0] = f / seite; PROJECTION_MATRIX[1][1] = f; } } else Z_CLIP_SCALE = 1.; }
float hoehe(vec2 u, out float faden_, float unruhe) {   // Litzen, darin feine Faeden schraeg gegen die Drehung
	float litze = abs(cos(3. * PI * u.y)); float s = u.y * faeden + u.x * schraege * 2. + unruhe; faden_ = sqrt(abs(sin(PI * s))); return litze * .055 + faden_ * .030; }
void fragment() {
	vec3 n = normalize(NORMAL), p = -VERTEX; vec2 u = UV;
	// Tangenten aus den Ableitungen, damit das Relief ohne eigene Tangenten auskommt
	vec3 px = dFdx(VERTEX), py = dFdy(VERTEX); vec2 ux = dFdx(u), uy = dFdy(u); vec3 q1 = cross(py, n), q2 = cross(n, px); vec3 T = q1 * ux.x + q2 * uy.x, B = q1 * ux.y + q2 * uy.y; float im = 1. / sqrt(max(max(dot(T, T), dot(B, B)), 1e-12));
	float un = (texture(rausch, op * .55).r - .5) * 1.6 + (texture(rausch, op * 1.7 + .4).r - .5) * .5; float f0, f1, f2; vec2 e = vec2(.012, .004); float um = 2. * PI * dicke;
	float h = hoehe(u, f0, un), hx = hoehe(u + vec2(e.x, 0.), f1, un), hy = hoehe(u + vec2(0., e.y), f2, un); float nah = smoothstep(1.1, .25, (abs(ux.y) + abs(uy.y)) * faeden + (abs(ux.x) + abs(uy.x)) * schraege);
	vec3 tr = T - n * dot(T, n); float tl = max(max(abs(tr.x), abs(tr.y)), abs(tr.z)); tr = tl > 1e-18 ? tr / tl : vec3(n.y, n.z, n.x) - n * dot(n, n.yzx); vec3 tu = normalize(tr + 1e-6), tv = normalize(cross(n, tu) + 1e-6); tv *= dot(tv, B) < 0. ? -1. : 1.; vec2 g = vec2(hx - h, 0.) / e.x + vec2(0., hy - h) / (e.y * um); g.y = (hy - h) / (e.y * um);
	// Wollfasern: die Fasertextur, schraeg entlang der feinen Faeden gelegt
	vec2 w = vec2(u.x * 1.15 + u.y * 1.9, u.y * um * 1.15 - u.x * .35); vec2 fn = texture(fnormal, w).xy * 2. - 1.; float fh = texture(fhoehe, w * 1.03 + .37).r;
	n = normalize(n - (tu * g.x + tv * g.y) * relief * mix(.25, 1., nah) + (tu * fn.x + tv * fn.y) * .55 * relief);
	float litze = abs(cos(3. * PI * u.y)); float tief = mix(.45, 1., smoothstep(.05, .75, litze)) * mix(1., mix(.62, 1.10, f0), nah); vec3 a = farbe * tief * mix(.70, 1.22, fh) * (.92 + .16 * vc.b) * mix(.88, 1.10, texture(rausch, op * .3).r);
	float rand = pow(1. - clamp(dot(normalize(VIEW), normalize(NORMAL)), 0., 1.), 2.6); a = mix(a, min(farbe * 1.35 + .07, vec3(1.)), rand * flaum * mix(.5, 1.2, fh)); // heller Flaum am Rand
	ALBEDO = clamp(a * mix(.55, 1., vc.r), vec3(0.), vec3(4.)); ROUGHNESS = .95; SPECULAR = .18; AO = mix(.25, 1., vc.r); AO_LIGHT_AFFECT = .4; NORMAL = n; if (!(dot(NORMAL, NORMAL) > .25)) NORMAL = normalize(VIEW + 1e-5); BACKLIGHT = farbe * .10;
}
