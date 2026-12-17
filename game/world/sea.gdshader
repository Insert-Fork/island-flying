shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
// Clear water: you see the sand near the coast, and dark blue where it's deep.

uniform vec3 shallow : source_color = vec3(0.10, 0.70, 0.68);
uniform vec3 deep : source_color = vec3(0.02, 0.20, 0.36);
uniform vec3 foam : source_color = vec3(0.96, 0.98, 0.98);
uniform sampler2D waves : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D spots : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D seen_depth : hint_depth_texture, repeat_disable, filter_nearest;
// Where the wind blows and how hard, in metres per second.
uniform vec2 wind = vec2(3.0, 0.0);
uniform float daylight = 1.0;

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float strength = length(wind);
	vec2 along = strength > 0.01 ? wind / strength : vec2(1.0, 0.0);
	vec2 aside = vec2(-along.y, along.x);
	// Waves are long across the wind and short along it.
	vec2 spot = vec2(dot(place.xz, along), dot(place.xz, aside) * 0.55);
	vec2 move = vec2(TIME * (0.6 + strength * 0.12), 0.0);
	vec3 one = texture(waves, (spot - move) / 23.0).xyz;
	vec3 two = texture(waves, (spot * vec2(1.0, -1.0) - move * 1.7) / 71.0).xyz;
	vec3 three = texture(waves, (spot - move * 3.0) / 310.0).xyz;
	NORMAL_MAP = (one + two + three) / 3.0;
	NORMAL_MAP_DEPTH = 0.35 + strength * 0.07;

	float depth = texture(seen_depth, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 behind = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, depth) * 2.0 - 1.0, 1.0);
#else
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
#endif
	vec3 bottom = (INV_VIEW_MATRIX * vec4(behind.xyz / behind.w, 1.0)).xyz;
	// Things above the water, such as trees in front of it, say nothing about how deep it is.
	float water = place.y - bottom.y;
	water = water < -0.05 ? 100.0 : max(water, 0.0);

	float murk = 1.0 - exp(-water * 0.16);
	vec3 color = mix(shallow, deep, smoothstep(0.1, 1.0, murk));
	float small = texture(spots, place.xz / 19.0 + TIME * 0.01).r;
	// Two lines of foam that come and go at the beach.
	float edge = smoothstep(0.9, 0.0, water + (small - 0.5) * 0.9);
	edge += smoothstep(0.25, 0.0, abs(water - 1.3 - 0.7 * sin(TIME * 0.55 + small * 5.0))) * 0.45;
	// White caps when it blows, in streaks along the wind.
	float streak = texture(spots, (vec2(spot.x, spot.y * 3.0) - move * 1.5) / 90.0).r;
	float cap = texture(spots, (spot - move * 2.0) / 14.0).r;
	float caps = smoothstep(0.70, 0.86, cap * 0.6 + streak * 0.5) * smoothstep(3.0, 10.0, strength) * 0.8;
	float white = clamp(edge + caps, 0.0, 1.0);

	ALBEDO = mix(color, foam, white);
	ALPHA = clamp(max(mix(0.42, 1.0, murk), white), 0.0, 1.0);
	ROUGHNESS = mix(0.12, 0.8, white);
	SPECULAR = 0.5;
}
