// Haarfarbe für alle Haarsorten. Wird ersetzt, sobald assets/shader/haar_farbe.gdshaderinc da ist.
void haar_oberflaeche(float laengs, float zufall, out vec3 farbe, out float rau, out float glanz, out vec3 durchschein) {
	vec3 wurzel = vec3(0.042, 0.007, 0.003);
	vec3 mitte = vec3(0.376, 0.058, 0.010);
	vec3 spitze = vec3(0.83, 0.323, 0.072);
	farbe = laengs < 0.35 ? mix(wurzel, mitte, laengs / 0.35) : mix(mitte, spitze, (laengs - 0.35) / 0.65);
	farbe *= mix(0.62, 1.25, fract(zufall * 7.31));
	rau = 0.36;
	glanz = 0.6;
	durchschein = farbe * 0.6;
}
