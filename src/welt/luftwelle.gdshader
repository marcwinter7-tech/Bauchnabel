shader_type spatial;
// Druckwelle der Basskanone: ein gewölbtes Stück verbogene Luft, unten eine rollende Staubkante. Kein Weiß, kein Blitz.
// Netz: x = Winkel -1 bis 1, y = Höhe 0 bis 1. Radius, Höhe und Verlauf kommen je Bild.
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, unshaded;
uniform sampler2D schirm : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D tiefe : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler3D rausch : filter_linear_mipmap, repeat_enable;
uniform vec3 staub : source_color = vec3(.60, .53, .54);
instance uniform float radius = 1.0;
instance uniform float hoch = 2.0;
instance uniform float halb = 0.52;   // halber Öffnungswinkel
instance uniform float kraft = 1.0;   // 1 frisch, 0 vergangen
varying vec2 lage;
varying vec3 wp;

void vertex() {
	lage = VERTEX.xy;
	float w = VERTEX.x * halb;
	float bauch = sin(VERTEX.y * 2.6) * 0.28 * hoch;     // vorn gewölbt wie ein Segel
	float r = radius + bauch;
	VERTEX = vec3(sin(w) * r, VERTEX.y * hoch * sqrt(1.0 - 0.8 * lage.x * lage.x), -cos(w) * r); // oben rund wie eine Kuppel
	NORMAL = normalize(vec3(sin(w), 0.5 - lage.y, -cos(w)));
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float rand = smoothstep(1.0, 0.80, abs(lage.x)) * smoothstep(1.0, 0.82, lage.y);
	float n = texture(rausch, wp * 0.22 - vec3(0.0, TIME * 0.35, 0.0)).r;
	float n2 = texture(rausch, wp * 0.75 + vec3(TIME * 0.4, 0.0, 0.0)).r;
	// die Luft davor staut sich: Das Bild dahinter wird zur Seite gedrückt
	vec2 druck = (NORMAL.xy * 0.085 + (vec2(n, n2) - 0.5) * 0.09) * rand * kraft;
	vec2 uv = clamp(SCREEN_UV - druck, 0.002, 0.998);
	vec3 bild = textureLod(schirm, uv, 0.6).rgb;
	float ring = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 2.0);
	bild *= 1.0 - 0.24 * rand * kraft;                    // dichte Luft ist etwas dunkler
	bild += (bild + vec3(0.05, 0.035, 0.04)) * (ring * 0.7 + 1.5 * smoothstep(0.09, 0.0, abs(lage.y - 0.86 - 0.05 * n))) * rand * kraft; // Saum aus verdichteter Luft
	// Staubkante: unten dick, nach oben in Fetzen
	float fetzen = smoothstep(0.30, 0.62, n * 0.6 + n2 * 0.6 + 0.42 - lage.y * 1.15);
	float s = fetzen * smoothstep(1.0, 0.8, abs(lage.x)) * smoothstep(0.95, 0.4, lage.y) * min(1.0, kraft * 1.6);
	float hinten = -(INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(tiefe, SCREEN_UV).r, 1.0)).z / (INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(tiefe, SCREEN_UV).r, 1.0)).w;
	float weich = clamp((hinten + VERTEX.z) / 0.6, 0.0, 1.0);
	vec3 licht = textureLod(schirm, SCREEN_UV, 5.0).rgb;  // der Staub hat das Licht seiner Umgebung
	ALBEDO = mix(bild, staub * (licht * 1.9 + 0.13) * (0.75 + 0.5 * n2), s * 0.88 * weich);
	ALPHA = clamp(max(rand * kraft * 1.6, s) , 0.0, 1.0) * mix(1.0, weich, step(0.01, s));
}
