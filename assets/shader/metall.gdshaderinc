// Blankes Metall ohne echte Spiegelung: die Umgebung wird aus Tiefe, Goldschein und Streiflichtern geraten. Braucht gemeinsam.gdshaderinc. n, v in Weltachsen
vec3 metall_glanz(sampler3D ra, vec3 c, vec3 n, vec3 v, vec3 ort, float ao) {
	vec3 r = reflect(-v, n); vec3 um = umgebungslicht(ort, r); float ho = smoothstep(-.45, .55, r.y); float st = smoothstep(.50, .60, texture(ra, r * .24 + ort * .012).r); float fe = smoothstep(.54, .60, texture(ra, r * .62 + .4).r);
	float nv = clamp(dot(n, v), 0., 1.); vec3 f = c + (1. - c) * pow(1. - nv, 5.); return f * (um * mix(.35, 1.45, ho) + (um + .10) * (st * 1.5 + fe * .55)) * mix(.35, 1., ao); }
