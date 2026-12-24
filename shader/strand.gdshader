shader_type canvas_item;
// Maske: rot = Meer, gruen = Wasserfall, blau = Laub. Ufer: Schaumstreifen, der vor- und zurueckrollt.
uniform sampler2D maske : filter_linear, repeat_disable;
uniform sampler2D ufer : filter_linear, repeat_disable;
uniform float weich = 0.0;            // > 0 macht den Hintergrund ruhiger, wenn davor gelernt wird

float zufall(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Einzelne Lichtpunkte, die unregelmaessig aufblitzen
float funkeln(vec2 uv, float t) {
	vec2 q = uv * vec2(150.0, 230.0);
	vec2 zelle = floor(q);
	float h = zufall(zelle);
	vec2 mitte = vec2(zufall(zelle + 3.1), zufall(zelle + 7.7)) * 0.6 + 0.2;
	float punkt = 1.0 - smoothstep(0.0, 0.2, length((fract(q) - mitte) * vec2(0.55, 1.5)));
	return punkt * step(0.72, h) * pow(max(sin(t * (0.8 + h) + h * 50.0), 0.0), 6.0);
}

void fragment() {
	vec3 m = texture(maske, UV).rgb;
	float u = texture(ufer, UV).r;
	float nah = smoothstep(0.42, 0.66, UV.y);
	vec2 v = vec2(0.0);
	v.x += m.r * (sin(UV.y * 260.0 + TIME * 1.5) * 0.0011 + sin(UV.y * 97.0 - TIME * 0.9 + UV.x * 30.0) * 0.0016) * (0.35 + nah);
	v.y += m.r * sin(UV.x * 55.0 + TIME * 1.1 + UV.y * 60.0) * 0.0016 * (0.25 + nah);
	float roll = sin(TIME * 0.7 + UV.x * 5.0) * 0.6 + sin(TIME * 0.43 + 1.7) * 0.4;
	v += u * roll * vec2(0.0022, -0.0075);
	v.x += m.b * sin(TIME * 1.3 + UV.x * 40.0 + UV.y * 25.0) * 0.0011;
	v.y += m.b * sin(TIME * 1.7 + UV.x * 60.0) * 0.0007;
	vec4 f = texture(TEXTURE, UV + v, weich);
	// fallendes Wasser: zwei versetzte Durchlaeufe, die ineinander ueberblenden
	float p1 = fract(TIME * 0.9);
	float p2 = fract(TIME * 0.9 + 0.5);
	float hub = 0.026;
	vec4 w1 = texture(TEXTURE, UV - vec2(0.004, hub) * (p1 - 0.5), weich);
	vec4 w2 = texture(TEXTURE, UV - vec2(0.004, hub) * (p2 - 0.5), weich);
	f = mix(f, mix(w1, w2, abs(p1 - 0.5) * 2.0), m.g);
	f.rgb += m.r * funkeln(UV, TIME) * 0.6;
	COLOR = f;
}
