// Haare biegen sich im Wind. Haarmodell: gerade entlang +Y, Laenge 1, Wurzel im Ursprung, Instanz ohne Drehung um Y.
global uniform vec2 wind_richtung; // Laenge 1, xz
global uniform float wind_staerke; // 0 still, 0.35 normal, 1.5 Schnarcher
global uniform float wind_zeit;    // laeuft mit, beim Schnarcher schneller

// Biegung (Bogenmass am Ende) an der Stelle s (0 Wurzel, 1 Spitze); die Spitze laeuft der Wurzel hinterher
vec2 wind_biegung(vec2 ort, float zufall, float s) {
	float t = wind_zeit - s * .38 - zufall * .25; vec2 q = vec2(-wind_richtung.y, wind_richtung.x);
	float boe = sin(dot(ort, wind_richtung) * .085 - t * 1.25 + sin(dot(ort, q) * .06 + t * .31) * 1.4) * .5 + .5; boe = boe * boe * (3. - 2. * boe);
	float klein = sin(dot(ort, vec2(.31, .23)) - t * 2.3 + zufall * 2.) * .5 + .5;
	float zitter = sin(t * (4.2 + zufall * 2.6) + zufall * 41.);
	return wind_staerke * (wind_richtung * (.18 + boe * 1.05 + klein * .22) + q * (.20 * sin(t * .9 + zufall * 6.3 + dot(ort, q) * .1) + .07 * zitter * (.3 + boe)));
}
// v, n im Haarraum; grund = eigene Kruemmung (xz), ab = Laenge nach dem Schnitt (1 = ganz), steif = 1 duenn .. 0.4 dick
void haar_biegen(inout vec3 v, inout vec3 n, vec2 ort, vec2 grund, float zufall, float ab, float steif) {
	float s = min(v.y, ab); vec3 p = vec3(0.); vec2 b = vec2(0.); float w = 0.; const int K = 6;
	vec2 w0 = wind_biegung(ort, zufall, s) * steif;
	for (int i = 0; i < K; i++) { float x = s * (float(i) + .5) / float(K); b = grund * (.38 + .5 * x + .42 * x * x) + w0 * (x * .55 + x * x * .75); w = length(b); vec2 d = b / max(w, 1e-5); p += vec3(d.x * sin(w), cos(w), d.y * sin(w)) * s / float(K); }
	b = grund * (.38 + .5 * s + .42 * s * s) + w0 * (s * .55 + s * s * .75); w = length(b); vec2 d = b / max(w, 1e-5); float c = cos(w), si = sin(w);
	float a = dot(v.xz, d); vec2 quer = v.xz - d * a; v = p + vec3(quer.x, 0., quer.y) + vec3(d.x * c, -si, d.y * c) * a;
	float na = dot(n.xz, d); vec2 nq = n.xz - d * na; n = normalize(vec3(nq.x, 0., nq.y) + vec3(d.x * c, -si, d.y * c) * na + vec3(d.x * si, c, d.y * si) * n.y);
}
// Laenge 1, auch wenn v null oder ungueltig ist (Halm zeigt genau auf die Kamera, Bueschel ist weggeschnitten). Sonst schwarzer Punkt mit weissem Hof
vec3 richtung(vec3 v, vec3 sonst) { float l = dot(v, v); return l > 1e-24 && l < 1e24 ? v * inversesqrt(l) : sonst; }
