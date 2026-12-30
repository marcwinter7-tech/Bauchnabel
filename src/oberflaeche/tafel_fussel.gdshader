shader_type canvas_item;
render_mode skip_vertex_transform;
// Der Fusselberg über den noch verborgenen Ringen. Beim Durchbruch saugt "weg" ihn Ball für Ball ab.
uniform float weg = 0.0;
uniform vec2 sog = vec2(0.0, -900.0);
varying flat vec2 feld;
varying flat float schatten;
varying flat float sicht;
varying flat vec3 ton;
void vertex() {
	schatten = INSTANCE_CUSTOM.z;
	ton = COLOR.rgb;
	feld = vec2(mod(INSTANCE_CUSTOM.x, 4.0), floor(INSTANCE_CUSTOM.x / 4.0));
	float t = clamp((weg * 1.7 - INSTANCE_CUSTOM.y) / 0.7, 0.0, 1.0);
	float zug = t * t;
	vec2 ort = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	float atem = 1.0 + 0.012 * sin(TIME * 1.3 + INSTANCE_CUSTOM.w * 6.28);
	float a = zug * 5.0 * (INSTANCE_CUSTOM.w - 0.5);
	vec2 v = (MODEL_MATRIX * vec4(VERTEX, 0.0, 0.0)).xy * atem * (1.0 - zug * 0.8);
	v = vec2(v.x * cos(a) - v.y * sin(a), v.x * sin(a) + v.y * cos(a));
	vec2 ziel = (CANVAS_MATRIX * vec4(0.0)).xy + sog;
	vec2 kurve = vec2(-(ziel - ort).y, (ziel - ort).x) * 0.25 * (INSTANCE_CUSTOM.w - 0.5) * sin(zug * 3.14);
	VERTEX = mix(ort, ziel, zug * zug) + kurve + v;
	sicht = 1.0 - smoothstep(0.86, 1.0, t);
	if (schatten > 0.5) sicht *= 1.0 - smoothstep(0.0, 0.3, t);
}
void fragment() {
	vec4 c = texture(TEXTURE, (feld + UV) / 4.0);
	if (schatten > 0.5) COLOR = vec4(0.03, 0.02, 0.05, smoothstep(0.0, 0.9, c.a) * 0.42 * sicht);
	else COLOR = vec4(c.rgb * ton, c.a * sicht);
}
