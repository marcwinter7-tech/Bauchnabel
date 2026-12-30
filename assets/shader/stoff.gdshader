shader_type spatial;
// Lack, Metall, Leder, Holz, Stoff: Abrieb an Kanten, Schmutz in Ecken. Eckpunktfarbe: r = Umgebungsschatten, g = Kante (0,5 = glatt, darueber = vorstehend), b = Zufall je Teil
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform sampler2D narbe : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 farbe : source_color = vec3(.9); uniform vec3 abrieb : source_color = vec3(.6); uniform vec3 schmutz : source_color = vec3(.17, .10, .06);
uniform float rau = .3; uniform float metall = 0.; uniform float lack = 0.; uniform float abrieb_staerke = .8; uniform float narbung = 0.; uniform float weben = 0.; uniform float maser = 0.; uniform float skala = 1.; uniform float leuchten = 0.; uniform float poren = 0.; uniform float durchschein = 0.;
uniform bool werkzeug = false; uniform float sichtfeld = 55.; uniform float druecken = .12;
varying vec3 op; varying vec3 on; varying vec4 vc; varying mat3 tb;
const mat3 D1 = mat3(vec3(.36, .48, -.80), vec3(-.80, .60, 0.), vec3(.48, .64, .60)); const mat3 D2 = mat3(vec3(.60, 0., .80), vec3(-.64, .60, .48), vec3(-.48, -.80, .36)); // gedreht, damit das Raster des Rauschens nicht als Muster auffaellt
float fbm(vec3 p) { p = D1 * p; return texture(rausch, p).r * .55 + texture(rausch, D2 * p * 2.07 + .3).r * .27 + texture(rausch, D1 * p * 4.3 + .7).r * .18; }
void vertex() { op = VERTEX; on = NORMAL; vc = COLOR; tb = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz));
	if (werkzeug) { Z_CLIP_SCALE = druecken; if (!IN_SHADOW_PASS) { float f = sign(PROJECTION_MATRIX[1][1]) / tan(sichtfeld * PI / 360.); float seite = PROJECTION_MATRIX[1][1] / PROJECTION_MATRIX[0][0]; PROJECTION_MATRIX[0][0] = f / seite; PROJECTION_MATRIX[1][1] = f; } } else Z_CLIP_SCALE = 1.; }
void fragment() {
	vec3 p = op * skala, n = normalize(on + 1e-5); float ao = vc.r, k = vc.g, gross = fbm(p * .9 + vc.b * 3.), fein = fbm(p * 5.);
	vec3 a = farbe * mix(.86, 1.08, gross) * (.93 + .14 * vc.b); float r = rau * mix(.75, 1.45, fein);
	if (maser > 0.) { vec3 q = p * vec3(1., .10, 1.); float m = texture(rausch, q * 2.2 + fbm(q * .7) * .5).r, l = fbm(q * 7.); a = mix(a, a * a * 1.2, smoothstep(.45, .62, m) * maser); a *= mix(1., .72, smoothstep(.52, .6, l) * maser); }
	if (poren > 0.) { float l = smoothstep(.42, .30, texture(rausch, D1 * p * 1.9 + fbm(p) * .35).r) + smoothstep(.40, .33, texture(rausch, D2 * p * 5.3 + fbm(p * 2.) * .3).r) * .6; a *= mix(1., .38, clamp(l, 0., 1.) * poren); a *= mix(.82, 1.18, fbm(p * 1.3)); }
	if (weben > 0.) { vec3 b = abs(n); vec2 u = (b.x > b.y && b.x > b.z ? p.zy : (b.y > b.z ? p.xz : p.xy)) * 260.; float w = (sin(u.x) * sin(u.y) * .5 + .5); float nah = smoothstep(2.5, .6, fwidth(u.x) + fwidth(u.y)); a *= mix(1., mix(.72, 1.12, w), weben * nah); }
	float kante = smoothstep(.64, .86, k + (fein - .5) * .22) * abrieb_staerke; a = mix(a, abrieb * mix(.7, 1.1, gross), kante); r = mix(r, metall > .5 ? .18 : .5, kante * .7);
	float dreck = smoothstep(.62, .18, ao + (gross - .5) * .5) * .75 + smoothstep(.46, .30, k) * .35; dreck = clamp(dreck, 0., .85); a = mix(a, schmutz, dreck); r = mix(r, .85, dreck);
	if (narbung > 0.) { vec3 bl = pow(abs(n), vec3(5.)); bl /= bl.x + bl.y + bl.z; vec3 q = p * 2.4; vec2 x = texture(narbe, q.zy).xy * 2. - 1., y = texture(narbe, q.xz).xy * 2. - 1., z = texture(narbe, q.xy).xy * 2. - 1.; n = normalize(n + (vec3(0., x.y, x.x) * bl.x + vec3(y.x, 0., y.y) * bl.y + vec3(z.x, z.y, 0.) * bl.z) * narbung); }
	else { float e = .02; vec3 g = vec3(fbm((p + vec3(e, 0, 0)) * 3.), fbm((p + vec3(0, e, 0)) * 3.), fbm((p + vec3(0, 0, e)) * 3.)) - fbm(p * 3.); n = normalize(n - g * (werkzeug ? .35 : .16)); } // leichte Beulen, nichts ist fabrikneu
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(tb * n), 0.)).xyz); if (!FRONT_FACING) NORMAL = -NORMAL; if (!(dot(NORMAL, NORMAL) > .25)) NORMAL = normalize(VIEW + 1e-5); /* sonst seltener weisser Lichtfleck */
	ALBEDO = clamp(a, vec3(0.), vec3(4.)); ROUGHNESS = clamp(r, .08, 1.); METALLIC = metall * (1. - dreck); SPECULAR = .5; AO = mix(.25, 1., ao); AO_LIGHT_AFFECT = .35; CLEARCOAT = lack * (1. - dreck) * (1. - kante); CLEARCOAT_ROUGHNESS = .12; EMISSION = farbe * leuchten; BACKLIGHT = farbe * durchschein;
}
