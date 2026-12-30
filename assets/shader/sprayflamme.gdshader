shader_type spatial;
// Haarspray-Fackel: gemalte Flamme, innen Pink, aussen Violett, an Lack Blau. Kein echtes Feuer: weiche Zungen mit klaren Farbstufen, die nach vorn ziehen und sich dort aufloesen.
// Netz: Schlauch laengs -Z, Laenge 1 (h = 0 Duese, 1 Spitze), gebaut in Look.sprayflamme_bauen. frei = 0..1, wie weit die Flamme kommt, bevor sie auf etwas trifft: dahinter laeuft sie an der Flaeche auseinander
render_mode unshaded, cull_back, depth_draw_never, blend_mix, shadows_disabled, fog_disabled;
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable;
uniform vec3 kern : source_color = vec3(1., .90, .95); uniform vec3 pink : source_color = vec3(1., .22, .58); uniform vec3 rand : source_color = vec3(.52, .12, .72); uniform vec3 blau : source_color = vec3(.02, .56, 1.); uniform vec3 blauhell : source_color = vec3(.62, .93, 1.);
uniform float laenge = 9.; uniform float an = 1.; // an: 0 aus, 1 voll (beim Anzuenden und Loslassen weich fahren)
uniform float frei = 1.; uniform float lack = 0.; // lack 0..1: trifft auf Lack, dort wird sie blau
uniform float lage = 0.; // 0 aussen, 1 innerer Kern
uniform float staerke = 2.1;
varying float h; varying float tr; varying vec3 q_; varying float quer;
void vertex() { h = clamp(-VERTEX.z, 0., 1.); float t = TIME; vec2 r = VERTEX.xy; float w = length(r); vec2 d = w > 1e-5 ? r / w : vec2(0., 1.); float la = mix(1., .72, lage) * mix(.25, 1., an);
	vec3 p = vec3(d * .35, h * 1.5 - t * 1.7); vec2 wo = vec2(textureLod(rausch, p + .13, 0.).r, textureLod(rausch, p + .61, 0.).r) - .5; float bu = textureLod(rausch, vec3(d * .55, h * 2.2 - t * 2.1), 0.).r - .5;
	float hh = min(h * la, frei); float ueber = max(h * la - frei, 0.) * laenge; r = d * (w * (1. + bu * 1.1 * smoothstep(.05, .5, h)) * mix(1., .52, lage) + ueber * .55) + wo * h * h * 1.6 * (1. - .7 * step(.001, ueber)); tr = (1. - smoothstep(.0, .22, frei - h * la)) * step(frei, .999);
	VERTEX = vec3(r, -hh * laenge - .02 + ueber * .10 * (.5 + bu)); q_ = vec3(d, h); quer = w; }
void fragment() { float t = TIME; float f = clamp(abs(dot(normalize(NORMAL), VIEW)), 0., 1.); vec2 d = normalize(q_.xy + 1e-5);
	float n = texture(rausch, vec3(d * .42, q_.z * 1.25 - t * 1.9)).r, n2 = texture(rausch, vec3(d * 1.1, q_.z * 2.9 - t * 2.6)).r; float zun = n * .68 + n2 * .32; // Zungen ziehen nach vorn
	float dichte = f * .85 + (zun - .5) * 1.7 + .28 - h * h * .85 + lage * .12 + tr * .30; float a = smoothstep(.02, .30, dichte);
	float s1 = smoothstep(.30, .42, dichte), s2 = smoothstep(.66, .80, dichte - h * .25); // zwei gemalte Stufen
	vec3 c = mix(rand, pink, s1); c = mix(c, mix(pink, kern, .75), s2 * mix(.35, 1., lage)); float bl = clamp(tr * 1.4 * lack + smoothstep(.10, .0, h) * .55, 0., 1.); c = mix(c, mix(blau, blauhell, s2 * .8 + .2 * s1), bl);
	ALBEDO = c * staerke * mix(.8, 1.15, lage); ALPHA = clamp(a * mix(.62, .92, s1) * smoothstep(.0, .015, h) * smoothstep(1., .82, h) * smoothstep(0., .15, an), 0., 1.); }
