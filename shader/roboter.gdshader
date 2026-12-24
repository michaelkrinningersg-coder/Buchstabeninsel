shader_type canvas_item;
// Wie figur.gdshader, zeichnet aber bewegliche Augen auf den dunklen Bildschirm.
uniform sampler2D gew_a : filter_linear, repeat_disable;
uniform sampler2D gew_b : filter_linear, repeat_disable;
uniform sampler2D gew_c : filter_linear, repeat_disable;
uniform vec4 achsen[8];
uniform vec2 versatz[8];
uniform vec2 bildgroesse = vec2(592.0, 960.0);
uniform vec2 auge_l = vec2(160.6, 284.2);
uniform vec2 auge_r = vec2(318.8, 310.9);
uniform vec2 radius_l = vec2(35.0, 44.0);
uniform vec2 radius_r = vec2(44.0, 48.0);
uniform vec2 blick = vec2(0.0);
uniform float blinzeln : hint_range(0.0, 1.0) = 0.0;
uniform float freude : hint_range(0.0, 1.0) = 0.0;
uniform float leuchten = 0.0;
uniform vec2 antenne = vec2(425.0, 48.0);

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

vec4 auge(vec2 p, vec2 m, vec2 r) {
	vec2 d = p - m;
	float w = 0.16;
	d = vec2(d.x * cos(w) - d.y * sin(w), d.x * sin(w) + d.y * cos(w));
	vec2 rr = vec2(r.x * (1.0 + 0.12 * blinzeln), max(r.y * (1.0 - blinzeln), 2.5));
	float form = 1.0 - smoothstep(-0.035, 0.035, length(d / rr) - 1.0);
	vec3 weiss = mix(vec3(0.99, 0.98, 0.95), vec3(0.80, 0.84, 0.83), smoothstep(0.2, 1.1, length((d - vec2(-0.25, -0.3) * r) / r)));
	vec2 pm = blick * r * 0.36;
	float rp = r.x * 0.56;
	float pup = 1.0 - smoothstep(rp - 1.6, rp + 1.6, length(d - pm));
	vec3 farbe = mix(weiss, vec3(0.09, 0.11, 0.13), pup);
	float glanz = 1.0 - smoothstep(rp * 0.24, rp * 0.34, length(d - pm - vec2(-rp * 0.35, -rp * 0.4)));
	farbe = mix(farbe, vec3(1.0), glanz * pup);
	float offen = form * (1.0 - freude);
	// lachendes Auge: heller Bogen
	vec2 q = d - vec2(0.0, r.y * 0.35);
	float ring = abs(length(q / vec2(1.0, 1.05)) - r.x * 0.92);
	float bogen = (1.0 - smoothstep(r.x * 0.15, r.x * 0.15 + 2.5, ring)) * (1.0 - smoothstep(-6.0, 2.0, q.y));
	return vec4(mix(farbe, vec3(0.98, 0.98, 0.94), freude), max(offen, bogen * freude));
}

void fragment() {
	vec4 f = texture(TEXTURE, UV);
	vec2 p = UV * bildgroesse;
	vec4 l = auge(p, auge_l, radius_l);
	vec4 r = auge(p, auge_r, radius_r);
	f.rgb = mix(f.rgb, l.rgb, l.a);
	f.rgb = mix(f.rgb, r.rgb, r.a);
	float an = 1.0 - smoothstep(10.0, 30.0, length(p - antenne));
	f.rgb = mix(f.rgb, vec3(1.0, 0.86, 0.35), an * leuchten * 0.8);
	f.a *= maske(UV, p);
	COLOR = f * toenung;
}
