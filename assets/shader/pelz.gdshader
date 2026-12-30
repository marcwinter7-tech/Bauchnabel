shader_type spatial;
// Weiches Fell fuer Milben: Kern plus Faserschalen in einem Netz. Eckpunktfarbe: r = Schatten, g = Backenrot, b = Felllaenge 0 bis 1, a = 1 Kern, darunter Schalen, 0 lose Straehne. Fellfarbe je Tier als Instanzwert "fell"
render_mode ambient_light_disabled, cull_disabled;
#include "gemeinsam.gdshaderinc"
uniform sampler2D fnormal : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D fhoehe : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float dicke = .062; uniform float kachel = 3.4; uniform float satt = .92; uniform vec3 rot : source_color = vec3(.93, .36, .33);
instance uniform vec4 fell : source_color = vec4(.93, .86, .74, 1.); instance uniform float leuchten : hint_range(0., 1.) = 0.;
varying vec3 op; varying vec3 on; varying float lage; varying mat3 tb; varying vec3 wp; varying float tie;
vec3 nrm(vec2 t) { t = t * 2. - 1.; return vec3(t, sqrt(max(0., 1. - dot(t, t)))); }
void vertex() { op = VERTEX; on = NORMAL; lage = 1. - COLOR.a; tb = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz));
	if (lage < .95) VERTEX += (NORMAL + vec3(0., -.35, 0.) * lage) * dicke * lage * COLOR.b * 1.1; wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	vec3 grund = mix(fell.rgb, rot, COLOR.g * .62); vec3 a; vec3 wn; float tief = 1.;
	if (lage < .95) {
		vec3 bl = pow(abs(normalize(on)), vec3(6.)); bl /= bl.x + bl.y + bl.z; vec3 p = op * kachel;
		vec2 h = texture(fhoehe, p.zy).rg * bl.x + texture(fhoehe, p.xz).rg * bl.y + texture(fhoehe, p.xy).rg * bl.z;
		if (lage > .05 && h.x < mix(.22 + .62 * lage, .12 + .45 * lage, smoothstep(6., 30., length(VERTEX)))) discard;
		vec3 nx = nrm(texture(fnormal, p.zy).xy), ny = nrm(texture(fnormal, p.xz).xy), nz = nrm(texture(fnormal, p.xy).xy); vec3 sg = sign(on);
		vec3 n = normalize(on) * 1.1 + (vec3(nx.z * sg.x, nx.y, nx.x) * bl.x + vec3(ny.x, ny.z * sg.y, ny.y) * bl.y + vec3(nz.x, nz.y, nz.z * sg.z) * bl.z) * .55; wn = normalize(tb * n);
		tief = mix(smoothstep(.10, .80, h.x), 1., .25 + lage * .6) * mix(1., .62 + .38 * lage, COLOR.b); a = grund * mix(.80, 1.22, h.y) * mix(.90, 1.08, lage);
	} else { a = grund * 1.10; wn = normalize(tb * on); }
	a *= satt; NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.)).xyz); if (!(dot(NORMAL, NORMAL) > .25)) NORMAL = normalize(VIEW + 1e-5); ALBEDO = clamp(a, vec3(0.), vec3(4.)); ROUGHNESS = .92; SPECULAR = .10; tie = tief * mix(.45, 1., COLOR.r);
	vec3 irr = umgebungslicht(wp, wn); irr = mix(irr, vec3(dot(irr, vec3(.33))) * vec3(1.16, 1., .84), .75); float rand = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 2.5);
	EMISSION = (a + a * rand * .6) * irr * mix(.30, 1.08, tie) + mix(grund, vec3(1., .9, .55), .5) * leuchten * (.55 + rand * 1.2);
}
void light() { float n = dot(NORMAL, LIGHT); float r = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 3.); float g = pow(clamp(dot(VIEW, -LIGHT), 0., 1.), 3.) * .8; DIFFUSE_LIGHT += (clamp((n + .45) / 1.45, 0., 1.) + r * (.35 + g) * max(n + .45, 0.)) * ATTENUATION * LIGHT_COLOR / PI * mix(.45, 1., tie); }
