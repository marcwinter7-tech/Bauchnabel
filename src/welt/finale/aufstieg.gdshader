shader_type spatial;
// Rockos Finale, Bild 7: der Aufstieg. Vier Aufsichten stecken ineinander (120 m, 800 m, 6,4 km, 48 km), je Bildpunkt gewinnt die feinste.
// Ganz oben loest das Rundbild sie ab, in dem man den Horizont sieht. Er atmet. Liegt auf einer Kugel um die Kamera
render_mode unshaded, cull_front, fog_disabled, shadows_disabled, depth_draw_never;
uniform sampler2D stufe_0 : filter_linear_mipmap_anisotropic, repeat_disable; uniform sampler2D stufe_1 : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D stufe_2 : filter_linear_mipmap_anisotropic, repeat_disable; uniform sampler2D stufe_3 : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D rund : filter_linear_mipmap, repeat_enable;
uniform float hoehe = 40.; // Meter ueber der Strasse
uniform vec2 versatz = vec2(0.); // wo die Arche steht, Meter
uniform float oben = 0.; // 0 Aufsicht, 1 Rundbild
uniform float atem = 0.; // -1..1, hebt den Horizont
uniform float hell = 1.; uniform float deckt = 1.;
varying vec3 d_;
void vertex() { d_ = VERTEX; }
vec3 w(vec3 c) { return c * c * 4.; }
float z1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec3 sterne(vec3 d) {
	vec3 c = mix(vec3(.030, .036, .085), vec3(.004, .007, .024), smoothstep(-.1, .7, d.y)); vec3 a = abs(d); vec2 u = a.y > max(a.x, a.z) ? d.xz / a.y : a.x > a.z ? d.yz / a.x + 7. : d.xy / a.z + 13.; 
	for (int i = 0; i < 2; i++) { vec2 q = u * (38. + 46. * float(i)); vec2 f = fract(q) - .5, g = floor(q); float r = z1(g + float(i) * 31.); vec2 o = (vec2(z1(g + 3.), z1(g + 5.)) - .5) * .7; float k = smoothstep(.09, .0, length(f - o)) * step(.80, r); c += mix(vec3(.75, .85, 1.), vec3(1., .85, .65), z1(g + 9.)) * k * (.35 + 1.1 * pow(fract(r * 57.), 4.)) * (.8 + .2 * sin(TIME * (1. + 3. * r) + r * 40.)) * smoothstep(-.02, .25, d.y); }
	vec3 mo = normalize(vec3(-.42, .52, -.62)); float m = dot(d, mo); c += vec3(1., .95, .82) * (smoothstep(.99935, .99955, m) * 1.6 + .10 * pow(max(m, 0.), 700.) + .035 * pow(max(m, 0.), 30.)); return c;
}
void fragment() {
	vec3 d = normalize(d_); vec3 himmel = sterne(d); vec3 c = himmel;
	if (oben < 1. && d.y < -.004) {
		vec2 p = versatz + d.xz * (hoehe / -d.y); vec2 dx = dFdx(p), dy = dFdy(p); vec3 l = vec3(0.); float da = 0.;
		vec4 breit = vec4(120., 800., 6400., 48000.);
		for (int i = 3; i >= 0; i--) { float b = breit[i]; vec2 u = p / b + .5; float r = max(abs(p.x), abs(p.y)) / (b * .5); if (r > 1. && i < 3) continue; float g = i == 3 ? 1. : smoothstep(1., .72, r);
			vec3 t = i == 0 ? textureGrad(stufe_0, u, dx / b, dy / b).rgb : i == 1 ? textureGrad(stufe_1, u, dx / b, dy / b).rgb : i == 2 ? textureGrad(stufe_2, u, dx / b, dy / b).rgb : textureGrad(stufe_3, u, dx / b, dy / b).rgb; l = mix(l, w(t), g); }
		float fern = length(p - versatz) / hoehe; c = mix(l, vec3(.050, .048, .085), 1. - exp(-pow(fern * .16, 2.))); }
	if (oben > 0.) { float h = asin(clamp(d.y, -1., 1.)); h -= atem * .050 * smoothstep(-1.0, -.10, h) * smoothstep(1.2, .3, h); vec2 u = vec2(atan(d.x, -d.z) / TAU + .5, .5 - h / PI); vec4 t = textureLod(rund, u, 0.); c = mix(c, mix(himmel, w(t.rgb), t.a), oben); }
	ALBEDO = clamp(c * hell, 0., 12.); ALPHA = deckt;
}
