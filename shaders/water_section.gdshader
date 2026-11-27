shader_type spatial;
render_mode cull_disabled, unshaded, blend_mix, depth_draw_never;

uniform vec4 water_dark : source_color = vec4(0.018, 0.215, 0.40, 1.0);
uniform vec4 water_light : source_color = vec4(0.040, 0.55, 0.84, 1.0);
uniform float motion = 1.0;
varying vec3 water_position;

void vertex() {
	water_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * motion;
	float motion_band = sin(water_position.y * 23.0 + sin(water_position.x * 2.5 - t) * 0.9 - t * 1.6);
	float slow_band = sin(water_position.y * 5.2 + water_position.x * 1.25 - t * 0.7);
	float streak = pow(max(0.0, motion_band), 11.0) * 0.38;
	float foam = smoothstep(0.88, 1.0, UV.y) * 0.55;
	ALBEDO = mix(water_dark.rgb, water_light.rgb, clamp(streak + slow_band * 0.13 + foam, 0.0, 1.0));
	ALPHA = 0.74 + foam * 0.33;
}
