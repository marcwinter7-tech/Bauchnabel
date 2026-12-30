// Der Bauch atmet und knurrt. Jeder Shader, dessen Ding auf dem Bauch liegt, addiert
// boden_versatz(weltposition.xz) auf die Welt-Höhe. Gegenstück in GDScript: Gelaende.versatz()
global uniform float boden_luft; // Bruno holt zum Niesen Luft: der ganze Bauch hebt sich
global uniform float boden_gaensehaut; // Rocko bekommt im Kitzelrausch Gänsehaut: so hoch wölben sich die Hügel, in m
global uniform vec4 boden_welle; // x Atemhub in m, y Atemphase, z Knurrhub in m, w Knurrphase

float gaensehaut(vec2 xz) {
	float s = (cos(xz.x * 2.6) + cos(xz.x * 1.3 + xz.y * 2.2517) + cos(xz.x * 1.3 - xz.y * 2.2517)) / 3.0;
	return boden_gaensehaut * smoothstep(0.0, 1.0, s);
}

float boden_versatz(vec2 xz) {
	float atem = boden_welle.x * sin(boden_welle.y - length(xz) * 0.035) + boden_luft;
	float magen = length(xz - vec2(0.0, -70.0)); // der Magen liegt Richtung Gesicht
	if (boden_gaensehaut > 0.0) atem += gaensehaut(xz);
	return atem + boden_welle.z * sin(magen * 0.45 - boden_welle.w);
}
