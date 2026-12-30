shader_type canvas_item;
// Ein ausgeschnittenes Stück Filz für Schilder: Fläche, weiche Schnittkante, Dicke und Schatten.
uniform vec3 farbe : source_color = vec3(0.1, 0.3, 0.32);
uniform vec2 groesse = vec2(100.0);
uniform float rand = 24.0;     // Platz für den Schatten rundum
uniform float radius = 20.0;
uniform float kachel = 300.0;
float kasten(vec2 p, vec2 h, float r) { vec2 q = abs(p) - h + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
void fragment() {
	vec2 p = UV * groesse - groesse * 0.5; vec2 h = groesse * 0.5 - rand;
	float s = texture(TEXTURE, (UV * groesse) / kachel).r;
	float d = kasten(p, h, radius) + (texture(TEXTURE, UV * groesse / kachel * 1.7).r - 0.5) * 2.6;
	float sch = 1.0 - smoothstep(-6.0, rand * 0.8, kasten(p - vec2(4.0, 8.0), h, radius));
	float a = 1.0 - smoothstep(-0.8, 0.8, d);
	float korn = (s - 0.5) * 1.05;
	vec3 f = farbe * (1.0 + korn) + max(korn, 0.0) * 0.04;
	float e = 0.5; vec2 g = vec2(kasten(p + vec2(e, 0), h, radius) - kasten(p - vec2(e, 0), h, radius), kasten(p + vec2(0, e), h, radius) - kasten(p - vec2(0, e), h, radius));
	f *= 1.0 + smoothstep(-7.0, 0.0, d) * dot(g, vec2(-0.6, -0.8)) * 0.42;
	f *= 1.08 - 0.16 * UV.y;
	COLOR = mix(vec4(0.03, 0.01, 0.02, sch * 0.5), vec4(f, 1.0), a);
}
