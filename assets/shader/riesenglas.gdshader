shader_type spatial;
// Riesenmurmel: echte Glaskugel. Drei gedrehte Farbbaender und Blaeschen werden im Inneren berechnet, dahinter steht die Welt auf dem Kopf (Lichtbrechung). Netz = Kugel um den Ursprung
render_mode cull_back, depth_draw_opaque;
#include "gemeinsam.gdshaderinc"
uniform sampler2D schirm : hint_screen_texture, repeat_disable, filter_linear_mipmap; uniform sampler3D rausch : filter_linear_mipmap, repeat_enable;
uniform float radius = 3.5; uniform vec3 band1 : source_color = vec3(.89, .20, .12); uniform vec3 band2 : source_color = vec3(.98, .70, .20); uniform vec3 band3 : source_color = vec3(.05, .48, .55); uniform vec3 glas : source_color = vec3(.86, .97, .94); uniform float drall = .62;
uniform float lichter : hint_range(0., 1.) = 0.; // Lichter der Milbenstadt, die man nach unten durch das Glas sieht
uniform sampler2D stadt : source_color, filter_linear_mipmap, repeat_disable, hint_default_black; uniform float stadt_sicht : hint_range(0., 1.) = 0.; // Bild der kleinen Strasse, steht auf dem Kopf
varying vec3 op; varying vec3 wp; varying mat3 zuw;
float h1(float n) { return fract(sin(n * 12.9898) * 43758.5453); }
vec3 bandfarbe(int i) { return i == 0 ? band1 : (i == 1 ? band2 : band3); }
void vertex() { op = VERTEX; wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; zuw = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz)); }
void fragment() {
	vec3 no = normalize(op); vec3 vw = normalize(wp - CAMERA_POSITION_WORLD); vec3 rd = normalize(transpose(zuw) * vw);
	// Schramme und kleine Macken auf der Oberflaeche
	vec3 a1 = normalize(vec3(.62, .30, .73)), t1 = normalize(cross(a1, vec3(.3, 1., .1))), b1 = cross(a1, t1); float su = atan(dot(no, t1), dot(no, a1)), sv = asin(clamp(dot(no, b1), -1., 1.)) + .05 * sin(su * 3.) + .012 * sin(su * 21.); float lang = smoothstep(.62, .40, abs(su)); float sw = .010 * lang + .001; float kr = smoothstep(sw, sw * .25, abs(sv)) * lang; kr = max(kr, .6 * smoothstep(.004, .0008, abs(sv - .035 - su * .05)) * smoothstep(.42, .25, abs(su + .1)));
	float ma = smoothstep(.70, .76, texture(rausch, op * .23).r) * smoothstep(.60, .72, texture(rausch, op * 1.7).r); float matt = clamp(kr + ma * .5, 0., 1.);
	vec3 n = normalize(no + (texture(rausch, op * 3.).rgb - .5) * .35 * matt); vec3 rf = refract(rd, n, 1. / 1.42); float L = max(0., -2. * dot(op, rf)); vec3 q = op + rf * L; vec3 aus = refract(rf, -normalize(q), 1.42); if (dot(aus, aus) < .01) aus = reflect(rf, -normalize(q));
	// Welt dahinter, verkehrt herum
	vec3 awe = zuw * aus; vec3 vv = (VIEW_MATRIX * vec4(awe, 0.)).xyz; vec3 pv = VERTEX * 1.0 + vv * 14.; vec4 cl = PROJECTION_MATRIX * vec4(pv.xy, min(pv.z, -.5), 1.); vec2 uv = cl.xy / cl.w * .5 + .5; uv = 1. - abs(1. - abs(uv)); uv = clamp(uv, .01, .99); vec3 hin = textureLod(schirm, uv, 1.5 + matt * 3.).rgb;
	vec3 li = umgebungslicht(wp, vec3(0., 1., 0.)); hin = mix(hin, li * .55, .25);
	if (lichter > 0. && awe.y < .2) { vec2 g = awe.xz / max(.25, -awe.y + .35) * 5.; vec2 z = floor(g); vec2 f = fract(g) - .5; float r = h1(z.x + z.y * 57.); vec2 o = .28 * vec2(sin(TIME * (.4 + r) + r * 40.), cos(TIME * (.3 + r * .7) + r * 17.)); float p = exp(-dot(f - o, f - o) * 90.) + .25 * exp(-dot(f - o, f - o) * 14.); hin += vec3(1., .66, .26) * p * step(.45, r) * lichter * 2.2; }
	if (stadt_sicht > 0.) { vec2 s = aus.xz / max(.3, abs(aus.y)) * .42; vec3 st = texture(stadt, clamp(.5 - s, 0., 1.)).rgb; hin = mix(hin, st, stadt_sicht * smoothstep(.75, .35, length(s))); }
	hin *= mix(vec3(1.), glas, .8) * exp(-L * vec3(.055, .020, .028));
	// Baender: Schnitt des Strahls mit drei Wendelflaechen
	vec4 su4 = vec4(0.); const int N = 30; vec3 vo = op; float w0[3]; for (int i = 0; i < 3; i++) { float w = drall * vo.y + float(i) * 2.0944; w0[i] = vo.x * sin(w) - vo.z * cos(w); }
	for (int k = 1; k <= N && su4.a < .97; k++) { vec3 p = op + rf * L * float(k) / float(N);
		for (int i = 0; i < 3; i++) { float w = drall * p.y + float(i) * 2.0944; float d = p.x * sin(w) - p.z * cos(w);
			if (d * w0[i] < 0.) { float t = w0[i] / (w0[i] - d); vec3 h = mix(vo, p, t); float wh = drall * h.y + float(i) * 2.0944; float r = h.x * cos(wh) + h.z * sin(wh); float y = h.y / radius; float rm = radius * .74 * sqrt(max(0., 1. - pow(abs(y) / .93, 2.6))) * (1. + .05 * sin(h.y * 2.3 + float(i) * 2.));
				if (r > .12 && r < rm) { float s = r / max(rm, .01); float ra = smoothstep(1., .93, s) * smoothstep(.12, .22, r); float st = .5 + .5 * sin(r * 11. + sin(h.y * .9 + float(i)) * 1.6 + texture(rausch, h * .25).r * 5.); vec3 c = bandfarbe(i); c = mix(c, vec3(.97, .93, .84), smoothstep(.80, .95, st) * .75 * smoothstep(.98, .8, s)); c = mix(c, c * c * .8, smoothstep(.35, .1, st) * .6); c = mix(c, vec3(.98, .95, .88), smoothstep(.88, .92, s) * .8);
					vec3 fn = normalize(vec3(sin(wh), drall * r * .6, -cos(wh))); float lt = .42 + .75 * abs(dot(zuw * fn, normalize(vec3(.35, .8, .3)))) ; float weg = L * (float(k) - 1. + t) / float(N); c *= lt * li * 1.35 * exp(-weg * vec3(.050, .018, .026)) * (.72 + .28 * smoothstep(-radius, radius, (zuw * h).y)); float al = ra * .96; su4.rgb += (1. - su4.a) * al * c; su4.a += (1. - su4.a) * al; } }
			w0[i] = d; }
		vo = p; }
	vec3 in_ = su4.rgb + hin * (1. - su4.a);
	for (int i = 0; i < 16; i++) { float f = float(i); vec3 m = normalize(vec3(h1(f) - .5, h1(f + 20.) - .5, h1(f + 40.) - .5)) * radius * (.45 + .42 * h1(f + 60.)); float br = .05 + .13 * pow(h1(f + 80.), 2.); float s = dot(m - op, rf); if (s > 0. && s < L) { float d = length(op + rf * s - m) / br; float vr = smoothstep(1., .92, d); in_ = mix(in_, in_ * .55 + li * (.9 * smoothstep(.62, .95, d) + .10), vr * .85); in_ += li * 1.6 * smoothstep(.30, .05, length((op + rf * s - m) / br - (transpose(zuw) * vec3(.2, .55, 0.)))) * vr; } }
	float fr = .03 + .97 * pow(1. - clamp(dot(n, -rd), 0., 1.), 5.); vec3 sp = umgebungslicht(wp, zuw * reflect(rd, n)); in_ = mix(in_, sp * 1.15, fr * .8); in_ = mix(in_, li * .85, matt * .45);
	ALBEDO = vec3(.02 + .5 * matt); EMISSION = in_; ROUGHNESS = mix(.03, .8, matt); SPECULAR = .75; NORMAL = normalize((VIEW_MATRIX * vec4(zuw * n, 0.)).xyz);
}
