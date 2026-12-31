shader_type spatial;
// Ableger von assets/shader/fussel.gdshader, gebildet von werkzeuge/ableger.py
// Fussel in einem einzigen Netz. UV2.x: 0 Kern, bis 1 Faserschalen, 2 lose Faeden, 3 Haar oder Band, 4 Fahne (weht, UV2.y = Abstand vom Stab). Farbe = Eckpunkt x Instanz.
render_mode ambient_light_disabled, cull_disabled;
#include "res://assets/shader/gemeinsam.gdshaderinc"
uniform sampler2D fnormal : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D fhoehe : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float dicke = .085; uniform float kachel = 1.05; uniform bool boden_folgen = false; uniform bool tal = false; uniform bool werkzeug = false; uniform float sichtfeld = 55.; uniform float licht = 1.; uniform float satt = .68;
varying vec3 op; varying vec3 on; varying float lage; varying mat3 tb; varying vec3 wp; varying float vl; varying float tie; varying float gr;
vec3 einheit(vec3 v, vec3 sonst) { float q = dot(v, v); return q > 1e-9 ? v * inversesqrt(q) : sonst; } // eine Richtung der Laenge null gaebe einen ungueltigen Wert, im Bild ein schwarzer Fleck mit weissem Hof
vec3 nrm(vec2 t) { t = t * 2. - 1.; return vec3(t, sqrt(max(0., 1. - dot(t, t)))); }
// >>> Bewegung
// ---- Bewegung des Haarpfropfs (haarpfropf.gd): Er ist ein zäher Deckel, kein Stein ----
uniform vec4 heben = vec4(0., 1., 0., 0.); // Höhe am Haar, Kante der Ablösung (1 = alles fest, -2 = alles los), Beule in der Mitte, Verdrehen
uniform vec3 form = vec3(1., 0., 0.);      // Streckung nach oben, Schüssel (Rand hängt), Flattern
uniform float schlag = 0.;
const vec2 ZUM_HAAR = vec2(.228, .974);
vec3 verformt(vec3 p) {
	vec2 e = p.xz / 20.5; float r = length(e), seite = dot(e, ZUM_HAAR);
	float ab = smoothstep(heben.y - .55, heben.y + .85, seite);
	p.y += heben.x * ab * (.55 + .45 * smoothstep(-.4, 1., seite)) + heben.z * max(0., 1. - r * r);
	p.xz -= ZUM_HAAR * heben.x * ab * r * .22;      // was sich hebt, rutscht nach innen
	p.xz *= 1. / sqrt(form.x); p.y *= form.x;
	float rr = min(r, 1.25); p.y -= form.y * rr * rr * 9.; p.xz *= 1. - .30 * min(abs(form.y), 1.6) * rr * rr * .55;
	p.y += form.z * rr * rr * 2.6 * sin(schlag + atan(e.y, e.x + 1e-5) * 2.);
	float w = heben.w * (1. - .6 * rr); p.xz = mat2(vec2(cos(w), sin(w)), vec2(-sin(w), cos(w))) * p.xz; return p;
}
void verforme(inout vec3 p, inout vec3 n) { vec3 v0 = p, t1 = normalize(cross(n, vec3(.31, .2, .93))), t2 = cross(n, t1); p = verformt(v0); vec3 n_ = cross(verformt(v0 + t1 * .2) - p, verformt(v0 + t2 * .2) - p); if (dot(n_, n_) > 1e-9) n = normalize(n_); }
// <<< Bewegung
void vertex() {
	if (werkzeug) { Z_CLIP_SCALE = .12; if (!IN_SHADOW_PASS) { float f = sign(PROJECTION_MATRIX[1][1]) / tan(sichtfeld * PI / 360.); float seite = PROJECTION_MATRIX[1][1] / PROJECTION_MATRIX[0][0]; PROJECTION_MATRIX[0][0] = f / seite; PROJECTION_MATRIX[1][1] = f; } } else Z_CLIP_SCALE = 1.;
	if (UV2.x > 3.5) { float w_ = MODEL_MATRIX[3].x * 3. + MODEL_MATRIX[3].z * 5.; VERTEX.z += sin(TIME * 7. + w_ - UV2.y * 5.) * .055 * UV2.y; VERTEX.y += sin(TIME * 5.3 + w_ - UV2.y * 3.) * .02 * UV2.y - .05 * UV2.y * UV2.y; }
	gr = tal ? 1. : max(1., pow(length(MODEL_MATRIX[1].xyz), .75)); op = VERTEX; on = NORMAL; lage = UV2.x; if (lage < 1.5) VERTEX += NORMAL * dicke * lage / gr; tb = mat3(einheit(MODEL_MATRIX[0].xyz, vec3(1., 0., 0.)), einheit(MODEL_MATRIX[1].xyz, vec3(0., 1., 0.)), einheit(MODEL_MATRIX[2].xyz, vec3(0., 0., 1.)));
	verforme(VERTEX, NORMAL);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; vl = COLOR.a;
	if (tal || boden_folgen) VERTEX += (inverse(MODEL_MATRIX) * vec4(0., boden_versatz(tal ? wp.xz : MODEL_MATRIX[3].xz), 0., 0.)).xyz;
}
void fragment() {
	vec3 a; vec3 wn; float tief = 1.; float s = lage; vec3 oe = einheit(on, vec3(0., 1., 0.));
	if (lage < 1.5) {
		vec3 bl = pow(abs(oe), vec3(6.)); bl /= bl.x + bl.y + bl.z; vec3 p = op * kachel * gr;
		vec4 hx = texture(fhoehe, p.zy), hy = texture(fhoehe, p.xz), hz = texture(fhoehe, p.xy); vec2 h = hx.rg * bl.x + hy.rg * bl.y + hz.rg * bl.z;
		if (s > .05) { float weit = smoothstep(18., 60., length(VERTEX)); if (h.x < mix(.30 + .60 * s, .1 + .5 * s, weit * .7)) discard; }
		vec3 nx = nrm(texture(fnormal, p.zy).xy), ny = nrm(texture(fnormal, p.xz).xy), nz = nrm(texture(fnormal, p.xy).xy); vec3 sg = sign(on);
		vec3 n = oe * .8 + (vec3(nx.z * sg.x, nx.y, nx.x) * bl.x + vec3(ny.x, ny.z * sg.y, ny.y) * bl.y + vec3(nz.x, nz.y, nz.z * sg.z) * bl.z) * .75; wn = einheit(tb * n, vec3(0., 1., 0.));
		tief = mix(smoothstep(.12, .85, h.x), 1., s * .4); a = COLOR.rgb * mix(.55, 1.6, h.y); a = mix(a * a * 1.1, a, .82) * satt;
	} else { a = COLOR.rgb * satt * 1.1; wn = einheit(tb * oe, vec3(0., 1., 0.)); }
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.)).xyz); if (!(dot(NORMAL, NORMAL) > .25)) NORMAL = normalize(VIEW + 1e-5); ALBEDO = clamp(a, vec3(0.), vec3(4.)); ROUGHNESS = .9; SPECULAR = .12; AO = tief; tie = tief; AO_LIGHT_AFFECT = .7;
	vec3 irr = tal ? vec3(1.04, 1., .95) * vl * vl * 4. * mix(.65, 1.2, wn.y * .5 + .5) : umgebungslicht(wp, wn); float rand = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 2.5);
	irr *= tal ? 1. : mix(.42, 1.05, smoothstep(-.8, .7, einheit(tb * op, vec3(0., 1., 0.)).y)); // unten dunkler: Fugen zwischen den Fusseln
	if (!tal) { a += (a * 1.5 + vec3(.020, .024, .036)) * smoothstep(1.6, 3.2, gr) * smoothstep(.13, .01, dot(a, vec3(.3, .55, .15))); ALBEDO = clamp(a, vec3(0.), vec3(4.)); } // grosse dunkle Ballen sahen im Schatten wie schwarze Loecher aus
	EMISSION = (a + vec3(.04) * rand + a * rand * .5) * irr * licht * mix(.28, 1.08, tief);
}
void light() { float n = dot(NORMAL, LIGHT); float r = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 3.); float g = pow(clamp(dot(VIEW, -LIGHT), 0., 1.), 3.) * .8; DIFFUSE_LIGHT += (clamp((n + .35) / 1.35, 0., 1.) + r * (.35 + g) * max(n + .45, 0.)) * ATTENUATION * LIGHT_COLOR / PI * mix(.45, 1., tie); }
