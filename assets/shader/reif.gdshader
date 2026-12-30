shader_type spatial;
// Reif: viele kleine Kristalle, jeder erscheint, sobald die Staerke seinen Zufallswert (Eckpunkt-Blau) uebersteigt
render_mode cull_back, specular_schlick_ggx, diffuse_burley, shadows_disabled;
instance uniform float staerke : hint_range(0., 1.) = .45; uniform vec3 farbe : source_color = vec3(.90, .97, 1.); uniform vec3 tief : source_color = vec3(.52, .78, .88);
uniform bool werkzeug = false; uniform float sichtfeld = 55.; varying float z; varying float h;
void vertex() { z = COLOR.b; h = COLOR.r; if (werkzeug) { Z_CLIP_SCALE = .12; if (!IN_SHADOW_PASS) { float f = sign(PROJECTION_MATRIX[1][1]) / tan(sichtfeld * PI / 360.); float seite = PROJECTION_MATRIX[1][1] / PROJECTION_MATRIX[0][0]; PROJECTION_MATRIX[0][0] = f / seite; PROJECTION_MATRIX[1][1] = f; } } else Z_CLIP_SCALE = 1.; }
void fragment() { if (z > staerke) discard; float f = clamp(dot(NORMAL, VIEW), 0., 1.); vec3 c = mix(tief, farbe, .35 + .65 * h); ALBEDO = c; EMISSION = c * (.22 + .35 * pow(1. - f, 2.)); ROUGHNESS = .18; SPECULAR = .8; }
