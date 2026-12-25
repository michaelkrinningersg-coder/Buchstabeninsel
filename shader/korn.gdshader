shader_type canvas_item;
// Gemalte Koernung fuer Rinne, Wasser und Welle: glatte Farbflaechen passen nicht zum Aquarell.
uniform sampler2D korn : filter_linear_mipmap, repeat_enable;
uniform float staerke = 0.34;
varying vec2 welt;

void vertex() {
	welt = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float n = texture(korn, welt / 620.0).r * 0.62 + texture(korn, welt / 1450.0 + 0.3).r * 0.38;
	COLOR.rgb *= 1.0 + (n - 0.5) * staerke;
}
