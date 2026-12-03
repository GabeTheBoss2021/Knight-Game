extends Camera2D

var shake_strength: float = 0.0
var shake_duration: float = 0.0
var shake_time: float = 0.0
var original_offset: Vector2

func _ready() -> void:
	add_to_group("screen_shake")
	original_offset = offset


func _process(delta: float) -> void:

	if shake_time > 0.0:

		shake_time = maxf(shake_time - delta, 0.0)

		var intensity = shake_strength * (
			shake_time / shake_duration
		)

		offset = original_offset + Vector2(
			randf_range(-intensity, intensity),
			randf_range(-intensity, intensity)
		)

	else:

		offset = original_offset
		shake_strength = 0.0


func shake(strength: float, duration: float) -> void:

	if duration <= 0.0:
		return

	# Smaller shakes cannot override stronger shakes
	if shake_time > 0.0:

		var current_strength = shake_strength * (
			shake_time / shake_duration
		)

		if strength < current_strength:
			return

	shake_strength = strength
	shake_duration = duration
	shake_time = duration
