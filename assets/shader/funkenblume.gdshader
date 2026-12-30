shader_type spatial;
// Feuerwerk aus weichen Punkten, die ein Bild ergeben (Look.feuerwerk_bauen). lauf 0..1 ueber die ganze Bluete. Kein Blitz: die Punkte gluehen weich auf, oeffnen sich, stehen, rieseln herunter
// INSTANCE_CUSTOM: rg = Ziel im Bild -1..1, b = Nachzug 0..1 (0 = Kopf), a = Zufall. COLOR = Farbe. Knoten = Mitte des Bildes, weit = halbe Breite in m
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float lauf = 0.; uniform float weit = 7.5; uniform float punkt = .62;
varying flat vec3 fa; varying flat float hell;
float auf(float t) { t = clamp(t * 1.9, 0., 1.); float q = 1. - t; return 1. - q * q * q; }
void vertex() {
	float z = INSTANCE_CUSTOM.a, na = INSTANCE_CUSTOM.b; float t = max(lauf - na * .055 * (1. + 2. * smoothstep(.4, 1., lauf)), 0.); float s = auf(t * (1. - .10 * z)); vec2 p = INSTANCE_CUSTOM.rg * s * weit; float fall = max(t - .42, 0.);
	vec3 o = vec3(p, sin(z * 40.) * weit * .10 * s); o.x += sin(t * 9. + z * 30.) * fall * .55; o.y -= fall * fall * (7. + 7. * z); vec3 m = MODEL_MATRIX[3].xyz; vec3 zu = CAMERA_POSITION_WORLD - m; zu.y = 0.; zu = normalize(zu + vec3(1e-4)); vec3 re = normalize(cross(vec3(0., 1., 0.), zu)); vec3 w = m + re * o.x + vec3(0., 1., 0.) * o.y + zu * o.z;
	float aus = smoothstep(1., .55 + .3 * z, lauf); float glimm = .72 + .28 * sin(lauf * 85. * (.6 + z) + z * 50.); hell = smoothstep(0., .07, t) * aus * mix(1., glimm, smoothstep(.3, .6, lauf)) * pow(1. - na, 1.7) * step(1e-4, t); float gr = punkt * (.65 + .7 * fract(z * 7.3)) * mix(1., .45, na) * mix(1., .6, smoothstep(.5, 1., lauf)) * smoothstep(0., .1, t);
	fa = mix(COLOR.rgb, vec3(1., .86, .62), smoothstep(.22, .0, lauf) * .6); w += INV_VIEW_MATRIX[0].xyz * VERTEX.x * gr * 2. + INV_VIEW_MATRIX[1].xyz * VERTEX.y * gr * 2.; VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.)).xyz; }
void fragment() { float d = length(UV - .5) * 2.; float s = exp(-d * d * 9.) * .55 + exp(-d * d * 60.) * 1.6; ALBEDO = (fa * fa * s + vec3(1., .95, .85) * exp(-d * d * 90.) * .7) * hell * smoothstep(1., .8, d); }
