shader_type spatial;
render_mode unshaded, shadows_disabled;
// Round white clouds, lit from above and a bit blue below.

uniform vec3 light : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 shade : source_color = vec3(0.72, 0.80, 0.90);
uniform vec3 sun_direction = vec3(0.0, 1.0, 0.0);

varying vec3 up;

void vertex() {
	up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float lit = dot(normalize(up), normalize(sun_direction + vec3(0.0, 0.7, 0.0))) * 0.5 + 0.5;
	ALBEDO = mix(shade, light, smoothstep(0.15, 0.85, lit));
}
