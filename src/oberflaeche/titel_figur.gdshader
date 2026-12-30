shader_type canvas_item;
// Bildfolge einer Figur aus einem Sammelbild, weich von Bild zu Bild geblendet.
uniform vec2 raster = vec2(5.0, 4.0);
uniform float bilder = 20.0;
uniform float bild = 0.0;
uniform float hart = 0.0; // 1 = schnelle Bewegung, fast ohne Überblenden, sonst sieht man doppelt
varying vec4 ton;

void vertex() {
	ton = COLOR;
}

vec2 feld(vec2 uv, float n, vec2 r, float b) {
	n = mod(n, b);
	return (vec2(mod(n, r.x), floor(n / r.x)) + clamp(uv, 0.004, 0.996)) / r;
}

void fragment() {
	vec4 a = textureLod(TEXTURE, feld(UV, floor(bild), raster, bilder), 0.0);
	vec4 b = textureLod(TEXTURE, feld(UV, floor(bild) + 1.0, raster, bilder), 0.0);
	float f = mix(fract(bild), smoothstep(0.42, 0.58, fract(bild)), hart);
	float deckt = mix(a.a, b.a, f);
	COLOR = vec4(mix(a.rgb * a.a, b.rgb * b.a, f) / max(deckt, 0.001), deckt) * ton;
}
