
extends GPUParticles2D

@export_group("Rain Settings")
@export var rain_amount: int = 600
@export var rain_opacity: float = 0.4

@export_group("Rain Audio")
@export var rain_volume: float = -5.0
@export var fade_duration: float = 2.0

@onready var rain_sound: AudioStreamPlayer = $RainSound

var rain_active: bool = false
var audio_tween: Tween


func _ready() -> void:
	add_to_group("boss_rain")

	emitting = false
	amount = rain_amount
	lifetime = 1.5
	local_coords = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	# Create pixel-art raindrops.
	var image = Image.create(
		4, 16, false, Image.FORMAT_RGBA8
	)

	image.fill(Color.TRANSPARENT)

	for y in range(16):
		var x = 3 - int(y / 4.0)

		image.set_pixel(
			x, y,
			Color(0.7, 0.8, 1.0, rain_opacity)
		)

	texture = ImageTexture.create_from_image(image)

	visibility_rect = Rect2(
		-1800, -200, 3600, 1600
	)

	# Audio setup.
	rain_sound.autoplay = false
	rain_sound.volume_db = -60.0
	rain_sound.max_polyphony = 1
	rain_sound.process_mode = Node.PROCESS_MODE_ALWAYS

	if AudioServer.get_bus_index("Ambience") != -1:
		rain_sound.bus = "Ambience"

	rain_sound.stop()

	GameManager.boss_entered.connect(_on_boss_entered)
	GameManager.game_over.connect(stop_rain)


func _on_boss_entered(_boss_name: String) -> void:
	start_rain()


func cancel_audio_tween() -> void:
	if audio_tween != null and audio_tween.is_valid():
		audio_tween.kill()


func start_rain() -> void:
	if rain_active:
		return

	rain_active = true
	emitting = true

	cancel_audio_tween()

	if rain_sound.stream == null:
		return

	if not rain_sound.playing:
		rain_sound.volume_db = -60.0
		rain_sound.play()

	audio_tween = create_tween()
	audio_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)

	audio_tween.tween_property(
		rain_sound,
		"volume_db",
		rain_volume,
		fade_duration
	)


func stop_rain() -> void:
	rain_active = false
	emitting = false

	cancel_audio_tween()

	if not rain_sound.playing:
		return

	audio_tween = create_tween()
	audio_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)

	audio_tween.tween_property(
		rain_sound,
		"volume_db",
		-60.0,
		fade_duration
	)

	audio_tween.tween_callback(rain_sound.stop)
