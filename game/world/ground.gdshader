shader_type spatial;
// Sand near the water, then grass, and rock where it's steep or high.

uniform vec3 sand : source_color = vec3(0.90, 0.80, 0.58);
uniform vec3 grass : source_color = vec3(0.42, 0.60, 0.27);
uniform vec3 dry_grass : source_color = vec3(0.62, 0.65, 0.33);
uniform vec3 rock : source_color = vec3(0.45, 0.42, 0.39);
uniform vec3 top : source_color = vec3(0.30, 0.25, 0.25);
// Height where the sand ends and where the bare top begins, in metres.
uniform float sand_height = 2.6;
uniform float top_height = 260.0;
uniform sampler2D spots : repeat_enable, filter_linear_mipmap_anisotropic;

varying vec3 place;
varying vec3 up;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = NORMAL;
}

void fragment() {
	float big = texture(spots, place.xz / 420.0).r;
	float small = texture(spots, place.xz / 37.0).r;
	float tiny = texture(spots, place.xz / 6.0).r;
	float mixed = big * 0.55 + small * 0.45;
	vec3 color = mix(grass, dry_grass, smoothstep(0.38, 0.68, mixed));
	color = mix(color, top, smoothstep(top_height - 70.0, top_height + 30.0, place.y + (small - 0.5) * 90.0));
	float steep = 1.0 - normalize(up).y;
	color = mix(color, rock, smoothstep(0.13, 0.24, steep + (small - 0.5) * 0.08));
	color = mix(sand, color, smoothstep(sand_height - 0.5, sand_height + 0.9, place.y + (small - 0.5) * 1.6));
	// The sand is darker where the waves reach it.
	color *= mix(0.72, 1.0, smoothstep(0.05, 0.7, place.y));
	ALBEDO = color * (0.86 + 0.28 * mix(small, tiny, 0.5));
	ROUGHNESS = 1.0;
	SPECULAR = 0.15;
}
