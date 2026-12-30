shader_type spatial;
// Weicher Schatten unter den Lagerteilen: dunkelt die Haut dort ab, wo etwas aufsteht. Netz kommt aus anschmiegen.py
render_mode unshaded, blend_mul, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
void vertex() { POSITION = PROJECTION_MATRIX * vec4((MODELVIEW_MATRIX * vec4(VERTEX, 1.)).xyz * .988, 1.); } // ein wenig zur Kamera, damit die Haut es beim Atmen nicht verdeckt
void fragment() { float a = smoothstep(0., 1., COLOR.a); ALBEDO = mix(vec3(1.), vec3(.42, .29, .29), a * .80); }
