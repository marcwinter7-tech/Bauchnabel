shader_type spatial;
// Leuchtendes Lampenglas: in der Mitte hell, zum Rand hin warm und dunkler, damit man die Woelbung sieht statt einer weissen Scheibe
render_mode ambient_light_disabled;
uniform vec3 kern : source_color = vec3(1., .874, .604); uniform vec3 rand : source_color = vec3(1., .60, .26); uniform float kraft = 9.;
void fragment() { float nv = clamp(abs(dot(normalize(NORMAL), VIEW)), 0., 1.); ALBEDO = vec3(.9, .8, .6); ROUGHNESS = .15; EMISSION = mix(rand * .22, kern, pow(nv, 2.6)) * kraft * mix(.8, 1., smoothstep(2., 14., length(VERTEX))); }
