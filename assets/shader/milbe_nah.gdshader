shader_type spatial;
// Milben aus der Naehe, viele auf einmal: Fell, Kulleraugen und Ringelsocken der grossen Figur in EINEM Netz. Das Netz entsteht beim Laden in src/welt/milbennaehe.gd aus milbe_mittel.glb.
// Eckpunktfarbe wie im Modell. CUSTOM0: r = Teil (0 Fell, 1 Socke, 2 Auge, 3 Hut und Kleinkram), g = Bein, b = Kopf, a = Rauheit. CUSTOM1: Auge und Arm = Ort im Teil, sonst Farbe, a = 1 Arm
// Zusatzwerte je Milbe wie bei milbe_fern, zu r kommt achtmal die Ueberblendung in 64 Stufen dazu
render_mode ambient_light_disabled, cull_disabled;
#include "gemeinsam.gdshaderinc"
#include "milbe_bewegen.gdshaderinc"
uniform sampler2D fnormal : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D fhoehe : filter_linear_mipmap_anisotropic, repeat_enable; uniform float nachtglanz = .35;
const vec3 FELL[8] = vec3[](vec3(.88, .72, .48), vec3(.80, .42, .22), vec3(.42, .24, .15), vec3(.86, .80, .70), vec3(.62, .30, .32), vec3(.30, .42, .44), vec3(.82, .56, .20), vec3(.50, .40, .48));
varying vec3 op; varying vec3 on; varying vec3 teil; varying vec3 wp; varying mat3 tb; varying flat int feld; varying flat vec3 pelz; varying flat float da; varying flat float rau; varying float fern; varying float lage; varying float schatten;
void vertex() {
	feld = int(CUSTOM0.r + .5); rau = CUSTOM0.a; teil = CUSTOM1.rgb; lage = feld == 0 ? 1. - COLOR.a : 0.; float z = INSTANCE_CUSTOM.b; vec4 zu = INSTANCE_CUSTOM; float stufe = floor(zu.r / 8. + .001); zu.r -= stufe * 8.; da = stufe / 64.;
	vec3 p = VERTEX, n = NORMAL; op = p; on = n; if (lage < .95) p += (n + vec3(0., -.35, 0.) * lage) * .068 * lage * COLOR.b * (feld == 0 ? 1. : 0.);
	if (CUSTOM1.a > .5) { float hoch = clamp(zu.r - 1., 0., 1.); float w = hoch * (2.25 + .25 * sin(TIME * 11. + z * 40.) * clamp(zu.r - 2., 0., 1.)); mat2 d = dreh(w); p.zy = p.zy - teil.zy + d * teil.zy; n.zy = d * n.zy; } // Arme hoch beim Tragen und Jubeln
	milbe_bewegen(p, n, CUSTOM0.g, CUSTOM0.b, zu, TIME); VERTEX = p; NORMAL = normalize(n + 1e-5);
	tb = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz)); wp = (MODEL_MATRIX * vec4(p, 1.)).xyz; float nr = INSTANCE_CUSTOM.a * 7.999;
	fern = smoothstep(4., 11., length((MODELVIEW_MATRIX * vec4(0., .3, 0., 1.)).xyz)); vec3 f = FELL[int(nr)]; pelz = mix(pow(f, vec3(2.2)), f * mix(.85, 1.12, fract(z * 7.1)), fern); // vorn die Farbe der grossen Figur, hinten die der einfachen
}
vec3 nrm(vec2 t) { t = t * 2. - 1.; return vec3(t, sqrt(max(0., 1. - dot(t, t)))); }
float kreis(vec3 d, vec3 m, float r) { float w = acos(clamp(dot(d, normalize(m)), -1., 1.)); float f = max(fwidth(w), .004); return 1. - smoothstep(r - f, r + f, w); }
void fragment() {
	if (da < 1. && fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(.06711056, .00583715)))) >= da) discard;
	vec3 wn = normalize(tb * on), a; vec3 geo = normalize(NORMAL); if (!FRONT_FACING && feld != 0) geo = -geo; float ao = COLOR.r, glanz = 0.; vec3 welt_n = normalize((INV_VIEW_MATRIX * vec4(geo, 0.)).xyz); vec3 leucht = vec3(0.); ROUGHNESS = rau; SPECULAR = .15;
	if (feld == 0) { // Fell wie in pelz.gdshader
		vec3 grund = mix(pelz, vec3(.93, .36, .33), COLOR.g * .62); float tief = 1.; vec3 n = welt_n;
		if (lage < .95) {
			vec3 bl = pow(abs(normalize(on)), vec3(6.)); bl /= bl.x + bl.y + bl.z; vec3 q = op * 3.4; vec2 h = texture(fhoehe, q.zy).rg * bl.x + texture(fhoehe, q.xz).rg * bl.y + texture(fhoehe, q.xy).rg * bl.z;
			if (lage > .05 && h.x < mix(.22 + .62 * lage, .12 + .45 * lage, smoothstep(6., 30., length(VERTEX)))) discard;
			vec3 nx = nrm(texture(fnormal, q.zy).xy), ny = nrm(texture(fnormal, q.xz).xy), nz = nrm(texture(fnormal, q.xy).xy); vec3 sg = sign(on);
			n = normalize(welt_n * 1.1 + tb * (vec3(nx.z * sg.x, nx.y, nx.x) * bl.x + vec3(ny.x, ny.z * sg.y, ny.y) * bl.y + vec3(nz.x, nz.y, nz.z * sg.z) * bl.z) * .55);
			tief = mix(smoothstep(.10, .80, h.x), 1., .25 + lage * .6) * mix(1., .62 + .38 * lage, COLOR.b); a = grund * mix(.80, 1.22, h.y) * mix(.90, 1.08, lage);
		} else a = grund * 1.10;
		a *= .92; NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz); if (!(dot(NORMAL, NORMAL) > .25)) NORMAL = normalize(VIEW + 1e-5); ao = tief * mix(.45, 1., COLOR.r);
		vec3 irr = umgebungslicht(wp, n); irr = mix(irr, vec3(dot(irr, vec3(.33))) * vec3(1.16, 1., .84), .75 * (1. - fern)); float rand = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 2.5); float nacht = nabel_boden < -90. ? nachtglanz * fern : 0.;
		leucht = (a + a * rand * .6) * irr * mix(.30, 1.08, ao) + (a * .7 + .06) * rand * vec3(1., .72, .42) * nacht; ROUGHNESS = .92; SPECULAR = .1;
	} else {
		if (feld == 1) { float g = smoothstep(.48 - fwidth(COLOR.g), .52 + fwidth(COLOR.g), COLOR.g); a = mix(vec3(.89, .77, .57), mix(vec3(.60, .033, .015), vec3(.005, .107, .133), step(.5, COLOR.b)), g) * mix(.6, 1., ao); }
		else if (feld == 2) { // Kulleraugen wie in kulleraugen.gdshader
			vec3 d = normalize(teil); float w = acos(clamp(d.z, -1., 1.)), f = max(fwidth(w), .004), iris = 1. - smoothstep(.80 - f, .80 + f, w), pu = 1. - smoothstep(.60 - f, .60 + f, w);
			vec3 ir = mix(vec3(.006, .147, .179), vec3(.147, .71, .604), smoothstep(.35, -.75, d.y / .717) * .7) * mix(1., .30, smoothstep(.73, .80, w)) * mix(.62, 1., smoothstep(.60, .68, w)); vec3 we = vec3(.89, .81, .67) * mix(vec3(1.), vec3(1., .84, .78), smoothstep(1., 1.9, w));
			float li = max(kreis(d, vec3(.31, .34, 1.), .185), max(kreis(d, vec3(-.33, -.31, 1.), .085), kreis(d, vec3(-.17, -.44, 1.), .040) * .7)); a = mix(mix(we, mix(ir, vec3(.004, .010, .010), pu), iris), vec3(1.), li) * mix(.62, 1., ao); leucht = vec3(.85, .82, .78) * li; glanz = 1.; }
		else { a = teil * mix(.45, 1., ao); glanz = 1. - rau; }
		NORMAL = geo; leucht += a * umgebungslicht(wp, welt_n) * mix(.35, 1.05, ao);
	}
	ALBEDO = clamp(a, vec3(0.), vec3(4.)); EMISSION = leucht; METALLIC = 0.; SPECULAR = feld == 0 ? .1 : .5 * glanz;
	AO_LIGHT_AFFECT = 0.; BACKLIGHT = vec3(0.); schatten = mix(.45, 1., ao);
}
void light() {
	float n = dot(NORMAL, LIGHT);
	if (feld == 0) { float r = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 3.), g = pow(clamp(dot(VIEW, -LIGHT), 0., 1.), 3.) * .8; DIFFUSE_LIGHT += (clamp((n + .45) / 1.45, 0., 1.) + r * (.35 + g) * max(n + .45, 0.)) * ATTENUATION * LIGHT_COLOR / PI * schatten; }
	else { DIFFUSE_LIGHT += clamp(n, 0., 1.) * ATTENUATION * LIGHT_COLOR / PI * schatten; float s = clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0., 1.); SPECULAR_LIGHT += pow(s, mix(400., 12., ROUGHNESS)) * step(0., n) * (1. - ROUGHNESS) * .6 * ATTENUATION * LIGHT_COLOR * SPECULAR_AMOUNT; }
}
