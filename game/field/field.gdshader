shader_type spatial;
// Grass in squares of 50 m, so you can see how fast and how high you are.

uniform vec3 light_grass : source_color = vec3(0.42, 0.58, 0.30);
uniform vec3 dark_grass : source_color = vec3(0.36, 0.52, 0.27);
uniform float square_size = 50.0;

varying vec3 ground;

void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float squares(float size) {
	vec2 place = ground.xz / size;
	vec2 wave = abs(fract(place * 0.5) - 0.5) * 4.0 - 1.0;
	vec2 blur = fwidth(place) * 2.0 + 0.001;
	vec2 side = clamp(wave / blur, -1.0, 1.0);
	// Far away the squares are smaller than a pixel, so fade to their average.
	float far = clamp(max(blur.x, blur.y) - 0.5, 0.0, 1.0);
	return mix(side.x * side.y * 0.5 + 0.5, 0.5, far);
}

void fragment() {
	float shade = squares(square_size) * 0.6 + squares(square_size * 8.0) * 0.4;
	ALBEDO = mix(dark_grass, light_grass, shade);
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
