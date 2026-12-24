shader_type canvas_item;
// Blendet alles unterhalb der Wasserlinie weich aus.
uniform float linie = 600.0;
varying float welt_y;
varying float welt_x;

void vertex() {
	vec2 w = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	welt_x = w.x;
	welt_y = w.y;
}

void fragment() {
	float l = linie + sin(welt_x * 0.12 + TIME * 5.0) * 2.0;
	COLOR.a *= 1.0 - smoothstep(l - 3.0, l + 1.0, welt_y);
}
