shader_type canvas_item;
// Eine gerechnete Ebene des Titelbilds. Die Maske sagt, wo Haarspitzen sind: nur sie wehen.
// Beim Kopf dazu: Backen blähen sich, die Nase holt Luft. Kostet zwei Blicke ins Bild je Bildpunkt.
uniform sampler2D weht : hint_default_black, filter_linear;
uniform vec2 gr = vec2(1.0);
uniform vec2 richtung = vec2(-0.5, 0.85);
uniform float zeit = 0.0;
uniform float ruhe = 2.0;
uniform float boe = 0.0;
uniform float grob = 1.0;
uniform bool gesicht = false;
uniform vec2 backe_l;
uniform vec2 backe_r;
uniform vec2 nase;
uniform float backen = 0.0;
uniform float einatmen = 0.0;
uniform float zucken = 0.0;
varying vec4 ton;

void vertex() {
	ton = COLOR;
}

vec2 beule(vec2 p, vec2 ort, float r, float kraft) {
	vec2 q = p - ort;
	return q * kraft * exp(-dot(q, q) / (r * r));
}

void fragment() {
	vec2 p = UV * gr;
	vec2 weg = vec2(0.0);
	float m = texture(weht, UV).r;
	if (m > 0.004) {
		float w = sin(p.x * 0.012 * grob + p.y * 0.008 * grob - zeit * 1.35) + 0.5 * sin(p.x * 0.029 * grob - p.y * 0.021 * grob - zeit * 2.2);
		float f = sin(p.x * 0.041 * grob + p.y * 0.055 * grob - zeit * 10.5) + 0.6 * sin(p.x * 0.093 * grob - zeit * 15.0);
		weg = m * (richtung * (ruhe * w + boe * (1.0 + 0.32 * f)) + vec2(richtung.y, -richtung.x) * (ruhe * 0.4 * w + boe * 0.16 * f));
	}
	if (gesicht) {
		weg += beule(p, backe_l, 62.0, backen) + beule(p, backe_r, 62.0, backen);
		weg += beule(p, nase, 58.0, einatmen * 0.09) + vec2(zucken * 9.0, -einatmen * 3.0) * exp(-dot(p - nase, p - nase) / 5200.0);
	}
	COLOR = texture(TEXTURE, (p - weg) / gr) * ton;
}
