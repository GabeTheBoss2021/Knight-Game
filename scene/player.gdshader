shader_type canvas_item;

uniform vec2 player_uv = vec2(0.5, 0.5);

uniform float darkness : hint_range(0.0, 1.0) = 0.85;

uniform float radius = 0.15;

void fragment() {

	vec2 difference = UV - player_uv;

	difference.x *= SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;

	float distance_from_player = length(difference);

	float shadow = smoothstep(
		radius,
		radius + 0.35,
		distance_from_player
	);

	COLOR = vec4(
		0.015,
		0.025,
		0.05,
		shadow * darkness
	);
}