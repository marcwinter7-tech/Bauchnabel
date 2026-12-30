shader_type spatial;
// Decke des Festsaals über dem Rundbild, siehe hemd.gd. Farbe wie im Bild wurzelkodiert
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
uniform vec3 farbe = vec3(0.3);
uniform float hell = 1.0;
uniform float nah = 0.0;
void fragment() { ALBEDO = farbe * farbe * 4.0 * hell; }
