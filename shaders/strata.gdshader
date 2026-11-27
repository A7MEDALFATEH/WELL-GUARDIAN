shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec4 stone_dark : source_color = vec4(0.22, 0.13, 0.10, 1.0);
uniform vec4 stone_light : source_color = vec4(0.68, 0.42, 0.25, 1.0);
uniform float seed = 1.0;
varying vec3 stone_position;

float hash_stone(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float noise_stone(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash_stone(i), hash_stone(i + vec2(1.0, 0.0)), u.x),
		mix(hash_stone(i + vec2(0.0, 1.0)), hash_stone(i + vec2(1.0)), u.x), u.y);
}

void vertex() {
	stone_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 rock = vec2(stone_position.x + stone_position.z * 0.75, stone_position.y);
	float curl = noise_stone(vec2(rock.x * 0.30, seed)) * 1.8;
	float bedding = 0.5 + 0.5 * sin(rock.y * 16.0 + curl
		+ noise_stone(rock * vec2(0.52, 0.43)) * 3.5);
	float ribbons = noise_stone(rock * vec2(0.48, 4.2) + seed);
	float grain = noise_stone(rock * 22.0) * 0.18 + noise_stone(rock * 8.0) * 0.16;
	float vein = smoothstep(0.92, 0.995, bedding) * ribbons;
	float mottled = noise_stone(rock * vec2(1.3, 2.3) + seed) * 0.26;
	float amount = clamp(bedding * 0.15 + ribbons * 0.34 + grain + mottled, 0.0, 1.0);
	vec3 rock_color = mix(stone_dark.rgb, stone_light.rgb, amount);
	float chips = smoothstep(0.76, 0.95, noise_stone(rock * 33.0));
	ALBEDO = rock_color + vec3(0.055, 0.043, 0.027) * chips;
	EMISSION = rock_color * (0.12 + vein * 0.09);
	ROUGHNESS = 0.94;
}
