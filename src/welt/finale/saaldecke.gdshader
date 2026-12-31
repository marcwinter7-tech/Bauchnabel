shader_type spatial;
// Decke über dem Rundbild, siehe hemd.gd. Am Rand zeigt sie genau das, womit das Rundbild oben aufhört (gespiegelt, unscharf, dunkler),
// zur Mitte hin wird daraus eine dunkle Gewölbedecke. So sieht man keine Kante. Mit saal = 1 nur eine einfarbige Wand.
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D hinten : filter_linear_mipmap, repeat_disable, hint_default_black;
uniform vec3 farbe = vec3(0.3);
uniform float saal = 0.0;
uniform float hell = 1.0;
uniform float nah = 0.0;
uniform float radius = 62.0;           // dort trifft sie auf das Rundbild
uniform float breit = 1.5;             // Bogen des Rundbilds
uniform float ab = 0.65;               // so viele Bildhöhen über dem oberen Bildrand
varying vec3 op;
void vertex() { op = VERTEX; }
void fragment() {
	vec3 c = farbe * farbe * 2.2;
	if (saal < 0.5) {
		float r = length(op.xz) / radius;
		float x = clamp(atan(op.x, -op.z) / breit + 0.5, 0.0, 1.0);
		vec3 b = textureLod(hinten, vec2(x, ab), 6.0 + 2.0 * smoothstep(1.0, 0.4, r)).rgb;
		vec3 s = textureLod(hinten, vec2(x, 0.0), 5.0).rgb;
		c = b * b * (4.0 * (1.0 - 0.75 * smoothstep(0.0, 0.5, ab))) + s * s * 0.4;
		c *= mix(0.12, 1.0, smoothstep(0.25, 1.0, r));
	}
	ALBEDO = c * hell;
}
