// Der Bauch atmet und knurrt. Jeder Shader, dessen Ding auf dem Bauch liegt, addiert
// boden_versatz(weltposition.xz) auf die Welt-Höhe. Gegenstück in GDScript: Gelaende.versatz()
global uniform vec4 boden_welle; // x Atemhub in m, y Atemphase, z Knurrhub in m, w Knurrphase

float boden_versatz(vec2 xz) {
	float atem = boden_welle.x * sin(boden_welle.y - length(xz) * 0.035);
	float magen = length(xz - vec2(0.0, -70.0)); // der Magen liegt Richtung Gesicht
	return atem + boden_welle.z * sin(magen * 0.45 - boden_welle.w);
}
