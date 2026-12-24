shader_type canvas_item;
// Bewegt eine gemalte Figur ueber 8 Knochen. Gewichte stehen in drei RGB-Karten.
uniform sampler2D gew_a : filter_linear, repeat_disable;
uniform sampler2D gew_b : filter_linear, repeat_disable;
uniform sampler2D gew_c : filter_linear, repeat_disable;
uniform vec4 achsen[8];
uniform vec2 versatz[8];
uniform vec2 bildgroesse = vec2(1.0);
uniform sampler2D bild_zu : filter_linear_mipmap, repeat_disable;
uniform sampler2D bild_auf : filter_linear_mipmap, repeat_disable;
uniform float blinzeln : hint_range(0.0, 1.0) = 0.0;
uniform float mund : hint_range(0.0, 1.0) = 0.0;
uniform float lid_oben = 0.0;
uniform float lid_unten = 0.0;
uniform float trennung = 0.0;
uniform bool hat_zu = false;
uniform bool hat_auf = false;

uniform int lage = 0;                       // 0 = Koerper, 1 = erster Arm, 2 = zweiter Arm
uniform ivec2 arm_a = ivec2(-1);            // Knochen (Oberarm, Unterarm)
uniform ivec2 arm_b = ivec2(-1);
uniform vec2 schulter_a = vec2(-999.0);     // in Bildpunkten
uniform vec2 schulter_b = vec2(-999.0);
uniform float schulter_r = 40.0;
varying vec4 toenung;

float gewicht(vec3 a, vec3 b, float c, int i) {
	if (i == 1) return a.r;
	if (i == 2) return a.g;
	if (i == 3) return a.b;
	if (i == 4) return b.r;
	if (i == 5) return b.g;
	if (i == 6) return b.b;
	if (i == 7) return c;
	return 0.0;
}

void vertex() {
	toenung = COLOR;
	vec3 a = textureLod(gew_a, UV, 0.0).rgb;
	vec3 b = textureLod(gew_b, UV, 0.0).rgb;
	float c = textureLod(gew_c, UV, 0.0).r;
	vec2 p = vec2(0.0);
	float s = 0.0;
	for (int i = 0; i < 8; i++) {
		float g = i == 0 ? max(0.0, 1.0 - (a.r + a.g + a.b + b.r + b.g + b.b + c)) : gewicht(a, b, c, i);
		bool in_a = i == arm_a.x || i == arm_a.y;
		bool in_b = i == arm_b.x || i == arm_b.y;
		if (lage == 0 && (in_a || in_b)) g = 0.0;
		if (lage == 1) g = in_a ? g : 0.0;
		if (lage == 2) g = in_b ? g : 0.0;
		// Rueckfall, damit Netzpunkte ausserhalb des Teils mitgenommen werden
		if (lage == 0 && i == 1) g += 0.001;
		if (lage == 1 && i == arm_a.x) g += 0.001;
		if (lage == 2 && i == arm_b.x) g += 0.001;
		p += g * (achsen[i].xy * VERTEX.x + achsen[i].zw * VERTEX.y + versatz[i]);
		s += g;
	}
	VERTEX = p / s;
}

// Deckkraft dieser Lage: Arme liegen getrennt vom Koerper, an der Schulter ueberlappen sie.
float maske(vec2 uv, vec2 punkt) {
	vec3 a = texture(gew_a, uv).rgb;
	vec3 b = texture(gew_b, uv).rgb;
	float c = texture(gew_c, uv).r;
	float ga = gewicht(a, b, c, arm_a.x) + gewicht(a, b, c, arm_a.y);
	float gb = gewicht(a, b, c, arm_b.x) + gewicht(a, b, c, arm_b.y);
	if (lage == 1) return smoothstep(0.26, 0.4, ga);
	if (lage == 2) return smoothstep(0.26, 0.4, gb);
	float ka = max(1.0 - smoothstep(0.45, 0.6, ga), 1.0 - smoothstep(schulter_r - 6.0, schulter_r, distance(punkt, schulter_a)));
	float kb = max(1.0 - smoothstep(0.45, 0.6, gb), 1.0 - smoothstep(schulter_r - 6.0, schulter_r, distance(punkt, schulter_b)));
	return min(ka, kb);
}

void fragment() {
	vec4 f = texture(TEXTURE, UV);
	if (hat_zu && UV.y < trennung && blinzeln > 0.01) {
		float lid = mix(lid_oben, lid_unten, blinzeln);
		f = mix(f, texture(bild_zu, UV), 1.0 - smoothstep(lid - 0.004, lid + 0.004, UV.y));
	}
	if (hat_auf && UV.y >= trennung) {
		f = mix(f, texture(bild_auf, UV), mund);
	}
	// Wo das Netz stark gestaucht ist, greift die Grafikkarte auf sehr grobe Bildstufen zu: dunkle Kruemel neben der Figur
	f.a *= smoothstep(0.0, 0.03, textureLod(TEXTURE, UV, 1.0).a);
	f.a *= maske(UV, UV * bildgroesse);
	COLOR = f * toenung;
}
