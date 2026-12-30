shader_type spatial;
// Vorschlag fuer Milben in der Ferne: Farbfelder aus Eckpunktfarbe b, Beine aus r, Kopf aus g. Bewegung und Volk macht der Look-Thread
render_mode ambient_light_disabled, diffuse_burley;
#include "gemeinsam.gdshaderinc"
uniform vec3 hut : source_color = vec3(.54, .33, .15); instance uniform vec4 fell : source_color = vec4(.95, .86, .68, 1.); varying vec3 wp; varying vec3 wn; varying flat vec3 fa;
void vertex() { int i = int(round(COLOR.b * 8.)); fa = i == 0 ? fell.rgb : i == 1 ? vec3(.93, .90, .82) : i == 2 ? vec3(.012, .012, .015) : i == 3 ? vec3(.68, .06, .03) : i == 4 ? vec3(.008, .11, .13) : i == 5 ? vec3(.80, .66, .46) : i == 6 ? hut : vec3(.80, .13, .05); wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.)).xyz); }
void fragment() { ALBEDO = fa * .85; ROUGHNESS = .85; SPECULAR = .15; EMISSION = fa * .85 * umgebungslicht(wp, wn) * mix(.35, 1.05, COLOR.a); }
