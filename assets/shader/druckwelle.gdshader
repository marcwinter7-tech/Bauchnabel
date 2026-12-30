shader_type spatial;
// Schicht 14: Druckwelle aus verbogener Luft mit Staubkante. Netz und Werte: Look.druckwelle_bauen(), Look.druckwelle_setzen(). lauf 0..1 = Weg der Welle, kraft 0..1. Kein Weiss, kein Blitz
// UV.x = quer 0..1, UV.y = Hoehe 0 Boden .. 1 oben
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D bild : hint_screen_texture, filter_linear_mipmap, repeat_disable; uniform sampler3D rausch : filter_linear_mipmap, repeat_enable; uniform float lauf : hint_range(0., 1.) = 0.; uniform float kraft : hint_range(0., 1.) = 1.; uniform float rundum = 0.; uniform vec3 staub : source_color = vec3(.66, .60, .64);
void fragment() {
	vec3 n = normalize(NORMAL); if (!FRONT_FACING) n = -n; float streif = 1. - abs(dot(n, normalize(VIEW))); float a = texture(rausch, vec3(UV.x * 4., UV.y * 1.2 - lauf * 1.5, lauf * .8)).r, b = texture(rausch, vec3(UV.x * 13., UV.y * 4. - lauf * 3., .4)).r; float seite = mix(smoothstep(0., .14, UV.x) * smoothstep(1., .86, UV.x), 1., rundum); float aus = kraft * smoothstep(1., .50, lauf) * smoothstep(0., .05, lauf) * seite; float oben = smoothstep(1., .55, UV.y);
	float ringe = .5 + .5 * sin(UV.y * 34. - lauf * 20. + a * 5.); vec2 dr = n.xy * (.35 + streif) * (.6 + .8 * a) + vec2(b - .5, a - .5) * .5; float st = aus * oben; vec2 v = dr * st * .050 * mix(.6, 1.2, ringe);
	vec3 c = vec3(textureLod(bild, SCREEN_UV + v * 1.30, 0.).r, textureLod(bild, SCREEN_UV + v, 0.).g, textureLod(bild, SCREEN_UV + v * .72, 0.).b); float licht = dot(textureLod(bild, SCREEN_UV, 5.).rgb, vec3(.33)); c *= 1. + .16 * st * (ringe - .4) * smoothstep(.25, .8, streif + .2);
	float fuss = smoothstep(.42 + .25 * (a - .5), .0, UV.y); float d = fuss * smoothstep(.36, .66, a * .5 + b * .5) * aus; c = mix(c, staub * (licht * 1.25 + .05) * (.75 + .5 * b), d * .85); ALBEDO = c; ALPHA = clamp(st * 3., 0., 1.); }
