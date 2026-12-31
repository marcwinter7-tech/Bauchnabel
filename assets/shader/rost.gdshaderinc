// Schicht 13: gemeinsamer Rost fuer Ring, Platten und Kruemel. Braucht sampler3D rausch. p in Metern am Stueck selbst
uniform vec3 rost_tief : source_color = vec3(.22, .125, .13); uniform vec3 rost : source_color = vec3(.46, .28, .245); uniform vec3 rost_hell : source_color = vec3(.68, .50, .41);
const mat3 RD = mat3(vec3(.36, .48, -.80), vec3(-.80, .60, 0.), vec3(.48, .64, .60));
float narbe(vec3 p) { p = RD * p; return texture(rausch, p * .42).r * .55 + texture(rausch, (RD * p) * 1.1 + .2).r * .29 + texture(rausch, (RD * RD * p) * 2.9 + .6).r * .16; }
float schuppe(vec3 p) { float h = narbe(p) * 5.2; float i = floor(h), f = h - i; return (i + smoothstep(.0, .10, f) * .85 + f * .15) / 5.2; } // Rost liegt in duennen Blaettern uebereinander
vec3 rh33(vec3 p) { p = fract(p * vec3(.1031, .1030, .0973)); p += dot(p, p.yxz + 33.33); return fract((p.xxy + p.yxx) * p.zyx); }
vec3 rissnetz(vec3 p) { vec3 i = floor(p), f = fract(p); float a = 9., b = 9., nr = 0.; for (int x = -1; x < 2; x++) for (int y = -1; y < 2; y++) for (int z = -1; z < 2; z++) { vec3 g = vec3(float(x), float(y), float(z)); vec3 h = rh33(i + g + 40.); float d = length(g + h - f); if (d < a) { b = a; a = d; nr = h.x; } else if (d < b) b = d; } return vec3(a, nr, b - a); } // Abstand zur Mitte, Nummer der Scholle 0..1, Abstand zum naechsten Riss
