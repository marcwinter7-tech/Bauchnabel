shader_type spatial;
// Spitze (Umhang der Milbenkoenigin): UV.x je Bogen eine Kachel, UV.y 0 oben bis 1 unten. Muster: r = Faden, g = Dicke. Nah scharf ausgeschnitten, fern gerastert, damit sie duenn bleibt. Eckpunktfarbe: r = Schatten
render_mode cull_disabled;
uniform sampler2D muster : filter_linear_mipmap_anisotropic, repeat_enable; uniform vec3 farbe : source_color = vec3(.97, .92, .83);
uniform bool werkzeug = false; uniform float sichtfeld = 55.;
void vertex() { if (werkzeug) { Z_CLIP_SCALE = .12; if (!IN_SHADOW_PASS) { float f = sign(PROJECTION_MATRIX[1][1]) / tan(sichtfeld * PI / 360.); float seite = PROJECTION_MATRIX[1][1] / PROJECTION_MATRIX[0][0]; PROJECTION_MATRIX[0][0] = f / seite; PROJECTION_MATRIX[1][1] = f; } } else Z_CLIP_SCALE = 1.; }
float korn(vec2 p) { return fract(52.9829189 * fract(dot(p, vec2(.06711056, .00583715)))); }
void fragment() {
	vec2 u = vec2(UV.x, clamp(UV.y, .002, .998)); vec3 m = texture(muster, u).rgb; vec2 px = fwidth(UV * vec2(512., 2048.)); float fern = smoothstep(1.6, 4.5, max(px.x, px.y));
	if (m.r < mix(.45, .04 + .75 * korn(FRAGCOORD.xy), fern)) discard;
	vec2 e = vec2(1. / 512., 1. / 2048.); float hx = texture(muster, u + vec2(e.x * 2., 0.)).g - texture(muster, u - vec2(e.x * 2., 0.)).g, hy = texture(muster, u + vec2(0., e.y * 2.)).g - texture(muster, u - vec2(0., e.y * 2.)).g;
	vec3 t = normalize(dFdx(VERTEX) * dFdy(UV.y) - dFdy(VERTEX) * dFdx(UV.y)), b = normalize(dFdx(VERTEX) * dFdy(UV.x) - dFdy(VERTEX) * dFdx(UV.x)); t *= sign(dot(t, dFdx(VERTEX)) * dFdx(UV.x) + dot(t, dFdy(VERTEX)) * dFdy(UV.x)); b *= sign(dot(b, dFdx(VERTEX)) * dFdx(UV.y) + dot(b, dFdy(VERTEX)) * dFdy(UV.y));
	NORMAL = normalize(NORMAL - (t * hx + b * hy) * 1.6 * (1. - fern)); float rand = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 3.);
	ALBEDO = farbe * mix(.70, 1.06, m.g) * (1. + rand * .25); ROUGHNESS = .85; SPECULAR = .15; AO = mix(.75, 1., COLOR.r); BACKLIGHT = farbe * .45;
}
