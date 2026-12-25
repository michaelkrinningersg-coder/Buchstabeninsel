shader_type canvas_item;
// Schiff im Bau: Die Karte sagt fuer jede Stelle, zu welchem Teil sie gehoert. Angebaute Teile kommen aus dem fertigen Bild.
uniform sampler2D voll : filter_linear_mipmap, repeat_disable;
uniform sampler2D ohne_mast : filter_linear_mipmap, repeat_disable;
uniform sampler2D karte : filter_nearest, repeat_disable;
uniform float gebaut[16];
uniform int segel = 4;
uniform float linie = 100000.0;      // Wasserlinie in Weltkoordinaten, darunter unsichtbar
varying vec4 toenung;
varying float welt_y;

void vertex() {
	toenung = COLOR;
	welt_y = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).y;
}

void fragment() {
	int nr = int(round(textureLod(karte, UV, 0.0).r * 255.0 / 16.0));
	vec4 alt = mix(texture(TEXTURE, UV), texture(ohne_mast, UV), step(0.5, gebaut[segel]));
	float u = nr > 0 ? gebaut[nr] : 0.0;
	COLOR = mix(alt, texture(voll, UV), u) * toenung;
	COLOR.a *= 1.0 - smoothstep(linie - 6.0, linie + 10.0, welt_y);
}
