shader_type sky;
// A big sky: its colours come from the time of day. High thin clouds, a soft sun, and stars at night.

uniform vec3 top : source_color = vec3(0.18, 0.43, 0.78);
uniform vec3 horizon : source_color = vec3(0.74, 0.85, 0.93);
uniform vec3 glow : source_color = vec3(1.0, 0.9, 0.7);
uniform vec3 sun_direction = vec3(0.0, 1.0, 0.0);
uniform float night = 0.0;
uniform sampler2D spots : repeat_enable, filter_linear_mipmap;

float star(vec3 direction) {
	vec3 cell = floor(direction * 170.0);
	float chance = fract(sin(dot(cell, vec3(12.9, 78.2, 37.7))) * 43758.5);
	float near = length(fract(direction * 170.0) - 0.5);
	return step(0.9965, chance) * smoothstep(0.42, 0.05, near);
}

void sky() {
	float up = max(EYEDIR.y, 0.0);
	vec3 color = mix(horizon, top, 1.0 - pow(1.0 - up, 3.2));
	float facing = max(dot(EYEDIR, sun_direction), 0.0);
	float low = 1.0 - smoothstep(0.0, 0.5, abs(sun_direction.y));
	color += glow * (pow(facing, 6.0) * 0.30 * low + pow(facing, 60.0) * 0.35);
	if (EYEDIR.y > 0.01) {
		vec2 place = EYEDIR.xz / (EYEDIR.y + 0.12);
		float thin = texture(spots, place * 0.10 + TIME * 0.0006).r * 0.6 + texture(spots, place * vec2(0.34, 0.16)).r * 0.4;
		float cover = smoothstep(0.50, 0.78, thin) * smoothstep(0.02, 0.25, EYEDIR.y) * 0.55;
		color = mix(color, mix(horizon, vec3(1.0), 0.45 * (1.0 - night)) + glow * low * 0.25, cover);
		if (!AT_CUBEMAP_PASS) {
			color += star(EYEDIR) * night * (1.0 - cover) * smoothstep(0.0, 0.3, EYEDIR.y);
		}
	}
	if (!AT_CUBEMAP_PASS) {
		color += glow * smoothstep(0.99955, 0.99975, facing) * 6.0 * step(0.0, EYEDIR.y + 0.005);
	}
	COLOR = color;
}
