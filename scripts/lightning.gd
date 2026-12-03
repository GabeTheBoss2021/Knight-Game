
extends Node2D

@export_group("Lightning Settings")
@export var min_interval: float = 5.0
@export var max_interval: float = 12.0
@export var flash_energy: float = 0.6
@export var flash_duration: float = 0.15
@export var random_horizontal_range: float = 150.0

@export_group("Thunder Audio")
@export var thunder_volume: float = 3.0
@export var thunder_delay_min: float = 0.8
@export var thunder_delay_max: float = 2.0
@export var thunder_pitch_min: float = 0.85
@export var thunder_pitch_max: float = 1.05

@onready var lightning_sprite: Sprite2D = $LightningSprite
@onready var flash_light: PointLight2D = $FlashLight
@onready var timer: Timer = $Timer
@onready var thunder: AudioStreamPlayer = $Thunder

var original_position: Vector2
var original_light_position: Vector2

var storm_active: bool = false
var is_flashing: bool = false
var flash_tween: Tween
var storm_id: int = 0


func _ready() -> void:
	add_to_group("boss_lightning")

	original_position = lightning_sprite.position
	original_light_position = flash_light.position

	lightning_sprite.hide()
	flash_light.enabled = true
	flash_light.energy = 0.0

	thunder.volume_db = thunder_volume
	thunder.autoplay = false
	thunder.stop()

	if AudioServer.get_bus_index("Ambience") != -1:
		thunder.bus = "Ambience"

	timer.one_shot = true
	timer.autostart = false
	timer.stop()

	if not timer.timeout.is_connected(strike):
		timer.timeout.connect(strike)

	GameManager.game_over.connect(stop_storm)

	print("Lightning system ready - Waiting for entrance")


func start_storm() -> void:
	if storm_active or GameManager.game_ended:
		return

	storm_active = true
	storm_id += 1

	print("Storm started")

	# First strike shortly after entering.
	timer.start(0.5)


func stop_storm() -> void:
	storm_active = false
	storm_id += 1
	is_flashing = false

	timer.stop()
	thunder.stop()

	if flash_tween != null and flash_tween.is_valid():
		flash_tween.kill()

	lightning_sprite.hide()
	flash_light.energy = 0.0

	print("Storm stopped")


func start_timer() -> void:
	if storm_active:
		timer.start(randf_range(min_interval, max_interval))


func strike() -> void:
	if not storm_active or is_flashing:
		return

	if GameManager.game_ended:
		return

	is_flashing = true

	var current_storm = storm_id

	var horizontal_offset = randf_range(
		-random_horizontal_range,
		random_horizontal_range
	)

	lightning_sprite.position.x = (
		original_position.x + horizontal_offset
	)

	flash_light.position.x = (
		original_light_position.x + horizontal_offset
	)

	lightning_sprite.flip_h = randf() > 0.5

	# First flash.
	lightning_sprite.show()
	flash_light.energy = flash_energy

	play_thunder(current_storm)

	await get_tree().create_timer(
		flash_duration, false
	).timeout

	if not storm_active or current_storm != storm_id:
		return

	lightning_sprite.hide()
	flash_light.energy = 0.0

	await get_tree().create_timer(0.12, false).timeout

	if not storm_active or current_storm != storm_id:
		return

	# Second flash.
	lightning_sprite.show()
	flash_light.energy = flash_energy * 0.6

	await get_tree().create_timer(
		flash_duration, false
	).timeout

	if not storm_active or current_storm != storm_id:
		return

	lightning_sprite.hide()

	flash_tween = create_tween()

	flash_tween.tween_property(
		flash_light,
		"energy",
		0.0,
		0.35
	)

	is_flashing = false
	start_timer()


func play_thunder(current_storm: int) -> void:
	await get_tree().create_timer(
		randf_range(thunder_delay_min, thunder_delay_max),
		false
	).timeout

	if not storm_active or current_storm != storm_id:
		return

	if GameManager.game_ended:
		return

	if thunder.stream == null:
		print("Thunder audio is missing")
		return

	thunder.pitch_scale = randf_range(
		thunder_pitch_min,
		thunder_pitch_max
	)

	thunder.play()
