shader_type spatial;
// Rundbild aus drei gemalten Ebenen (hinten, mitte, vorn) mit Tiefe: naehere Ebenen verschieben sich staerker, wenn sich der Kopf bewegt, und atmen leicht. Bilder sind Wurzel-kodiert (hell = 4 * c * c)
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D hinten : filter_linear_mipmap, repeat_disable, hint_default_black; uniform sampler2D mitte : filter_linear_mipmap, repeat_disable, hint_default_transparent; uniform sampler2D vorn : filter_linear_mipmap, repeat_disable, hint_default_transparent;
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable;
uniform float hell = 1.; uniform float leben = 1.; // Staerke der Bewegung
uniform vec3 tiefen = vec3(.0, .010, .030); // Verschiebung je Meter Kopfbewegung quer zum Bild (Bildanteil)
uniform float nah = 0.; // 0..1 vordere Ebene kommt naeher (Umarmung, Sprung)
uniform float takt = 0.; // Buehnenlicht pumpt im Takt
uniform vec2 mitte_ort = vec2(.5, .5); varying vec3 op;
void vertex() { op = VERTEX; }
vec4 bild(sampler2D b, vec2 u) { vec4 c = texture(b, u); c.rgb = c.rgb * c.rgb * 4.; float r = step(0., u.x) * step(u.x, 1.) * step(0., u.y); return c * vec4(vec3(1.), r); }
void fragment() {
	vec3 k = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.)).xyz; vec2 v = vec2(-k.x, k.y); float t = TIME * leben; vec2 u = UV;
	vec2 uh = u + v * tiefen.x; float drueber = max(-uh.y, uh.y - 1.); vec3 c; if (drueber <= 0.) c = bild(hinten, uh).rgb; else { uh.y = uh.y < 0. ? -uh.y : 2. - uh.y; c = textureLod(hinten, uh, min(1. + drueber * 22., 6.)).rgb; c = c * c * 4. * (1. - .75 * smoothstep(0., .5, drueber)); } c *= 1. + takt * .5; // ueber dem Bildrand gespiegelt, unschaerfer und dunkler
	
	vec2 um = u + v * tiefen.y + vec2(.0016 * sin(t * .7 + floor(u.x * 9.) * 0.) , .0022 * sin(t * .9 + u.x * 9.)) * smoothstep(1., .55, u.y); vec4 m = bild(mitte, um); // Gaeste wiegen sich
	float fl = 1. + .35 * (texture(rausch, vec3(floor(um.x * 24.) * .13, t * .35, .2)).r - .5) * smoothstep(1.2, 2.6, m.r); c = mix(c, m.rgb * fl, m.a);
	vec2 uv_ = (u - mitte_ort) / (1. + nah * .9) + mitte_ort; uv_ += v * tiefen.z + vec2(.0030 * sin(t * .55) * smoothstep(1., .1, u.y), .0024 * sin(t * 1.1 + step(.5, u.x) * 1.7)); vec4 f = bild(vorn, uv_); 
	c = c * (1. + .06 * sin(t * .4)); vec3 schein = textureLod(hinten, u, 5.).rgb; schein *= schein * 4.; // Licht blueht ueber die Kanten
	c = mix(c, f.rgb, f.a); c += schein * .10 * (1. + takt); ALBEDO = clamp(c * hell, 0., 12.);
}
