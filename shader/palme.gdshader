shader_type canvas_item;
// Biegt die Palme um ihren Fuss und laesst die Wedel flattern.
uniform float biegung = 0.0;
uniform float flattern = 1.0;

varying vec4 toenung;

void vertex() {
	toenung = COLOR;
}

void fragment() {
	float h = 1.0 - UV.y;
	float krone = smoothstep(0.45, 0.8, h);
	vec2 v = vec2(biegung * h * h, 0.0);
	v.x += krone * sin(TIME * 2.1 + UV.y * 14.0 + UV.x * 5.0) * 0.004 * flattern;
	v.y += krone * sin(TIME * 1.6 + UV.x * 16.0) * 0.005 * flattern;
	vec2 q = UV - v;
	COLOR = (q.x < 0.0 || q.x > 1.0 || q.y < 0.0) ? vec4(0.0) : texture(TEXTURE, q) * toenung;
}
