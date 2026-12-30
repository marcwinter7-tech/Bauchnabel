shader_type spatial;
// 300 einzelne Sterne, jeder an einem Faden. NORMAL = Richtung, UV = Ecke des Sterns, UV2 = (Stelle am Faden, 1 = Faden), COLOR = Farbe und Zufall.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
uniform float weit = 76.; uniform vec3 schlitz = vec3(.5, .5, .7); uniform float faden = 0.; uniform float schaukelt = 0.; uniform float eng = 0.; uniform vec3 punkt = vec3(0., .4, -1.); uniform float da = 1.; uniform float verkehrt = 0.; uniform vec3 falte_ort = vec3(0., 0., 1.); uniform float falte = -1.;
varying vec4 f; varying vec2 u; varying float ist_faden;
vec3 bogen(vec3 a, vec3 b, float t) { float w = acos(clamp(dot(a, b), -.999, .999)); return normalize((a * sin((1. - t) * w) + b * sin(t * w)) / sin(w)); }
void vertex() {
	vec3 d = normalize(NORMAL); f = COLOR; u = UV; ist_faden = UV2.y; float z = COLOR.a; float t = UV2.x; vec3 s = normalize(schlitz);
	float ruck = schaukelt; if (falte > 0.) ruck += 1.6 * exp(-pow(acos(clamp(dot(d, normalize(falte_ort)), -1., 1.)) - falte, 2.) * 6.);
	vec3 q = normalize(cross(d, s) + .001); vec3 o = cross(q, d); float sw = sin(TIME * (1.1 + z * .7) + z * 40.) * .022 * ruck; d = normalize(d + q * sw + o * abs(sw) * .3);
	float an = clamp(eng * 1.35 - z * .35, 0., 1.); d = bogen(d, normalize(punkt), an * an * (3. - 2. * an) * .999);
	float faellt = clamp(da * 1.5 - z * .5, 0., 1.); vec3 p = d * weit;
	vec3 mp = MODEL_MATRIX[3].xyz; vec3 wp;
	if (UV2.y > .5) { vec3 r = bogen(d, s, t); float haeng = sin(t * PI) * .05 * (.6 + z); r = normalize(r - vec3(0., haeng, 0.)); vec3 r2 = bogen(d, s, min(t + .02, 1.)); wp = mp + r * (weit + .5); vec3 seite = normalize(cross(normalize(r2 - r + .0001), normalize(wp - CAMERA_POSITION_WORLD))); wp += seite * UV.x * .035; }
	else { wp = mp + p; vec3 v = normalize(wp - CAMERA_POSITION_WORLD); vec3 re = normalize(cross(v, INV_VIEW_MATRIX[1].xyz)), ob = cross(re, v); float g = (.30 + .55 * pow(fract(z * 7.3), 3.)) * faellt * (1. + .8 * an); float dr = verkehrt > 0. && z < .0068 ? PI * verkehrt : 0.; vec2 e = mat2(vec2(cos(dr), sin(dr)), vec2(-sin(dr), cos(dr))) * UV; wp += (re * e.x + ob * e.y) * g; }
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(wp, 1.); }
void fragment() {
	if (ist_faden > .5) { ALBEDO = vec3(.62, .70, .92); ALPHA = faden * .5 * (1. - u.x * u.x) * (.55 + .45 * sin(u.y * 50. + f.a * 30. + TIME * .5)); }
	else { float l = length(u); float a = atan(u.x, u.y); float z = pow(abs(cos(a * 2.5)), 6.) * .55 + .16; float s = smoothstep(z, z * .15, l) + exp(-l * 7.) * .7; ALBEDO = f.rgb * (1. + .2 * sin(TIME * (1. + f.a) + f.a * 50.)); ALPHA = clamp(s, 0., 1.) * smoothstep(1., .7, l); } }
