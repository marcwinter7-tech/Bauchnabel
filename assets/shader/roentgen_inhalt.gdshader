shader_type spatial;
// Was im Haufen steckt, nur mit Roentgenbrille zu sehen, auch durch die Duenen. Netz: QuadMesh 2 x 2, gleiche Lagen und INSTANCE_CUSTOM wie die Haufen
// b: .25 Krempel (grauer Wuerfel mit Punkten), .5 Metallkern (blauer Hufeisenmagnet), .75 Fund (goldener Stern), 1 Springfeder (rosa Zickzack). Form UND Farbe, damit es auch bei Farbsehschwaeche klar ist
render_mode unshaded, blend_add, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled; global uniform float wind_zeit;
uniform float roentgen = 0.; varying flat vec4 cu; varying flat float weit;
void vertex() { cu = INSTANCE_CUSTOM; float g = length(MODEL_MATRIX[0].xyz); vec3 c = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.)).xyz; weit = length(c); MODELVIEW_MATRIX = mat4(vec4(g, 0., 0., 0.), vec4(0., g, 0., 0.), vec4(0., 0., g, 0.), vec4(c, 1.)); }
float kiste(vec2 p, vec2 b) { vec2 d = abs(p) - b; return length(max(d, 0.)) + min(max(d.x, d.y), 0.); }
void fragment() { if (roentgen <= .01) discard; vec2 p = (UV * 2. - 1.) * vec2(1., -1.); float d = 9.; vec3 f = vec3(.55, .62, .68); float an = .55; p *= 1.08; vec2 k = p; float w = sin(cu.a * 40.) * .25; k = mat2(vec2(cos(w), sin(w)), vec2(-sin(w), cos(w))) * k;
	if (cu.b > .87) { float x = clamp(k.y, -.42, .42); float z = abs(fract(x * 3.6 + .25) - .5) * 4. - 1.; d = abs(k.x - z * .24) * .55 - .055; d = max(d, abs(k.y) - .46); d = min(d, min(kiste(k - vec2(0., .50), vec2(.30, .05)), kiste(k + vec2(0., .50), vec2(.30, .05)))); f = vec3(1., .30, .62); an = 1.; }
	else if (cu.b > .62) { float a = atan(k.x, k.y); float r = length(k); float b = abs(fract(a / 1.25664 + .5) - .5) * 2.; d = (r - .52 * mix(1., .46, b)) * .7; f = vec3(1., .74, .18); an = 1.15; }
	else if (cu.b > .37) { vec2 q = k - vec2(0., .10); d = q.y > 0. ? abs(length(q) - .34) - .11 : kiste(vec2(abs(q.x) - .34, q.y + .24), vec2(.11, .24)); f = q.y < -.30 ? vec3(.80, .95, 1.) : vec3(.16, .56, 1.); an = 1.; }
	else { d = abs(kiste(k, vec2(.34))) - .045; vec2 q = abs(k); d = min(d, min(length(k) - .07, length(q - .18) - .07)); }
	float puls = .85 + .15 * sin(TIME * 3. + cu.a * 20.); float inn = smoothstep(.02, -.02, d); float schein = exp(-max(d, 0.) * 9.) * .35; float ring = exp(-(length(p) - .93) * (length(p) - .93) * 816.) * .22; float nah = smoothstep(27., 20., weit) * smoothstep(.6, 2.2, weit);
	ALBEDO = (f * (inn * .95 + schein) * an + vec3(.18, .45, .70) * ring) * puls * nah * roentgen; ALPHA = 1.; }
