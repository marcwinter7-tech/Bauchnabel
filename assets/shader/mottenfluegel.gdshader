shader_type spatial;
// Samtiger Mottenfluegel (Schicht 15). Eckpunktfarbe: r = Schatten, g = u (0 Wurzel, 1 Aussenrand), b = v (0 Vorderkante, 1 Hinterkante), a = 1 Vorderfluegel, 0,5 Hinterfluegel. Grundfarbe je Tier als Instanzwert "fell", das Muster leitet sich daraus ab
render_mode ambient_light_disabled, cull_disabled;
#include "gemeinsam.gdshaderinc"
uniform sampler2D fnormal : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D fhoehe : filter_linear_mipmap_anisotropic, repeat_enable;
instance uniform vec4 fell : source_color = vec4(.93, .86, .74, 1.); instance uniform float leuchten : hint_range(0., 1.) = 0.;
varying vec3 op; varying vec3 wp; varying vec3 wn;
void vertex() { op = VERTEX; wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
float band(float x, float m, float b, float f) { return smoothstep(m - b - f, m - b + f, x) * (1. - smoothstep(m + b - f, m + b + f, x)); }
void fragment() {
	float u = COLOR.g, w = COLOR.b, hi = 1. - step(.75, COLOR.a); vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.)).xyz), n = normalize(wn); if (dot(n, v) < 0.) n = -n;
	vec2 q = vec2(op.x, op.z) * 4.2; float h1 = texture(fhoehe, q).g, h2 = texture(fhoehe, q * vec2(.6, 1.7) + .3).r; vec3 fn = texture(fnormal, q * 1.3).xyz - .5;
	float kalt = step(fell.r + .02, fell.b); vec3 g = fell.rgb; vec3 dunkel = pow(g, vec3(1.7)) * mix(vec3(.46, .30, .28), vec3(.24, .30, .46), kalt), hell = mix(g, mix(vec3(1., .93, .80), vec3(.96, .98, 1.), kalt), .62);
	float wz = (h1 - .5) * .07; float f = .012 + fwidth(u);
	vec3 a = mix(g * .74, g * 1.10, smoothstep(.02, .55, u)); a = mix(a, dunkel, .55 * smoothstep(.22, .0, u));
	float b1 = u + .035 * sin(w * 15. + hi * 2.) + wz, b2 = u + .022 * sin(w * 22. + 1.) + wz * .6; a = mix(a, dunkel, band(b1, .30, .020, f) * .85); a = mix(a, hell, band(b1, .355, .018, f) * .7);
	a = mix(a, dunkel, band(b2, .83, .030, f)); a = mix(a, hell, band(b2, .775, .016, f) * .9); a = mix(a, g * .62, smoothstep(.87, .92, b2)); a = mix(a, hell, smoothstep(.955, .985, u + wz * .3));
	// Augenfleck: runde Scheibe in Metern, damit er nie eiert
	vec2 p = hi > .5 ? vec2((u - .58) * .27, (w - .52) * .235) : vec2((u - .585) * .40, (w - .47) * .245); float r = length(p) + wz * .05, e = max(fwidth(r), .0016), R = hi > .5 ? .042 : .050;
	a = mix(a, dunkel * .55, 1. - smoothstep(R - e, R + e, r)); a = mix(a, mix(vec3(.93, .60, .20), vec3(.72, .86, 1.), kalt), 1. - smoothstep(R * .80 - e, R * .80 + e, r)); a = mix(a, mix(vec3(.09, .30, .33), vec3(.10, .16, .36), kalt), 1. - smoothstep(R * .60 - e, R * .60 + e, r)); a = mix(a, vec3(.03, .03, .05), 1. - smoothstep(R * .36 - e, R * .36 + e, r));
	float gl = 1. - smoothstep(R * .13 - e, R * .13 + e, length(p - vec2(.13, -.17) * R * 1.6)); a = mix(a, vec3(1., .97, .92), gl);
	a *= mix(.80, 1.16, h1) * mix(.92, 1.06, h2); n = normalize(n + (INV_VIEW_MATRIX * vec4(fn, 0.)).xyz * .22); float rand = pow(1. - clamp(dot(n, v), 0., 1.), 2.2), s = mix(.45, 1., COLOR.r);
	vec3 irr = umgebungslicht(wp, n); irr = mix(irr, vec3(dot(irr, vec3(.33))) * mix(vec3(1.12, 1., .88), vec3(.94, 1., 1.12), kalt), .6);
	ALBEDO = a; ROUGHNESS = .95; SPECULAR = .08; NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz); BACKLIGHT = a * .45; EMISSION = (a + mix(a, hell, .5) * rand * .7) * irr * s * 1.02 + mix(a, hell, .4) * leuchten * (.5 + rand);
}
